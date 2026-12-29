import 'package:flutter/widgets.dart';

import '../base/tones.dart';
import '../base/typo.dart';
import 'picked_image.dart';

/// A sheet that cannot be read: waves getting thicker.
class BlurryPhoto extends StatelessWidget {
  const BlurryPhoto({super.key});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: const CustomPaint(size: Size(400, 200), painter: _Waves()),
    ),
  );
}

class _Waves extends CustomPainter {
  const _Waves();

  // From the blurriest to the sharpest, with no tone outside the palette.
  static const _tones = [
    Tones.offKey,
    Tones.darkPaper,
    Tones.darkPaper,
    Tones.readsKeyboard,
    Tones.alreadyPlayed,
    Tones.staff,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPaint(Paint()..color = Tones.lightPaper);
    for (final (i, tone) in _tones.indexed) {
      final wave = Path()..moveTo(20 + 8.0 * i, 40 + 22.0 * i);
      for (var v = 0; v < 4; v++) {
        wave.relativeQuadraticBezierTo(40, v.isEven ? -26 : 26, 80, 0);
      }
      canvas.drawPath(
        wave,
        Paint()
          ..color = tone
          ..style = PaintingStyle.stroke
          ..strokeWidth = 16.0 - i
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_Waves old) => false;
}

/// A photographed score page, with what is wrong underneath.
class PhotoPage extends StatelessWidget {
  const PhotoPage({
    super.key,
    required this.title,
    required this.image,
    this.warning,
    this.width = 178,
  });

  final String title;

  /// The path of the photo.
  final String image;
  final String? warning;
  final double width;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 12,
    children: [
      Container(
        width: width,
        height: width * 204 / 150,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Tones.lightPaper,
          borderRadius: BorderRadius.circular(12),
          border: warning == null ? null : Border.all(color: Tones.ink, width: 4),
        ),
        child: PickedImage(image, framing: BoxFit.cover),
      ),
      Text(warning == null ? title : '$title, $warning', style: Typo.loud()),
    ],
  );
}
