import 'package:material_ui/material_ui.dart';

import '../motion/hstream_motion.dart';
import '../platform/hstream_haptics.dart';
import '../theme/hstream_colors.dart';
import '../theme/hstream_theme.dart';

/// Odaklanabilir / tıklanabilir yüzey kartı.
///
/// Odak veya fare üzerine gelindiğinde kart 3 px yukarı kayar ve kenarlığı
/// vurgu rengine döner. Ölçek büyütme, gölge, parlama veya blur yoktur.
/// "Hareketi azalt" açıkken kayma olmaz, yalnızca kenarlık değişir.
class HStreamFocusCard extends StatefulWidget {
  const HStreamFocusCard({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.onFocusChange,
    this.focusNode,
    this.autofocus = false,
    this.canRequestFocus = true,
    this.padding = const EdgeInsets.all(12),
    this.borderRadius = HStreamTokens.radiusCard,
    this.backgroundColor,
    this.focusedBackgroundColor,
    this.focusedBorderColor,
    this.normalBorderColor,
    this.liftOnFocus = true,
    this.semanticLabel,
    this.semanticButton = true,
    this.selected = false,
    this.pressHighlight = true,
    this.onPressedChange,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final ValueChanged<bool>? onFocusChange;
  final FocusNode? focusNode;
  final bool autofocus;
  final bool canRequestFocus;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? backgroundColor;

  /// Odak / üzerine gelme durumunda yüzey rengi; verilmezse değişmez.
  /// Kenarlıkla birlikte ikinci bir odak ipucu verir.
  final Color? focusedBackgroundColor;
  final Color? focusedBorderColor;
  final Color? normalBorderColor;
  final bool liftOnFocus;
  final String? semanticLabel;
  final bool semanticButton;
  final bool selected;

  /// Basılı tutulunca zemin/kenarlık vurgusu çizilsin mi? Gezinme
  /// öğeleri yalnızca simge ölçeğiyle tepki verir.
  final bool pressHighlight;

  /// Basılı durum değişince haber verilir (ör. simge ölçeği için).
  final ValueChanged<bool>? onPressedChange;

  @override
  State<HStreamFocusCard> createState() => _HStreamFocusCardState();
}

class _HStreamFocusCardState extends State<HStreamFocusCard> {
  bool _focused = false;
  bool _hovered = false;
  bool _pressed = false;

  void _setFocus(bool value) {
    if (_focused == value) return;
    setState(() => _focused = value);
    widget.onFocusChange?.call(value);
  }

  /// Dokunmatikte basılı tutulduğunda yüzeyin koyulaşması/açılması için.
  void _setPressed(bool value) {
    if (_pressed == value || !mounted) return;
    setState(() => _pressed = value);
    widget.onPressedChange?.call(value);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    final active = _focused || _hovered;
    final pressed = _pressed && widget.onTap != null;
    final highlightPressed = pressed && widget.pressHighlight;
    final radius = BorderRadius.circular(widget.borderRadius);
    final lift = pressed
        ? 0.0
        : (active && widget.liftOnFocus ? -HStreamMotion.lift(context) : 0.0);
    final duration = HStreamMotion.of(
      context,
      pressed ? HStreamMotion.fast : HStreamMotion.standard,
    );
    final borderColor = active || highlightPressed
        ? (widget.focusedBorderColor ?? c.accent)
        : (widget.normalBorderColor ?? c.border);
    final baseColor = active
        ? (widget.focusedBackgroundColor ?? widget.backgroundColor ?? c.surface)
        : (widget.backgroundColor ?? c.surface);
    final fillColor = highlightPressed
        ? Color.alphaBlend(c.text.withValues(alpha: 0.18), baseColor)
        : baseColor;

    return Semantics(
      button: widget.semanticButton,
      selected: widget.selected,
      label: widget.semanticLabel,
      // Yalnızca odak/basma kayması canlandırılır. Renkler içteki düz
      // Container'da anında değişir; tema değişiminde yüzlerce kartın ayrı
      // ayrı renk animasyonu başlatması arayüzü takıyordu.
      child: AnimatedContainer(
        duration: duration,
        curve: HStreamMotion.curve,
        transform: Matrix4.translationValues(0, lift, 0),
        child: Container(
          decoration: BoxDecoration(
            color: fillColor,
            borderRadius: radius,
            border: Border.all(
              color: borderColor,
              width: active || highlightPressed
                  ? 1.5
                  : HStreamTokens.borderWidth,
            ),
          ),
          child: Material(
            color: hstreamTransparent,
            borderRadius: radius,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              focusNode: widget.focusNode,
              autofocus: widget.autofocus,
              canRequestFocus: widget.canRequestFocus,
              onTap: widget.onTap == null
                  ? null
                  : () {
                      HStreamHaptics.tap();
                      widget.onTap!();
                    },
              onLongPress: widget.onLongPress == null
                  ? null
                  : () {
                      HStreamHaptics.medium();
                      widget.onLongPress!();
                    },
              onTapDown: widget.onTap == null ? null : (_) => _setPressed(true),
              onTapUp: widget.onTap == null ? null : (_) => _setPressed(false),
              onTapCancel: widget.onTap == null
                  ? null
                  : () => _setPressed(false),
              onFocusChange: _setFocus,
              onHover: (value) {
                if (value != _hovered) setState(() => _hovered = value);
              },
              borderRadius: radius,
              customBorder: RoundedRectangleBorder(borderRadius: radius),
              // Gezinme öğelerinde (pressHighlight false) dokunma dalgası,
              // basılı kutu vurgusu veya odak tonu çizilmez; telefon alt
              // çubuğuyla aynı tepki yalnızca simge ölçeğidir.
              splashFactory: widget.pressHighlight
                  ? InkSplash.splashFactory
                  : NoSplash.splashFactory,
              highlightColor: widget.pressHighlight
                  ? null
                  : hstreamTransparent,
              hoverColor: widget.pressHighlight
                  ? null
                  : hstreamTransparent,
              focusColor: hstreamTransparent,
              child: Padding(padding: widget.padding, child: widget.child),
            ),
          ),
        ),
      ),
    );
  }
}

enum HStreamButtonVariant { primary, secondary, ghost }

/// HStream düğmesi: 10 px yarıçap, düz yüzey, odakta vurgu kenarlığı.
class HStreamButton extends StatelessWidget {
  const HStreamButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.variant = HStreamButtonVariant.primary,
    this.busy = false,
    this.expand = false,
    this.focusNode,
    this.autofocus = false,
    this.semanticLabel,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final HStreamButtonVariant variant;
  final bool busy;
  final bool expand;
  final FocusNode? focusNode;
  final bool autofocus;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    final enabled = onPressed != null && !busy;
    final (bg, fg, border) = switch ((variant, enabled)) {
      (HStreamButtonVariant.primary, true) => (c.accent, c.onAccent, c.accent),
      (HStreamButtonVariant.primary, false) => (
        c.surfaceHigh,
        c.disabled,
        c.surfaceHigh,
      ),
      (HStreamButtonVariant.secondary, true) => (c.surface, c.text, c.border),
      (HStreamButtonVariant.secondary, false) => (
        c.surface,
        c.disabled,
        c.border,
      ),
      (HStreamButtonVariant.ghost, true) => (c.surface, c.text, c.border),
      (HStreamButtonVariant.ghost, false) => (c.surface, c.disabled, c.border),
    };
    final content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (busy)
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2, color: fg),
          )
        else if (icon != null)
          Icon(icon, size: 20, color: fg),
        if (busy || icon != null) const SizedBox(width: 8),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(color: fg),
          ),
        ),
      ],
    );

    return HStreamFocusCard(
      onTap: enabled ? onPressed : null,
      focusNode: focusNode,
      autofocus: autofocus,
      canRequestFocus: enabled,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      borderRadius: HStreamTokens.radiusButton,
      backgroundColor: bg,
      focusedBackgroundColor: enabled
          ? Color.alphaBlend(c.text.withValues(alpha: 0.14), bg)
          : bg,
      normalBorderColor: border,
      // Ana düğmede vurgu zeminle aynı renkte olduğu için odak halkası
      // metin rengiyle çizilir.
      focusedBorderColor: enabled
          ? (variant == HStreamButtonVariant.primary ? c.text : c.accent)
          : border,
      semanticLabel: semanticLabel ?? label,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 22),
        child: content,
      ),
    );
  }
}

/// Küçük kare ikon düğmesi (48 px hedef alan).
class HStreamIconButton extends StatelessWidget {
  const HStreamIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    this.onPressed,
    this.color,
    this.focusNode,
    this.autofocus = false,
    this.filled = false,
    this.iconFill,
    this.iconSize = 20,
    this.size = 44,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color? color;
  final FocusNode? focusNode;
  final bool autofocus;
  final bool filled;

  /// Simgenin doluluk değeri: 1 seçili/etkin simge, 0 çizgi simge.
  final double? iconFill;

  /// Simge boyutu; favori kalbi gibi düğmelerde büyütülebilir.
  final double iconSize;

  /// Dokunma hedefi kenar uzunluğu.
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    final fg = onPressed == null ? c.disabled : (color ?? c.text);
    return Tooltip(
      message: tooltip,
      child: HStreamFocusCard(
        onTap: onPressed,
        focusNode: focusNode,
        autofocus: autofocus,
        canRequestFocus: onPressed != null,
        liftOnFocus: false,
        padding: EdgeInsets.zero,
        borderRadius: HStreamTokens.radiusButton,
        backgroundColor: filled ? c.surfaceHigh : hstreamTransparent,
        focusedBackgroundColor: c.surfaceHigh.withValues(alpha: 0.75),
        normalBorderColor: hstreamTransparent,
        focusedBorderColor: c.accent,
        semanticLabel: tooltip,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, size: iconSize, color: fg, fill: iconFill),
        ),
      ),
    );
  }
}

/// Monospace sayısal etiket.
class HStreamMonoText extends StatelessWidget {
  const HStreamMonoText(
    this.text, {
    super.key,
    this.fontSize = 12,
    this.color,
    this.fontWeight = FontWeight.w500,
    this.maxLines = 1,
  });

  final String text;
  final double fontSize;
  final Color? color;
  final FontWeight fontWeight;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      style: hstreamMonoStyle(
        context,
        fontSize: fontSize,
        color: color ?? context.hstreamColors.muted,
        fontWeight: fontWeight,
      ),
    );
  }
}
