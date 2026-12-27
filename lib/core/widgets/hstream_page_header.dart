import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/hstream_colors.dart';
import 'hstream_focus_card.dart';
import '../../l10n/gen/app_localizations.dart';

/// Sayfa başlığı: isteğe bağlı geri düğmesi, başlık, alt başlık ve sağdaki
/// eylemler. Tüm bölüm ekranlarında ortak görünüm sağlar.
class HStreamPageHeader extends StatelessWidget {
  const HStreamPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
    this.showBack = false,
    this.onBack,
    this.padding = const EdgeInsets.fromLTRB(16, 12, 16, 8),
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final bool showBack;
  final VoidCallback? onBack;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    final text = Theme.of(context).textTheme;
    final l = AppLocalizations.of(context);
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (showBack) ...[
            HStreamIconButton(
              icon: Symbols.arrow_back_rounded,
              tooltip: l.back,
              onPressed:
                  onBack ??
                  () {
                    final navigator = Navigator.of(context);
                    if (navigator.canPop()) {
                      navigator.pop();
                    }
                  },
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.headlineMedium,
                ),
                if (subtitle != null && subtitle!.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(color: c.muted),
                    ),
                  ),
              ],
            ),
          ),
          if (actions.isNotEmpty) ...[
            const SizedBox(width: 8),
            Row(mainAxisSize: MainAxisSize.min, children: actions),
          ],
        ],
      ),
    );
  }
}

/// Alt sayfalarda ortak kaydırılabilir gövde: güvenli alan, en fazla 1280 px
/// genişlik ve ortalanmış içerik.
class HStreamPageBody extends StatelessWidget {
  const HStreamPageBody({super.key, required this.child, this.maxWidth});

  final Widget child;
  final double? maxWidth;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth ?? 760),
          child: child,
        ),
      ),
    );
  }
}
