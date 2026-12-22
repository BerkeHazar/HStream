import '../../../core/database/enums.dart';

/// M3U ayrıştırma sonucu tek bir içerik satırı.
class ParsedM3uEntry {
  const ParsedM3uEntry({
    required this.name,
    required this.url,
    required this.kind,
    this.groupTitle,
    this.tvgId,
    this.logo,
    this.userAgent,
    this.referrer,
    this.channelNumber,
    this.durationSeconds,
    this.order = 0,
  });

  final String name;
  final String url;
  final MediaKind kind;
  final String? groupTitle;
  final String? tvgId;
  final String? logo;
  final String? userAgent;
  final String? referrer;
  final int? channelNumber;
  final int? durationSeconds;
  final int order;
}

/// M3U oynatma listesi ayrıştırma sonucu.
class ParsedM3uPlaylist {
  const ParsedM3uPlaylist({
    required this.entries,
    this.epgUrl,
    this.playlistName,
  });

  final List<ParsedM3uEntry> entries;
  final String? epgUrl;
  final String? playlistName;
}

/// M3U / M3U8 içeriğini saf Dart ile ayrıştırır.
///
/// Desteklenenler: BOM, CRLF, tırnaklı öznitelikler, virgüllü kanal adları,
/// `tvg-id`, `tvg-name`, `tvg-logo`, `group-title`, `#EXTGRP`, `tvg-chno`,
/// `#EXTVLCOPT` (user-agent / referrer), `#EXTM3U url-tvg` / `x-tvg-url`.
/// Girdi büyük olabileceği için çağıran taraf bunu isolate içinde çalıştırır.
ParsedM3uPlaylist parseM3u(String content) {
  var text = content;
  if (text.startsWith('\uFEFF')) {
    text = text.substring(1);
  }

  String? epgUrl;
  String? playlistName;
  final entries = <ParsedM3uEntry>[];

  _PendingEntry? pending;
  String? pendingGroup;
  var order = 0;
  var sawHeader = false;

  final lines = text.split(RegExp(r'\r\n|\r|\n'));
  for (var i = 0; i < lines.length; i++) {
    final rawLine = lines[i];
    final line = rawLine.trim();
    if (line.isEmpty) continue;

    if (line.startsWith('#EXTM3U')) {
      sawHeader = true;
      final attrs = _parseAttributes(line.substring('#EXTM3U'.length));
      epgUrl ??= _firstNonEmpty([attrs['url-tvg'], attrs['x-tvg-url']]);
      playlistName ??= _firstNonEmpty([attrs['name'], attrs['playlist-name']]);
      if (epgUrl != null) epgUrl = _firstUrl(epgUrl);
      continue;
    }

    if (line.startsWith('#EXTINF')) {
      pending?.dispose();
      pending = _parseExtInf(line.substring('#EXTINF'.length));
      // EXTINF'ten önce gelen EXTGRP, sonraki URL'ye kadar korunur.
      continue;
    }

    if (line.startsWith('#EXTGRP:')) {
      pendingGroup = line.substring('#EXTGRP:'.length).trim();
      continue;
    }

    if (line.startsWith('#EXTVLCOPT:')) {
      final opt = line.substring('#EXTVLCOPT:'.length);
      final eq = opt.indexOf('=');
      if (eq > 0) {
        final key = opt.substring(0, eq).trim().toLowerCase();
        final value = opt.substring(eq + 1).trim();
        pending ??= _PendingEntry();
        if (key == 'http-user-agent') {
          pending.userAgent = value;
        } else if (key == 'http-referrer' || key == 'http-referer') {
          pending.referrer = value;
        }
      }
      continue;
    }

    if (line.startsWith('#')) {
      // #KODIPROP, #EXT-X-... ve diğer yorum satırları yok sayılır.
      continue;
    }

    // URL satırı (http, https, rtmp, rtsp, udp, dosya yolu, göreli yol).
    if (!sawHeader && entries.isEmpty) {
      // Başlıksız listelerde de URL satırlarını kabul et.
      sawHeader = true;
    }
    final url = line;
    final info = pending ?? _PendingEntry();
    final name = info.name.isNotEmpty ? info.name : _fallbackName(url);
    final group = info.group ?? pendingGroup;
    final kind = _classifyKind(url: url, groupTitle: group);
    final tvgId = _firstNonEmpty([info.tvgId])?.toLowerCase().trim();
    entries.add(
      ParsedM3uEntry(
        name: name,
        url: url,
        kind: kind,
        groupTitle: (group == null || group.trim().isEmpty) ? null : group.trim(),
        tvgId: (tvgId == null || tvgId.isEmpty) ? null : tvgId,
        logo: _firstNonEmpty([info.logo]),
        userAgent: _firstNonEmpty([info.userAgent]),
        referrer: _firstNonEmpty([info.referrer]),
        channelNumber: info.channelNumber,
        durationSeconds: info.durationSeconds,
        order: order++,
      ),
    );
    pending = null;
    pendingGroup = null;
  }

  return ParsedM3uPlaylist(
    entries: entries,
    epgUrl: epgUrl,
    playlistName: playlistName,
  );
}

class _PendingEntry {
  String name = '';
  String? group;
  String? tvgId;
  String? logo;
  String? userAgent;
  String? referrer;
  int? channelNumber;
  int? durationSeconds;

  void dispose() {}
}

_PendingEntry _parseExtInf(String body) {
  final result = _PendingEntry();
  // Süre: ilk boşluk / virgüle kadar olan sayı (genellikle -1).
  var cursor = 0;
  while (cursor < body.length && body[cursor] == ' ') {
    cursor++;
  }
  final durationEnd = body.indexOf(RegExp(r'[\s,]'), cursor);
  final durationText =
      durationEnd == -1 ? body.substring(cursor) : body.substring(cursor, durationEnd);
  final duration = double.tryParse(durationText.trim());
  if (duration != null && duration > 0) {
    result.durationSeconds = duration.round();
  }
  if (durationEnd != -1) cursor = durationEnd;

  // Öznitelikler ve kanal adını ayıran ilk tırnak dışı virgülü bul.
  final comma = _findUnquotedComma(body, cursor);
  final attrPart = comma == -1 ? body.substring(cursor) : body.substring(cursor, comma);
  final titlePart = comma == -1 ? '' : body.substring(comma + 1);

  final attrs = _parseAttributes(attrPart);
  result.name = titlePart.trim();
  result.tvgId = _firstNonEmpty([attrs['tvg-id']]);
  result.group = _firstNonEmpty([attrs['group-title'], attrs['group']]);
  result.logo = _firstNonEmpty([attrs['tvg-logo'], attrs['logo']]);
  result.userAgent = _firstNonEmpty([attrs['user-agent']]);
  result.referrer = _firstNonEmpty([attrs['referrer'], attrs['http-referrer']]);
  if (result.name.isEmpty) {
    result.name = _firstNonEmpty([attrs['tvg-name']]) ?? '';
  }
  final chno = attrs['tvg-chno'] ?? attrs['channel-number'] ?? attrs['tvg-num'];
  if (chno != null) {
    result.channelNumber = int.tryParse(chno.trim());
  }
  return result;
}

int _findUnquotedComma(String input, int start) {
  var quote = 0;
  for (var i = start; i < input.length; i++) {
    final code = input.codeUnitAt(i);
    if (code == 0x22 || code == 0x27) {
      quote = quote == 0 ? code : (quote == code ? 0 : quote);
    } else if (code == 0x2C && quote == 0) {
      return i;
    }
  }
  return -1;
}

final RegExp _attrPattern = RegExp(
  r'''([A-Za-z0-9_\-:]+)\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s"']+))''',
);

Map<String, String> _parseAttributes(String input) {
  final attrs = <String, String>{};
  for (final match in _attrPattern.allMatches(input)) {
    final key = match.group(1)!.toLowerCase();
    final value = match.group(2) ?? match.group(3) ?? match.group(4) ?? '';
    attrs[key] = value;
  }
  return attrs;
}

String? _firstNonEmpty(List<String?> values) {
  for (final value in values) {
    final v = value?.trim();
    if (v != null && v.isNotEmpty) return v;
  }
  return null;
}

/// `url-tvg` bazen virgülle ayrılmış birden fazla URL içerir; ilkini alırız.
String? _firstUrl(String raw) {
  for (final part in raw.split(',')) {
    final url = part.trim();
    final uri = Uri.tryParse(url);
    if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
      return url;
    }
  }
  return null;
}

String _fallbackName(String url) {
  final uri = Uri.tryParse(url);
  if (uri != null) {
    final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    if (segments.isNotEmpty) {
      final last = segments.last;
      final dot = last.lastIndexOf('.');
      return dot > 0 ? last.substring(0, dot) : last;
    }
    if (uri.host.isNotEmpty) return uri.host;
  }
  return url;
}

final RegExp _videoExtension = RegExp(
  r'\.(mp4|mkv|avi|mov|webm|m4v|flv|wmv|mpg|mpeg)(\?|$)',
  caseSensitive: false,
);

final RegExp _movieGroupPattern = RegExp(
  r'(film|movie|vod|sinema|cinema|video club|videoclub)',
  caseSensitive: false,
);

MediaKind _classifyKind({required String url, String? groupTitle}) {
  if (_videoExtension.hasMatch(url)) return MediaKind.movie;
  if (groupTitle != null && _movieGroupPattern.hasMatch(groupTitle)) {
    return MediaKind.movie;
  }
  return MediaKind.live;
}
