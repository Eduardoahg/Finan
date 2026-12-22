#ifndef RUNNER_OCR_READER_H_
#define RUNNER_OCR_READER_H_

#include <cstddef>
#include <cstdint>
#include <string>
#include <vector>

// Largest image the reader accepts, same limit as the Dart side
// (kMaxImageBytes): 10 MB.
constexpr size_t kOcrMaxImageBytes = 10 * 1024 * 1024;

// Largest image, in pixels, the reader decodes. Checked from the image header
// before decoding, so a small file with huge dimensions is refused as
// `unreadable`.
constexpr uint64_t kOcrMaxImagePixels = 40000000;

// A recognized line and where it is.
struct OcrLine {
  std::string text;  // UTF-8.
  // Box in pixels of the image once straightened.
  int32_t left = 0;
  int32_t top = 0;
  int32_t right = 0;
  int32_t bottom = 0;
};

// What reading an image produced: either text, or one of the error codes of
// the `finan/ocr` contract (`tooLarge`, `unreadable`, `noText`,
// `noOcrLanguage`).
struct OcrOutcome {
  // Empty on success.
  std::string error_code;
  // UTF-8 text, one recognized line per `\n`. Empty on error.
  std::string text;
  // The same lines with their position. Empty on error.
  std::vector<OcrLine> lines;
};

// Reads the text in |bytes| (PNG, JPEG, BMP, GIF, TIFF...) with the Windows
// text recognizer (Windows.Media.Ocr). Blocks until done, so it must not run
// on the UI thread. The calling thread must be in the multi-threaded
// apartment. Never throws. Neither the image nor the text is logged.
OcrOutcome ReadImageText(const std::vector<uint8_t>& bytes);

#endif  // RUNNER_OCR_READER_H_
