import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:image/image.dart' as img;
import 'package:flutter/material.dart';

class AiImageComposer {
  static const double canvasSize = 1024;
  static const double footerHeight = canvasSize * 0.10;
  static const double footerTop = canvasSize - footerHeight;

  static Future<Uint8List> compose({
    required Uint8List backgroundBytes,
    Uint8List? businessLogoBytes,
    required String address,
    String watermark = 'Created with Bizyaari',
  }) async {
    ui.Image? background;
    ui.Image? logo;
    ui.Image? finalImage;
    ui.Picture? picture;

    try {
      // 1. Decode background image
      background = await _decodeImage(backgroundBytes);

      // 2. Decode business logo
      if (businessLogoBytes != null && businessLogoBytes.isNotEmpty) {
        logo = await _decodeImage(businessLogoBytes);
      }

      // 3. Create canvas
      final recorder = ui.PictureRecorder();

      final canvas = Canvas(
        recorder,
        const Rect.fromLTWH(0, 0, canvasSize, canvasSize),
      );

      // 4. Draw background
      _drawBackground(canvas, background);

      // 5. Draw original business logo
      if (logo != null) {
        final position = await _findBestLogoPosition(background);

        _drawCircularLogo(
          canvas,
          logo,
          center: Offset(position.x.toDouble(), position.y.toDouble()),
          diameter: position.size,
        );
      }

      // 6. Draw watermark and footer
      _drawWatermark(canvas, watermark);
      _drawFooter(canvas);
      _drawAddress(canvas, address);

      // 7. Convert canvas to image
      picture = recorder.endRecording();

      finalImage = await picture.toImage(1024, 1024);

      // 8. Convert image to PNG bytes (intermediate)
      final byteData = await finalImage.toByteData(
        format: ui.ImageByteFormat.png,
      );

      if (byteData == null) {
        throw Exception('Unable to encode final image.');
      }

      final pngBytes = byteData.buffer.asUint8List();

      // 9. Decode PNG
      final decoded = img.decodeImage(pngBytes);

      if (decoded == null) {
        throw Exception('Unable to decode final image.');
      }

      // 10. Compress to JPEG
      final jpegBytes = img.encodeJpg(decoded, quality: 78);

      // 11. Print final image size
      // final sizeInKB = jpegBytes.length / 1024;

      // debugPrint('Final Image Size: ${sizeInKB.toStringAsFixed(2)} KB');

      // 12. Return compressed image
      return Uint8List.fromList(jpegBytes);
    } finally {
      background?.dispose();
      logo?.dispose();
      finalImage?.dispose();
      picture?.dispose();
    }
  }

  static Future<ui.Image> _decodeImage(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes);
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  }

  static void _drawBackground(Canvas canvas, ui.Image image) {
    final sw = image.width.toDouble();
    final sh = image.height.toDouble();
    final aspect = sw / sh;
    late Rect src;
    if (aspect > 1) {
      final crop = sh;
      src = Rect.fromLTWH((sw - crop) / 2, 0, crop, sh);
    } else {
      final crop = sw;
      src = Rect.fromLTWH(0, (sh - crop) / 2, sw, crop);
    }
    canvas.drawImageRect(
      image,
      src,
      const Rect.fromLTWH(0, 0, canvasSize, canvasSize),
      Paint()..filterQuality = FilterQuality.high,
    );
  }

  // Scan four candidate areas and choose the area with the least visual detail.
  // The bottom-right watermark zone and bottom address footer are excluded.
  static Future<({double size, num x, num y})> _findBestLogoPosition(
    ui.Image image,
  ) async {
    const size = 124.0;
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (data == null) return (x: 130, y: 130, size: size);

    final bytes = data.buffer.asUint8List();
    final w = image.width;
    final h = image.height;

    double light(int x, int y) {
      final i = (y * w + x) * 4;
      return 0.299 * bytes[i] + 0.587 * bytes[i + 1] + 0.114 * bytes[i + 2];
    }

    double score(Offset center) {
      final radius = size / 2;
      var total = 0.0;
      var count = 0;
      for (var gy = -5; gy <= 5; gy++) {
        for (var gx = -5; gx <= 5; gx++) {
          final dx = gx / 5;
          final dy = gy / 5;
          if (dx * dx + dy * dy > 1) continue;
          final x = (center.dx + dx * radius).round();
          final y = (center.dy + dy * radius).round();
          if (x < 0 || y < 0 || x + 4 >= w || y + 4 >= h) continue;
          final v = light(x, y);
          total += (v - light(x + 4, y)).abs();
          total += (v - light(x, y + 4)).abs();
          count++;
        }
      }
      return count == 0 ? double.infinity : total / (count * 2);
    }

    final options = <Offset>[
      const Offset(130, 130),
      const Offset(894, 130),
      const Offset(130, 520),
      const Offset(894, 520),
    ];
    var best = options.first;
    var bestScore = double.infinity;
    for (final option in options) {
      final value = score(option);
      if (value < bestScore) {
        best = option;
        bestScore = value;
      }
    }
    return (x: best.dx, y: best.dy, size: size);
  }

  static void _drawCircularLogo(
    Canvas canvas,
    ui.Image logo, {
    required Offset center,
    required double diameter,
  }) {
    final rect = Rect.fromCircle(center: center, radius: diameter / 2);
    canvas.drawCircle(center, diameter / 2 + 5, Paint()..color = Colors.white);
    canvas.save();
    canvas.clipPath(Path()..addOval(rect));

    final iw = logo.width.toDouble();
    final ih = logo.height.toDouble();
    final side = iw < ih ? iw : ih;
    final source = Rect.fromLTWH((iw - side) / 2, (ih - side) / 2, side, side);
    canvas.drawImageRect(
      logo,
      source,
      rect,
      Paint()..filterQuality = FilterQuality.high,
    );
    canvas.restore();
    canvas.drawCircle(
      center,
      diameter / 2,
      Paint()
        ..color = const Color(0xFFE7E0D7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  static void _drawWatermark(Canvas canvas, String watermark) {
    if (watermark.trim().isEmpty) return;

    const right = 32.0;
    const gap = 12.0;

    const fontSize = 12.0;
    const starSize = 15.0;
    const horizontalPadding = 14.0;
    const verticalPadding = 9.0;
    const starTextGap = 7.0;

    final parts = watermark.trim().split('Bizyaari');

    final textPainter = TextPainter(
      text: TextSpan(
        children: [
          TextSpan(
            text: parts.first,
            style: const TextStyle(
              color: Colors.white,
              fontSize: fontSize,
              fontWeight: FontWeight.w400,
            ),
          ),
          const TextSpan(
            text: 'Bizyaari',
            style: TextStyle(
              color: Colors.white,
              fontSize: fontSize,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    );

    textPainter.layout(maxWidth: 360);

    final contentWidth = starSize + starTextGap + textPainter.width;
    final totalWidth = contentWidth + horizontalPadding * 2;
    final totalHeight = textPainter.height + verticalPadding * 2;

    final x = canvasSize - right - totalWidth;
    final y = footerTop - gap - totalHeight;

    final bg = RRect.fromRectAndRadius(
      Rect.fromLTWH(x, y, totalWidth, totalHeight),
      const Radius.circular(10),
    );

    // Black background with 40% opacity.
    canvas.drawRRect(bg, Paint()..color = Colors.black.withValues(alpha: 0.40));

    // Star icon.
    final starPainter = TextPainter(
      text: const TextSpan(
        text: '★',
        style: TextStyle(
          color: Color(0xFFFFD166),
          fontSize: starSize,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    );

    starPainter.layout();

    final contentTop = y + (totalHeight - textPainter.height) / 2;

    starPainter.paint(
      canvas,
      Offset(x + horizontalPadding, y + (totalHeight - starPainter.height) / 2),
    );

    textPainter.paint(
      canvas,
      Offset(x + horizontalPadding + starSize + starTextGap, contentTop),
    );
  }

  static void _drawFooter(Canvas canvas) {
    // Subtle gold separator
    canvas.drawRect(
      const Rect.fromLTWH(0, footerTop, canvasSize, 1),
      Paint()..color = const Color(0xFFD6A85F),
    );
  }

  static void _drawAddress(Canvas canvas, String address) {
    final value = address.trim();
    if (value.isEmpty) return;

    const left = 42.0;
    const top = footerTop + 28;
    const maxWidth = 940.0;
    const maxHeight = 150.0;

    var fontSize = 23.0;
    late TextPainter painter;

    while (true) {
      painter = TextPainter(
        text: TextSpan(
          text: value,
          style: TextStyle(
            color: Colors.white,
            fontSize: fontSize,
            fontWeight: FontWeight.w500,
            height: 1.3,
            shadows: [
              Shadow(
                color: Colors.black.withValues(alpha: 0.20),
                blurRadius: 3,
                offset: const Offset(0, 1),
              ),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.left,
        maxLines: 4,
        ellipsis: '...',
      );

      painter.layout(maxWidth: maxWidth);

      if (painter.height <= maxHeight || fontSize <= 15) {
        break;
      }

      fontSize -= 1;
    }

    // Faded background without padding
    final backgroundRect = Rect.fromLTWH(
      left,
      top,
      painter.width,
      painter.height,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(backgroundRect, const Radius.circular(6)),
      Paint()..color = Colors.black.withValues(alpha: 0.35),
    );

    painter.paint(canvas, const Offset(left, top));
  }

  // static void _drawWatermark(Canvas canvas, String watermark) {
  //   if (watermark.trim().isEmpty) return;
  //   final painter = _buildFittedText(
  //     watermark.trim(),
  //     maxWidth: 360,
  //     maxFontSize: 12,
  //     minFontSize: 12,
  //     color: Colors.white,
  //     maxLines: 1,
  //   );
  //   const right = 32.0;
  //   const gap = 12.0;
  //   final x = canvasSize - right - painter.width;
  //   final y = footerTop - gap - painter.height;
  //   final bg = RRect.fromRectAndRadius(
  //     Rect.fromLTWH(x - 16, y - 9, painter.width + 32, painter.height + 18),
  //     const Radius.circular(10),
  //   );
  //   canvas.drawRRect(bg, Paint()..color = Colors.black.withValues(alpha: 0.5));
  //   painter.paint(canvas, Offset(x, y));
  // }

  // static void _drawFooter(Canvas canvas) {
  //   canvas.drawRect(
  //     const Rect.fromLTWH(0, footerTop, canvasSize, 2),
  //     Paint()..color = const Color(0xFFD6A85F),
  //   );
  //
  //   canvas.drawRect(
  //     const Rect.fromLTWH(0, footerTop, canvasSize, 2),
  //     Paint()
  //       ..color = const Color(0x40FFFFFF)
  //       ..style = PaintingStyle.fill,
  //   );
  // }
  //
  // static void _drawAddress(Canvas canvas, String address) {
  //   final value = address.trim();
  //   if (value.isEmpty) return;
  //
  //   const left = 42.0;
  //   const top = footerTop + 28;
  //   const maxWidth = 940.0;
  //   const maxHeight = 150.0;
  //
  //   var fontSize = 23.0;
  //   late TextPainter painter;
  //
  //   while (true) {
  //     painter = TextPainter(
  //       text: TextSpan(
  //         text: value,
  //         style: TextStyle(
  //           color: Colors.white,
  //           fontSize: fontSize,
  //           fontWeight: FontWeight.w500,
  //           height: 1.3,
  //           shadows: [
  //             Shadow(
  //               color: Colors.black.withValues(alpha: 0.25),
  //               blurRadius: 3,
  //               offset: const Offset(0, 1),
  //             ),
  //           ],
  //         ),
  //       ),
  //       textDirection: TextDirection.ltr,
  //       textAlign: TextAlign.left,
  //       maxLines: 4,
  //       ellipsis: '...',
  //     );
  //
  //     painter.layout(maxWidth: maxWidth);
  //
  //     if (painter.height <= maxHeight || fontSize <= 15) {
  //       break;
  //     }
  //
  //     fontSize -= 1;
  //   }
  //
  //   // Background padding
  //   const horizontalPadding = 18.0;
  //   const verticalPadding = 12.0;
  //
  //   final backgroundRect = Rect.fromLTWH(
  //     left - horizontalPadding,
  //     top - verticalPadding,
  //     painter.width + horizontalPadding * 2,
  //     painter.height + verticalPadding * 2,
  //   );
  //
  //   // Soft faded black background
  //   canvas.drawRRect(
  //     RRect.fromRectAndRadius(backgroundRect, const Radius.circular(12)),
  //     Paint()..color = Colors.black.withValues(alpha: 0.30),
  //   );
  //
  //   // Draw address
  //   painter.paint(canvas, const Offset(left, top));
  // }

  // static void _drawAddress(Canvas canvas, String address) {
  //   final value = address.trim();
  //   if (value.isEmpty) return;
  //
  //   const left = 42.0;
  //   const top = footerTop + 28;
  //   const maxWidth = 940.0;
  //   const maxHeight = 150.0;
  //   var fontSize = 23.0;
  //   late TextPainter painter;
  //
  //   while (true) {
  //     painter = TextPainter(
  //       text: TextSpan(
  //         text: value,
  //         style: TextStyle(
  //           color: Colors.white,
  //           fontSize: fontSize,
  //           fontWeight: FontWeight.w500,
  //           height: 1.3,
  //           shadows: [
  //             Shadow(
  //               color: Colors.black.withValues(alpha: 0.5),
  //               blurRadius: 5,
  //               offset: const Offset(0, 2),
  //             ),
  //             Shadow(
  //               color: Colors.black.withValues(alpha: 0.5),
  //               blurRadius: 2,
  //               offset: const Offset(0, 1),
  //             ),
  //           ],
  //         ),
  //       ),
  //       textDirection: TextDirection.ltr,
  //       textAlign: TextAlign.left,
  //       maxLines: 4,
  //       ellipsis: '...',
  //     );
  //     painter.layout(maxWidth: maxWidth);
  //     if (painter.height <= maxHeight || fontSize <= 15) break;
  //     fontSize -= 1;
  //   }
  //   painter.paint(canvas, const Offset(left, top));
  // }

  // static TextPainter _buildFittedText(
  //   String text, {
  //   required double maxWidth,
  //   required double maxFontSize,
  //   required double minFontSize,
  //   required Color color,
  //   required int maxLines,
  // }) {
  //   var fontSize = maxFontSize;
  //   late TextPainter painter;
  //   while (true) {
  //     painter = TextPainter(
  //       text: TextSpan(
  //         text: text,
  //         style: TextStyle(
  //           color: color,
  //           fontSize: fontSize,
  //           shadows: [
  //             Shadow(
  //               color: Colors.black.withValues(alpha: 0.5),
  //               blurRadius: 5,
  //               offset: Offset(1, 2),
  //             ),
  //           ],
  //         ),
  //       ),
  //       textDirection: TextDirection.ltr,
  //       maxLines: maxLines,
  //       ellipsis: '...',
  //     );
  //     painter.layout(maxWidth: maxWidth);
  //     if (!painter.didExceedMaxLines || fontSize <= minFontSize) break;
  //     fontSize -= 1;
  //   }
  //   return painter;
  // }
}

// class AiImageComposer {
//   static const double canvasSize = 1024;
//
//   // Keep the original address patch size.
//   static const double footerHeight = canvasSize * 0.10;
//   static const double footerTop = canvasSize - footerHeight;
//
//   static Future<Uint8List> compose({
//     required Uint8List backgroundBytes,
//     required String address,
//     String watermark = 'Created with Bizyaari',
//   }) async {
//     final background = await _decodeImage(backgroundBytes);
//
//     final recorder = ui.PictureRecorder();
//
//     final canvas = Canvas(
//       recorder,
//       const Rect.fromLTWH(0, 0, canvasSize, canvasSize),
//     );
//
//     // AI image already contains logo, business name and phone.
//     _drawBackground(canvas, background);
//
//     // Flutter adds only watermark and address.
//     _drawWatermark(canvas, watermark);
//     _drawFooter(canvas);
//     _drawAddress(canvas, address);
//
//     final picture = recorder.endRecording();
//
//     final finalImage = await picture.toImage(
//       canvasSize.toInt(),
//       canvasSize.toInt(),
//     );
//
//     final byteData = await finalImage.toByteData(
//       format: ui.ImageByteFormat.png,
//     );
//
//     background.dispose();
//     finalImage.dispose();
//     picture.dispose();
//
//     if (byteData == null) {
//       throw Exception('Unable to encode final image.');
//     }
//
//     return byteData.buffer.asUint8List();
//   }
//
//   static void _drawBusinessBranding(
//     Canvas canvas, {
//     required ui.Image logo,
//     required String businessName,
//     required String contactNumber,
//   }) {
//     // ============================================================
//     // LOGO POSITION
//     // ============================================================
//
//     const double logoSize = 112;
//     const double logoX = 36;
//     const double logoY = 32;
//
//     final logoRect = Rect.fromLTWH(logoX, logoY, logoSize, logoSize);
//
//     // Circular clipping.
//     final logoPath = Path()..addOval(logoRect);
//
//     canvas.save();
//     canvas.clipPath(logoPath);
//
//     // Cover crop: preserve proportions without stretching.
//     final double imageWidth = logo.width.toDouble();
//     final double imageHeight = logo.height.toDouble();
//
//     final double sourceSize = imageWidth < imageHeight
//         ? imageWidth
//         : imageHeight;
//
//     final Rect sourceRect = Rect.fromLTWH(
//       (imageWidth - sourceSize) / 2,
//       (imageHeight - sourceSize) / 2,
//       sourceSize,
//       sourceSize,
//     );
//
//     canvas.drawImageRect(
//       logo,
//       sourceRect,
//       logoRect,
//       Paint()..filterQuality = FilterQuality.high,
//     );
//
//     canvas.restore();
//
//     // Optional subtle circular border.
//     canvas.drawCircle(
//       const Offset(logoX + logoSize / 2, logoY + logoSize / 2),
//       logoSize / 2,
//       Paint()
//         ..color = const Color(0xFFE0E0E0)
//         ..style = PaintingStyle.stroke
//         ..strokeWidth = 2,
//     );
//   }
//
//   static Future<ui.Image> _decodeImage(Uint8List bytes) async {
//     final codec = await ui.instantiateImageCodec(bytes);
//     final frame = await codec.getNextFrame();
//
//     codec.dispose();
//
//     return frame.image;
//   }
//
//   static void _drawBackground(Canvas canvas, ui.Image image) {
//     final sourceWidth = image.width.toDouble();
//     final sourceHeight = image.height.toDouble();
//
//     final sourceAspect = sourceWidth / sourceHeight;
//
//     Rect sourceRect;
//
//     if (sourceAspect > 1) {
//       final cropWidth = sourceHeight;
//       final left = (sourceWidth - cropWidth) / 2;
//
//       sourceRect = Rect.fromLTWH(left, 0, cropWidth, sourceHeight);
//     } else {
//       final cropHeight = sourceWidth;
//       final top = (sourceHeight - cropHeight) / 2;
//
//       sourceRect = Rect.fromLTWH(0, top, sourceWidth, cropHeight);
//     }
//
//     canvas.drawImageRect(
//       image,
//       sourceRect,
//       const Rect.fromLTWH(0, 0, canvasSize, canvasSize),
//       Paint()..filterQuality = FilterQuality.high,
//     );
//   }
//
//   // Watermark is on the right, slightly above address patch.
//   static void _drawWatermark(Canvas canvas, String watermark) {
//     if (watermark.trim().isEmpty) return;
//
//     final painter = _buildFittedText(
//       watermark.trim(),
//       maxWidth: 360,
//       maxFontSize: 23,
//       minFontSize: 16,
//       color: const Color(0xFFFFD58A),
//       fontWeight: FontWeight.bold,
//       maxLines: 1,
//     );
//
//     const rightMargin = 32.0;
//     const gapAboveFooter = 12.0;
//
//     final x = canvasSize - rightMargin - painter.width;
//     final y = footerTop - gapAboveFooter - painter.height;
//
//     final backgroundRect = RRect.fromRectAndRadius(
//       Rect.fromLTWH(x - 16, y - 9, painter.width + 32, painter.height + 18),
//       const Radius.circular(10),
//     );
//
//     canvas.drawRRect(backgroundRect, Paint()..color = const Color(0xE6171717));
//
//     painter.paint(canvas, Offset(x, y));
//   }
//
//   static void _drawFooter(Canvas canvas) {
//     canvas.drawRect(
//       const Rect.fromLTWH(0, footerTop, canvasSize, footerHeight),
//       Paint()..color = const Color(0xFF171717),
//     );
//
//     canvas.drawRect(
//       const Rect.fromLTWH(0, footerTop, canvasSize, 4),
//       Paint()..color = const Color(0xFFD6A85F),
//     );
//   }
//
//   static void _drawAddress(Canvas canvas, String address) {
//     final cleanAddress = address.trim();
//
//     if (cleanAddress.isEmpty) return;
//
//     const left = 42.0;
//     const top = footerTop + 28;
//     const maxWidth = 940.0;
//     const maxHeight = 150.0;
//
//     double fontSize = 23;
//
//     late TextPainter painter;
//
//     while (true) {
//       painter = TextPainter(
//         text: TextSpan(
//           text: cleanAddress,
//           style: TextStyle(
//             color: Colors.white,
//             fontSize: fontSize,
//             fontWeight: FontWeight.w500,
//             height: 1.3,
//           ),
//         ),
//         textDirection: TextDirection.ltr,
//         textAlign: TextAlign.left,
//         maxLines: 4,
//         ellipsis: '...',
//       );
//
//       painter.layout(maxWidth: maxWidth);
//
//       if (painter.height <= maxHeight || fontSize <= 15) {
//         break;
//       }
//
//       fontSize -= 1;
//     }
//
//     painter.paint(canvas, const Offset(left, top));
//   }
//
//   static TextPainter _buildFittedText(
//     String text, {
//     required double maxWidth,
//     required double maxFontSize,
//     required double minFontSize,
//     required Color color,
//     required FontWeight fontWeight,
//     required int maxLines,
//   }) {
//     double fontSize = maxFontSize;
//
//     late TextPainter painter;
//
//     while (true) {
//       painter = TextPainter(
//         text: TextSpan(
//           text: text,
//           style: TextStyle(
//             color: color,
//             fontSize: fontSize,
//             fontWeight: fontWeight,
//             shadows: const [
//               Shadow(
//                 color: Colors.black54,
//                 blurRadius: 5,
//                 offset: Offset(1, 2),
//               ),
//             ],
//           ),
//         ),
//         textDirection: TextDirection.ltr,
//         maxLines: maxLines,
//         ellipsis: '...',
//       );
//
//       painter.layout(maxWidth: maxWidth);
//
//       if (!painter.didExceedMaxLines || fontSize <= minFontSize) {
//         break;
//       }
//
//       fontSize -= 1;
//     }
//
//     return painter;
//   }
// }

// class AiImageComposer {
//   static const double canvasSize = 1024;
//
//   // Bottom 20% reserved for address.
//   static const double footerHeight = canvasSize * 0.10;
//   static const double footerTop = canvasSize - footerHeight;
//
//   // Dedicated watermark area ABOVE the address patch.
//   static const double watermarkAreaTop = 720;
//   static const double watermarkAreaBottom = footerTop - 8;
//
//   static Future<Uint8List> compose({
//     required Uint8List backgroundBytes,
//     Uint8List? logoBytes,
//     required String address,
//     String watermark = 'Created with Bizyaari',
//
//     // Optional: Flutter renders these accurately.
//     String businessName = '',
//     String phoneNumber = '',
//   }) async {
//     final background = await _decodeImage(backgroundBytes);
//
//     ui.Image? logo;
//
//     if (logoBytes != null && logoBytes.isNotEmpty) {
//       logo = await _decodeImage(logoBytes);
//     }
//
//     final recorder = ui.PictureRecorder();
//
//     final canvas = Canvas(
//       recorder,
//       const Rect.fromLTWH(0, 0, canvasSize, canvasSize),
//     );
//
//     // 1. Generated AI background.
//     _drawBackground(canvas, background);
//
//     // // 2. Business branding at the top.
//     // _drawHeader(
//     //   canvas,
//     //   logo: logo,
//     //   businessName: businessName,
//     //   phoneNumber: phoneNumber,
//     // );
//
//     // 3. Fixed watermark ABOVE the address patch.
//     _drawWatermark(canvas, watermark);
//
//     // 4. Draw opaque address patch.
//     _drawFooter(canvas);
//
//     // 5. Draw address inside the patch.
//     _drawAddress(canvas, address);
//
//     final picture = recorder.endRecording();
//
//     final finalImage = await picture.toImage(
//       canvasSize.toInt(),
//       canvasSize.toInt(),
//     );
//
//     final byteData = await finalImage.toByteData(
//       format: ui.ImageByteFormat.png,
//     );
//
//     background.dispose();
//     logo?.dispose();
//     finalImage.dispose();
//     picture.dispose();
//
//     if (byteData == null) {
//       throw Exception('Unable to generate final image.');
//     }
//
//     return byteData.buffer.asUint8List();
//   }
//
//   // --------------------------------------------------
//   // IMAGE DECODING
//   // --------------------------------------------------
//
//   static Future<ui.Image> _decodeImage(Uint8List bytes) async {
//     final codec = await ui.instantiateImageCodec(bytes);
//     final frame = await codec.getNextFrame();
//
//     codec.dispose();
//
//     return frame.image;
//   }
//
//   // --------------------------------------------------
//   // BACKGROUND
//   // --------------------------------------------------
//
//   static void _drawBackground(Canvas canvas, ui.Image image) {
//     final sourceWidth = image.width.toDouble();
//     final sourceHeight = image.height.toDouble();
//
//     final sourceAspect = sourceWidth / sourceHeight;
//     const targetAspect = 1.0;
//
//     Rect sourceRect;
//
//     if (sourceAspect > targetAspect) {
//       final cropWidth = sourceHeight * targetAspect;
//       final left = (sourceWidth - cropWidth) / 2;
//
//       sourceRect = Rect.fromLTWH(left, 0, cropWidth, sourceHeight);
//     } else {
//       final cropHeight = sourceWidth / targetAspect;
//       final top = (sourceHeight - cropHeight) / 2;
//
//       sourceRect = Rect.fromLTWH(0, top, sourceWidth, cropHeight);
//     }
//
//     canvas.drawImageRect(
//       image,
//       sourceRect,
//       const Rect.fromLTWH(0, 0, canvasSize, canvasSize),
//       Paint()..filterQuality = FilterQuality.high,
//     );
//   }
//
//   // --------------------------------------------------
//   // BUSINESS HEADER
//   // Logo + business name + phone number
//   // --------------------------------------------------
//
//   static void _drawHeader(
//     Canvas canvas, {
//     required ui.Image? logo,
//     required String businessName,
//     required String phoneNumber,
//   }) {
//     const logoSize = 112.0;
//     const logoLeft = 36.0;
//     const logoTop = 36.0;
//
//     final hasLogo = logo != null;
//     final hasName = businessName.trim().isNotEmpty;
//     final hasPhone = phoneNumber.trim().isNotEmpty;
//
//     if (!hasLogo && !hasName && !hasPhone) return;
//
//     // Soft dark overlay behind the branding for readability.
//     final headerRect = Rect.fromLTWH(0, 0, canvasSize, 165);
//
//     final headerPaint = Paint()
//       ..shader = ui.Gradient.linear(Offset(0, 0), Offset(0, 165), [
//         Color(0x99000000),
//         Color(0x00000000),
//       ]);
//
//     canvas.drawRect(headerRect, headerPaint);
//
//     // Draw logo.
//     if (logo != null) {
//       final center = Offset(logoLeft + logoSize / 2, logoTop + logoSize / 2);
//
//       canvas.drawCircle(
//         center,
//         logoSize / 2 + 6,
//         Paint()..color = Colors.white,
//       );
//
//       canvas.save();
//
//       canvas.clipPath(
//         Path()..addOval(Rect.fromLTWH(logoLeft, logoTop, logoSize, logoSize)),
//       );
//
//       canvas.drawImageRect(
//         logo,
//         Rect.fromLTWH(0, 0, logo.width.toDouble(), logo.height.toDouble()),
//         Rect.fromLTWH(logoLeft, logoTop, logoSize, logoSize),
//         Paint()..filterQuality = FilterQuality.high,
//       );
//
//       canvas.restore();
//     }
//
//     // Text starts after logo: no overlap.
//     const textLeft = 180.0;
//     const textWidth = 800.0;
//
//     double currentY = 43;
//
//     if (hasName) {
//       final namePainter = _buildFittedText(
//         businessName.trim(),
//         maxWidth: textWidth,
//         maxFontSize: 48,
//         minFontSize: 25,
//         color: Colors.white,
//         fontWeight: FontWeight.bold,
//         maxLines: 1,
//       );
//
//       namePainter.paint(canvas, Offset(textLeft, currentY));
//
//       currentY += namePainter.height + 8;
//     }
//
//     if (hasPhone) {
//       final phonePainter = _buildFittedText(
//         phoneNumber.trim(),
//         maxWidth: textWidth,
//         maxFontSize: 29,
//         minFontSize: 20,
//         color: Colors.white,
//         fontWeight: FontWeight.w600,
//         maxLines: 1,
//       );
//
//       phonePainter.paint(canvas, Offset(textLeft, currentY));
//     }
//   }
//
//   // --------------------------------------------------
//   // WATERMARK
//   // Fixed bottom-right position ABOVE address patch.
//   // --------------------------------------------------
//
//   static void _drawWatermark(Canvas canvas, String watermark) {
//     if (watermark.trim().isEmpty) return;
//
//     const right = 32.0;
//     const maxWidth = 360.0;
//
//     final painter = _buildFittedText(
//       watermark.trim(),
//       maxWidth: maxWidth,
//       maxFontSize: 25,
//       minFontSize: 17,
//       color: const Color(0xFFFFD58A),
//       fontWeight: FontWeight.bold,
//       maxLines: 1,
//     );
//
//     final double bottom = footerTop - 12;
//
//     final double x = canvasSize - 32 - painter.width;
//     final double y = bottom - painter.height;
//
//     // Fixed position, independent of address length.
//     // final x = canvasSize - right - painter.width;
//
//     final centerY = (watermarkAreaTop + watermarkAreaBottom) / 2;
//
//     // final y = centerY - painter.height / 2;
//
//     // Dedicated dark pill behind watermark.
//     final backgroundRect = RRect.fromRectAndRadius(
//       Rect.fromLTWH(x - 20, y - 12, painter.width + 40, painter.height + 24),
//       const Radius.circular(12),
//     );
//
//     canvas.drawRRect(backgroundRect, Paint()..color = const Color(0xE6171717));
//
//     painter.paint(canvas, Offset(x, y));
//   }
//
//   // --------------------------------------------------
//   // ADDRESS FOOTER
//   // --------------------------------------------------
//
//   static void _drawFooter(Canvas canvas) {
//     // Fully opaque patch.
//     canvas.drawRect(
//       const Rect.fromLTWH(0, footerTop, canvasSize, footerHeight),
//       Paint()..color = const Color(0xFF171717),
//     );
//
//     // Gold separator.
//     canvas.drawRect(
//       const Rect.fromLTWH(0, footerTop, canvasSize, 4),
//       Paint()..color = const Color(0xFFD6A85F),
//     );
//   }
//
//   // --------------------------------------------------
//   // ADDRESS TEXT
//   // --------------------------------------------------
//
//   static void _drawAddress(Canvas canvas, String address) {
//     final cleanAddress = address.trim();
//
//     if (cleanAddress.isEmpty) return;
//
//     const left = 42.0;
//     const top = footerTop + 28;
//     const maxWidth = 940.0;
//     const maxHeight = 150.0;
//
//     double fontSize = 25;
//
//     late TextPainter painter;
//
//     while (true) {
//       painter = TextPainter(
//         text: TextSpan(
//           text: cleanAddress,
//           style: TextStyle(
//             color: Colors.white,
//             fontSize: fontSize,
//             fontWeight: FontWeight.w500,
//             height: 1.35,
//           ),
//         ),
//         textDirection: TextDirection.ltr,
//         textAlign: TextAlign.left,
//         maxLines: 4,
//         ellipsis: '...',
//       );
//
//       painter.layout(maxWidth: maxWidth);
//
//       if (painter.height <= maxHeight || fontSize <= 16) {
//         break;
//       }
//
//       fontSize -= 1;
//     }
//
//     painter.paint(canvas, const Offset(left, top));
//   }
//
//   // --------------------------------------------------
//   // TEXT HELPER
//   // Automatically reduces font size to fit.
//   // --------------------------------------------------
//
//   static TextPainter _buildFittedText(
//     String text, {
//     required double maxWidth,
//     required double maxFontSize,
//     required double minFontSize,
//     required Color color,
//     required FontWeight fontWeight,
//     required int maxLines,
//   }) {
//     double fontSize = maxFontSize;
//
//     late TextPainter painter;
//
//     while (true) {
//       painter = TextPainter(
//         text: TextSpan(
//           text: text,
//           style: TextStyle(
//             color: color,
//             fontSize: fontSize,
//             fontWeight: fontWeight,
//             shadows: const [
//               Shadow(
//                 color: Colors.black54,
//                 blurRadius: 5,
//                 offset: Offset(1, 2),
//               ),
//             ],
//           ),
//         ),
//         textDirection: TextDirection.ltr,
//         maxLines: maxLines,
//         ellipsis: '...',
//       );
//
//       painter.layout(maxWidth: maxWidth);
//
//       if (!painter.didExceedMaxLines || fontSize <= minFontSize) {
//         break;
//       }
//
//       fontSize -= 1;
//     }
//
//     return painter;
//   }
// }
//

// class AiImageComposer {
//   Future<Uint8List> compose({
//     required Uint8List generatedImageBytes,
//     Uint8List? businessLogoBytes,
//     String? businessAddress,
//     String watermark = 'Created with Bizyaari',
//   }) async {
//     final generatedImage = await _decode(generatedImageBytes);
//
//     const width = 1024.0;
//     const height = 1024.0;
//
//     final recorder = ui.PictureRecorder();
//     final canvas = ui.Canvas(recorder);
//
//     final destination = const ui.Rect.fromLTWH(
//       0,
//       0,
//       width,
//       height,
//     );
//
//     canvas.drawImageRect(
//       generatedImage,
//       ui.Rect.fromLTWH(
//         0,
//         0,
//         generatedImage.width.toDouble(),
//         generatedImage.height.toDouble(),
//       ),
//       destination,
//       ui.Paint()..filterQuality = ui.FilterQuality.high,
//     );
//
//     // 1. Original business logo in a circular top corner.
//     if (businessLogoBytes != null && businessLogoBytes.isNotEmpty) {
//       final logo = await _decode(businessLogoBytes);
//       _drawCircularLogo(canvas, logo);
//       logo.dispose();
//     }
//
//     // 2. Address footer in the reserved bottom area.
//     if (businessAddress != null && businessAddress.trim().isNotEmpty) {
//       _drawAddressFooter(canvas, businessAddress.trim());
//     }
//
//     // 3. Small platform watermark.
//     _drawWatermark(canvas, watermark);
//
//     final picture = recorder.endRecording();
//
//     final composedImage = await picture.toImage(
//       width.toInt(),
//       height.toInt(),
//     );
//
//     final data = await composedImage.toByteData(
//       format: ui.ImageByteFormat.png,
//     );
//
//     if (data == null) {
//       throw Exception('Could not encode composed image.');
//     }
//
//     final result = data.buffer.asUint8List();
//
//     generatedImage.dispose();
//     composedImage.dispose();
//     picture.dispose();
//
//     return result;
//   }
//
//   Future<ui.Image> _decode(Uint8List bytes) async {
//     final codec = await ui.instantiateImageCodec(bytes);
//     final frame = await codec.getNextFrame();
//     codec.dispose();
//     return frame.image;
//   }
//
//   void _drawCircularLogo(ui.Canvas canvas, ui.Image logo) {
//     const logoSize = 112.0;
//     const margin = 40.0;
//
//     // Use top-left. Your prompt reserves both top corners.
//     const center = ui.Offset(
//       margin + logoSize / 2,
//       margin + logoSize / 2,
//     );
//
//     final circleRect = ui.Rect.fromCircle(
//       center: center,
//       radius: logoSize / 2,
//     );
//
//     final paint = ui.Paint()
//       ..isAntiAlias = true
//       ..filterQuality = ui.FilterQuality.high;
//
//     // White circular background.
//     canvas.drawCircle(
//       center,
//       logoSize / 2 + 5,
//       ui.Paint()
//         ..color = const ui.Color(0xFFFFFFFF)
//         ..isAntiAlias = true,
//     );
//
//     canvas.save();
//     canvas.clipPath(
//       ui.Path()..addOval(circleRect),
//     );
//
//     final sourceWidth = logo.width.toDouble();
//     final sourceHeight = logo.height.toDouble();
//     final sourceSize =
//     sourceWidth < sourceHeight ? sourceWidth : sourceHeight;
//
//     final sourceRect = ui.Rect.fromLTWH(
//       (sourceWidth - sourceSize) / 2,
//       (sourceHeight - sourceSize) / 2,
//       sourceSize,
//       sourceSize,
//     );
//
//     canvas.drawImageRect(
//       logo,
//       sourceRect,
//       circleRect,
//       paint,
//     );
//
//     canvas.restore();
//
//     canvas.drawCircle(
//       center,
//       logoSize / 2,
//       ui.Paint()
//         ..color = const ui.Color(0xFFE7E0D7)
//         ..style = ui.PaintingStyle.stroke
//         ..strokeWidth = 2,
//       // ..isAntiAlias = true,
//     );
//   }
//
//   void _drawAddressFooter(
//       ui.Canvas canvas,
//       String address,
//       ) {
//     const footerRect = ui.Rect.fromLTWH(
//       0,
//       900,
//       1024,
//       124,
//     );
//
//     canvas.drawRect(
//       footerRect,
//       ui.Paint()
//         ..color = const ui.Color(0xE6000000),
//     );
//
//     final text = _paragraph(
//       address,
//       fontSize: 25,
//       color: const ui.Color(0xFFFFFFFF),
//       maxWidth: 900,
//       maxLines: 2,
//       weight: ui.FontWeight.w500,
//     );
//
//     canvas.drawParagraph(
//       text,
//       ui.Offset(
//         (1024 - text.width) / 2,
//         938,
//       ),
//     );
//   }
//
//   void _drawWatermark(
//       ui.Canvas canvas,
//       String watermark,
//       ) {
//     final paragraph = _paragraph(
//       watermark,
//       fontSize: 19,
//       color: const ui.Color(0xCCFFFFFF),
//       maxWidth: 250,
//       maxLines: 1,
//       weight: ui.FontWeight.w600,
//     );
//
//     canvas.drawParagraph(
//       paragraph,
//       ui.Offset(
//         1024 - paragraph.width - 30,
//         870,
//       ),
//     );
//   }
//
//   ui.Paragraph _paragraph(
//       String text, {
//         required double fontSize,
//         required ui.Color color,
//         required double maxWidth,
//         required int maxLines,
//         ui.FontWeight weight = ui.FontWeight.normal,
//       }) {
//     final builder = ui.ParagraphBuilder(
//       ui.ParagraphStyle(
//         textAlign: ui.TextAlign.center,
//         maxLines: maxLines,
//         fontSize: fontSize,
//         fontWeight: weight,
//       ),
//     );
//
//     builder.pushStyle(
//       ui.TextStyle(
//         color: color,
//         fontSize: fontSize,
//         fontWeight: weight,
//       ),
//     );
//
//     builder.addText(text);
//
//     final paragraph = builder.build();
//
//     paragraph.layout(
//       ui.ParagraphConstraints(width: maxWidth),
//     );
//
//     return paragraph;
//   }
// }
