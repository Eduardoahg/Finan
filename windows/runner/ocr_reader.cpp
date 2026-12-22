#include "ocr_reader.h"

#include <winrt/Windows.Foundation.h>
#include <winrt/Windows.Foundation.Collections.h>
#include <winrt/Windows.Globalization.h>
#include <winrt/Windows.Graphics.Imaging.h>
#include <winrt/Windows.Media.Ocr.h>
#include <winrt/Windows.Storage.Streams.h>

#include <algorithm>
#include <cmath>
#include <cwctype>
#include <utility>

namespace {

using winrt::Windows::Globalization::Language;
using winrt::Windows::Graphics::Imaging::BitmapAlphaMode;
using winrt::Windows::Graphics::Imaging::BitmapDecoder;
using winrt::Windows::Graphics::Imaging::BitmapInterpolationMode;
using winrt::Windows::Graphics::Imaging::BitmapPixelFormat;
using winrt::Windows::Graphics::Imaging::BitmapTransform;
using winrt::Windows::Graphics::Imaging::ColorManagementMode;
using winrt::Windows::Graphics::Imaging::ExifOrientationMode;
using winrt::Windows::Graphics::Imaging::SoftwareBitmap;
using winrt::Windows::Media::Ocr::OcrEngine;
using winrt::Windows::Media::Ocr::OcrResult;
using winrt::Windows::Storage::Streams::DataWriter;
using winrt::Windows::Storage::Streams::InMemoryRandomAccessStream;

OcrOutcome Error(const char* code) { return OcrOutcome{code, {}, {}}; }

// The user's profile languages first, then Spanish, then English.
OcrEngine CreateEngine() {
  OcrEngine engine = OcrEngine::TryCreateFromUserProfileLanguages();
  if (engine) return engine;
  for (const wchar_t* tag : {L"es", L"en"}) {
    Language language(tag);
    if (OcrEngine::IsLanguageSupported(language)) {
      engine = OcrEngine::TryCreateFromLanguage(language);
      if (engine) return engine;
    }
  }
  return nullptr;
}

// Decodes |bytes| to a Bgra8 bitmap no larger than the recognizer allows,
// scaling down at decode time when a side is too long. Null when the bytes
// are not an image Windows can decode.
SoftwareBitmap Decode(const std::vector<uint8_t>& bytes) {
  InMemoryRandomAccessStream stream;
  DataWriter writer(stream);
  writer.WriteBytes(winrt::array_view<const uint8_t>(
      bytes.data(), bytes.data() + bytes.size()));
  writer.StoreAsync().get();
  writer.FlushAsync().get();
  writer.DetachStream();
  stream.Seek(0);

  BitmapDecoder decoder = BitmapDecoder::CreateAsync(stream).get();
  const uint32_t width = decoder.PixelWidth();
  const uint32_t height = decoder.PixelHeight();
  if (width == 0 || height == 0) return nullptr;
  // Checked from the header, before any pixel is decoded: a small file can
  // claim huge dimensions (decompression bomb).
  if (static_cast<uint64_t>(width) * height > kOcrMaxImagePixels) {
    return nullptr;
  }

  // The scale is applied by the decoder itself, so the full-size bitmap is
  // never materialized.
  BitmapTransform transform;
  const uint32_t max_side = (std::max)(width, height);
  const uint32_t limit = OcrEngine::MaxImageDimension();
  if (limit > 0 && max_side > limit) {
    // Integer scaling keeps the aspect ratio; the long side becomes |limit|.
    const uint64_t scaled_width = static_cast<uint64_t>(width) * limit / max_side;
    const uint64_t scaled_height =
        static_cast<uint64_t>(height) * limit / max_side;
    transform.ScaledWidth(
        static_cast<uint32_t>((std::max)(scaled_width, uint64_t{1})));
    transform.ScaledHeight(
        static_cast<uint32_t>((std::max)(scaled_height, uint64_t{1})));
    transform.InterpolationMode(BitmapInterpolationMode::Fant);
  }

  return decoder
      .GetSoftwareBitmapAsync(BitmapPixelFormat::Bgra8,
                              BitmapAlphaMode::Premultiplied, transform,
                              ExifOrientationMode::RespectExifOrientation,
                              ColorManagementMode::DoNotColorManage)
      .get();
}

}  // namespace

namespace {

OcrOutcome ReadImageTextUnguarded(const std::vector<uint8_t>& bytes) {
  if (bytes.size() > kOcrMaxImageBytes) return Error("tooLarge");
  if (bytes.empty()) return Error("unreadable");

  SoftwareBitmap bitmap{nullptr};
  try {
    bitmap = Decode(bytes);
  } catch (const winrt::hresult_error&) {
    return Error("unreadable");
  }
  if (!bitmap) return Error("unreadable");

  OcrEngine engine{nullptr};
  try {
    engine = CreateEngine();
  } catch (const winrt::hresult_error&) {
    engine = nullptr;
  }
  if (!engine) return Error("noOcrLanguage");

  OcrResult result{nullptr};
  try {
    result = engine.RecognizeAsync(bitmap).get();
  } catch (const winrt::hresult_error&) {
    return Error("unreadable");
  }

  std::wstring joined;
  std::vector<OcrLine> lines;
  for (const auto& line : result.Lines()) {
    const winrt::hstring line_text = line.Text();
    if (line_text.empty()) continue;
    if (!joined.empty()) joined.push_back(L'\n');
    joined.append(line_text.c_str(), line_text.size());

    // A line has no box of its own, only its words do. Windows gives them
    // already straightened, so rows share the same height.
    OcrLine positioned;
    bool first = true;
    for (const auto& word : line.Words()) {
      const auto box = word.BoundingRect();
      const auto left = static_cast<int32_t>(std::lround(box.X));
      const auto top = static_cast<int32_t>(std::lround(box.Y));
      const auto right = static_cast<int32_t>(std::lround(box.X + box.Width));
      const auto bottom =
          static_cast<int32_t>(std::lround(box.Y + box.Height));
      positioned.left = first ? left : (std::min)(positioned.left, left);
      positioned.top = first ? top : (std::min)(positioned.top, top);
      positioned.right = first ? right : (std::max)(positioned.right, right);
      positioned.bottom =
          first ? bottom : (std::max)(positioned.bottom, bottom);
      first = false;
    }
    positioned.text = winrt::to_string(line_text);
    lines.push_back(std::move(positioned));
  }
  const bool blank = std::all_of(joined.begin(), joined.end(),
                                 [](wchar_t c) { return iswspace(c) != 0; });
  if (blank) return Error("noText");
  return OcrOutcome{std::string(), winrt::to_string(joined), std::move(lines)};
}

}  // namespace

OcrOutcome ReadImageText(const std::vector<uint8_t>& bytes) {
  try {
    return ReadImageTextUnguarded(bytes);
  } catch (...) {
    // Anything not handled above (allocation, text conversion...).
    return Error("unreadable");
  }
}
