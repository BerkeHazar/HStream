import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/enums.dart';
import '../../../core/motion/hstream_motion.dart';
import '../../../core/theme/hstream_colors.dart';
import '../../../core/theme/hstream_theme.dart';
import '../../../core/widgets/hstream_common.dart';
import '../../../core/widgets/hstream_focus_card.dart';
import '../../../core/widgets/hstream_text_field.dart';
import '../../../core/widgets/hstream_page_header.dart';
import '../../../l10n/gen/app_localizations.dart';
import 'pin_prompt_dialog.dart';
import 'settings_widgets.dart';

/// Ebeveyn denetimi: 4 haneli PIN oluşturma, değiştirme, kaldırma ve
/// kategori kilitleme. PIN yalnızca tuzlu özet olarak saklanır.
class ParentalScreen extends ConsumerStatefulWidget {
  const ParentalScreen({super.key});

  @override
  ConsumerState<ParentalScreen> createState() => _ParentalScreenState();
}

class _ParentalScreenState extends ConsumerState<ParentalScreen> {
  bool _verified = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_verify()));
  }

  /// PIN varsa ekran açılırken doğrular; vazgeçilirse ekran kapanır.
  Future<void> _verify() async {
    final profileId = ref.read(activeProfileIdProvider);
    if (profileId == null) {
      if (mounted) setState(() => _verified = true);
      return;
    }
    final hasPin = ref.read(appPreferencesProvider).hasPin(profileId);
    if (!hasPin) {
      if (mounted) setState(() => _verified = true);
      return;
    }
    final l = AppLocalizations.of(context);
    final ok = await showPinPromptDialog(
      context,
      profileId: profileId,
      title: l.parentalEnterPin,
    );
    if (!mounted) return;
    if (ok) {
      setState(() => _verified = true);
    } else {
      Navigator.of(context).maybePop();
    }
  }

  Future<String?> _askPin({required String title}) {
    return showDialog<String>(
      context: context,
      barrierColor: hstreamBarrierColor(context),
      barrierDismissible: false,
      builder: (dialogContext) => _PinDialog(title: title),
    );
  }

  Future<void> _createOrChangePin({required bool change}) async {
    final profileId = ref.read(activeProfileIdProvider);
    if (profileId == null) return;
    final l = AppLocalizations.of(context);
    final prefs = ref.read(appPreferencesProvider);
    if (change) {
      final ok = await showPinPromptDialog(
        context,
        profileId: profileId,
        title: l.parentalEnterPin,
      );
      if (!ok || !mounted) return;
    }
    final first = await _askPin(
      title: change ? l.parentalChangePin : l.parentalCreatePin,
    );
    if (first == null || !mounted) return;
    final second = await _askPin(title: l.parentalConfirmPin);
    if (second == null || !mounted) return;
    if (first != second) {
      showHStreamSnack(context, l.parentalPinMismatch);
      return;
    }
    await prefs.setPin(profileId, first);
    ref.read(pinRevisionProvider.notifier).bump();
    if (!mounted) return;
    showHStreamSnack(context, change ? l.parentalPinChanged : l.parentalPinSet);
  }

  Future<void> _removePin() async {
    final profileId = ref.read(activeProfileIdProvider);
    if (profileId == null) return;
    final l = AppLocalizations.of(context);
    final prefs = ref.read(appPreferencesProvider);
    final confirmed = await showHStreamConfirmDialog(
      context,
      title: l.removePinConfirm,
      message: l.removePinConfirmMessage,
      confirmLabel: l.remove,
      cancelLabel: l.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final ok = await showPinPromptDialog(
      context,
      profileId: profileId,
      title: l.parentalEnterPin,
    );
    if (!ok || !mounted) return;
    await prefs.clearPin(profileId);
    await ref.read(catalogRepositoryProvider).clearLocks(profileId);
    ref.read(parentalUnlockedProvider.notifier).relock();
    ref.read(pinRevisionProvider.notifier).bump();
    if (!mounted) return;
    showHStreamSnack(context, l.parentalPinRemoved);
  }

  Future<void> _toggleLock(int categoryId, bool locked) async {
    final profileId = ref.read(activeProfileIdProvider);
    if (profileId == null) return;
    await ref
        .read(catalogRepositoryProvider)
        .setCategoryLocked(profileId, categoryId, locked);
    if (locked) {
      // Kilitleme sonrası oturum açmaları sıfırla.
      ref.read(parentalUnlockedProvider.notifier).relock();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.hstreamColors;
    final text = Theme.of(context).textTheme;
    final profileId = ref.watch(activeProfileIdProvider);
    final hasPin = ref.watch(hasPinProvider);

    final Widget body;
    if (profileId == null) {
      body = const Center(child: HStreamLoadingView());
    } else if (hasPin && !_verified) {
      body = const Center(child: HStreamLoadingView());
    } else {
      final lockedIds =
          ref.watch(lockedCategoryIdsStreamProvider(profileId)).value ??
          const <int>{};
      final sessionUnlocked = ref.watch(parentalUnlockedProvider);
      body = SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!hasPin) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: BorderRadius.circular(
                        HStreamTokens.radiusCard,
                      ),
                      border: Border.all(color: c.border, width: 1),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Symbols.lock_rounded,
                              color: c.accent,
                              size: 22,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                l.parentalCreatePin,
                                style: text.titleMedium,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          l.parentalIntro,
                          style: text.bodyMedium?.copyWith(
                            color: c.muted,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 16),
                        HStreamButton(
                          label: l.parentalCreatePin,
                          icon: Symbols.pin_rounded,
                          onPressed: () =>
                              unawaited(_createOrChangePin(change: false)),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: BorderRadius.circular(
                        HStreamTokens.radiusCard,
                      ),
                      border: Border.all(color: c.border, width: 1),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Symbols.lock_rounded,
                              color: c.accent,
                              size: 22,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                l.parentalTitle,
                                style: text.titleMedium,
                              ),
                            ),
                            HStreamTag(l.active),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          l.parentalIntro,
                          style: text.bodyMedium?.copyWith(
                            color: c.muted,
                            height: 1.45,
                          ),
                        ),
                        if (sessionUnlocked.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            l.parentalUnlockedNote,
                            style: text.bodySmall?.copyWith(color: c.muted),
                          ),
                        ],
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            HStreamButton(
                              label: l.parentalChangePin,
                              icon: Symbols.password_rounded,
                              onPressed: () =>
                                  unawaited(_createOrChangePin(change: true)),
                            ),
                            HStreamButton(
                              label: l.parentalRemovePin,
                              icon: Symbols.lock_open_rounded,
                              variant: HStreamButtonVariant.secondary,
                              onPressed: () => unawaited(_removePin()),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.parentalLockCategories, style: text.titleMedium),
                        const SizedBox(height: 4),
                        Text(
                          l.parentalLockCategoriesDesc,
                          style: text.bodySmall?.copyWith(color: c.muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  _CategoryKindBlock(
                    profileId: profileId,
                    kind: CategoryKind.live,
                    label: l.parentalCategoryKindLive,
                    lockedIds: lockedIds,
                    onToggle: (id, locked) =>
                        unawaited(_toggleLock(id, locked)),
                  ),
                  _CategoryKindBlock(
                    profileId: profileId,
                    kind: CategoryKind.movie,
                    label: l.parentalCategoryKindMovies,
                    lockedIds: lockedIds,
                    onToggle: (id, locked) =>
                        unawaited(_toggleLock(id, locked)),
                  ),
                  _CategoryKindBlock(
                    profileId: profileId,
                    kind: CategoryKind.series,
                    label: l.parentalCategoryKindSeries,
                    lockedIds: lockedIds,
                    onToggle: (id, locked) =>
                        unawaited(_toggleLock(id, locked)),
                  ),
                  _NoCategoriesHint(profileId: profileId),
                ],
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HStreamPageHeader(
              title: l.parentalTitle,
              showBack: true,
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

/// Tek içerik türündeki kategorileri kilit anahtarlarıyla listeler.
class _CategoryKindBlock extends ConsumerWidget {
  const _CategoryKindBlock({
    required this.profileId,
    required this.kind,
    required this.label,
    required this.lockedIds,
    required this.onToggle,
  });

  final int profileId;
  final CategoryKind kind;
  final String label;
  final Set<int> lockedIds;
  final void Function(int categoryId, bool locked) onToggle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.hstreamColors;
    final text = Theme.of(context).textTheme;
    final categories =
        ref
            .watch(
              allCategoriesStreamProvider((profileId: profileId, kind: kind)),
            )
            .value ??
        const <Category>[];
    if (categories.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
            child: Text(
              label,
              style: text.titleSmall?.copyWith(color: c.muted),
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
                for (var i = 0; i < categories.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: c.border),
                  SettingsSwitchTile(
                    icon: lockedIds.contains(categories[i].id)
                        ? Symbols.lock_rounded
                        : Symbols.lock_open_rounded,
                    title: categories[i].name,
                    value: lockedIds.contains(categories[i].id),
                    onChanged: (value) => onToggle(categories[i].id, value),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Hiç kategori yoksa gösterilen ipucu.
class _NoCategoriesHint extends ConsumerWidget {
  const _NoCategoriesHint({required this.profileId});

  final int profileId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.hstreamColors;
    var total = 0;
    for (final kind in CategoryKind.values) {
      total +=
          ref
              .watch(
                allCategoriesStreamProvider((profileId: profileId, kind: kind)),
              )
              .value
              ?.length ??
          0;
    }
    if (total > 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        l.parentalNoCategories,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: c.muted),
      ),
    );
  }
}

/// 4 haneli PIN girişi isteyen pencere; onaylanınca PIN'i döner.
class _PinDialog extends StatefulWidget {
  const _PinDialog({required this.title});

  final String title;

  @override
  State<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends State<_PinDialog> {
  final TextEditingController _controller = TextEditingController();
  final HStreamInputFocusNode _focus = HStreamInputFocusNode(
    debugLabel: 'new-pin',
  );
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _submit() {
    final l = AppLocalizations.of(context);
    final pin = _controller.text.trim();
    if (pin.length != 4) {
      setState(() => _error = l.parentalPinInvalid);
      _focus.requestFocus();
      return;
    }
    Navigator.of(context).pop(pin);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return AlertDialog(
      scrollable: true,
      titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
      contentPadding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
      actionsPadding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
      backgroundColor: c.surface,
      surfaceTintColor: hstreamTransparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(HStreamTokens.radiusCard),
        side: BorderSide(color: c.border, width: 1),
      ),
      title: Row(
        children: [
          Icon(Symbols.lock_rounded, size: 22, color: c.accent),
          const SizedBox(width: 10),
          Expanded(child: Text(widget.title, style: text.titleLarge)),
        ],
      ),
      content: SizedBox(
        width: 300,
        child: HStreamTextField(
          controller: _controller,
          focusNode: _focus,
          autofocus: true,
          obscureText: true,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          maxLength: 4,
          style: hstreamMonoStyle(
            context,
            fontSize: 24,
            color: c.text,
            fontWeight: FontWeight.w600,
          ),
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(4),
          ],
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          onSubmitted: (_) => _submit(),
          decoration: InputDecoration(
            counterText: '',
            hintText: '••••',
            errorText: _error,
          ),
        ),
      ),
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
                label: l.pinContinue,
                expand: true,
                onPressed: _submit,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
