import 'package:flutter/material.dart';
import '../theme/solexa_theme.dart';

/// Builds the zoomed square-frame SOLEXA mark matching solexa.svg (`viewBox="200 200 800 800"`).
Path buildSolexaIconPath(Size targetSize) {
  final path = Path()
    ..moveTo(878.613, 236.028)
    ..relativeLineTo(-288.42, 0)
    ..relativeCubicTo(-64.835, 0, -131.121, -5.976, -194.862, 11.6)
    ..relativeCubicTo(-74.397, 20.513, -141.255, 77.559, -157.01, 169.326)
    ..relativeCubicTo(-6.963, 40.558, -2.981, 83.75, 11.997, 121.21)
    ..relativeCubicTo(11.298, 28.26, 28.587, 52.713, 48.775, 72.886)
    ..relativeCubicTo(19.56, 19.541, 44.527, 31.138, 60.854, 54.746)
    ..relativeCubicTo(20.916, 30.247, 27.276, 74.946, 12.949, 110.515)
    ..relativeCubicTo(-14.987, 37.21, -45.522, 62.343, -72.34, 87.059)
    ..relativeCubicTo(-15.9, 14.653, -32.612, 28.327, -49.979, 40.826)
    ..relativeCubicTo(-26.512, 19.076, -13.408, 60.756, 19.253, 60.756)
    ..relativeLineTo(487.801, 0)
    ..relativeCubicTo(103.683, -0.003, 207.368, -121.489, 207.368, -242.973)
    ..lineTo(965.000, 236.028)
    ..relativeLineTo(-86.387, 0)
    ..close();

  // Translate from zoomed SVG origin (200, 200) and scale 800x800 frame to targetSize
  final scaleX = targetSize.width / 800.0;
  final scaleY = targetSize.height / 800.0;
  final matrix = Matrix4.identity()
    ..scaleByDouble(scaleX, scaleY, 1.0, 1.0)
    ..translateByDouble(-200.0, -200.0, 0.0, 1.0);

  return path.transform(matrix.storage);
}

class _SolexaMarkPainter extends CustomPainter {
  const _SolexaMarkPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    canvas.drawPath(buildSolexaIconPath(size), paint);
  }

  @override
  bool shouldRepaint(covariant _SolexaMarkPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Zoomed-in square frame SOLEXA icon, dynamically colored from the active theme.
class SolexaIcon extends StatelessWidget {
  const SolexaIcon({super.key, this.size = 22, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final resolved = color ?? Theme.of(context).colorScheme.primary;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _SolexaMarkPainter(color: resolved)),
    );
  }
}

/// Horizontal lockup (icon + SOLEXA logotype) reactive to active theme tokens.
class SolexaLogoHorizontal extends StatelessWidget {
  const SolexaLogoHorizontal({super.key, required this.theme, this.iconSize = 24});

  final SolexaTheme theme;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SolexaIcon(size: iconSize, color: theme.accent),
        const SizedBox(width: 10),
        Text(
          'SOLEXA',
          style: TextStyle(
            color: theme.ink,
            fontSize: iconSize * 0.72,
            fontWeight: FontWeight.w700,
            letterSpacing: 3.2,
          ),
        ),
      ],
    );
  }
}

/// Vertical lockup (icon + SOLEXA logotype) reactive to active theme tokens.
class SolexaLogoVertical extends StatelessWidget {
  const SolexaLogoVertical({super.key, required this.theme, this.iconSize = 48});

  final SolexaTheme theme;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SolexaIcon(size: iconSize, color: theme.accent),
        const SizedBox(height: 10),
        Text(
          'SOLEXA',
          style: TextStyle(
            color: theme.ink,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            letterSpacing: 3.6,
          ),
        ),
      ],
    );
  }
}
