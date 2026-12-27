import 'dart:async';
import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../app/providers.dart';
import '../../../core/database/enums.dart';
import '../../../core/motion/hstream_motion.dart';
import '../../../core/theme/hstream_colors.dart';
import '../../../core/theme/hstream_theme.dart';
import '../../../core/widgets/hstream_common.dart';
import '../../../core/widgets/hstream_focus_card.dart';
import '../../../core/widgets/hstream_text_field.dart';
import '../../../core/widgets/hstream_logo.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../sources/data/source_sync_service.dart';

/// Kaynak ekleme sihirbazı.
///
/// İlk açılışta ([onboarding] true) karşılama ekranıyla başlar; Ayarlar'dan
/// gelindiğinde karşılama atlanır. Adımlar kaynak türüne göre değişir:
/// - Xtream: tür → ad → sunucu → kullanıcı adı → şifre
/// - M3U bağlantısı: tür → ad → bağlantı
/// - Yerel M3U: tür → ad → dosya
enum _WizardStep {
  welcome,
  kind,
  name,
  server,
  username,
  password,
  m3uLink,
  m3uFile,
  syncing,
  result,
}

class SourceWizardScreen extends ConsumerStatefulWidget {
  const SourceWizardScreen({super.key, this.onboarding = false});

  final bool onboarding;

  @override
  ConsumerState<SourceWizardScreen> createState() => _SourceWizardScreenState();
}

class _SourceWizardScreenState extends ConsumerState<SourceWizardScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _serverController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _linkController = TextEditingController();

  late _WizardStep _step;

  /// Kullanıcı seçene dek boş kalır; hiçbir tür baştan seçili görünmez.
  SourceKind? _kind;
  String? _pickedPath;
  String? _pickedName;
  bool _obscurePassword = true;

  SyncCancelToken? _cancelToken;
  SyncStage _stage = SyncStage.connecting;
  double _fraction = 0;
  SyncSummary? _summary;
  SourceSyncException? _error;

  @override
  void initState() {
    super.initState();
    _step = widget.onboarding ? _WizardStep.welcome : _WizardStep.kind;
    for (final controller in _controllers) {
      controller.addListener(_onFieldChanged);
    }
  }

  List<TextEditingController> get _controllers => [
    _nameController,
    _serverController,
    _usernameController,
    _passwordController,
    _linkController,
  ];

  void _onFieldChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Akış
  // ---------------------------------------------------------------------------

  List<_WizardStep> get _inputSteps {
    final kind = _kind;
    final kindSteps = switch (kind) {
      SourceKind.xtream => const [
        _WizardStep.kind,
        _WizardStep.name,
        _WizardStep.server,
        _WizardStep.username,
        _WizardStep.password,
      ],
      SourceKind.m3uUrl => const [
        _WizardStep.kind,
        _WizardStep.name,
        _WizardStep.m3uLink,
      ],
      SourceKind.m3uFile => const [
        _WizardStep.kind,
        _WizardStep.name,
        _WizardStep.m3uFile,
      ],
      null => const [_WizardStep.kind],
    };
    return [if (widget.onboarding) _WizardStep.welcome, ...kindSteps];
  }

  _WizardStep get _lastInputStep {
    final steps = _inputSteps;
    return steps.isEmpty ? _WizardStep.kind : steps.last;
  }

  double get _progress {
    if (_step == _WizardStep.syncing) {
      return _fraction.clamp(0.05, 1.0);
    }
    if (_step == _WizardStep.result) return 1;
    final steps = _inputSteps;
    final index = steps.indexOf(_step);
    if (index < 0) return 0;
    return (index + 1) / steps.length;
  }

  bool _isHttpUrl(String raw) {
    final value = raw.trim();
    if (!(value.startsWith('http://') || value.startsWith('https://'))) {
      return false;
    }
    final uri = Uri.tryParse(value);
    return uri != null && uri.host.isNotEmpty;
  }

  bool get _canGoNext {
    switch (_step) {
      case _WizardStep.welcome:
        return true;
      case _WizardStep.kind:
        return _kind != null;
      case _WizardStep.name:
        final v = _nameController.text.trim();
        return v.isNotEmpty && v.length <= 80;
      case _WizardStep.server:
        return _isHttpUrl(_serverController.text);
      case _WizardStep.username:
        return _usernameController.text.trim().isNotEmpty;
      case _WizardStep.password:
        return _passwordController.text.isNotEmpty;
      case _WizardStep.m3uLink:
        return _isHttpUrl(_linkController.text);
      case _WizardStep.m3uFile:
        return _pickedPath != null;
      case _WizardStep.syncing:
      case _WizardStep.result:
        return false;
    }
  }

  bool _isSubmitStep(_WizardStep step) =>
      step == _WizardStep.password ||
      step == _WizardStep.m3uLink ||
      step == _WizardStep.m3uFile;

  void _handlePrimary() {
    FocusManager.instance.primaryFocus?.unfocus();
    // Gönderim adımları kendi doğrulamasını yapar; diğer adımlarda klavyeden
    // gelen "İleri" geçersiz girdiyle ilerlememeli.
    if (!_isSubmitStep(_step) && !_canGoNext) return;
    if (_step == _WizardStep.welcome) {
      setState(() => _step = _WizardStep.kind);
      return;
    }
    if (_step == _WizardStep.kind) {
      if (_kind == null) return;
      setState(() => _step = _WizardStep.name);
      return;
    }
    if (_step == _WizardStep.name) {
      final kind = _kind;
      if (kind == null) return;
      setState(() {
        _step = switch (kind) {
          SourceKind.xtream => _WizardStep.server,
          SourceKind.m3uUrl => _WizardStep.m3uLink,
          SourceKind.m3uFile => _WizardStep.m3uFile,
        };
      });
      return;
    }
    if (_step == _WizardStep.server) {
      setState(() => _step = _WizardStep.username);
      return;
    }
    if (_step == _WizardStep.username) {
      setState(() => _step = _WizardStep.password);
      return;
    }
    if (_isSubmitStep(_step)) {
      unawaited(_submit());
    }
  }

  bool get _canGoBack {
    if (_step == _WizardStep.syncing || _step == _WizardStep.result) {
      return false;
    }
    if (_step == _WizardStep.welcome) return false;
    return true;
  }

  void _handleBack() {
    FocusManager.instance.primaryFocus?.unfocus();
    switch (_step) {
      case _WizardStep.kind:
        if (widget.onboarding) {
          setState(() => _step = _WizardStep.welcome);
        } else {
          Navigator.of(context).maybePop();
        }
      case _WizardStep.name:
        setState(() => _step = _WizardStep.kind);
      case _WizardStep.server:
      case _WizardStep.m3uLink:
      case _WizardStep.m3uFile:
        setState(() => _step = _WizardStep.name);
      case _WizardStep.username:
        setState(() => _step = _WizardStep.server);
      case _WizardStep.password:
        setState(() => _step = _WizardStep.username);
      case _WizardStep.welcome:
      case _WizardStep.syncing:
      case _WizardStep.result:
        break;
    }
  }

  // ---------------------------------------------------------------------------
  // Dosya seçimi
  // ---------------------------------------------------------------------------

  Future<void> _pickFile() async {
    final l = AppLocalizations.of(context);
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['m3u', 'm3u8', 'txt'],
      );
      if (file == null) return;
      final path = file.path;
      if (path == null || path.isEmpty) {
        if (mounted) showHStreamSnack(context, l.filePickError);
        return;
      }
      if (!mounted) return;
      setState(() {
        _pickedPath = path;
        _pickedName = file.name;
      });
    } catch (_) {
      if (mounted) showHStreamSnack(context, l.filePickError);
    }
  }

  // ---------------------------------------------------------------------------
  // Senkronizasyon
  // ---------------------------------------------------------------------------

  Future<void> _submit() async {
    final kind = _kind;
    if (kind == null) return;
    if (!_canGoNext && _step != _WizardStep.result) return;
    final profileId = ref.read(activeProfileIdProvider);
    if (profileId == null) return;
    final token = SyncCancelToken();
    _cancelToken = token;
    setState(() {
      _step = _WizardStep.syncing;
      _stage = SyncStage.connecting;
      _fraction = 0.03;
      _error = null;
      _summary = null;
    });
    try {
      var url = switch (kind) {
        SourceKind.xtream => _serverController.text.trim(),
        SourceKind.m3uUrl => _linkController.text.trim(),
        SourceKind.m3uFile => _pickedPath ?? '',
      };
      if (kind == SourceKind.m3uFile) {
        final docs = await getApplicationDocumentsDirectory();
        url = await const LocalPlaylistImporter().importFile(url, docs.path);
      }
      token.throwIfCancelled();
      final input = SourceInput(
        profileId: profileId,
        name: _nameController.text.trim(),
        kind: kind,
        url: url,
        username: kind == SourceKind.xtream
            ? _usernameController.text.trim()
            : null,
        password: kind == SourceKind.xtream ? _passwordController.text : null,
      );
      final summary = await ref
          .read(syncServiceProvider)
          .createAndSync(
            input,
            cancelToken: token,
            onProgress: (progress) {
              if (!mounted) return;
              setState(() {
                _stage = progress.stage;
                _fraction = progress.fraction ?? _fraction;
              });
            },
          );
      if (!mounted) return;
      setState(() {
        _summary = summary;
        _stage = SyncStage.done;
        _fraction = 1;
        _step = _WizardStep.result;
      });
    } on SourceSyncException catch (error) {
      if (!mounted) return;
      if (error.kind == SyncErrorKind.cancelled || token.isCancelled) {
        setState(() => _step = _lastInputStep);
        return;
      }
      setState(() {
        _error = error;
        _step = _WizardStep.result;
        _summary = null;
      });
    } catch (error) {
      if (!mounted) return;
      if (token.isCancelled) {
        setState(() => _step = _lastInputStep);
        return;
      }
      setState(() {
        _error = SourceSyncException(
          SyncErrorKind.unknown,
          error.toString(),
          error,
        );
        _step = _WizardStep.result;
        _summary = null;
      });
    }
  }

  void _cancelSync() {
    _cancelToken?.cancel();
  }

  Future<void> _finish() async {
    await ref.read(appPreferencesProvider).markOnboardingDone();
    if (!mounted) return;
    if (widget.onboarding) {
      context.go('/home');
    } else {
      Navigator.of(context).pop();
    }
  }

  void _backToEdit() {
    setState(() {
      _error = null;
      _step = _lastInputStep;
    });
  }

  // ---------------------------------------------------------------------------
  // Görünüm
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    final l = AppLocalizations.of(context);
    final size = MediaQuery.sizeOf(context);
    final tablet = size.shortestSide >= 600;
    // Gerçek TV kontrolü yerel kanaldan gelir; yatay büyük tablet TV
    // sanılmaz ve klavye kendiliğinden açılmaz.
    final isTv = ref.watch(isTvDeviceProvider);
    final reduceMotion = HStreamMotion.reduced(context);
    final motion = HStreamMotion.of(context, HStreamMotion.standard);

    final body = AnimatedSwitcher(
      duration: reduceMotion ? Duration.zero : motion,
      switchInCurve: HStreamMotion.curve,
      switchOutCurve: HStreamMotion.curve,
      transitionBuilder: (child, animation) =>
          FadeTransition(opacity: animation, child: child),
      child: KeyedSubtree(
        key: ValueKey(_step),
        child: _buildStepBody(l, c, isTv: isTv),
      ),
    );

    final header = _buildHeader(l, c);
    final footer = _buildFooter(l, isTv: isTv);

    // Telefon ve tablet aynı çerçeveli kartı kullanır; yalnızca dış boşluk ve
    // iç dolgu cihaz boyuna göre biraz değişir.
    final Widget content = LayoutBuilder(
      builder: (context, constraints) {
        final edge = tablet ? 24.0 : 16.0;
        final vPad = tablet ? 24.0 : 12.0;
        final available = constraints.maxHeight - vPad * 2;
        // Çok kısa alanda (yatay telefon + klavye) kart en az 320 px kalır;
        // dıştaki kaydırma sayesinde alt kısım erişilebilir olur.
        final height = math.min(math.max(available, 320.0), 760.0);
        final hPad = tablet ? 32.0 : 22.0;
        final topPad = tablet ? 24.0 : 18.0;
        final bottomPad = tablet ? 30.0 : 20.0;
        final Widget card = Center(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: edge, vertical: vPad),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: SizedBox(
                height: height,
                child: Container(
                  padding: EdgeInsets.fromLTRB(hPad, topPad, hPad, bottomPad),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(
                      HStreamTokens.radiusSheet,
                    ),
                    border: Border.all(color: c.border, width: 1),
                  ),
                  child: Column(
                    children: [
                      header,
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            return SingleChildScrollView(
                              padding: const EdgeInsets.only(
                                top: 20,
                                bottom: 16,
                              ),
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  minHeight: math.max(
                                    constraints.maxHeight - 36,
                                    0,
                                  ),
                                ),
                                child: _step == _WizardStep.welcome
                                    ? Center(child: body)
                                    : Center(
                                        child: SizedBox(
                                          width: double.infinity,
                                          child: body,
                                        ),
                                      ),
                              ),
                            );
                          },
                        ),
                      ),
                      footer,
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        if (available < 320) {
          return SingleChildScrollView(child: card);
        }
        return card;
      },
    );

    return PopScope(
      canPop: _step != _WizardStep.syncing,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_step == _WizardStep.syncing) _cancelSync();
      },
      child: Scaffold(
        backgroundColor: c.background,
        body: SafeArea(child: FocusTraversalGroup(child: content)),
      ),
    );
  }

  Widget _buildHeader(AppLocalizations l, HStreamColors c) {
    final showBar = _step != _WizardStep.welcome;
    final showClose = !widget.onboarding && _step != _WizardStep.syncing;
    if (!showBar && !showClose) return const SizedBox(height: 8);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showClose)
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 4),
            child: Align(
              alignment: Alignment.centerRight,
              child: HStreamIconButton(
                icon: Symbols.close_rounded,
                tooltip: l.close,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ),
          ),
        if (showBar) ...[
          if (showClose) const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: _progress.clamp(0.0, 1.0),
              minHeight: 5,
              backgroundColor: c.surfaceHigh,
              color: c.accent,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildFooter(AppLocalizations l, {required bool isTv}) {
    final Widget child;
    if (_step == _WizardStep.welcome) {
      child = HStreamButton(
        label: l.getStarted,
        icon: Symbols.play_arrow_rounded,
        expand: true,
        autofocus: isTv,
        onPressed: _handlePrimary,
      );
    } else if (_step == _WizardStep.syncing) {
      child = HStreamButton(
        label: l.cancel,
        icon: Symbols.close_rounded,
        variant: HStreamButtonVariant.secondary,
        expand: true,
        onPressed: _cancelSync,
      );
    } else if (_step == _WizardStep.result) {
      if (_error != null) {
        child = Row(
          children: [
            Expanded(
              child: HStreamButton(
                label: l.edit,
                icon: Symbols.edit_rounded,
                variant: HStreamButtonVariant.secondary,
                expand: true,
                onPressed: _backToEdit,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: HStreamButton(
                label: l.retry,
                icon: Symbols.refresh_rounded,
                expand: true,
                onPressed: () => unawaited(_submit()),
              ),
            ),
          ],
        );
      } else {
        child = HStreamButton(
          label: l.finish,
          icon: Symbols.check_rounded,
          expand: true,
          autofocus: isTv,
          onPressed: () => unawaited(_finish()),
        );
      }
    } else {
      final submit = _isSubmitStep(_step);
      child = Row(
        children: [
          if (_canGoBack) ...[
            Expanded(
              flex: 2,
              child: HStreamButton(
                label: l.back,
                icon: Symbols.arrow_back_rounded,
                variant: HStreamButtonVariant.secondary,
                expand: true,
                onPressed: _handleBack,
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            flex: 3,
            child: HStreamButton(
              label: submit ? l.connect : l.next,
              icon: submit
                  ? Symbols.link_rounded
                  : Symbols.arrow_forward_rounded,
              expand: true,
              onPressed: _canGoNext ? _handlePrimary : null,
            ),
          ),
        ],
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 10),
      child: child,
    );
  }

  Widget _buildStepBody(
    AppLocalizations l,
    HStreamColors c, {
    required bool isTv,
  }) {
    switch (_step) {
      case _WizardStep.welcome:
        return _buildWelcome(l, c);
      case _WizardStep.kind:
        return _buildKind(l, c, isTv: isTv);
      case _WizardStep.name:
        return _buildFormStep(
          l,
          c,
          title: l.sourceNameTitle,
          fields: [
            _buildHStreamTextField(
              controller: _nameController,
              label: l.sourceNameLabel,
              icon: Symbols.label_rounded,
              autofocus: isTv,
              textInputAction: TextInputAction.next,
              onSubmitted: (_) => _handlePrimary(),
            ),
          ],
        );
      case _WizardStep.server:
        final text = _serverController.text.trim();
        final invalid = text.isNotEmpty && !_isHttpUrl(text);
        return _buildFormStep(
          l,
          c,
          title: l.serverTitle,
          fields: [
            _buildHStreamTextField(
              controller: _serverController,
              label: l.serverLabel,
              hint: l.serverHint,
              icon: Symbols.link_rounded,
              autofocus: isTv,
              keyboardType: TextInputType.url,
              errorText: invalid ? l.serverInvalid : null,
              textInputAction: TextInputAction.next,
              onSubmitted: (_) => _handlePrimary(),
            ),
          ],
        );
      case _WizardStep.username:
        return _buildFormStep(
          l,
          c,
          title: l.usernameTitle,
          fields: [
            _buildHStreamTextField(
              controller: _usernameController,
              label: l.usernameLabel,
              icon: Symbols.person_rounded,
              autofocus: isTv,
              textInputAction: TextInputAction.next,
              onSubmitted: (_) => _handlePrimary(),
            ),
          ],
        );
      case _WizardStep.password:
        return _buildFormStep(
          l,
          c,
          title: l.passwordTitle,
          fields: [
            _buildHStreamTextField(
              controller: _passwordController,
              label: l.passwordLabel,
              icon: Symbols.lock_rounded,
              autofocus: isTv,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _handlePrimary(),
              suffix: IconButton(
                tooltip: _obscurePassword ? l.showPassword : l.hidePassword,
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
                icon: Icon(
                  _obscurePassword
                      ? Symbols.visibility_rounded
                      : Symbols.visibility_off_rounded,
                  size: 20,
                  color: c.muted,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(Symbols.shield_rounded, size: 16, color: c.muted),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l.credentialsNote,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: c.muted),
                  ),
                ),
              ],
            ),
          ],
        );
      case _WizardStep.m3uLink:
        final text = _linkController.text.trim();
        final invalid = text.isNotEmpty && !_isHttpUrl(text);
        return _buildFormStep(
          l,
          c,
          title: l.m3uLinkTitle,
          fields: [
            _buildHStreamTextField(
              controller: _linkController,
              label: l.m3uLinkLabel,
              icon: Symbols.link_rounded,
              autofocus: isTv,
              keyboardType: TextInputType.url,
              errorText: invalid ? l.m3uLinkInvalid : null,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _handlePrimary(),
            ),
          ],
        );
      case _WizardStep.m3uFile:
        return _buildFileStep(l, c);
      case _WizardStep.syncing:
        return _buildSyncing(l, c);
      case _WizardStep.result:
        return _error != null ? _buildError(l, c) : _buildSuccess(l, c);
    }
  }

  Widget _heading(String title, String? subtitle, HStreamColors c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontFamily: HStreamTheme.displayFont,
            fontWeight: FontWeight.w800,
            fontSize: 28,
            height: 1.2,
            letterSpacing: -0.6,
            color: c.text,
          ),
        ),
        if (subtitle != null && subtitle.trim().isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodyLarge
                ?.copyWith(color: c.muted, height: 1.4),
          ),
        ],
      ],
    );
  }

  Widget _centeredTitle(String title, HStreamColors c) {
    return Text(
      title,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontFamily: HStreamTheme.displayFont,
        fontWeight: FontWeight.w800,
        fontSize: 28,
        height: 1.2,
        letterSpacing: -0.6,
        color: c.text,
      ),
    );
  }

  /// Karşılama: tek sol hizalı sütun. Logo, başlık, alt başlık ve üç özellik
  /// aynı hizadan başlar; özellikler kenarlıksız tek bir yüzeyde, eşit aralıklı
  /// satırlar hâlinde durur.
  Widget _buildWelcome(AppLocalizations l, HStreamColors c) {
    final text = Theme.of(context).textTheme;
    final features = <({IconData icon, String label})>[
      (icon: Symbols.movie_rounded, label: l.summaryMovies),
      (icon: Symbols.live_tv_rounded, label: l.navLive),
      (icon: Symbols.video_library_rounded, label: l.summarySeries),
    ];
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 400),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: HStreamMark(size: 44, color: c.accent),
          ),
          const SizedBox(height: 26),
          Text(
            l.welcomeTitle,
            style: TextStyle(
              fontFamily: HStreamTheme.displayFont,
              fontWeight: FontWeight.w800,
              fontSize: 34,
              height: 1.1,
              letterSpacing: -1.0,
              color: c.text,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            l.welcomeSubtitle,
            style: text.bodyLarge?.copyWith(
              color: c.muted,
              fontSize: 17,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 28),
          DecoratedBox(
            decoration: BoxDecoration(
              // Kart yüzeyi `surface`; özellik kutusu ondan ayrışan ikinci
              // yüzey ve ince kenarlıkla durur.
              color: c.surfaceHigh.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(HStreamTokens.radiusCard),
              border: Border.all(color: c.border, width: 1),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final feature in features)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 24,
                            child: Icon(
                              feature.icon,
                              size: 20,
                              color: c.accent,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              feature.label,
                              style: text.bodyLarge?.copyWith(
                                color: c.text,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKind(AppLocalizations l, HStreamColors c, {required bool isTv}) {
    final options =
        <({SourceKind kind, IconData icon, String title, String desc})>[
          (
            kind: SourceKind.xtream,
            icon: Symbols.vpn_key_rounded,
            title: l.kindXtream,
            desc: l.sourceXtreamDesc,
          ),
          (
            kind: SourceKind.m3uUrl,
            icon: Symbols.link_rounded,
            title: l.kindM3uUrl,
            desc: l.sourceM3uUrlDesc,
          ),
          (
            kind: SourceKind.m3uFile,
            icon: Symbols.folder_open_rounded,
            title: l.kindM3uFile,
            desc: l.sourceM3uFileDesc,
          ),
        ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _heading(l.chooseSourceType, l.chooseSourceHint, c),
        const SizedBox(height: 24),
        for (var i = 0; i < options.length; i++) ...[
          _KindCard(
            icon: options[i].icon,
            title: options[i].title,
            subtitle: options[i].desc,
            selected: _kind == options[i].kind,
            // Odak halkası yalnızca kumandalı (TV) cihazlarda ilk kartta
            // başlar; dokunmatik ekranda hiçbir seçenek parlıyor görünmez.
            autofocus: isTv && i == 0,
            onTap: () => setState(() => _kind = options[i].kind),
          ),
          if (i < options.length - 1) const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _buildFormStep(
    AppLocalizations l,
    HStreamColors c, {
    required String title,
    required List<Widget> fields,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _heading(title, null, c),
        const SizedBox(height: 24),
        ...fields,
      ],
    );
  }

  Widget _buildHStreamTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? hint,
    String? errorText,
    Widget? suffix,
    bool autofocus = false,
    bool obscureText = false,
    TextInputType? keyboardType,
    TextInputAction textInputAction = TextInputAction.next,
    ValueChanged<String>? onSubmitted,
    Iterable<String>? autofillHints,
  }) {
    final c = context.hstreamColors;
    final radius = BorderRadius.circular(HStreamTokens.radiusCard);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 8),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: c.muted),
          ),
        ),
        HStreamTextField(
          controller: controller,
          autofocus: autofocus,
          obscureText: obscureText,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          autocorrect: false,
          enableSuggestions: !obscureText && keyboardType != TextInputType.url,
          autofillHints: autofillHints,
          onSubmitted: onSubmitted,
          style: Theme.of(context).textTheme.bodyLarge,
          decoration: InputDecoration(
            hintText: hint,
            errorText: errorText,
            prefixIcon: Icon(icon, size: 20),
            suffixIcon: suffix,
            filled: true,
            fillColor: c.surface,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            border: OutlineInputBorder(
              borderRadius: radius,
              borderSide: BorderSide(color: c.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: BorderSide(color: c.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: BorderSide(color: c.accent, width: 1.5),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: BorderSide(color: c.live),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: BorderSide(color: c.live, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFileStep(AppLocalizations l, HStreamColors c) {
    final picked = _pickedPath != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _heading(l.m3uFileTitle, null, c),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(HStreamTokens.radiusCard),
            border: Border.all(
              color: picked ? c.accent : c.border,
              width: picked ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                picked
                    ? Symbols.description_rounded
                    : Symbols.folder_open_rounded,
                size: 24,
                color: picked ? c.accent : c.muted,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  picked ? _pickedName ?? _pickedPath! : l.chooseFile,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyLarge
                      ?.copyWith(color: picked ? c.text : c.muted),
                ),
              ),
            ],
          ),
        ),
        if (!picked) ...[
          const SizedBox(height: 10),
          Text(
            l.fileRequired,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: c.muted),
          ),
        ],
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerLeft,
          child: HStreamButton(
            label: picked ? l.changeFile : l.chooseFile,
            icon: Symbols.folder_open_rounded,
            variant: HStreamButtonVariant.secondary,
            onPressed: () => unawaited(_pickFile()),
          ),
        ),
      ],
    );
  }

  String _stageLabel(AppLocalizations l, SyncStage stage) {
    return switch (stage) {
      SyncStage.connecting =>
        _kind == SourceKind.m3uFile
            ? l.syncStageReadingFile
            : l.syncStageConnecting,
      SyncStage.fetching =>
        _kind == SourceKind.m3uFile
            ? l.syncStageReadingFile
            : l.syncStageFetching,
      SyncStage.parsing => l.syncStageParsing,
      SyncStage.saving => l.syncStageSaving,
      SyncStage.epg => l.syncStageEpg,
      SyncStage.done => l.syncStageDone,
    };
  }

  Widget _buildSyncing(AppLocalizations l, HStreamColors c) {
    final stages = [
      if (_kind != SourceKind.m3uFile) SyncStage.connecting,
      SyncStage.fetching,
      SyncStage.parsing,
      SyncStage.saving,
      SyncStage.epg,
    ];
    final currentIndex = stages.indexOf(_stage);
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: HStreamLoaderSpinner(size: 48)),
          const SizedBox(height: 20),
          _centeredTitle(l.connectingTitle, c),
          const SizedBox(height: 8),
          Text(
            _stageLabel(l, _stage),
            textAlign: TextAlign.center,
            style: text.bodyLarge?.copyWith(color: c.muted),
          ),
          const SizedBox(height: 22),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: _fraction > 0 ? _fraction.clamp(0.0, 1.0) : null,
              minHeight: 5,
              backgroundColor: c.surfaceHigh,
              color: c.accent,
            ),
          ),
          const SizedBox(height: 22),
          for (var i = 0; i < stages.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Icon(
                    currentIndex > i || _stage == SyncStage.done
                        ? Symbols.check_circle_rounded
                        : (currentIndex == i
                              ? Symbols.radio_button_checked_rounded
                              : Symbols.radio_button_unchecked_rounded),
                    size: 18,
                    color: currentIndex > i || currentIndex == i
                        ? c.accent
                        : c.muted,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _stageLabel(l, stages[i]),
                      style: text.bodyMedium?.copyWith(
                        color: currentIndex > i || currentIndex == i
                            ? c.text
                            : c.muted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSuccess(AppLocalizations l, HStreamColors c) {
    final summary = _summary;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: Icon(Symbols.check_rounded, size: 44, color: c.accent)),
          const SizedBox(height: 16),
          _centeredTitle(l.sourceAddedTitle, c),
          if (summary != null) ...[
            const SizedBox(height: 10),
            Text(
              l.syncSummary(summary.live, summary.movie, summary.series),
              textAlign: TextAlign.center,
              style: text.bodyLarge?.copyWith(color: c.muted),
            ),
            if (summary.epgSkipped) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: c.surfaceHigh,
                  borderRadius: BorderRadius.circular(HStreamTokens.radiusCard),
                  border: Border.all(color: c.border, width: 1),
                ),
                child: Row(
                  children: [
                    Icon(Symbols.info_rounded, size: 18, color: c.muted),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l.epgSkippedNote,
                        style: text.bodySmall?.copyWith(color: c.muted),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  String _errorMessage(AppLocalizations l, SourceSyncException error) {
    return switch (error.kind) {
      SyncErrorKind.network => l.errorNetwork,
      SyncErrorKind.auth => l.errorAuth,
      SyncErrorKind.parse => l.errorParse,
      SyncErrorKind.empty => l.errorEmpty,
      SyncErrorKind.storage => l.errorStorage,
      SyncErrorKind.cancelled => l.errorGeneric,
      SyncErrorKind.unknown => l.errorGeneric,
    };
  }

  Widget _buildError(AppLocalizations l, HStreamColors c) {
    final error = _error!;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: Icon(Symbols.error_rounded, size: 40, color: c.text)),
          const SizedBox(height: 16),
          _centeredTitle(l.syncFailedTitle, c),
          const SizedBox(height: 10),
          Text(
            _errorMessage(l, error),
            textAlign: TextAlign.center,
            style: text.bodyLarge?.copyWith(color: c.muted),
          ),
        ],
      ),
    );
  }
}

/// Kaynak türü seçim kartı. Seçili değilken nötr görünür; yalnızca
/// kullanıcı dokunduktan sonra vurgu kenarlığı ve onay simgesi alır.
class _KindCard extends StatelessWidget {
  const _KindCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.autofocus,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final bool autofocus;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    final text = Theme.of(context).textTheme;
    final background = selected
        ? Color.alphaBlend(c.accent.withValues(alpha: 0.10), c.surface)
        : c.surface;
    return HStreamFocusCard(
      onTap: onTap,
      autofocus: autofocus,
      selected: selected,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      borderRadius: HStreamTokens.radiusCard,
      backgroundColor: background,
      normalBorderColor: selected ? c.accent.withValues(alpha: 0.7) : c.border,
      focusedBorderColor: c.accent,
      semanticLabel: title,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: c.surfaceHigh,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? c.accent.withValues(alpha: 0.4) : c.border,
                width: 1,
              ),
            ),
            child: Icon(icon, size: 22, color: selected ? c.accent : c.text),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleMedium?.copyWith(
                    color: c.text,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall?.copyWith(color: c.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            selected
                ? Symbols.check_circle_rounded
                : Symbols.radio_button_unchecked_rounded,
            size: 22,
            color: selected ? c.accent : c.muted,
          ),
        ],
      ),
    );
  }
}
