#ifndef RUNNER_OCR_READER_H_
#define RUNNER_OCR_READER_H_

#include <cstddef>
#include <cstdint>
#include <string>
#include <vector>

// Largest image the reader accepts, same limit as the Dart side
// (kMaxImageBytes): 10 MB.
constexpr size_t kOcrMaxImageBytes = 10 * 1024 * 1024;

// What reading an image produced: either text, or one of the error codes of
// the `finan/ocr` contract (`tooLarge`, `unreadable`, `noText`,
// `noOcrLanguage`).
struct OcrOutcome {
  // Empty on success.
  std::string error_code;
  // UTF-8 text, one recognized line per `\n`. Empty on error.
  std::string text;
};

// Reads the text in |bytes| (PNG, JPEG, BMP, GIF, TIFF...) with the Windows
// text recognizer (Windows.Media.Ocr). Blocks until done, so it must not run
// on the UI thread. The calling thread must be in the multi-threaded
// apartment. Neither the image nor the text is logged.
OcrOutcome ReadImageText(const std::vector<uint8_t>& bytes);

#endif  // RUNNER_OCR_READER_H_
