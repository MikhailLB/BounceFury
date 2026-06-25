import 'dart:io';
import 'package:image/image.dart' as img;

void main() {
  const src = r'C:\Users\9mvp9\.cursor\projects\e-games-BounceFury\assets\icon_src.png';
  const out = r'e:\games\BounceFury\release_output\BounceFury-icon-512.png';

  final image = img.decodeImage(File(src).readAsBytesSync())!;
  final s = image.width < image.height ? image.width : image.height;
  final x = (image.width - s) ~/ 2;
  final y = (image.height - s) ~/ 2;
  final square = img.copyCrop(image, x: x, y: y, width: s, height: s);
  final resized = img.copyResize(square,
      width: 512, height: 512, interpolation: img.Interpolation.cubic);
  File(out).writeAsBytesSync(img.encodePng(resized));
  stdout.writeln('Saved $out (512x512)');
}
