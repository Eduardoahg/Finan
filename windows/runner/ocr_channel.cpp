#include "ocr_channel.h"

#include <flutter/standard_method_codec.h>
#include <winrt/base.h>

#include <cstdint>
#include <map>
#include <mutex>
#include <thread>
#include <utility>
#include <variant>
#include <vector>

#include "ocr_reader.h"

using MethodResultPtr =
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>;

// Shared by the channel (platform thread) and the worker threads. Workers
// only touch it under |mutex|; the method results themselves are only used on
// the platform thread.
struct OcrChannel::State {
  std::mutex mutex;
  // Null once the channel is gone: late workers drop their outcome.
  HWND window = nullptr;
  uint64_t next_id = 1;
  std::map<uint64_t, MethodResultPtr> pending;
  std::vector<std::pair<uint64_t, OcrOutcome>> finished;
};

namespace {

void Reply(flutter::MethodResult<flutter::EncodableValue>& result,
           OcrOutcome outcome) {
  if (outcome.error_code.empty()) {
    result.Success(flutter::EncodableValue(std::move(outcome.text)));
  } else {
    result.Error(outcome.error_code);
  }
}

}  // namespace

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
        if (call.method_name() != "readImage") {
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
        {
          std::lock_guard<std::mutex> lock(state->mutex);
          id = state->next_id++;
          state->pending.emplace(id, std::move(result));
        }
        std::thread([state, id, image = *bytes]() {
          OcrOutcome outcome{"unreadable", std::string()};
          bool apartment = false;
          try {
            winrt::init_apartment(winrt::apartment_type::multi_threaded);
            apartment = true;
          } catch (const winrt::hresult_error&) {
          }
          if (apartment) {
            outcome = ReadImageText(image);
            winrt::uninit_apartment();
          }

          std::lock_guard<std::mutex> lock(state->mutex);
          if (state->window == nullptr) return;
          state->finished.emplace_back(id, std::move(outcome));
          ::PostMessage(state->window, kCompletedMessage, 0, 0);
        }).detach();
      });
}

OcrChannel::~OcrChannel() {
  channel_->SetMethodCallHandler(nullptr);
  std::map<uint64_t, MethodResultPtr> dropped;
  {
    std::lock_guard<std::mutex> lock(state_->mutex);
    state_->window = nullptr;
    state_->finished.clear();
    dropped.swap(state_->pending);
  }
  // |dropped| goes away here, on the platform thread, without replies: the
  // engine is shutting down.
}

bool OcrChannel::HandleWindowMessage(UINT message) {
  if (message != kCompletedMessage) return false;
  std::vector<std::pair<MethodResultPtr, OcrOutcome>> ready;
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
  for (auto& [result, outcome] : ready) {
    Reply(*result, std::move(outcome));
  }
  return true;
}
