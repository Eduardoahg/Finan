#ifndef RUNNER_OCR_CHANNEL_H_
#define RUNNER_OCR_CHANNEL_H_

#include <flutter/binary_messenger.h>
#include <flutter/encodable_value.h>
#include <flutter/method_channel.h>
#include <windows.h>

#include <memory>

// The `finan/ocr` method channel on Windows: `readImage` takes the image
// bytes and replies with the text, or fails with `tooLarge`, `unreadable`,
// `noText` or `noOcrLanguage`.
//
// Reading runs on a worker thread. The worker posts kCompletedMessage to
// |window|, and the host window calls HandleWindowMessage from its message
// handler, so every reply is sent on the platform thread.
class OcrChannel {
 public:
  // Private window message that says a read finished.
  static constexpr UINT kCompletedMessage = WM_APP + 0x0C;

  OcrChannel(flutter::BinaryMessenger* messenger, HWND window);
  ~OcrChannel();

  OcrChannel(const OcrChannel&) = delete;
  OcrChannel& operator=(const OcrChannel&) = delete;

  // Sends the replies of finished reads. Returns true when |message| was
  // kCompletedMessage.
  bool HandleWindowMessage(UINT message);

 private:
  struct State;

  std::shared_ptr<State> state_;
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> channel_;
};

#endif  // RUNNER_OCR_CHANNEL_H_
