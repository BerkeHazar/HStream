import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

/// İndirme kullanıcı tarafından iptal edildiğinde fırlatılır.
class DownloadCancelledException implements Exception {
  const DownloadCancelledException();
}

/// Sunucu beklenmeyen bir HTTP kodu döndürdüğünde fırlatılır.
class DownloadHttpException implements Exception {
  const DownloadHttpException(this.statusCode);

  final int statusCode;

  @override
  String toString() => 'HTTP $statusCode';
}

/// İndirme tamamlanamadığında fırlatılır; geçici parçalar diskte kalır ve
/// yeniden denendiğinde kaldığı yerden sürer.
class DownloadException implements Exception {
  const DownloadException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Content-Range başlığını çözer: `bytes 0-0/12345` gibi.
({int start, int end, int? total})? parseContentRange(String? header) {
  if (header == null) return null;
  final match = RegExp(
    r'bytes\s+(\d+)-(\d+)/(\d+|\*)',
    caseSensitive: false,
  ).firstMatch(header.trim());
  if (match == null) return null;
  final start = int.tryParse(match.group(1)!);
  final end = int.tryParse(match.group(2)!);
  if (start == null || end == null || end < start) return null;
  final totalRaw = match.group(3)!;
  final total = totalRaw == '*' ? null : int.tryParse(totalRaw);
  if (totalRaw != '*' && (total == null || total <= 0)) return null;
  return (start: start, end: end, total: total);
}

/// Büyük film ve bölümleri hızlı ve dayanıklı indirir.
///
/// - Dosya boyutu biliniyorsa ve sunucu HTTP Range destekliyorsa dosya birkaç
///   parçaya bölünüp paralel bağlantılarla indirilir. Tek bağlantıyı yavaşlatan
///   IPTV sunucularında bu, hızı belirgin biçimde artırır.
/// - Alınan veriler küçük ağ parçaları hâlinde değil, [bufferBytes]
///   büyüklüğünde tamponlar hâlinde diske yazılır; Android'de binlerce küçük
///   yazma çağrısı indirmeyi yavaşlatıyordu.
/// - Her parça kaldığı yerden sürer. Bağlantı koparsa yalnızca eksik parça
///   yeniden istenir; uygulama kapansa bile `outputPath.parts` klasöründeki
///   parçalar ve `meta.json` sayesinde indirme kaldığı yerden devam eder.
/// - Sunucu Range desteklemiyorsa tek akış kullanılır. Paralel istekler
///   sunucu tarafından reddedilirse (bağlantı sınırı) önce daha az bağlantıyla
///   (8 → 4 → 2) denenir, olmazsa tek akışa düşülür.
class SegmentedDownloader {
  SegmentedDownloader({
    this.connections = 8,
    this.minParallelBytes = 1 * 1024 * 1024,
    this.bufferBytes = 512 * 1024,
    this.stallTimeout = const Duration(seconds: 20),
    this.maxAttempts = 3,
    HttpClient? client,
  }) : _client = client ?? HttpClient() {
    _client.connectionTimeout = const Duration(seconds: 15);
    _client.idleTimeout = const Duration(seconds: 15);
    _client.maxConnectionsPerHost = 16;
    // Bayt aralıkları sıkıştırılmış gövdeyle tutarlı olmayacağı için gzip
    // açma kapalıdır; medya dosyaları zaten sıkıştırılmaz.
    _client.autoUncompress = false;
  }

  /// Aynı anda kullanılacak en fazla parça/bağlantı sayısı.
  final int connections;

  /// Bu boyutun altındaki dosyalar tek akışla indirilir.
  final int minParallelBytes;

  /// Diske tek yazmada gönderilen en az bayt sayısı.
  final int bufferBytes;

  /// Veri gelmezse parça bağlantısı bu süre sonra kesilip yeniden denenir.
  final Duration stallTimeout;

  /// İlerleme kaydedilmeden yapılan en fazla deneme sayısı.
  final int maxAttempts;

  final HttpClient _client;
  bool _cancelled = false;
  bool _closed = false;

  bool get isCancelled => _cancelled;

  /// Çalışan tüm bağlantıları zorla kapatır ve iptal işaretler.
  void cancel() {
    _cancelled = true;
    _closeClient();
  }

  /// İndirme bittikten sonra açık bağlantıları serbest bırakır.
  void close() {
    _closeClient();
  }

  void _closeClient() {
    if (_closed) return;
    _closed = true;
    _client.close(force: true);
  }

  bool _stopped(bool Function() isCancelled) => _cancelled || isCancelled();

  /// Dosyayı [outputPath] konumuna indirir. Tamamlandığında dosya bu yolda
  /// hazırdır; hata veya iptal durumunda yarım kalan parçalar klasörde kalır.
  Future<void> download({
    required String url,
    required Map<String, String> headers,
    required String outputPath,
    required bool Function() isCancelled,
    required void Function(int received, int total) onProgress,
  }) async {
    bool stopped() => _stopped(isCancelled);
    final uri = Uri.tryParse(url);
    if (uri == null || !(uri.scheme == 'http' || uri.scheme == 'https')) {
      throw const DownloadException('Geçersiz indirme adresi');
    }
    final partsDir = Directory('$outputPath.parts');
    final probe = await _probe(uri, headers, stopped);
    if (probe.response != null) {
      // Sunucu Range'i yok saydı (200): probe'un açtığı yanıtı doğrudan tek
      // akış olarak kullan; yeni bir istek açma. Boyut bilinmese de bilinse de
      // aynı yol izlenir.
      await _downloadSingle(
        uri: uri,
        headers: headers,
        outputPath: outputPath,
        partsDir: partsDir,
        firstResponse: probe.response,
        knownTotal: probe.total,
        isCancelled: isCancelled,
        onProgress: onProgress,
      );
      return;
    }
    final total = probe.total!;
    final meta = await _readMeta(partsDir, total);
    var segmentCount = meta?.segments ?? _planSegments(total);
    var resume = meta != null;
    while (true) {
      if (stopped()) throw const DownloadCancelledException();
      try {
        await _downloadParallel(
          uri: uri,
          headers: headers,
          outputPath: outputPath,
          partsDir: partsDir,
          total: total,
          segmentCount: segmentCount,
          resume: resume,
          isCancelled: isCancelled,
          onProgress: onProgress,
        );
        return;
      } on _FallbackToSingle catch (fallback) {
        if (stopped()) throw const DownloadCancelledException();
        await _deleteDirQuietly(partsDir);
        resume = false;
        // Sunucu bağlantı sınırı yüzünden reddettiyse, kapanan bağlantıların
        // sunucu tarafında serbest kalması için kısa bir nefes ver.
        if (fallback.fromRejection) await _backoff(0, stopped);
        if (segmentCount > 2) {
          // Sunucu aynı anda bu kadar bağlantıyı kabul etmedi; daha az
          // parçayla yeniden dene, olmazsa tek akışa düş.
          segmentCount = math.max(2, segmentCount ~/ 2);
          continue;
        }
        await _downloadSingle(
          uri: uri,
          headers: headers,
          outputPath: outputPath,
          partsDir: partsDir,
          firstResponse: null,
          knownTotal: total,
          isCancelled: isCancelled,
          onProgress: onProgress,
        );
        return;
      }
    }
  }

  // ---------------------------------------------------------------------------
  // İnceleme (probe): boyut ve Range desteği
  // ---------------------------------------------------------------------------

  Future<_Probe> _probe(
    Uri uri,
    Map<String, String> headers,
    bool Function() stopped,
  ) async {
    Object? lastError;
    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      if (stopped()) throw const DownloadCancelledException();
      try {
        final request = await _client.getUrl(uri).timeout(stallTimeout);
        _applyHeaders(request, headers);
        request.headers.set(HttpHeaders.rangeHeader, 'bytes=0-0');
        final response = await request.close().timeout(stallTimeout);
        final status = response.statusCode;
        if (status == 206) {
          final range = parseContentRange(
            response.headers.value(HttpHeaders.contentRangeHeader),
          );
          await _drainQuietly(response);
          if (range != null && range.start == 0 && range.total != null) {
            return _Probe.ranged(range.total!);
          }
          // Range cevabı beklenen biçimde değil; tek akış isteği aç.
          final single = await _openSingle(uri, headers, stopped);
          return _Probe.single(
            single.response,
            single.response.contentLength >= 0
                ? single.response.contentLength
                : null,
          );
        }
        if (status == 200) {
          // Sunucu Range'i yok sayıp tüm dosyayı gönderiyor; bu yanıtı
          // doğrudan tek akış olarak kullan.
          final length = response.contentLength;
          return _Probe.single(response, length >= 0 ? length : null);
        }
        await _drainQuietly(response);
        if (status == 416) {
          // 0-0 aralığı reddedildi: Range yok say.
          final single = await _openSingle(uri, headers, stopped);
          return _Probe.single(
            single.response,
            single.response.contentLength >= 0
                ? single.response.contentLength
                : null,
          );
        }
        final error = DownloadHttpException(status);
        if (!_isRetryableStatus(status) || attempt == maxAttempts - 1) {
          throw error;
        }
        lastError = error;
      } on DownloadCancelledException {
        rethrow;
      } on TimeoutException catch (error) {
        if (stopped()) throw const DownloadCancelledException();
        lastError = error;
        if (attempt == maxAttempts - 1) break;
      } on SocketException catch (error) {
        if (stopped()) throw const DownloadCancelledException();
        lastError = error;
        if (attempt == maxAttempts - 1) break;
      } on HttpException catch (error) {
        if (stopped()) throw const DownloadCancelledException();
        lastError = error;
        if (attempt == maxAttempts - 1) break;
      } on HandshakeException catch (error) {
        lastError = error;
        break;
      } on FormatException catch (error) {
        lastError = error;
        break;
      }
      await _backoff(attempt, stopped);
    }
    if (lastError is DownloadHttpException) throw lastError;
    throw DownloadException(
      'Sunucuya bağlanılamadı${lastError == null ? '' : ': $lastError'}',
    );
  }

  Future<_SingleOpen> _openSingle(
    Uri uri,
    Map<String, String> headers,
    bool Function() stopped,
  ) async {
    if (stopped()) throw const DownloadCancelledException();
    final request = await _client.getUrl(uri).timeout(stallTimeout);
    _applyHeaders(request, headers);
    final response = await request.close().timeout(stallTimeout);
    final status = response.statusCode;
    if (status != 200 && status != 206) {
      await _drainQuietly(response);
      throw DownloadHttpException(status);
    }
    return _SingleOpen(response);
  }

  // ---------------------------------------------------------------------------
  // Tek akış (Range yok / boyut bilinmiyor)
  // ---------------------------------------------------------------------------

  Future<void> _downloadSingle({
    required Uri uri,
    required Map<String, String> headers,
    required String outputPath,
    required Directory partsDir,
    required HttpClientResponse? firstResponse,
    required int? knownTotal,
    required bool Function() isCancelled,
    required void Function(int received, int total) onProgress,
  }) async {
    bool stopped() => _stopped(isCancelled);
    await _deleteDirQuietly(partsDir);
    await partsDir.create(recursive: true);
    final segment = File('${partsDir.path}/segment_0.part');
    Object? lastError;
    var total = knownTotal;
    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      if (stopped()) throw const DownloadCancelledException();
      final response = attempt == 0 && firstResponse != null
          ? firstResponse
          : (await _openSingle(uri, headers, stopped)).response;
      if (total == null && response.contentLength >= 0) {
        total = response.contentLength;
      }
      final reportedTotal = total ?? 0;
      var received = 0;
      var lastReported = 0;
      onProgress(0, reportedTotal);
      RandomAccessFile? raf;
      final buffer = BytesBuilder(copy: false);
      try {
        raf = await segment.open(mode: FileMode.write);
        await for (final chunk in response.timeout(stallTimeout)) {
          if (stopped()) throw const DownloadCancelledException();
          buffer.add(chunk);
          received += chunk.length;
          if (buffer.length >= bufferBytes) {
            await raf.writeFrom(buffer.takeBytes());
            if (received - lastReported >= bufferBytes) {
              lastReported = received;
              onProgress(received, reportedTotal);
            }
          }
        }
        if (buffer.isNotEmpty) {
          await raf.writeFrom(buffer.takeBytes());
        }
        if (received != lastReported) {
          lastReported = received;
          onProgress(received, reportedTotal);
        }
        await raf.close();
        raf = null;
        // Sunucu gövdeyi eksik ama "temiz" kapattıysa yarım dosyayı nihai
        // konuma taşıma; hata olarak yeniden dene.
        if (total != null && received < total) {
          throw DownloadException('Eksik indirme: $received / $total bayt');
        }
      } on DownloadCancelledException {
        try {
          await raf?.close();
        } catch (_) {
          // Kapatma hatası iptali gizlemesin.
        }
        await _deleteDirQuietly(partsDir);
        rethrow;
      } catch (error) {
        try {
          await raf?.close();
        } catch (_) {
          // Kapatma hatası asıl hatayı gizlemesin.
        }
        if (stopped()) {
          await _deleteDirQuietly(partsDir);
          throw const DownloadCancelledException();
        }
        if (error is DownloadHttpException &&
            !_isRetryableStatus(error.statusCode)) {
          await _deleteDirQuietly(partsDir);
          rethrow;
        }
        lastError = error;
        onProgress(0, reportedTotal);
        if (attempt == maxAttempts - 1) break;
        await _backoff(attempt, stopped);
        continue;
      }
      // Tek parçayı doğrudan nihai geçici dosyaya taşı.
      await _replaceFile(segment, outputPath);
      await _deleteDirQuietly(partsDir);
      final finalTotal = (total ?? received) > 0
          ? (total ?? received)
          : received;
      onProgress(received, finalTotal);
      return;
    }
    throw DownloadException(
      'İndirme tamamlanamadı${lastError == null ? '' : ': $lastError'}',
    );
  }

  // ---------------------------------------------------------------------------
  // Paralel parçalı indirme
  // ---------------------------------------------------------------------------

  int _planSegments(int total) {
    if (total < minParallelBytes) return 1;
    final perSegment = math.max(minParallelBytes ~/ 2, 1);
    final bySize = total ~/ perSegment;
    return math.max(2, math.min(connections, bySize));
  }

  Future<void> _downloadParallel({
    required Uri uri,
    required Map<String, String> headers,
    required String outputPath,
    required Directory partsDir,
    required int total,
    required int segmentCount,
    required bool resume,
    required bool Function() isCancelled,
    required void Function(int received, int total) onProgress,
  }) async {
    bool stopped() => _stopped(isCancelled);
    if (segmentCount < 1) segmentCount = 1;
    final ranges = <({int start, int end, int length})>[];
    for (var i = 0; i < segmentCount; i++) {
      final start = (total * i) ~/ segmentCount;
      final endExclusive = (total * (i + 1)) ~/ segmentCount;
      ranges.add((
        start: start,
        end: endExclusive - 1,
        length: endExclusive - start,
      ));
    }
    final metaFile = File('${partsDir.path}/meta.json');
    final partFiles = <File>[
      for (var i = 0; i < segmentCount; i++)
        File('${partsDir.path}/segment_$i.part'),
    ];
    final have = List<int>.filled(segmentCount, 0);
    if (!resume) {
      await _deleteDirQuietly(partsDir);
      await partsDir.create(recursive: true);
      await metaFile.writeAsString(
        jsonEncode({'total': total, 'segments': segmentCount}),
        flush: true,
      );
    } else {
      await partsDir.create(recursive: true);
      for (var i = 0; i < segmentCount; i++) {
        final file = partFiles[i];
        if (!await file.exists()) continue;
        final length = await file.length();
        if (length < 0 || length > ranges[i].length) {
          // Bozuk/eski parça güvenle baştan indirilir.
          await _deleteFileQuietly(file);
          continue;
        }
        have[i] = length;
      }
    }
    var received = have.fold<int>(0, (a, b) => a + b);
    onProgress(received, total);
    final control = _RunControl();
    Object? failure;

    void setFailure(Object error) {
      if (failure == null) {
        failure = error;
        control.abort = true;
      }
    }

    Future<void> runSegment(int index) async {
      final range = ranges[index];
      var attemptsWithoutProgress = 0;
      Object? lastError;
      while (have[index] < range.length) {
        if (stopped()) {
          setFailure(const DownloadCancelledException());
          return;
        }
        if (control.abort) return;
        final before = have[index];
        try {
          await _segmentAttempt(
            uri: uri,
            headers: headers,
            partFile: partFiles[index],
            rangeStart: range.start,
            rangeEnd: range.end,
            segmentLength: range.length,
            alreadyHave: before,
            stopped: stopped,
            aborted: () => control.abort,
            onFlushed: (bytes) {
              have[index] += bytes;
              received += bytes;
              onProgress(received, total);
            },
          );
        } on _AbortSegment {
          return;
        } on _FallbackToSingle {
          setFailure(const _FallbackToSingle());
          return;
        } on DownloadCancelledException catch (error) {
          setFailure(error);
          return;
        } catch (error) {
          lastError = error;
          if (stopped()) {
            setFailure(const DownloadCancelledException());
            return;
          }
          if (control.abort) return;
          if (error is DownloadHttpException) {
            if (_shouldFallback(error.statusCode)) {
              setFailure(
                _FallbackToSingle(fromRejection: error.statusCode != 416),
              );
              return;
            }
            if (!_isRetryableStatus(error.statusCode)) {
              setFailure(error);
              return;
            }
          }
          if (have[index] > before) {
            attemptsWithoutProgress = 0;
          } else {
            attemptsWithoutProgress++;
          }
          if (attemptsWithoutProgress >= maxAttempts) {
            setFailure(DownloadException('Bağlantı kesildi: $lastError'));
            return;
          }
          try {
            await _backoff(attemptsWithoutProgress - 1, stopped);
          } on DownloadCancelledException catch (error) {
            setFailure(error);
            return;
          }
          continue;
        }
        // _checkStop burada try/catch dışında olduğu için _AbortSegment
        // fırlatmak yerine aynı kararı vermeli; aksi hâlde Future.wait bu
        // hatayla döner ve gerçek hata (403/503 → tek akış) maskelenir.
        if (stopped()) {
          setFailure(const DownloadCancelledException());
          return;
        }
        if (control.abort) return;
      }
    }

    await Future.wait([
      for (var i = 0; i < segmentCount; i++)
        if (have[i] < ranges[i].length) runSegment(i),
    ]);
    if (failure != null) {
      if (failure is DownloadCancelledException || stopped()) {
        throw const DownloadCancelledException();
      }
      throw failure!;
    }
    _checkStop(stopped: stopped, aborted: () => false);
    // Parçaları sırayla birleştir; her parça kopyalandıktan sonra silinir,
    // böylece geçici olarak iki kat disk alanı gerekmez.
    final outFile = File(outputPath);
    try {
      if (segmentCount == 1) {
        await _replaceFile(partFiles.first, outputPath);
      } else {
        await _deleteFileQuietly(outFile);
        final out = await outFile.open(mode: FileMode.write);
        try {
          for (final part in partFiles) {
            final input = await part.open(mode: FileMode.read);
            try {
              while (true) {
                if (stopped()) throw const DownloadCancelledException();
                final chunk = await input.read(1024 * 1024);
                if (chunk.isEmpty) break;
                await out.writeFrom(chunk);
              }
            } finally {
              await input.close();
            }
            await _deleteFileQuietly(part);
          }
        } finally {
          await out.close();
        }
      }
    } on DownloadCancelledException {
      await _deleteFileQuietly(outFile);
      rethrow;
    } catch (error) {
      await _deleteFileQuietly(outFile);
      throw DownloadException('Dosya birleştirilemedi: $error');
    }
    await _deleteDirQuietly(partsDir);
    onProgress(total, total);
  }

  /// Tek parçanın bir denemesini yapar. Veri yalnızca diske yazıldıktan sonra
  /// [onFlushed] ile bildirilir; böylece hata sonrası kaldığı yerden devam
  /// ederken bayt kayması olmaz.
  Future<void> _segmentAttempt({
    required Uri uri,
    required Map<String, String> headers,
    required File partFile,
    required int rangeStart,
    required int rangeEnd,
    required int segmentLength,
    required int alreadyHave,
    required bool Function() stopped,
    required bool Function() aborted,
    required void Function(int bytes) onFlushed,
  }) async {
    _checkStop(stopped: stopped, aborted: aborted);
    final requestStart = rangeStart + alreadyHave;
    final request = await _client.getUrl(uri).timeout(stallTimeout);
    _applyHeaders(request, headers);
    request.headers.set(
      HttpHeaders.rangeHeader,
      'bytes=$requestStart-$rangeEnd',
    );
    final response = await request.close().timeout(stallTimeout);
    final status = response.statusCode;
    if (status == 200) {
      await _drainQuietly(response);
      throw const _FallbackToSingle();
    }
    if (status == 416) {
      await _drainQuietly(response);
      throw const _FallbackToSingle();
    }
    if (status != 206) {
      await _drainQuietly(response);
      throw DownloadHttpException(status);
    }
    final range = parseContentRange(
      response.headers.value(HttpHeaders.contentRangeHeader),
    );
    if (range != null && range.start != requestStart) {
      await _drainQuietly(response);
      throw const _FallbackToSingle();
    }
    var written = 0;
    RandomAccessFile? raf;
    final buffer = BytesBuilder(copy: false);
    try {
      raf = await partFile.open(mode: FileMode.append);
      await for (final chunk in response.timeout(stallTimeout)) {
        _checkStop(stopped: stopped, aborted: aborted);
        final remaining = segmentLength - alreadyHave - written;
        if (remaining <= 0) break;
        final take = chunk.length <= remaining ? chunk.length : remaining;
        buffer.add(take == chunk.length ? chunk : chunk.sublist(0, take));
        written += take;
        if (buffer.length >= bufferBytes) {
          final data = buffer.takeBytes();
          await raf.writeFrom(data);
          onFlushed(data.length);
        }
      }
      if (buffer.isNotEmpty) {
        _checkStop(stopped: stopped, aborted: aborted);
        final data = buffer.takeBytes();
        await raf.writeFrom(data);
        onFlushed(data.length);
      }
      await raf.close();
      raf = null;
    } finally {
      if (raf != null) {
        try {
          await raf.close();
        } catch (_) {
          // Kapatma hatası asıl hatayı gizlemesin.
        }
      }
    }
    if (alreadyHave + written < segmentLength) {
      throw TimeoutException('Parça erken bitti');
    }
  }

  Future<_Meta?> _readMeta(Directory partsDir, int total) async {
    try {
      final file = File('${partsDir.path}/meta.json');
      if (!await file.exists()) return null;
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map<String, dynamic>) return null;
      final metaTotal = decoded['total'];
      final metaSegments = decoded['segments'];
      if (metaTotal is! int || metaSegments is! int) return null;
      if (metaTotal != total || metaSegments < 1 || metaSegments > 32) {
        return null;
      }
      return _Meta(total: metaTotal, segments: metaSegments);
    } catch (_) {
      return null;
    }
  }

  void _applyHeaders(HttpClientRequest request, Map<String, String> headers) {
    if (!headers.keys.any((k) => k.toLowerCase() == 'user-agent')) {
      request.headers.set(HttpHeaders.userAgentHeader, 'HStream/2.0 (Android)');
    }
    for (final entry in headers.entries) {
      final name = entry.key;
      if (name.isEmpty) continue;
      final lower = name.toLowerCase();
      if (lower == 'accept-encoding' ||
          lower == 'range' ||
          lower == 'content-length' ||
          lower == 'host') {
        continue;
      }
      request.headers.set(name, entry.value);
    }
    request.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');
  }

  bool _isRetryableStatus(int status) =>
      status == 408 ||
      status == 429 ||
      status == 500 ||
      status == 502 ||
      status == 503 ||
      status == 504;

  /// Paralel bağlantılar sunucu tarafından engellendiyse tek akışa düş.
  bool _shouldFallback(int status) =>
      status == 401 ||
      status == 403 ||
      status == 416 ||
      status == 429 ||
      status == 503;

  Future<void> _backoff(int attempt, bool Function() stopped) async {
    final delay = Duration(milliseconds: 400 * (1 << attempt.clamp(0, 4)));
    const step = Duration(milliseconds: 100);
    var waited = Duration.zero;
    while (waited < delay) {
      if (stopped()) throw const DownloadCancelledException();
      await Future<void>.delayed(step);
      waited += step;
    }
  }
}

void _checkStop({
  required bool Function() stopped,
  required bool Function() aborted,
}) {
  if (stopped()) throw const DownloadCancelledException();
  if (aborted()) throw const _AbortSegment();
}

class _RunControl {
  bool abort = false;
}

class _Probe {
  _Probe.ranged(this.total) : response = null;

  _Probe.single(this.response, this.total);

  final int? total;
  final HttpClientResponse? response;
}

class _SingleOpen {
  _SingleOpen(this.response);

  final HttpClientResponse response;
}

class _Meta {
  const _Meta({required this.total, required this.segments});

  final int total;
  final int segments;
}

/// Parçalı isteklerin sunucu tarafından desteklenmediğini belirtir.
class _FallbackToSingle implements Exception {
  const _FallbackToSingle({this.fromRejection = false});

  /// Sunucu bağlantı sınırı nedeniyle reddettiyse kısa bir bekleme yapılır.
  final bool fromRejection;
}

/// Başka bir parça hata verdiği için bu parça durduruldu.
class _AbortSegment implements Exception {
  const _AbortSegment();
}

Future<void> _drainQuietly(HttpClientResponse response) async {
  try {
    // Gövdeyi okumadan dinlemeyi iptal etmek bağlantıyı hızla serbest
    // bırakır; büyük bir hata gövdesini indirmeye çalışmayız.
    await response.listen(null).cancel();
  } catch (_) {
    // Bağlantı zaten kapanmış olabilir.
  }
}

Future<void> _deleteFileQuietly(File file) async {
  try {
    if (await file.exists()) await file.delete();
  } catch (_) {
    // Dosya silinemezse akış devam eder.
  }
}

Future<void> _deleteDirQuietly(Directory dir) async {
  try {
    if (await dir.exists()) await dir.delete(recursive: true);
  } catch (_) {
    // Klasör silinemezse akış devam eder.
  }
}

Future<void> _replaceFile(File source, String destination) async {
  final target = File(destination);
  try {
    if (await target.exists()) await target.delete();
    await source.rename(destination);
  } on FileSystemException {
    // Bazı platformlarda farklı birimler arasında yeniden adlandırma olmaz;
    // kopyalayıp kaynağı sil.
    final copy = await source.copy(destination);
    await _deleteFileQuietly(source);
    if (!await copy.exists()) {
      throw const FileSystemException('Dosya taşınamadı');
    }
  }
}
