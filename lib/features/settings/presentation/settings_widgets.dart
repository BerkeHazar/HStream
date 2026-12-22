import 'package:material_ui/material_ui.dart';

import '../../../core/motion/hstream_motion.dart';
import '../../../core/theme/hstream_colors.dart';
import '../../../core/theme/hstream_theme.dart';
import '../../../core/widgets/hstream_focus_card.dart';
import '../../../core/widgets/hstream_common.dart';
import '../../catalog/presentation/widgets/catalog_widgets.dart';

/// Ayar bölümü: küçük başlık + düz yüzeyli kart.
class SettingsSection extends StatelessWidget {
  const SettingsSection({
    super.key,
    required this.title,
    required this.children,
    this.icon,
  });

  final String title;
  final IconData? icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 16, color: c.muted),
                  const SizedBox(width: 6),
                ],
                Expanded(
                  child: Text(
                    title,
                    style: text.titleSmall?.copyWith(color: c.muted),
                  ),
                ),
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(HStreamTokens.radiusCard),
              border: Border.all(color: c.border, width: 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: c.border),
                  children[i],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Ayar kartındaki satır: ikon, başlık, açıklama ve isteğe bağlı iz.
class _RowLayout extends StatelessWidget {
  const _RowLayout({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: c.surfaceHigh,
              borderRadius: BorderRadius.circular(HStreamTokens.radiusButton),
              border: Border.all(color: c.border, width: 1),
            ),
            child: Icon(icon, size: 18, color: c.text),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: text.bodyLarge?.copyWith(
                    color: c.text,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: text.bodySmall?.copyWith(color: c.muted),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 10),
            trailing!,
          ],
        ],
      ),
    );
  }
}

/// Alt sayfaya giden ayar satırı.
class SettingsNavTile extends StatelessWidget {
  const SettingsNavTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    return HStreamFocusCard(
      onTap: onTap,
      canRequestFocus: onTap != null,
      liftOnFocus: false,
      padding: EdgeInsets.zero,
      borderRadius: HStreamTokens.radiusCard,
      backgroundColor: hstreamTransparent,
      normalBorderColor: hstreamTransparent,
      focusedBorderColor: c.accent,
      semanticLabel: title,
      child: _RowLayout(
        icon: icon,
        title: title,
        subtitle: subtitle,
        trailing: Icon(
          Icons.chevron_right,
          size: 20,
          color: onTap == null ? c.disabled : c.muted,
        ),
      ),
    );
  }
}

/// Eylem satırı (yenile, temizle vb.). [busy] iken üçgen yükleyici görünür.
class SettingsActionTile extends StatelessWidget {
  const SettingsActionTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
    this.busy = false,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final bool busy;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    final enabled = onTap != null && !busy;
    return HStreamFocusCard(
      onTap: enabled ? onTap : null,
      canRequestFocus: enabled,
      liftOnFocus: false,
      padding: EdgeInsets.zero,
      borderRadius: HStreamTokens.radiusCard,
      backgroundColor: hstreamTransparent,
      normalBorderColor: hstreamTransparent,
      focusedBorderColor: c.accent,
      semanticLabel: title,
      child: _RowLayout(
        icon: icon,
        title: title,
        subtitle: subtitle,
        trailing: busy
            ? const HStreamLoaderSpinner(size: 22)
            : (trailing ??
                  Icon(
                    Icons.chevron_right,
                    size: 20,
                    color: enabled ? c.muted : c.disabled,
                  )),
      ),
    );
  }
}

/// Açık / kapalı anahtarı (kart satırının tamamı dokunmatik hedeftir).
class SettingsSwitchTile extends StatelessWidget {
  const SettingsSwitchTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    required this.value,
    this.onChanged,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    final enabled = onChanged != null;
    return Semantics(
      toggled: value,
      child: HStreamFocusCard(
        onTap: enabled ? () => onChanged!(!value) : null,
        canRequestFocus: enabled,
        liftOnFocus: false,
        padding: EdgeInsets.zero,
        borderRadius: HStreamTokens.radiusCard,
        backgroundColor: hstreamTransparent,
        normalBorderColor: hstreamTransparent,
        focusedBorderColor: c.accent,
        semanticLabel: title,
        child: _RowLayout(
          icon: icon,
          title: title,
          subtitle: subtitle,
          trailing: Container(
            width: 44,
            height: 26,
            decoration: BoxDecoration(
              color: value ? c.accent : c.surfaceHigh,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: value ? c.accent : c.border, width: 1),
            ),
            child: AnimatedAlign(
              duration: HStreamMotion.of(context, HStreamMotion.fast),
              curve: HStreamMotion.curve,
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: value ? c.onAccent : c.muted,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Radio tarzı liste ile tek seçim: tema ve dil için kullanılır.
class SettingsChoiceList<T> extends StatelessWidget {
  const SettingsChoiceList({
    super.key,
    required this.icon,
    required this.title,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final IconData icon;
  final String title;
  final List<({T value, IconData icon, String label, String? subtitle})>
  options;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: c.surfaceHigh,
                  borderRadius: BorderRadius.circular(
                    HStreamTokens.radiusButton,
                  ),
                  border: Border.all(color: c.border, width: 1),
                ),
                child: Icon(icon, size: 18, color: c.text),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: text.bodyLarge?.copyWith(
                    color: c.text,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < options.length; i++) ...[
            if (i > 0) const SizedBox(height: 6),
            _choiceRow(context, c, text, options[i]),
          ],
        ],
      ),
    );
  }

  Widget _choiceRow(
    BuildContext context,
    HStreamColors c,
    TextTheme text,
    ({T value, IconData icon, String label, String? subtitle}) option,
  ) {
    final isSelected = option.value == selected;
    return HStreamFocusCard(
      onTap: () {
        if (!isSelected) onSelected(option.value);
      },
      selected: isSelected,
      semanticButton: false,
      liftOnFocus: false,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      borderRadius: HStreamTokens.radiusButton,
      backgroundColor: isSelected
          ? Color.alphaBlend(c.accent.withValues(alpha: 0.12), c.surface)
          : c.surface,
      normalBorderColor: isSelected
          ? c.accent.withValues(alpha: 0.7)
          : c.border,
      focusedBorderColor: c.accent,
      semanticLabel: option.label,
      child: Row(
        children: [
          Icon(option.icon, size: 20, color: isSelected ? c.accent : c.muted),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  option.label,
                  style: text.bodyLarge?.copyWith(
                    color: c.text,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
                if (option.subtitle != null &&
                    option.subtitle!.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    option.subtitle!,
                    style: text.bodySmall?.copyWith(color: c.muted),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            isSelected
                ? Icons.radio_button_checked_rounded
                : Icons.radio_button_unchecked_rounded,
            size: 22,
            color: isSelected ? c.accent : c.muted,
          ),
        ],
      ),
    );
  }
}

/// Seçili değeri gösteren ve menüden tek seçim yaptıran ayar satırı.
///
/// Tema ve dil gibi seçenekler satır içine yayılmaz; satıra dokununca açılan
/// alttan menüde (kumanda odağıyla uyumlu) seçim yapılır.
class SettingsMenuTile<T> extends StatelessWidget {
  const SettingsMenuTile({
    super.key,
    required this.icon,
    required this.title,
    required this.valueLabel,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;

  /// Satırın sağında görünen güncel değer.
  final String valueLabel;
  final List<({T value, IconData icon, String label, String? subtitle})>
  options;
  final T selected;
  final ValueChanged<T> onSelected;

  Future<void> _openMenu(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 560),
      barrierColor: hstreamBarrierColor(context),
      builder: (sheetContext) {
        final sc = sheetContext.hstreamColors;
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: Material(
              color: sc.surface,
              borderRadius: BorderRadius.circular(HStreamTokens.radiusSheet),
              clipBehavior: Clip.antiAlias,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                    child: Text(
                      title,
                      style: Theme.of(sheetContext).textTheme.titleLarge
                          ?.copyWith(color: sc.text),
                    ),
                  ),
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                      itemCount: options.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 6),
                      itemBuilder: (itemContext, index) {
                        final option = options[index];
                        final isSelected = option.value == selected;
                        return HStreamFocusCard(
                          onTap: () {
                            Navigator.of(sheetContext).pop();
                            if (!isSelected) onSelected(option.value);
                          },
                          autofocus: isSelected,
                          selected: isSelected,
                          semanticButton: false,
                          liftOnFocus: false,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          borderRadius: HStreamTokens.radiusButton,
                          backgroundColor: isSelected
                              ? sc.surfaceHigh
                              : sc.surface,
                          normalBorderColor: isSelected
                              ? sc.accent
                              : sc.border,
                          focusedBorderColor: sc.accent,
                          semanticLabel: option.label,
                          child: Row(
                            children: [
                              Icon(
                                option.icon,
                                size: 20,
                                color: isSelected ? sc.accent : sc.muted,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      option.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(itemContext)
                                          .textTheme
                                          .bodyLarge
                                          ?.copyWith(
                                            color: sc.text,
                                            fontWeight: isSelected
                                                ? FontWeight.w600
                                                : FontWeight.w500,
                                          ),
                                    ),
                                    if (option.subtitle != null &&
                                        option.subtitle!.trim().isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        option.subtitle!,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(itemContext)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(color: sc.muted),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                isSelected
                                    ? Icons.check_circle
                                    : Icons.circle_outlined,
                                size: 20,
                                color: isSelected ? sc.accent : sc.disabled,
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    return HStreamFocusCard(
      onTap: () => _openMenu(context),
      liftOnFocus: false,
      padding: EdgeInsets.zero,
      borderRadius: HStreamTokens.radiusCard,
      backgroundColor: hstreamTransparent,
      normalBorderColor: hstreamTransparent,
      focusedBorderColor: c.accent,
      semanticLabel: title,
      child: _RowLayout(
        icon: icon,
        title: title,
        subtitle: subtitle,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 120),
              child: Text(
                valueLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(
                  context,
                ).textTheme.labelLarge?.copyWith(color: c.muted),
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.expand_more, size: 20, color: c.muted),
          ],
        ),
      ),
    );
  }
}

/// Birden fazla seçeneğin işaretlendiği, alttan menüyle açılan seçim satırı
/// (hızlı erişim kısayolları vb.).
///
/// Seçenekler satır içine yayılmaz; satır güncel özeti gösterir, dokununca
/// kumanda odağıyla kullanılabilen işaretli liste açılır.
class SettingsMultiMenuTile<T> extends StatelessWidget {
  const SettingsMultiMenuTile({
    super.key,
    required this.icon,
    required this.title,
    required this.valueLabel,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final String valueLabel;
  final List<({T value, IconData icon, String label, String? subtitle})>
  options;
  final Set<T> selected;
  final ValueChanged<Set<T>> onChanged;

  Future<void> _openMenu(BuildContext context) async {
    final doneLabel = MaterialLocalizations.of(context).okButtonLabel;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 560),
      barrierColor: hstreamBarrierColor(context),
      builder: (sheetContext) {
        final sc = sheetContext.hstreamColors;
        var current = <T>{...selected};
        return StatefulBuilder(
          builder: (stateContext, setSheetState) {
            return SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: Material(
                  color: sc.surface,
                  borderRadius: BorderRadius.circular(
                    HStreamTokens.radiusSheet,
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                        child: Text(
                          title,
                          style: Theme.of(stateContext).textTheme.titleLarge
                              ?.copyWith(color: sc.text),
                        ),
                      ),
                      Flexible(
                        child: ListView.separated(
                          shrinkWrap: true,
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                          itemCount: options.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 6),
                          itemBuilder: (itemContext, index) {
                            final option = options[index];
                            final isSelected = current.contains(option.value);
                            return HStreamFocusCard(
                              onTap: () {
                                final next = <T>{...current};
                                if (isSelected) {
                                  next.remove(option.value);
                                } else {
                                  next.add(option.value);
                                }
                                setSheetState(() => current = next);
                                onChanged(next);
                              },
                              autofocus: index == 0,
                              selected: isSelected,
                              semanticButton: false,
                              liftOnFocus: false,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              borderRadius: HStreamTokens.radiusButton,
                              backgroundColor: isSelected
                                  ? sc.surfaceHigh
                                  : sc.surface,
                              normalBorderColor: isSelected
                                  ? sc.accent
                                  : sc.border,
                              focusedBorderColor: sc.accent,
                              semanticLabel: option.label,
                              child: Row(
                                children: [
                                  Icon(
                                    option.icon,
                                    size: 20,
                                    color: isSelected ? sc.accent : sc.muted,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          option.label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(itemContext)
                                              .textTheme
                                              .bodyLarge
                                              ?.copyWith(
                                                color: sc.text,
                                                fontWeight: isSelected
                                                    ? FontWeight.w600
                                                    : FontWeight.w500,
                                              ),
                                        ),
                                        if (option.subtitle != null &&
                                            option.subtitle!.trim().isNotEmpty) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            option.subtitle!,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: Theme.of(itemContext)
                                                .textTheme
                                                .bodySmall
                                                ?.copyWith(color: sc.muted),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Icon(
                                    isSelected
                                        ? Icons.check_box_rounded
                                        : Icons.check_box_outline_blank_rounded,
                                    size: 22,
                                    color: isSelected ? sc.accent : sc.muted,
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                        child: FilledButton(
                          onPressed: () => Navigator.of(sheetContext).pop(),
                          child: Text(doneLabel),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    return HStreamFocusCard(
      onTap: () => _openMenu(context),
      liftOnFocus: false,
      padding: EdgeInsets.zero,
      borderRadius: HStreamTokens.radiusCard,
      backgroundColor: hstreamTransparent,
      normalBorderColor: hstreamTransparent,
      focusedBorderColor: c.accent,
      semanticLabel: title,
      child: _RowLayout(
        icon: icon,
        title: title,
        subtitle: subtitle,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 120),
              child: Text(
                valueLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(
                  context,
                ).textTheme.labelLarge?.copyWith(color: c.muted),
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.expand_more, size: 20, color: c.muted),
          ],
        ),
      ),
    );
  }
}

/// Çoklu seçim çipleriyle ayar satırı (hızlı erişim kısayolları vb.).
class SettingsMultiChips<T> extends StatelessWidget {
  const SettingsMultiChips({
    super.key,
    required this.icon,
    required this.title,
    required this.options,
    required this.selected,
    required this.onToggle,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final List<({T value, String label, IconData? icon})> options;
  final Set<T> selected;
  final ValueChanged<T> onToggle;

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: c.surfaceHigh,
                  borderRadius: BorderRadius.circular(
                    HStreamTokens.radiusButton,
                  ),
                  border: Border.all(color: c.border, width: 1),
                ),
                child: Icon(icon, size: 18, color: c.text),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: text.bodyLarge?.copyWith(
                        color: c.text,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: text.bodySmall?.copyWith(color: c.muted),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in options)
                HStreamChip(
                  label: option.label,
                  icon: option.icon,
                  selected: selected.contains(option.value),
                  onTap: () => onToggle(option.value),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Seçenek çipleriyle ayar satırı (tampon, çözme, hız vb.).
class SettingsOptionChips<T> extends StatelessWidget {
  const SettingsOptionChips({
    super.key,
    required this.icon,
    required this.title,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final List<({T value, String label, IconData? icon})> options;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: c.surfaceHigh,
                  borderRadius: BorderRadius.circular(
                    HStreamTokens.radiusButton,
                  ),
                  border: Border.all(color: c.border, width: 1),
                ),
                child: Icon(icon, size: 18, color: c.text),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: text.bodyLarge?.copyWith(
                        color: c.text,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: text.bodySmall?.copyWith(color: c.muted),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in options)
                HStreamChip(
                  label: option.label,
                  icon: option.icon,
                  selected: option.value == selected,
                  onTap: () {
                    if (option.value != selected) onSelected(option.value);
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}
