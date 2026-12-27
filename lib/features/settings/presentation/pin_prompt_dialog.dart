import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/motion/hstream_motion.dart';
import '../../../core/theme/hstream_colors.dart';
import '../../../core/theme/hstream_theme.dart';
import '../../../core/widgets/hstream_common.dart';
import '../../../core/widgets/hstream_focus_card.dart';
import '../../../core/widgets/hstream_text_field.dart';
import '../../../l10n/gen/app_localizations.dart';

/// Profil başına PIN deneme durumu (uygulama oturumu boyunca korunur).
class _PinAttempts {
  int failures = 0;
  DateTime? lockedUntil;
}

final Map<int, _PinAttempts> _attemptsByProfile = {};

const int _maxPinFailures = 5;
const Duration _pinLockDuration = Duration(seconds: 30);

/// PIN doğrulama penceresi. PIN doğruysa `true` döner.
///
/// 5 hatalı denemeden sonra 30 saniye kilit uygular; sayaç profil başına
/// oturum boyunca korunur.
Future<bool> showPinPromptDialog(
  BuildContext context, {
  required int profileId,
  String? title,
  String? subtitle,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierColor: hstreamBarrierColor(context),
    builder: (dialogContext) => _PinPromptDialog(
      profileId: profileId,
      title: title,
      subtitle: subtitle,
    ),
  );
  return result ?? false;
}

class _PinPromptDialog extends ConsumerStatefulWidget {
  const _PinPromptDialog({required this.profileId, this.title, this.subtitle});

  final int profileId;
  final String? title;
  final String? subtitle;

  @override
  ConsumerState<_PinPromptDialog> createState() => _PinPromptDialogState();
}

class _PinPromptDialogState extends ConsumerState<_PinPromptDialog> {
  final TextEditingController _controller = TextEditingController();
  final HStreamInputFocusNode _focus = HStreamInputFocusNode(
    debugLabel: 'pin-field',
  );
  String? _error;
  Timer? _ticker;
  int _remainingSeconds = 0;

  _PinAttempts get _attempts =>
      _attemptsByProfile.putIfAbsent(widget.profileId, _PinAttempts.new);

  bool get _locked => _remainingSeconds > 0;

  @override
  void initState() {
    super.initState();
    _syncLock();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _syncLock() {
    final until = _attempts.lockedUntil;
    if (until == null) {
      _remainingSeconds = 0;
      return;
    }
    final remaining = until.difference(DateTime.now()).inSeconds;
    if (remaining <= 0) {
      _attempts.lockedUntil = null;
      _attempts.failures = 0;
      _remainingSeconds = 0;
      _ticker?.cancel();
      _ticker = null;
      return;
    }
    _remainingSeconds = remaining;
    _ticker ??= Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _syncLock();
        if (!_locked && _error != null) _error = null;
      });
    });
  }

  void _submit() {
    if (_locked) return;
    final l = AppLocalizations.of(context);
    final pin = _controller.text.trim();
    if (pin.length != 4) {
      setState(() => _error = l.parentalPinInvalid);
      return;
    }
    final prefs = ref.read(appPreferencesProvider);
    if (prefs.verifyPin(widget.profileId, pin)) {
      _attempts.failures = 0;
      _attempts.lockedUntil = null;
      Navigator.of(context).pop(true);
      return;
    }
    _attempts.failures++;
    if (_attempts.failures >= _maxPinFailures) {
      _attempts.lockedUntil = DateTime.now().add(_pinLockDuration);
      _attempts.failures = 0;
      _controller.clear();
      _ticker?.cancel();
      _ticker = null;
      setState(() {
        _error = l.parentalPinTooMany;
        _syncLock();
      });
      return;
    }
    _controller.clear();
    setState(() => _error = l.parentalPinWrong);
    _focus.requestFocus();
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
        borderRadius: BorderRadius.circular(HStreamTokens.radiusSheet),
        side: BorderSide(color: c.border, width: 1),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(Symbols.lock_rounded, size: 22, color: c.accent),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.title ?? l.parentalEnterPin,
                  style: text.titleLarge,
                ),
              ),
            ],
          ),
          if (widget.subtitle != null && widget.subtitle!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              widget.subtitle!,
              style: text.bodyMedium?.copyWith(color: c.muted),
            ),
          ],
        ],
      ),
      content: SizedBox(
        width: 300,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HStreamTextField(
              controller: _controller,
              focusNode: _focus,
              autofocus: true,
              enabled: !_locked,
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
            if (_locked) ...[
              const SizedBox(height: 8),
              Text(
                '${l.parentalPinTooMany} (${_remainingSeconds}s)',
                textAlign: TextAlign.center,
                style: text.bodySmall?.copyWith(color: c.muted),
              ),
            ],
          ],
        ),
      ),
      actions: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Expanded(
              child: HStreamButton(
                label: l.cancel,
                variant: HStreamButtonVariant.secondary,
                expand: true,
                onPressed: () => Navigator.of(context).pop(false),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: HStreamButton(
                label: l.pinContinue,
                expand: true,
                onPressed: _locked ? null : _submit,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
