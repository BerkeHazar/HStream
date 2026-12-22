import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/database/app_database.dart';
import '../data/download_service.dart';

/// İndirme hizmeti (tek örnek). Oluşturulunca yarıda kalan indirmeler sürer.
final downloadServiceProvider = Provider<DownloadService>((ref) {
  final service = DownloadService(
    db: ref.watch(databaseProvider),
    repository: ref.watch(catalogRepositoryProvider),
    resolver: ref.watch(playbackResolverProvider),
  );
  unawaited(service.resumePending());
  ref.onDispose(service.dispose);
  return service;
});

/// Profilin indirme kayıtları.
final downloadsProvider = StreamProvider.autoDispose
    .family<List<Download>, int>(
      (ref, profileId) =>
          ref.watch(downloadServiceProvider).watch(profileId),
    );

/// İndirme kaydı ile içerik bilgisini birleştirir.
typedef DownloadItem = ({Download download, MediaItem item});

/// Aktif profilin indirilen içerikleri (içerik bilgisiyle).
final downloadItemsProvider = FutureProvider.autoDispose<List<DownloadItem>>((
  ref,
) async {
  final profileId = ref.watch(activeProfileIdProvider);
  if (profileId == null) return const <DownloadItem>[];
  final rows = await ref.watch(downloadsProvider(profileId).future);
  if (rows.isEmpty) return const <DownloadItem>[];
  final items = await ref
      .watch(catalogRepositoryProvider)
      .getMediaByIds([for (final row in rows) row.mediaId]);
  final byId = {for (final item in items) item.id: item};
  return [
    for (final row in rows)
      if (byId[row.mediaId] != null)
        (download: row, item: byId[row.mediaId]!),
  ];
});
