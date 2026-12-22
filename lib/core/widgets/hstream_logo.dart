import 'package:material_ui/material_ui.dart';

import '../motion/hstream_motion.dart';
import '../theme/hstream_colors.dart';
import '../theme/hstream_theme.dart';

/// HStream oynat logosu — tek renkli düz H/play silueti.
///
/// Geometri şartnamedeki viewBox `0 0 100 100` değerleriyle birebir aynıdır:
/// iki dikdörtgen ve aynı renkle hem dolgulu hem 8 birim round-join konturlu
/// oynat üçgeni. Gradyan, gölge, parlama veya ikinci renk yoktur.
class HStreamMark extends StatelessWidget {
  const HStreamMark({
    super.key,
    this.size = 32,
    this.color,
    this.semanticLabel,
  });

  /// viewBox karesinin kenar uzunluğu (logo bu karenin %80 yüksekliğindedir).
  final double size;
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final paintColor = color ?? context.hstreamColors.text;
    final canvas = SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: HStreamMarkPainter(color: paintColor),
        isComplex: false,
        willChange: false,
      ),
    );
    if (semanticLabel == null) {
      return ExcludeSemantics(child: canvas);
    }
    return Semantics(image: true, label: semanticLabel, child: canvas);
  }
}

/// [HStreamMark] için CustomPainter.
class HStreamMarkPainter extends CustomPainter {
  const HStreamMarkPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide / 100.0;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    // Sol ve sağ dikmeler: 22 genişlik, 80 yükseklik, rx = 10.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(14 * s, 10 * s, 22 * s, 80 * s),
        Radius.circular(10 * s),
      ),
      fill,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(64 * s, 10 * s, 22 * s, 80 * s),
        Radius.circular(10 * s),
      ),
      fill,
    );

    // Oynat üçgeni: dolgu + aynı renkle 8 birim round-join kontur.
    final triangle = Path()
      ..moveTo(33 * s, 33 * s)
      ..lineTo(63 * s, 50 * s)
      ..lineTo(33 * s, 67 * s)
      ..close();
    canvas.drawPath(triangle, fill);

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8 * s
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;
    canvas.drawPath(triangle, stroke);
  }

  @override
  bool shouldRepaint(covariant HStreamMarkPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Bricolage Grotesque ExtraBold "HStream" yazı markası.
///
/// Harf aralığı −%4'tür (font boyutunun -0.04 katı). Tek renktir.
class HStreamWordmark extends StatelessWidget {
  const HStreamWordmark({
    super.key,
    this.fontSize = 28,
    this.color,
  });

  final double fontSize;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Text(
      'HStream',
      maxLines: 1,
      softWrap: false,
      style: TextStyle(
        fontFamily: HStreamTheme.displayFont,
        fontWeight: FontWeight.w800,
        fontSize: fontSize,
        letterSpacing: fontSize * -0.04,
        height: 1.0,
        color: color ?? context.hstreamColors.text,
      ),
    );
  }
}

/// Logo + yazı markası birleşimi.
class HStreamLogo extends StatelessWidget {
  const HStreamLogo({
    super.key,
    this.markSize = 40,
    this.wordmarkSize = 28,
    this.axis = Axis.horizontal,
    this.gap = 10,
    this.color,
    this.showWordmark = true,
  });

  final double markSize;
  final double wordmarkSize;
  final Axis axis;
  final double gap;
  final Color? color;
  final bool showWordmark;

  @override
  Widget build(BuildContext context) {
    final mark = HStreamMark(
      size: markSize,
      color: color,
      semanticLabel: showWordmark ? null : 'HStream',
    );
    if (!showWordmark) return mark;
    final word = ExcludeSemantics(
      child: HStreamWordmark(fontSize: wordmarkSize, color: color),
    );
    final children = axis == Axis.horizontal
        ? [mark, SizedBox(width: gap), word]
        : [mark, SizedBox(height: gap), word];
    return Semantics(
      label: 'HStream',
      child: Flex(
        direction: axis,
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: children,
      ),
    );
  }
}

/// Yükleyici: oynat üçgeninin kendisi, hafif opaklık nabzıyla.
///
/// Tek animasyonlu öğe budur; "hareketi azalt" açıkken üçgen sabit kalır.
class HStreamLoader extends StatefulWidget {
  const HStreamLoader({
    super.key,
    this.size = 40,
    this.color,
    this.semanticLabel,
  });

  final double size;
  final Color? color;
  final String? semanticLabel;

  @override
  State<HStreamLoader> createState() => _HStreamLoaderState();
}

class _HStreamLoaderState extends State<HStreamLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: HStreamMotion.loaderPulse,
  );
  late final CurvedAnimation _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeInOut,
  );
  late final Animation<double> _opacity = Tween<double>(
    begin: 0.35,
    end: 1,
  ).animate(_curve);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
      _controller.value = 1;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? context.hstreamColors.accent;
    final triangle = CustomPaint(
      size: Size.square(widget.size),
      painter: _PlayTrianglePainter(color: color),
    );
    return Semantics(
      label: widget.semanticLabel,
      liveRegion: true,
      child: FadeTransition(
        opacity: _opacity,
        child: RepaintBoundary(child: triangle),
      ),
    );
  }
}

class _PlayTrianglePainter extends CustomPainter {
  const _PlayTrianglePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // 34x34 üçgeni hedef kutuya ortalayarak ölçekle.
    final s = size.shortestSide / 46.0;
    final dx = (size.width - 30 * s) / 2 - 33 * s;
    final dy = (size.height - 34 * s) / 2 - 33 * s;
    final path = Path()
      ..moveTo(33 * s + dx, 33 * s + dy)
      ..lineTo(63 * s + dx, 50 * s + dy)
      ..lineTo(33 * s + dx, 67 * s + dy)
      ..close();
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8 * s
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;
    canvas.drawPath(path, fill);
    canvas.drawPath(path, stroke);
  }

  @override
  bool shouldRepaint(covariant _PlayTrianglePainter oldDelegate) =>
      oldDelegate.color != color;
}
