import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/enums.dart';
import '../../../core/motion/hstream_motion.dart';
import '../../../core/theme/hstream_colors.dart';
import '../../../core/widgets/hstream_common.dart';
import '../../../core/widgets/hstream_focus_card.dart';
import '../../../core/widgets/hstream_page_header.dart';
import '../../../l10n/gen/app_localizations.dart';

/// Profildeki kaynakları listeler: yenileme, düzenleme, silme ve ekleme.
class SourcesScreen extends ConsumerStatefulWidget {
  const SourcesScreen({super.key});

  @override
  ConsumerState<SourcesScreen> createState() => _SourcesScreenState();
}

class _SourcesScreenState extends ConsumerState<SourcesScreen> {
  final Set<int> _refreshing = <int>{};

  String _kindLabel(AppLocalizations l, SourceKind kind) => switch (kind) {
    SourceKind.xtream => l.kindXtream,
    SourceKind.m3uUrl => l.kindM3uUrl,
    SourceKind.m3uFile => l.kindM3uFile,
  };

  String _formatDate(DateTime value) {
    final local = value.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(local.day)}.${two(local.month)}.${local.year} '
        '${two(local.hour)}:${two(local.minute)}';
  }

  Future<void> _refresh(Source source) async {
    if (_refreshing.contains(source.id)) return;
    final l = AppLocalizations.of(context);
    setState(() => _refreshing.add(source.id));
    try {
      await ref.read(syncServiceProvider).resync(source.id);
      if (!mounted) return;
      showHStreamSnack(context, l.sourceRefreshed(source.name));
    } catch (_) {
      if (!mounted) return;
      showHStreamSnack(context, l.sourceRefreshFailed(source.name));
    } finally {
      if (mounted) setState(() => _refreshing.remove(source.id));
    }
  }

  Future<void> _delete(Source source) async {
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
    try {
      await ref.read(syncServiceProvider).deleteSource(source.id);
    } catch (_) {
      if (!mounted) return;
      showHStreamSnack(context, l.errorGeneric);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.hstreamColors;
    final profileId = ref.watch(activeProfileIdProvider);
    final sourcesAsync = profileId == null
        ? null
        : ref.watch(sourcesStreamProvider(profileId));
    final sources = sourcesAsync?.value;

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HStreamPageHeader(
              title: l.sourcesSection,
              showBack: true,
              onBack: () => Navigator.of(context).maybePop(),
              actions: [
                HStreamIconButton(
                  icon: Icons.add,
                  tooltip: l.addSource,
                  filled: true,
                  onPressed: () =>
                      unawaited(context.push('/settings/sources/add')),
                ),
              ],
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: _buildBody(context, ref, l, c, sources, sourcesAsync),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l,
    HStreamColors c,
    List<Source>? sources,
    AsyncValue<List<Source>>? sourcesAsync,
  ) {
    if (sourcesAsync == null || (sources == null && !sourcesAsync.hasValue)) {
      return const Center(child: HStreamLoadingView());
    }
    if (sourcesAsync.hasError && sources == null) {
      return HStreamEmptyState(
        icon: Icons.error_outline,
        title: l.errorGeneric,
        message: l.errorNetwork,
      );
    }
    final list = sources ?? const <Source>[];
    if (list.isEmpty) {
      return HStreamEmptyState(
        icon: Icons.playlist_add,
        title: l.noSourcesTitle,
        message: l.noSourcesMessageShort,
        action: HStreamButton(
          label: l.addSource,
          icon: Icons.add,
          onPressed: () => unawaited(context.push('/settings/sources/add')),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      itemCount: list.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final source = list[index];
        return RepaintBoundary(
          child: _SourceCard(
            source: source,
            kindLabel: _kindLabel(l, source.kind),
            lastSyncText: source.lastSyncedAt == null
                ? l.neverSynced
                : l.lastSync(_formatDate(source.lastSyncedAt!)),
            refreshing: _refreshing.contains(source.id),
            onRefresh: () => unawaited(_refresh(source)),
            onEdit: () =>
                unawaited(context.push('/settings/sources/${source.id}')),
            onDelete: () => unawaited(_delete(source)),
          ),
        );
      },
    );
  }
}

class _SourceCard extends StatelessWidget {
  const _SourceCard({
    required this.source,
    required this.kindLabel,
    required this.lastSyncText,
    required this.refreshing,
    required this.onRefresh,
    required this.onEdit,
    required this.onDelete,
  });

  final Source source;
  final String kindLabel;
  final String lastSyncText;
  final bool refreshing;
  final VoidCallback onRefresh;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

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
        border: Border.all(color: c.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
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
                child: Icon(Icons.dns_outlined, size: 20, color: c.text),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      source.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        HStreamTag(kindLabel),
                        if (source.epgUrl != null &&
                            source.epgUrl!.trim().isNotEmpty)
                          const HStreamTag('EPG'),
                      ],
                    ),
                    if (source.kind != SourceKind.m3uFile) ...[
                      const SizedBox(height: 6),
                      Text(
                        '${l.server}: ${source.url}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall?.copyWith(color: c.muted),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            lastSyncText,
            style: text.bodySmall?.copyWith(color: c.muted),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              HStreamButton(
                label: refreshing ? l.syncRunning : l.refresh,
                icon: refreshing ? null : Icons.refresh,
                busy: refreshing,
                onPressed: refreshing ? null : onRefresh,
              ),
              HStreamButton(
                label: l.edit,
                icon: Icons.edit_outlined,
                variant: HStreamButtonVariant.secondary,
                onPressed: refreshing ? null : onEdit,
              ),
              HStreamButton(
                label: l.delete,
                icon: Icons.delete_outline,
                variant: HStreamButtonVariant.secondary,
                onPressed: refreshing ? null : onDelete,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
