import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hstream/features/downloads/data/segmented_downloader.dart';

/// Yerel test sunucusu: Range destekliyse istenen bayt aralığını 206 ile,
/// desteklemiyorsa tüm dosyayı 200 ile döndürür.
class _TestServer {
  _TestServer(
    this.body, {
    this.supportRanges = true,
    this.truncateOnce = false,
  });

  final Uint8List body;
  final bool supportRanges;
  final bool truncateOnce;
  final List<String> ranges = [];
  HttpServer? _server;
  bool _truncated = false;

  String get url => 'http://127.0.0.1:${_server!.port}/movie.mp4';

  Future<void> start() async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server = server;
    server.listen((request) async {
      final rangeHeader = request.headers.value(HttpHeaders.rangeHeader);
      if (rangeHeader != null) ranges.add(rangeHeader);
      try {
        if (supportRanges && rangeHeader != null) {
          final match = RegExp(r'bytes=(\d+)-(\d*)').firstMatch(rangeHeader);
          var start = int.parse(match!.group(1)!);
          var end = match.group(2)!.isEmpty
              ? body.length - 1
              : int.parse(match.group(2)!);
          if (start >= body.length) {
            request.response.statusCode =
                HttpStatus.requestedRangeNotSatisfiable;
            request.response.headers.set(
              HttpHeaders.contentRangeHeader,
              'bytes */${body.length}',
            );
            await request.response.close();
            return;
          }
          if (end >= body.length) end = body.length - 1;
          final slice = body.sublist(start, end + 1);
          request.response.statusCode = HttpStatus.partialContent;
          request.response.headers.set(
            HttpHeaders.contentRangeHeader,
            'bytes $start-$end/${body.length}',
          );
          request.response.headers.set(HttpHeaders.acceptRangesHeader, 'bytes');
          request.response.headers.contentLength = slice.length;
          if (truncateOnce && !_truncated && start > 0 && slice.length > 64) {
            _truncated = true;
            request.response.add(slice.sublist(0, slice.length ~/ 2));
            await request.response.flush();
            await request.response.close();
            return;
          }
          request.response.add(slice);
          await request.response.close();
          return;
        }
        request.response.statusCode = HttpStatus.ok;
        request.response.headers.contentLength = body.length;
        request.response.add(body);
        await request.response.close();
      } catch (_) {
        // İstemci bağlantıyı kapattıysa sunucu hatası testi etkilemesin.
      }
    });
  }

  Future<void> close() async {
    await _server?.close(force: true);
  }
}

Uint8List _sample(int size) =>
    Uint8List.fromList(List<int>.generate(size, (i) => (i * 31 + 7) % 251));

/// Aynı anda en fazla [limit] bağlantıya izin veren sunucu; fazlasına 503
/// döner. Yavaş parçalar göndererek isteklerin gerçekten çakışmasını sağlar.
class _LimitedServer {
  _LimitedServer(this.body, {required this.limit});

  final Uint8List body;
  final int limit;
  int active = 0;
  int maxSeen = 0;
  int rejected = 0;
  HttpServer? _server;

  String get url => 'http://127.0.0.1:${_server!.port}/movie.mp4';

  Future<void> start() async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server = server;
    server.listen((request) async {
      if (active >= limit) {
        rejected++;
        request.response.statusCode = HttpStatus.serviceUnavailable;
        await request.response.close();
        return;
      }
      active++;
      if (active > maxSeen) maxSeen = active;
      try {
        final rangeHeader = request.headers.value(HttpHeaders.rangeHeader);
        var start = 0;
        var end = body.length - 1;
        if (rangeHeader != null) {
          final match = RegExp(r'bytes=(\d+)-(\d*)').firstMatch(rangeHeader);
          start = int.parse(match!.group(1)!);
          final rawEnd = match.group(2)!;
          if (rawEnd.isNotEmpty) end = int.parse(rawEnd);
          if (end >= body.length) end = body.length - 1;
          request.response.statusCode = HttpStatus.partialContent;
          request.response.headers.set(
            HttpHeaders.contentRangeHeader,
            'bytes $start-$end/${body.length}',
          );
          request.response.headers.set(HttpHeaders.acceptRangesHeader, 'bytes');
        } else {
          request.response.statusCode = HttpStatus.ok;
        }
        final slice = body.sublist(start, end + 1);
        request.response.headers.contentLength = slice.length;
        const step = 8 * 1024;
        for (var offset = 0; offset < slice.length; offset += step) {
          final stop = offset + step < slice.length
              ? offset + step
              : slice.length;
          request.response.add(slice.sublist(offset, stop));
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        await request.response.close();
      } catch (_) {
        // İstemci bağlantıyı kapatmış olabilir.
      } finally {
        active--;
      }
    });
  }

  Future<void> close() async {
    await _server?.close(force: true);
  }
}

void main() {
  setUpAll(() {
    // flutter_test'in sahte HTTP katmanını kapat; gerçek yerel sunucuya bağlan.
    HttpOverrides.global = null;
  });

  group('parseContentRange', () {
    test('toplam ve aralığı çözer, yıldızlı toplamı null yapar', () {
      final parsed = parseContentRange('bytes 0-0/12345');
      expect(parsed, isNotNull);
      expect(parsed!.start, 0);
      expect(parsed.end, 0);
      expect(parsed.total, 12345);

      final partial = parseContentRange('bytes 100-199/500');
      expect(partial!.start, 100);
      expect(partial.end, 199);
      expect(partial.total, 500);

      final unknown = parseContentRange('bytes 0-9/*');
      expect(unknown, isNotNull);
      expect(unknown!.total, isNull);

      expect(parseContentRange('bytes */500'), isNull);
      expect(parseContentRange(null), isNull);
      expect(parseContentRange('bozuk'), isNull);
    });
  });

  test(
    'Range destekli sunucudan paralel parçalarla doğru dosyayı indirir',
    () async {
      final body = _sample(512 * 1024);
      final server = _TestServer(body);
      await server.start();
      final dir = await Directory.systemTemp.createTemp('hstream-dl-parallel');
      addTearDown(() async {
        await server.close();
        await dir.delete(recursive: true);
      });

      final output = '${dir.path}/movie.mp4';
      final progress = <int>[];
      final downloader = SegmentedDownloader(
        connections: 4,
        minParallelBytes: 64 * 1024,
        bufferBytes: 32 * 1024,
      );
      await downloader.download(
        url: server.url,
        headers: const {'Referer': 'http://example.com'},
        outputPath: output,
        isCancelled: () => false,
        onProgress: (received, total) => progress.add(received),
      );
      downloader.close();

      expect(await File(output).readAsBytes(), body);
      expect(Directory('$output.parts').existsSync(), isFalse);
      expect(progress.last, body.length);
      // En az iki farklı bayt aralığı istenmiş olmalı (gerçek paralel indirme).
      expect(server.ranges.length, greaterThanOrEqualTo(2));
      expect(server.ranges.any((r) => !r.startsWith('bytes=0-')), isTrue);
    },
  );

  test('bağlantı sınırında 8 → 4 → 2 kademesiyle indirir', () async {
    final body = _sample(64 * 1024);
    final server = _LimitedServer(body, limit: 2);
    await server.start();
    final dir = await Directory.systemTemp.createTemp('hstream-dl-limit');
    addTearDown(() async {
      await server.close();
      await dir.delete(recursive: true);
    });

    final output = '${dir.path}/movie.mp4';
    final downloader = SegmentedDownloader(
      connections: 8,
      minParallelBytes: 16 * 1024,
      bufferBytes: 8 * 1024,
    );
    await downloader.download(
      url: server.url,
      headers: const {},
      outputPath: output,
      isCancelled: () => false,
      onProgress: (_, _) {},
    );
    downloader.close();

    expect(await File(output).readAsBytes(), body);
    expect(Directory('$output.parts').existsSync(), isFalse);
    // 8 ve 4 bağlantılı denemeler reddedildi, 2 bağlantıyla tamamlandı.
    expect(server.rejected, greaterThan(0));
    expect(server.maxSeen, lessThanOrEqualTo(2));
  });

  test('Range desteklemeyen sunucuda tek akışa düşer', () async {
    final body = _sample(300 * 1024);
    final server = _TestServer(body, supportRanges: false);
    await server.start();
    final dir = await Directory.systemTemp.createTemp('hstream-dl-single');
    addTearDown(() async {
      await server.close();
      await dir.delete(recursive: true);
    });

    final output = '${dir.path}/movie.mp4';
    final downloader = SegmentedDownloader(
      connections: 4,
      minParallelBytes: 64 * 1024,
      bufferBytes: 32 * 1024,
    );
    await downloader.download(
      url: server.url,
      headers: const {},
      outputPath: output,
      isCancelled: () => false,
      onProgress: (_, _) {},
    );
    downloader.close();

    expect(await File(output).readAsBytes(), body);
    expect(Directory('$output.parts').existsSync(), isFalse);
  });

  test(
    'yarım kalan parçaları ve meta dosyasını kaldığı yerden sürdürür',
    () async {
      final body = _sample(512 * 1024);
      final server = _TestServer(body);
      await server.start();
      final dir = await Directory.systemTemp.createTemp('hstream-dl-resume');
      addTearDown(() async {
        await server.close();
        await dir.delete(recursive: true);
      });

      final output = '${dir.path}/movie.mp4';
      final partsDir = Directory('$output.parts');
      await partsDir.create(recursive: true);
      // 4 parçalı plan: ilk parça 0-131071. Yarım kalmış gibi 64 KB yaz.
      await File('${partsDir.path}/meta.json')
          .writeAsString('{"total": ${body.length}, "segments": 4}');
      await File('${partsDir.path}/segment_0.part')
          .writeAsBytes(body.sublist(0, 64 * 1024), flush: true);

      final downloader = SegmentedDownloader(
        connections: 4,
        minParallelBytes: 64 * 1024,
        bufferBytes: 32 * 1024,
      );
      await downloader.download(
        url: server.url,
        headers: const {},
        outputPath: output,
        isCancelled: () => false,
        onProgress: (_, _) {},
      );
      downloader.close();

      expect(await File(output).readAsBytes(), body);
      expect(Directory('$output.parts').existsSync(), isFalse);
      // İlk parça kaldığı 65536. bayttan istenmiş olmalı.
      expect(
        server.ranges.any((r) => r.startsWith('bytes=65536-131071')),
        isTrue,
      );
    },
  );

  test('bağlantı yarıda koparsa parçayı yeniden dener ve tamamlar', () async {
    final body = _sample(512 * 1024);
    final server = _TestServer(body, truncateOnce: true);
    await server.start();
    final dir = await Directory.systemTemp.createTemp('hstream-dl-retry');
    addTearDown(() async {
      await server.close();
      await dir.delete(recursive: true);
    });

    final output = '${dir.path}/movie.mp4';
    final downloader = SegmentedDownloader(
      connections: 4,
      minParallelBytes: 64 * 1024,
      bufferBytes: 32 * 1024,
      stallTimeout: const Duration(seconds: 2),
      maxAttempts: 4,
    );
    await downloader.download(
      url: server.url,
      headers: const {},
      outputPath: output,
      isCancelled: () => false,
      onProgress: (_, _) {},
    );
    downloader.close();

    expect(await File(output).readAsBytes(), body);
    expect(Directory('$output.parts').existsSync(), isFalse);
  });

  test('iptal edilen indirme DownloadCancelledException fırlatır', () async {
    final body = _sample(128 * 1024);
    final server = _TestServer(body);
    await server.start();
    final dir = await Directory.systemTemp.createTemp('hstream-dl-cancel');
    addTearDown(() async {
      await server.close();
      await dir.delete(recursive: true);
    });

    final output = '${dir.path}/movie.mp4';
    final downloader = SegmentedDownloader(
      connections: 4,
      minParallelBytes: 64 * 1024,
      bufferBytes: 32 * 1024,
    );
    Object? thrown;
    try {
      await downloader.download(
        url: server.url,
        headers: const {},
        outputPath: output,
        isCancelled: () => true,
        onProgress: (_, _) {},
      );
    } catch (error) {
      thrown = error;
    } finally {
      downloader.close();
    }
    expect(thrown, isA<DownloadCancelledException>());
    expect(File(output).existsSync(), isFalse);
  });
}
