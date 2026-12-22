import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/database/app_database.dart';
import '../../../core/motion/hstream_motion.dart';
import '../../../core/theme/hstream_colors.dart';
import '../../../core/theme/hstream_theme.dart';
import '../../../core/widgets/hstream_common.dart';
import '../../../core/widgets/hstream_focus_card.dart';
import '../../../core/widgets/hstream_text_field.dart';
import '../../../core/widgets/hstream_page_header.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../downloads/presentation/downloads_providers.dart';

/// Profil yönetimi: ekleme, yeniden adlandırma, silme ve profil değiştirme.
class ProfilesScreen extends ConsumerWidget {
  const ProfilesScreen({super.key});

  Future<String?> _askName(
    BuildContext context, {
    required String title,
    required String confirmLabel,
    String initial = '',
  }) {
    return showDialog<String>(
      context: context,
      barrierColor: hstreamBarrierColor(context),
      builder: (dialogContext) => _NameDialog(
        title: title,
        confirmLabel: confirmLabel,
        initial: initial,
      ),
    );
  }

  Future<void> _addProfile(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l,
  ) async {
    final name = await _askName(
      context,
      title: l.addProfile,
      confirmLabel: l.add,
    );
    if (name == null || name.trim().isEmpty) return;
    await ref.read(databaseProvider).profileDao.create(name.trim());
  }

  Future<void> _renameProfile(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l,
    Profile profile,
  ) async {
    final name = await _askName(
      context,
      title: l.renameProfile,
      confirmLabel: l.save,
      initial: profile.name,
    );
    if (name == null || name.trim().isEmpty) return;
    await ref.read(databaseProvider).profileDao.rename(profile.id, name.trim());
    if (!context.mounted) return;
    showHStreamSnack(context, l.sourceRefreshed(name.trim()));
  }

  Future<void> _deleteProfile(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l,
    Profile profile,
    List<Profile> profiles,
  ) async {
    if (profiles.length <= 1) {
      showHStreamSnack(context, l.lastProfileHint);
      return;
    }
    final ok = await showHStreamConfirmDialog(
      context,
      title: l.deleteProfileConfirm(profile.name),
      message: l.deleteProfileConfirmMessage,
      confirmLabel: l.delete,
      cancelLabel: l.cancel,
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    final prefs = ref.read(appPreferencesProvider);
    final wasActive = ref.read(activeProfileIdProvider) == profile.id;
    final db = ref.read(databaseProvider);
    await prefs.clearPin(profile.id);
    // Profilin indirmelerini dosyalarıyla birlikte kaldır.
    final downloads = await db.downloadDao.getByProfile(profile.id);
    final downloadsService = ref.read(downloadServiceProvider);
    for (final entry in downloads) {
      await downloadsService.delete(profile.id, entry.mediaId);
    }
    // Kaynakları, giriş bilgilerini ve yerel M3U kopyalarını kaldır.
    final sources = await db.sourceDao.getByProfile(profile.id);
    final sync = ref.read(syncServiceProvider);
    for (final source in sources) {
      await sync.deleteSource(source.id);
    }
    await db.profileDao.deleteProfile(profile.id);
    ref.read(pinRevisionProvider.notifier).bump();
    ref.read(parentalUnlockedProvider.notifier).relock();
    if (wasActive) {
      final remaining = await db.profileDao.getAll();
      if (remaining.isNotEmpty) {
        await ref
            .read(activeProfileIdProvider.notifier)
            .select(remaining.first.id);
      }
    }
  }

  Future<void> _switch(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l,
    Profile profile,
  ) async {
    if (ref.read(activeProfileIdProvider) == profile.id) return;
    await ref.read(activeProfileIdProvider.notifier).select(profile.id);
    ref.read(parentalUnlockedProvider.notifier).relock();
    if (!context.mounted) return;
    showHStreamSnack(context, l.profileSwitched(profile.name));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.hstreamColors;
    final profilesAsync = ref.watch(profilesProvider);
    final profiles = profilesAsync.value ?? const <Profile>[];
    final activeId = ref.watch(activeProfileIdProvider);
    ref.watch(pinRevisionProvider);
    final prefs = ref.watch(appPreferencesProvider);

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HStreamPageHeader(
              title: l.profilesTitle,
              showBack: true,
              onBack: () => Navigator.of(context).maybePop(),
              actions: [
                HStreamIconButton(
                  icon: Icons.add,
                  tooltip: l.addProfile,
                  filled: true,
                  onPressed: () => unawaited(_addProfile(context, ref, l)),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                l.profilesDesc,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: c.muted),
              ),
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: profilesAsync.hasValue
                      ? ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                          itemCount: profiles.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final profile = profiles[index];
                            final isActive = profile.id == activeId;
                            final isLast = profiles.length <= 1;
                            return RepaintBoundary(
                              child: _ProfileCard(
                                profile: profile,
                                isActive: isActive,
                                hasPin: prefs.hasPin(profile.id),
                                onSwitch: isActive
                                    ? null
                                    : () => unawaited(
                                        _switch(context, ref, l, profile),
                                      ),
                                onRename: () => unawaited(
                                  _renameProfile(context, ref, l, profile),
                                ),
                                onDelete: isLast
                                    ? null
                                    : () => unawaited(
                                        _deleteProfile(
                                          context,
                                          ref,
                                          l,
                                          profile,
                                          profiles,
                                        ),
                                      ),
                              ),
                            );
                          },
                        )
                      : const Center(child: HStreamLoadingView()),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.profile,
    required this.isActive,
    required this.hasPin,
    required this.onSwitch,
    required this.onRename,
    required this.onDelete,
  });

  final Profile profile;
  final bool isActive;
  final bool hasPin;
  final VoidCallback? onSwitch;
  final VoidCallback onRename;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(HStreamTokens.radiusCard),
        border: Border.all(
          color: isActive ? c.accent.withValues(alpha: 0.6) : c.border,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: c.surfaceHigh,
                  borderRadius: BorderRadius.circular(
                    HStreamTokens.radiusButton,
                  ),
                  border: Border.all(color: c.border, width: 1),
                ),
                child: Icon(
                  isActive ? Icons.person : Icons.person_outline,
                  size: 20,
                  color: isActive ? c.accent : c.text,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        if (isActive) HStreamTag(l.active),
                        if (hasPin) HStreamTag(l.parentalSection),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (!isActive)
                HStreamButton(
                  label: l.switchProfile,
                  icon: Icons.check_circle_outline,
                  onPressed: onSwitch,
                ),
              HStreamButton(
                label: l.renameProfile,
                icon: Icons.edit_outlined,
                variant: HStreamButtonVariant.secondary,
                onPressed: onRename,
              ),
              HStreamButton(
                label: l.delete,
                icon: Icons.delete_outline,
                variant: HStreamButtonVariant.secondary,
                onPressed: onDelete,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Profil adı soran küçük pencere. Boş ad kabul edilmez.
class _NameDialog extends StatefulWidget {
  const _NameDialog({
    required this.title,
    required this.confirmLabel,
    this.initial = '',
  });

  final String title;
  final String confirmLabel;
  final String initial;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.isEmpty) {
      setState(() => _error = AppLocalizations.of(context).profileNameRequired);
      return;
    }
    Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    final l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 320,
        child: HStreamTextField(
          controller: _controller,
          autofocus: true,
          maxLength: 60,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(),
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          decoration: InputDecoration(
            labelText: l.profileNameLabel,
            errorText: _error,
            counterText: '',
          ),
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      actions: [
        Row(
          children: [
            Expanded(
              child: HStreamButton(
                label: l.cancel,
                variant: HStreamButtonVariant.secondary,
                expand: true,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: HStreamButton(
                label: widget.confirmLabel,
                expand: true,
                onPressed: _submit,
              ),
            ),
          ],
        ),
      ],
      backgroundColor: c.surface,
      surfaceTintColor: hstreamTransparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(HStreamTokens.radiusCard),
        side: BorderSide(color: c.border, width: 1),
      ),
    );
  }
}
