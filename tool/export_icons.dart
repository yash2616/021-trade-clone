import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import 'package:zto_trade_clone/core/presentation/design_system/design_system.dart';

void main() {
  test('export platform-specific sizes from the shared vector mark', () async {
    Future<void> icon(String path, int pixels, {bool square = false}) async {
      final recorder = PictureRecorder();
      final canvas = Canvas(recorder);
      MarkPainter(square: square).paint(canvas, Size.square(pixels.toDouble()));
      final pic = recorder.endRecording();
      final image = await pic.toImage(pixels, pixels);
      final data = await image.toByteData(format: ImageByteFormat.png);
      await File(path).writeAsBytes(data!.buffer.asUint8List());
      image.dispose();
      pic.dispose();
    }

    const ios = 'ios/Runner/Assets.xcassets';
    const folder = '$ios/AppIcon.appiconset';
    for (final item in jsonDecode(
      File('$folder/Contents.json').readAsStringSync(),
    )['images']) {
      final size = double.parse(item['size'].split('x').first);
      final scale = int.parse(item['scale'][0]);
      await icon(
        '$folder/${item['filename']}',
        (size * scale).round(),
        square: true,
      );
    }
    for (final i in [1, 2, 3]) {
      await icon(
        '$ios/LaunchImage.imageset/LaunchImage${i == 1 ? '' : '@${i}x'}.png',
        80 * i,
      );
    }
    // macOS rounds its own icons only for system apps, so keep the
    // rounded mark here.
    for (final pixels in [16, 32, 64, 128, 256, 512, 1024]) {
      await icon(
        'macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_$pixels.png',
        pixels,
      );
    }
    for (final e in {
      'mdpi': 48,
      'hdpi': 72,
      'xhdpi': 96,
      'xxhdpi': 144,
      'xxxhdpi': 192,
    }.entries) {
      await icon(
        'android/app/src/main/res/mipmap-${e.key}/ic_launcher.png',
        e.value,
      );
    }
  });
}
