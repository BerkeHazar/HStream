import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../core/motion/hstream_motion.dart';
import '../../../../core/theme/hstream_colors.dart';
import '../../../../core/widgets/hstream_common.dart';
import '../../../../core/widgets/hstream_focus_card.dart';
import '../../../../l10n/gen/app_localizations.dart';

/// Aktif profili değiştirmek için alt sayfa açar.
Future<void> showProfileSwitcher(BuildContext pageContext, WidgetRef pageRef) {
  return showModalBottomSheet<void>(
    context: pageContext,
    isScrollControlled: true,
    constraints: const BoxConstraints(maxWidth: 520),
    barrierColor: hstreamBarrierColor(pageContext),
    builder: (sheetContext) {
      final c = sheetContext.hstreamColors;
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          child: Material(
            color: c.surface,
            borderRadius: BorderRadius.circular(HStreamTokens.radiusSheet),
            clipBehavior: Clip.antiAlias,
            child: _ProfileSwitcherSheet(
              pageContext: pageContext,
              pageRef: pageRef,
            ),
          ),
        ),
      );
    },
  );
}

class _ProfileSwitcherSheet extends ConsumerWidget {
  const _ProfileSwitcherSheet({
    required this.pageContext,
    required this.pageRef,
  });

  final BuildContext pageContext;
  final WidgetRef pageRef;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.hstreamColors;
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final profiles = ref.watch(profilesProvider).value ?? const [];
    final activeId = ref.watch(activeProfileIdProvider);
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.8,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 8, 6),
            child: Row(
              children: [
                Expanded(child: Text(l.switchProfile, style: text.titleLarge)),
                HStreamIconButton(
                  icon: Symbols.close_rounded,
                  tooltip: l.close,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              itemCount: profiles.length,
              separatorBuilder: (_, _) => const SizedBox(height: 6),
              itemBuilder: (itemContext, index) {
                final profile = profiles[index];
                final selected = profile.id == activeId;
                return HStreamFocusCard(
                  onTap: () {
                    Navigator.of(context).pop();
                    if (profile.id == activeId) return;
                    unawaited(() async {
                      await pageRef
                          .read(activeProfileIdProvider.notifier)
                          .select(profile.id);
                      pageRef.read(parentalUnlockedProvider.notifier).relock();
                      if (pageContext.mounted) {
                        showHStreamSnack(
                          pageContext,
                          l.profileSwitched(profile.name),
                        );
                      }
                    }());
                  },
                  autofocus: selected,
                  selected: selected,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  backgroundColor: selected ? c.surfaceHigh : c.surface,
                  normalBorderColor: selected ? c.accent : c.border,
                  child: Row(
                    children: [
                      Icon(
                        Symbols.person_rounded,
                        size: 22,
                        color: selected ? c.accent : c.muted,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          profile.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodyLarge?.copyWith(
                            color: c.text,
                            fontWeight: selected
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                      if (selected)
                        Icon(Symbols.check_rounded, size: 20, color: c.accent),
                    ],
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: HStreamButton(
              label: l.manageProfiles,
              icon: Symbols.people_rounded,
              variant: HStreamButtonVariant.secondary,
              expand: true,
              onPressed: () {
                Navigator.of(context).pop();
                unawaited(pageContext.push('/settings/profiles'));
              },
            ),
          ),
        ],
      ),
    );
  }
}
