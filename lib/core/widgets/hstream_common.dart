import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../motion/hstream_motion.dart';
import '../platform/hstream_haptics.dart';
import '../theme/hstream_colors.dart';
import 'hstream_logo.dart';

/// Canlı yayın rozeti — [HStreamColors.live] renginin kullanıldığı tek yer.
class HStreamLiveBadge extends StatelessWidget {
  const HStreamLiveBadge({super.key, this.label = 'LIVE'});

  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: c.live,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: c.onAccent,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
          height: 1.1,
        ),
      ),
    );
  }
}

/// Nötr bilgi rozeti (HD, 4K, yıl, süre vb.).
class HStreamTag extends StatelessWidget {
  const HStreamTag(this.label, {super.key, this.icon});

  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: c.surfaceHigh,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: c.border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
            if (icon != null) ...[
            Icon(icon, size: 12, color: c.muted),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: c.muted,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

/// Boş durum görünümü.
class HStreamEmptyState extends StatelessWidget {
  const HStreamEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    final text = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(compact ? 16 : 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: compact ? 48 : 64,
                height: compact ? 48 : 64,
                decoration: BoxDecoration(
                  color: c.surfaceHigh,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: c.border, width: 1),
                ),
                child: Icon(icon, color: c.muted, size: compact ? 22 : 28),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: text.titleLarge,
              ),
              const SizedBox(height: 6),
              Text(
                message,
                textAlign: TextAlign.center,
                style: text.bodyMedium?.copyWith(color: c.muted),
              ),
              if (action != null) ...[const SizedBox(height: 20), action!],
            ],
          ),
        ),
      ),
    );
  }
}

/// Hata durumu kartı. Uyarı rengi canlı yayın renginden ayrıdır; nötr yüzey
/// ve uyarı simgesi kullanılır.
class HStreamErrorView extends StatelessWidget {
  const HStreamErrorView({
    super.key,
    required this.title,
    required this.message,
    this.onRetry,
    this.retryLabel,
  });

  final String title;
  final String message;
  final VoidCallback? onRetry;
  final String? retryLabel;

  @override
  Widget build(BuildContext context) {
    return HStreamEmptyState(
      icon: Icons.error_outline,
      title: title,
      message: message,
      action: onRetry == null
          ? null
          : HStreamRetryButton(onRetry: onRetry!, label: retryLabel ?? ''),
    );
  }
}

/// Yeniden dene düğmesi (l10n bağımsız küçük yardımcı).
class HStreamRetryButton extends StatelessWidget {
  const HStreamRetryButton({
    super.key,
    required this.onRetry,
    required this.label,
  });

  final VoidCallback onRetry;
  final String label;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onRetry,
      icon: const Icon(Icons.refresh, size: 18),
      label: Text(label.isEmpty ? '↻' : label),
    );
  }
}

/// Ortalanmış yükleyici.
class HStreamLoadingView extends StatelessWidget {
  const HStreamLoadingView({super.key, this.label});

  final String? label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          HStreamLoaderSpinner(semanticLabel: label),
          if (label != null) ...[
            const SizedBox(height: 12),
            Text(
              label!,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: context.hstreamColors.muted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Bölüm başlığı ve sağda isteğe bağlı eylem.
class HStreamSectionHeader extends StatelessWidget {
  const HStreamSectionHeader({
    super.key,
    required this.title,
    this.icon,
    this.actionLabel,
    this.onAction,
    this.padding = const EdgeInsets.fromLTRB(16, 20, 16, 10),
  });

  final String title;
  final IconData? icon;
  final String? actionLabel;
  final VoidCallback? onAction;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final c = context.hstreamColors;
    return Padding(
      padding: padding,
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 20, color: c.accent),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              title,
              style: text.titleLarge,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: onAction,
              child: Text(
                actionLabel!,
                style: text.labelLarge?.copyWith(color: c.accent),
              ),
            ),
        ],
      ),
    );
  }
}

/// Ağdan poster / kanal logosu yükler; düşük çözünürlüklü önbellek kullanır.
///
/// Görsel yoksa veya yüklenemezse nötr bir yer tutucu gösterir.
class HStreamNetworkImage extends StatelessWidget {
  const HStreamNetworkImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.cacheWidth = 320,
    this.borderRadius,
    this.fallbackIcon = Icons.image_outlined,
    this.fallbackIconSize = 22,
  });

  final String? url;
  final BoxFit fit;
  final double? width;
  final double? height;
  final int cacheWidth;
  final BorderRadius? borderRadius;
  final IconData fallbackIcon;
  final double fallbackIconSize;

  bool get _valid {
    final value = url?.trim() ?? '';
    if (value.isEmpty) return false;
    final uri = Uri.tryParse(value);
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    final fallback = ColoredBox(
      color: c.surfaceHigh,
      child: Center(
        child: Icon(fallbackIcon, color: c.muted, size: fallbackIconSize),
      ),
    );
    final Widget image = !_valid
        ? fallback
        : CachedNetworkImage(
            imageUrl: url!.trim(),
            fit: fit,
            width: width,
            height: height,
            memCacheWidth: cacheWidth,
            // Disk önbelleği de kart boyutunda tutulur; tam boy posterlerin
            // yeniden çözülmesi kaydırmayı yavaşlatıyordu.
            maxWidthDiskCache: cacheWidth,
            maxHeightDiskCache: (cacheWidth * 1.5).round(),
            fadeInDuration: HStreamMotion.fast,
            fadeOutDuration: Duration.zero,
            placeholder: (_, _) => ColoredBox(
              color: c.surfaceHigh,
              child: Center(
                child: Icon(
                  fallbackIcon,
                  color: c.disabled,
                  size: fallbackIconSize,
                ),
              ),
            ),
            errorWidget: (_, _, _) => fallback,
          );
    final sized = width != null || height != null
        ? SizedBox(width: width, height: height, child: image)
        : image;
    if (borderRadius == null) return sized;
    return ClipRRect(borderRadius: borderRadius!, child: sized);
  }
}

/// Alt sayfa ve pencerelerin arka plan karartması. Tema kaynağından gelir,
/// tam ekranı gri bir duvara çevirmeyecek kadar yumuşaktır.
Color hstreamBarrierColor(BuildContext context) =>
    context.hstreamColors.scrim.withValues(alpha: 0.35);

/// Onay penceresi — sonuç `true` ise eylem onaylanmıştır.
Future<bool> showHStreamConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  required String cancelLabel,
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierColor: hstreamBarrierColor(context),
    builder: (dialogContext) {
      final c = dialogContext.hstreamColors;
      final text = Theme.of(dialogContext).textTheme;
      return AlertDialog(
        title: Text(title, style: text.titleLarge),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(message, style: text.bodyMedium?.copyWith(color: c.muted)),
              const SizedBox(height: 18),
              // Düğmeler her genişlikte yan yana kalır; alt alta yığılmaz.
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        HStreamHaptics.tap();
                        Navigator.of(dialogContext).pop(false);
                      },
                      child: Text(
                        cancelLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        HStreamHaptics.tap();
                        Navigator.of(dialogContext).pop(true);
                      },
                      child: Text(
                        confirmLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
  return result ?? false;
}

/// Kısa bilgi mesajı gösterir.
void showHStreamSnack(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Yükleyici üçgeni (logo dosyasındaki [HStreamLoader] sarmalayıcısı).
class HStreamLoaderSpinner extends StatelessWidget {
  const HStreamLoaderSpinner({super.key, this.size = 40, this.semanticLabel});

  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return HStreamLoader(size: size, semanticLabel: semanticLabel);
  }
}

/// Uzun açıklamaları belirli satır sayısında kısaltıp "Devamını oku" ile açar.
///
/// Metin [maxLines] satırı aşmıyorsa düğme gösterilmez. Açıldığında tüm
/// açıklama görünür ve "Daha az" ile yeniden kısalır.
class HStreamExpandableText extends StatefulWidget {
  const HStreamExpandableText({
    super.key,
    required this.text,
    required this.style,
    required this.readMoreLabel,
    required this.showLessLabel,
    this.maxLines = 4,
    this.textAlign,
  });

  final String text;
  final TextStyle? style;
  final String readMoreLabel;
  final String showLessLabel;
  final int maxLines;
  final TextAlign? textAlign;

  @override
  State<HStreamExpandableText> createState() => _HStreamExpandableTextState();
}

class _HStreamExpandableTextState extends State<HStreamExpandableText> {
  bool _expanded = false;

  @override
  void didUpdateWidget(covariant HStreamExpandableText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) _expanded = false;
  }

  @override
  Widget build(BuildContext context) {
    final baseStyle = DefaultTextStyle.of(context).style.merge(widget.style);
    final maxWidth = MediaQuery.sizeOf(context).width;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : maxWidth;
        final painter = TextPainter(
          text: TextSpan(text: widget.text, style: baseStyle),
          maxLines: widget.maxLines,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          textAlign: widget.textAlign ?? TextAlign.start,
        )..layout(maxWidth: width);
        final overflows = painter.didExceedMaxLines;
        final c = context.hstreamColors;
        final textTheme = Theme.of(context).textTheme;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.text,
              style: baseStyle,
              maxLines: _expanded ? null : widget.maxLines,
              overflow: _expanded
                  ? TextOverflow.visible
                  : TextOverflow.ellipsis,
              textAlign: widget.textAlign,
            ),
            if (overflows)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: TextButton(
                  onPressed: () => setState(() => _expanded = !_expanded),
                  style: TextButton.styleFrom(
                    foregroundColor: c.accent,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    minimumSize: const Size(0, 34),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    textStyle: textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _expanded
                            ? widget.showLessLabel
                            : widget.readMoreLabel,
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        _expanded ? Icons.expand_less : Icons.expand_more,
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
