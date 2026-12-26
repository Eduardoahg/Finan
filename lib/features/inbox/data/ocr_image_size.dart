import 'dart:math' as math;

const int _maxLongSide = 2400;

/// The short side is not shrunk below this to respect [_maxLongSide]: under it
/// the small text of a long capture is lost.
const int _minShortSide = 1080;

/// Browser canvases are not reliable beyond this: iOS Safari stops at
/// 16,777,216 px of area, which a 1080 px wide capture passes at about 15,534.
const int _canvasLimit = 15500;

/// The size at which an image of [width] by [height] is read on Web: at most
/// [_maxLongSide] long, unless that takes its short side under [_minShortSide],
/// and never over [_canvasLimit]. It is never enlarged.
({int width, int height}) ocrImageSize(int width, int height) {
  final long = math.max(width, height);
  final short = math.min(width, height);
  // Rounded up, so truncating the short side below does not lose a pixel.
  final keepsShort = (math.min(short, _minShortSide) * long + short - 1) ~/ short;
  final side = math.min(math.max(math.min(long, _maxLongSide), keepsShort), _canvasLimit);
  return (width: width * side ~/ long, height: height * side ~/ long);
}
