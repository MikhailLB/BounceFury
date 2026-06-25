import 'dart:io';
import 'dart:typed_data';
import 'package:image/image.dart' as img;

const srcDir = r'C:\Users\9mvp9\.cursor\projects\e-games-BounceFury\assets';
const outDir = r'e:\games\BounceFury\bounce_fury\assets\images';

double lum(img.Pixel p) =>
    0.299 * p.r + 0.587 * p.g + 0.114 * p.b;

/// Remove the black background connected to the image edges (flood fill).
/// Pixels darker than [threshold] reachable from the border become transparent.
img.Image keyOutBlack(img.Image src, {double threshold = 42}) {
  final image = src.convert(numChannels: 4);
  final w = image.width;
  final h = image.height;
  final bg = Uint8List(w * h); // 1 = background

  final stack = <int>[];
  void push(int x, int y) {
    if (x < 0 || y < 0 || x >= w || y >= h) return;
    final idx = y * w + x;
    if (bg[idx] != 0) return;
    final p = image.getPixel(x, y);
    if (lum(p) <= threshold) {
      bg[idx] = 1;
      stack.add(idx);
    }
  }

  for (var x = 0; x < w; x++) {
    push(x, 0);
    push(x, h - 1);
  }
  for (var y = 0; y < h; y++) {
    push(0, y);
    push(w - 1, y);
  }

  while (stack.isNotEmpty) {
    final idx = stack.removeLast();
    final x = idx % w;
    final y = idx ~/ w;
    push(x - 1, y);
    push(x + 1, y);
    push(x, y - 1);
    push(x, y + 1);
  }

  for (var i = 0; i < bg.length; i++) {
    if (bg[i] == 1) {
      final x = i % w;
      final y = i ~/ w;
      image.setPixelRgba(x, y, 0, 0, 0, 0);
    }
  }
  return image;
}

/// Crop to the bounding box of visible (alpha>10) pixels with padding.
img.Image cropToContent(img.Image image, {int pad = 12}) {
  int minX = image.width, minY = image.height, maxX = 0, maxY = 0;
  for (var y = 0; y < image.height; y++) {
    for (var x = 0; x < image.width; x++) {
      if (image.getPixel(x, y).a > 10) {
        if (x < minX) minX = x;
        if (y < minY) minY = y;
        if (x > maxX) maxX = x;
        if (y > maxY) maxY = y;
      }
    }
  }
  if (maxX < minX) return image;
  minX = (minX - pad).clamp(0, image.width - 1);
  minY = (minY - pad).clamp(0, image.height - 1);
  maxX = (maxX + pad).clamp(0, image.width - 1);
  maxY = (maxY + pad).clamp(0, image.height - 1);
  return img.copyCrop(image, x: minX, y: minY,
      width: maxX - minX, height: maxY - minY);
}

/// Center-crop to a square then resize.
img.Image squareResize(img.Image image, int size) {
  final s = image.width < image.height ? image.width : image.height;
  final x = (image.width - s) ~/ 2;
  final y = (image.height - s) ~/ 2;
  final sq = img.copyCrop(image, x: x, y: y, width: s, height: s);
  return img.copyResize(sq, width: size, height: size,
      interpolation: img.Interpolation.cubic);
}

img.Image load(String name) {
  final bytes = File('$srcDir\\$name').readAsBytesSync();
  final image = img.decodeImage(bytes);
  if (image == null) throw 'Failed to decode $name';
  return image;
}

void save(img.Image image, String name) {
  File('$outDir\\$name').writeAsBytesSync(img.encodePng(image));
  stdout.writeln('  -> $name (${image.width}x${image.height})');
}

void processBall(String srcName, String outName) {
  final keyed = keyOutBlack(load(srcName), threshold: 46);
  final cropped = cropToContent(keyed, pad: 16);
  // pad to square canvas so ball stays circular and centered
  final s = cropped.width > cropped.height ? cropped.width : cropped.height;
  final canvas = img.Image(width: s, height: s, numChannels: 4);
  img.compositeImage(canvas, cropped,
      dstX: (s - cropped.width) ~/ 2, dstY: (s - cropped.height) ~/ 2);
  save(img.copyResize(canvas, width: 512, height: 512,
      interpolation: img.Interpolation.cubic), outName);
}

void main() {
  stdout.writeln('Processing logo...');
  final logo = cropToContent(keyOutBlack(load('logo_title.png'), threshold: 30),
      pad: 20);
  save(logo, 'logo.png');

  stdout.writeln('Processing balls...');
  processBall('ball_blue_src.png', 'ball_blue.png');
  processBall('ball_magma_src.png', 'ball_magma.png');
  processBall('ball_gold_src.png', 'ball_gold.png');
  processBall('ball_toxic_src.png', 'ball_toxic.png');

  stdout.writeln('Processing power-ups...');
  final pw = load('powerups_src.png');
  final names = ['pw_multiball.png', 'pw_bomb.png', 'pw_slow.png', 'pw_magnet.png'];
  final cellW = pw.width ~/ 4;
  for (var i = 0; i < 4; i++) {
    final cell = img.copyCrop(pw, x: i * cellW, y: 0,
        width: cellW, height: pw.height);
    final keyed = keyOutBlack(cell, threshold: 40);
    save(cropToContent(keyed, pad: 8), names[i]);
  }

  stdout.writeln('Processing app icon...');
  save(squareResize(load('icon_src.png'), 1024), 'icon.png');

  stdout.writeln('Done.');
}
