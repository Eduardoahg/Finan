import 'package:finan_app/features/inbox/data/ocr_image_size.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const cases = {
    'a tall phone screenshot gets 2400 px': ((1440, 3200), (1080, 2400)),
    'a scrolling capture keeps its width': ((1080, 6000), (1080, 6000)),
    'a photo gets 2400 px': ((3000, 4000), (1800, 2400)),
    'a very long capture stops at 16000 px': ((1080, 20000), (864, 16000)),
    'a small image is not enlarged': ((600, 800), (600, 800)),
  };

  for (final MapEntry(key: name, value: ((w, h), (width, height))) in cases.entries) {
    test(name, () {
      expect(ocrImageSize(w, h), (width: width, height: height));
      expect(ocrImageSize(h, w), (width: height, height: width));
    });
  }

  test('rounding never takes the short side under 1080', () {
    expect(ocrImageSize(1081, 7001).width, 1080);
  });
}
