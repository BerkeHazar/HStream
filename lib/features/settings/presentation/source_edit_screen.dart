import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/enums.dart';
import '../../../core/theme/hstream_colors.dart';
import '../../../core/widgets/hstream_common.dart';
import '../../../core/widgets/hstream_focus_card.dart';
import '../../../core/widgets/hstream_text_field.dart';
import '../../../core/widgets/hstream_page_header.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../sources/data/source_credentials.dart';

/// Kaynak düzenleme: ad, EPG bağlantısı, User-Agent ve Xtream giriş bilgileri.
/// Kaydetmeden sonra kaynak yeniden eşitlenir; silme de buradan yapılabilir.
class SourceEditScreen extends ConsumerStatefulWidget {
  const SourceEditScreen({super.key, required this.sourceId});

  final int sourceId;

  @override
  ConsumerState<SourceEditScreen> createState() => _SourceEditScreenState();
}

class _SourceEditScreenState extends ConsumerState<SourceEditScreen> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _epgUrl = TextEditingController();
  final TextEditingController _userAgent = TextEditingController();
  final TextEditingController _username = TextEditingController();
  final TextEditingController _password = TextEditingController();

  Source? _source;
  bool _loading = true;
  bool _notFound = false;
  bool _saving = false;
  bool _obscurePassword = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _name.dispose();
    _epgUrl.dispose();
    _userAgent.dispose();
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final source = await ref
        .read(databaseProvider)
        .sourceDao
        .getById(widget.sourceId);
    if (!mounted) return;
    if (source == null) {
      setState(() {
        _loading = false;
        _notFound = true;
      });
      return;
    }
    _name.text = source.name;
    _epgUrl.text = source.epgUrl ?? '';
    _userAgent.text = source.userAgent ?? '';
    if (source.kind == SourceKind.xtream) {
      final creds = await ref
          .read(credentialsStoreProvider)
          .read(source.id);
      if (!mounted) return;
      if (creds != null) {
        _username.text = creds.username;
        _password.text = creds.password;
      }
    }
    setState(() {
      _source = source;
      _loading = false;
    });
  }

  bool _isHttpUrl(String value) {
    final uri = Uri.tryParse(value);
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  String? _validate(AppLocalizations l) {
    if (_name.text.trim().isEmpty) return l.sourceNameRequired;
    final epg = _epgUrl.text.trim();
    if (epg.isNotEmpty && !_isHttpUrl(epg)) return l.epgUrlInvalid;
    if (_source?.kind == SourceKind.xtream) {
      if (_username.text.trim().isEmpty) return l.usernameRequired;
      if (_password.text.isEmpty) return l.passwordRequired;
    }
    return null;
  }

  Future<void> _save() async {
    final source = _source;
    if (source == null || _saving) return;
    final l = AppLocalizations.of(context);
    final error = _validate(l);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final db = ref.read(databaseProvider);
    final epg = _epgUrl.text.trim();
    String? message;
    try {
      await db.sourceDao.updateSource(
        id: source.id,
        name: _name.text.trim(),
        epgUrl: epg,
        clearEpgUrl: epg.isEmpty,
        userAgent: _userAgent.text.trim(),
      );
      if (source.kind == SourceKind.xtream) {
        await ref
            .read(credentialsStoreProvider)
            .save(
              source.id,
              SourceCredentials(
                username: _username.text.trim(),
                password: _password.text,
              ),
            );
      }
      message = source.kind == SourceKind.xtream
          ? '${l.credentialsUpdated} · ${l.sourceRefreshed(_name.text.trim())}'
          : l.sourceRefreshed(_name.text.trim());
      try {
        await ref.read(syncServiceProvider).resync(source.id);
      } catch (_) {
        message = l.sourceRefreshFailed(_name.text.trim());
      }
    } catch (_) {
      message = l.errorGeneric;
    }
    if (!mounted) return;
    setState(() => _saving = false);
    showHStreamSnack(context, message);
    if (mounted) Navigator.of(context).maybePop();
  }

  Future<void> _delete() async {
    final source = _source;
    if (source == null || _saving) return;
    final l = AppLocalizations.of(context);
    final ok = await showHStreamConfirmDialog(
      context,
      title: l.deleteSourceConfirm(source.name),
      message: l.deleteSourceConfirmMessage,
      confirmLabel: l.delete,
      cancelLabel: l.cancel,
      destructive: true,
    );
    if (!ok || !mounted) return;
    setState(() => _saving = true);
    try {
      await ref.read(syncServiceProvider).deleteSource(source.id);
      if (mounted) Navigator.of(context).maybePop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      showHStreamSnack(context, l.errorGeneric);
    }
  }

  String _kindLabel(AppLocalizations l, SourceKind kind) => switch (kind) {
    SourceKind.xtream => l.kindXtream,
    SourceKind.m3uUrl => l.kindM3uUrl,
    SourceKind.m3uFile => l.kindM3uFile,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.hstreamColors;
    final source = _source;
    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HStreamPageHeader(
              title: l.editSource,
              showBack: true,
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: HStreamLoadingView())
                  : _notFound || source == null
                  ? HStreamEmptyState(
                      icon: Icons.playlist_remove,
                      title: l.errorGeneric,
                      message: l.errorStorage,
                    )
                  : _buildForm(context, l, c, source),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildForm(
    BuildContext context,
    AppLocalizations l,
    HStreamColors c,
    Source source,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  HStreamTag(_kindLabel(l, source.kind)),
                  if (source.kind != SourceKind.m3uFile)
                    HStreamTag(source.url, icon: Icons.dns_outlined),
                ],
              ),
              const SizedBox(height: 16),
              HStreamTextField(
                controller: _name,
                enabled: !_saving,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: l.sourceNameLabel),
              ),
              const SizedBox(height: 12),
              HStreamTextField(
                controller: _epgUrl,
                enabled: !_saving,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: l.epgUrlLabel,
                  hintText: 'https://…/epg.xml',
                ),
              ),
              const SizedBox(height: 12),
              HStreamTextField(
                controller: _userAgent,
                enabled: !_saving,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: l.userAgentLabel),
              ),
              if (source.kind == SourceKind.xtream) ...[
                const SizedBox(height: 20),
                Row(
                  children: [
                    Icon(Icons.lock_outline, size: 16, color: c.muted),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l.credentialsNote,
                        style: Theme.of(
                          context,
                        ).textTheme.bodySmall?.copyWith(color: c.muted),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                HStreamTextField(
                  controller: _username,
                  enabled: !_saving,
                  textInputAction: TextInputAction.next,
                  autocorrect: false,
                  decoration: InputDecoration(labelText: l.usernameLabel),
                ),
                const SizedBox(height: 12),
                HStreamTextField(
                  controller: _password,
                  enabled: !_saving,
                  obscureText: _obscurePassword,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(
                    labelText: l.passwordLabel,
                    suffixIcon: IconButton(
                      tooltip: _obscurePassword
                          ? l.showPassword
                          : l.hidePassword,
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: c.muted,
                        size: 20,
                      ),
                      onPressed: () => setState(
                        () => _obscurePassword = !_obscurePassword,
                      ),
                    ),
                  ),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: c.muted),
                ),
              ],
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: HStreamButton(
                      label: _saving ? l.syncRunning : l.save,
                      icon: _saving ? null : Icons.check,
                      busy: _saving,
                      expand: true,
                      onPressed: _saving ? null : () => unawaited(_save()),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: HStreamButton(
                      label: l.deleteSource,
                      icon: Icons.delete_outline,
                      variant: HStreamButtonVariant.secondary,
                      expand: true,
                      onPressed: _saving ? null : () => unawaited(_delete()),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
