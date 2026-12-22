#include "ocr_channel.h"

#include <flutter/standard_method_codec.h>
#include <winrt/base.h>

#include <cstdint>
#include <deque>
#include <map>
#include <mutex>
#include <thread>
#include <utility>
#include <variant>
#include <vector>

#include "ocr_reader.h"

using MethodResultPtr =
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>;

struct PendingRead {
  MethodResultPtr result;
  // `readLines`: answer the lines with their position instead of the text.
  bool as_lines = false;
};

// Shared by the channel (platform thread) and the worker thread. The worker
// only touches it under |mutex|; the method results themselves are only used
// on the platform thread.
struct OcrChannel::State {
  std::mutex mutex;
  // Null once the channel is gone: the worker stops and drops its outcome.
  HWND window = nullptr;
  uint64_t next_id = 1;
  std::map<uint64_t, PendingRead> pending;
  // Images waiting for the worker. One worker reads them one at a time, so
  // decodes never run in parallel.
  std::deque<std::pair<uint64_t, std::vector<uint8_t>>> queue;
  bool worker_running = false;
  std::vector<std::pair<uint64_t, OcrOutcome>> finished;
};

namespace {

void Reply(PendingRead& read, OcrOutcome outcome) {
  if (!outcome.error_code.empty()) {
    read.result->Error(outcome.error_code);
    return;
  }
  if (!read.as_lines) {
    read.result->Success(flutter::EncodableValue(std::move(outcome.text)));
    return;
  }
  flutter::EncodableList lines;
  for (auto& line : outcome.lines) {
    lines.push_back(flutter::EncodableValue(flutter::EncodableMap{
        {flutter::EncodableValue("text"),
         flutter::EncodableValue(std::move(line.text))},
        {flutter::EncodableValue("left"), flutter::EncodableValue(line.left)},
        {flutter::EncodableValue("top"), flutter::EncodableValue(line.top)},
        {flutter::EncodableValue("right"), flutter::EncodableValue(line.right)},
        {flutter::EncodableValue("bottom"),
         flutter::EncodableValue(line.bottom)},
        {flutter::EncodableValue("angle"), flutter::EncodableValue(0.0)},
    }));
  }
  read.result->Success(flutter::EncodableValue(std::move(lines)));
}

}  // namespace

// Reads queued images one by one until the queue is empty or the channel is
// gone. Never lets an exception escape the thread.
void OcrChannel::RunWorker(std::shared_ptr<State> state) {
  bool apartment = false;
  try {
    winrt::init_apartment(winrt::apartment_type::multi_threaded);
    apartment = true;
  } catch (...) {
  }
  uint64_t current = 0;  // The read in progress, 0 when none.
  try {
    for (;;) {
      std::pair<uint64_t, std::vector<uint8_t>> job;
      {
        std::lock_guard<std::mutex> lock(state->mutex);
        if (state->queue.empty() || state->window == nullptr) {
          state->queue.clear();
          state->worker_running = false;
          break;
        }
        job = std::move(state->queue.front());
        state->queue.pop_front();
        current = job.first;
      }
      OcrOutcome outcome = apartment
                               ? ReadImageText(job.second)
                               : OcrOutcome{"unreadable", {}, {}};
      job.second = std::vector<uint8_t>();

      std::lock_guard<std::mutex> lock(state->mutex);
      if (state->window == nullptr) continue;
      state->finished.emplace_back(job.first, std::move(outcome));
      current = 0;
      ::PostMessage(state->window, kCompletedMessage, 0, 0);
    }
  } catch (...) {
    // Allocation failed: answer the read in progress and the queued ones as
    // unreadable. If even that fails they stay unanswered, but the thread
    // still ends cleanly.
    std::lock_guard<std::mutex> lock(state->mutex);
    state->worker_running = false;
    try {
      if (state->window != nullptr) {
        const OcrOutcome failed{"unreadable", {}, {}};
        if (current != 0) state->finished.emplace_back(current, failed);
        for (auto& queued : state->queue) {
          state->finished.emplace_back(queued.first, failed);
        }
        ::PostMessage(state->window, kCompletedMessage, 0, 0);
      }
    } catch (...) {
    }
    state->queue.clear();
  }
  if (apartment) winrt::uninit_apartment();
}

OcrChannel::OcrChannel(flutter::BinaryMessenger* messenger, HWND window)
    : state_(std::make_shared<State>()),
      channel_(std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          messenger, "finan/ocr",
          &flutter::StandardMethodCodec::GetInstance())) {
  state_->window = window;
  std::weak_ptr<State> weak_state = state_;
  channel_->SetMethodCallHandler(
      [weak_state](const flutter::MethodCall<flutter::EncodableValue>& call,
                   MethodResultPtr result) {
        const bool as_lines = call.method_name() == "readLines";
        if (!as_lines && call.method_name() != "readImage") {
          result->NotImplemented();
          return;
        }
        const auto* bytes =
            call.arguments()
                ? std::get_if<std::vector<uint8_t>>(call.arguments())
                : nullptr;
        if (bytes == nullptr || bytes->empty()) {
          result->Error("unreadable");
          return;
        }
        if (bytes->size() > kOcrMaxImageBytes) {
          result->Error("tooLarge");
          return;
        }
        std::shared_ptr<State> state = weak_state.lock();
        if (!state) return;

        uint64_t id;
        bool start_worker = false;
        {
          std::lock_guard<std::mutex> lock(state->mutex);
          id = state->next_id++;
          state->pending.emplace(id, PendingRead{std::move(result), as_lines});
          state->queue.emplace_back(id, *bytes);
          if (!state->worker_running) {
            state->worker_running = true;
            start_worker = true;
          }
        }
        if (!start_worker) return;
        try {
          std::thread(RunWorker, state).detach();
        } catch (...) {
          // No thread: fail every queued read, here on the platform thread.
          std::vector<MethodResultPtr> failed;
          {
            std::lock_guard<std::mutex> lock(state->mutex);
            state->worker_running = false;
            for (auto& job : state->queue) {
              auto it = state->pending.find(job.first);
              if (it == state->pending.end()) continue;
              failed.push_back(std::move(it->second.result));
              state->pending.erase(it);
            }
            state->queue.clear();
          }
          for (auto& failed_result : failed) {
            failed_result->Error("unreadable");
          }
        }
      });
}

OcrChannel::~OcrChannel() {
  channel_->SetMethodCallHandler(nullptr);
  std::map<uint64_t, PendingRead> dropped;
  {
    std::lock_guard<std::mutex> lock(state_->mutex);
    state_->window = nullptr;
    state_->finished.clear();
    state_->queue.clear();
    dropped.swap(state_->pending);
  }
  // |dropped| goes away here, on the platform thread, without replies: the
  // engine is shutting down.
}

bool OcrChannel::HandleWindowMessage(UINT message) {
  if (message != kCompletedMessage) return false;
  std::vector<std::pair<PendingRead, OcrOutcome>> ready;
  {
    std::lock_guard<std::mutex> lock(state_->mutex);
    for (auto& [id, outcome] : state_->finished) {
      auto it = state_->pending.find(id);
      if (it == state_->pending.end()) continue;
      ready.emplace_back(std::move(it->second), std::move(outcome));
      state_->pending.erase(it);
    }
    state_->finished.clear();
  }
  for (auto& [read, outcome] : ready) {
    Reply(read, std::move(outcome));
  }
  return true;
}
