import 'dart:async';

import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/enums.dart';
import '../../../core/theme/hstream_colors.dart';
import '../../../core/widgets/hstream_common.dart';
import '../../../core/widgets/hstream_focus_card.dart';
import '../../../l10n/gen/app_localizations.dart';
import 'downloads_providers.dart';

/// Film veya bölüm için indirme düğmesi.
///
/// - Kayıt yoksa indirmeyi başlatır.
/// - İndiriliyorsa iptal eder.
/// - İndirildiyse dosyayı siler.
class DownloadActionButton extends ConsumerWidget {
  const DownloadActionButton({super.key, required this.item});

  final MediaItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (item.kind != MediaKind.movie && item.kind != MediaKind.episode) {
      return const SizedBox.shrink();
    }
    final profileId = ref.watch(activeProfileIdProvider);
    if (profileId == null) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final c = context.hstreamColors;
    final rows =
        ref.watch(downloadsProvider(profileId)).value ?? const <Download>[];
    Download? entry;
    for (final row in rows) {
      if (row.mediaId == item.id) {
        entry = row;
        break;
      }
    }
    final service = ref.read(downloadServiceProvider);
    final IconData icon;
    final Color color;
    final String tooltip;
    final Future<void> Function() onTap;
    switch (entry?.status) {
      case DownloadStatus.completed:
        icon = Symbols.download_done_rounded;
        color = c.accent;
        tooltip = l.deleteDownload;
        onTap = () async {
          await service.delete(profileId, item.id);
          if (context.mounted) showHStreamSnack(context, l.downloadDeleted);
        };
      case DownloadStatus.downloading || DownloadStatus.queued:
        icon = Symbols.close_rounded;
        color = c.text;
        tooltip = l.cancel;
        onTap = () => service.cancel(profileId, item.id);
      case _:
        icon = Symbols.download_rounded;
        color = c.text;
        tooltip = l.download;
        onTap = () async {
          await service.enqueue(profileId: profileId, item: item);
          if (context.mounted) showHStreamSnack(context, l.downloadStarted);
        };
    }
    return HStreamIconButton(
      icon: icon,
      color: color,
      tooltip: tooltip,
      onPressed: () => unawaited(onTap()),
    );
  }
}
