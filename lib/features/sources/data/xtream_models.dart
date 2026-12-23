import 'dart:convert';

/// Xtream API yanıtları için toleranslı DTO'lar ve ayrıştırıcılar.
///
/// Bu dosya Flutter'a bağımlı değildir ve isolate içinde çalıştırılabilir.
/// Sunucular sayısal alanları bazen string, bazen sayı olarak döndürdüğü için
/// tüm dönüşümler toleranslıdır.

class XtreamAccountDto {
  const XtreamAccountDto({
    required this.auth,
    required this.status,
    this.username,
    this.expiry,
    this.maxConnections,
    this.activeConnections,
    this.serverUrl,
  });

  final bool auth;
  final String status;
  final String? username;
  final String? expiry;
  final int? maxConnections;
  final int? activeConnections;
  final String? serverUrl;
}

class XtreamCategoryDto {
  const XtreamCategoryDto({required this.id, required this.name});

  final String id;
  final String name;
}

class XtreamLiveStreamDto {
  const XtreamLiveStreamDto({
    required this.streamId,
    required this.name,
    required this.categoryId,
    this.num,
    this.icon,
    this.epgChannelId,
    this.tvArchive = false,
  });

  final String streamId;
  final String name;
  final String categoryId;
  final int? num;
  final String? icon;
  final String? epgChannelId;
  final bool tvArchive;
}

class XtreamVodStreamDto {
  const XtreamVodStreamDto({
    required this.streamId,
    required this.name,
    required this.categoryId,
    this.icon,
    this.rating,
    this.containerExtension,
    this.year,
  });

  final String streamId;
  final String name;
  final String categoryId;
  final String? icon;
  final double? rating;
  final String? containerExtension;
  final int? year;
}

class XtreamSeriesDto {
  const XtreamSeriesDto({
    required this.seriesId,
    required this.name,
    required this.categoryId,
    this.cover,
    this.plot,
    this.cast,
    this.genre,
    this.releaseDate,
    this.rating,
    this.episodeRunTime,
    this.year,
  });

  final String seriesId;
  final String name;
  final String categoryId;
  final String? cover;
  final String? plot;
  final String? cast;
  final String? genre;
  final String? releaseDate;
  final double? rating;
  final int? episodeRunTime;
  final int? year;
}

class XtreamEpisodeDto {
  const XtreamEpisodeDto({
    required this.id,
    required this.seriesId,
    required this.season,
    required this.episodeNum,
    required this.title,
    this.containerExtension,
    this.plot,
    this.durationSeconds,
    this.image,
    this.rating,
  });

  final String id;
  final String seriesId;
  final int season;
  final int episodeNum;
  final String title;
  final String? containerExtension;
  final String? plot;
  final int? durationSeconds;
  final String? image;
  final double? rating;
}

class XtreamSeriesInfoDto {
  const XtreamSeriesInfoDto({
    required this.seriesId,
    required this.seasonNumbers,
    required this.episodes,
    this.plot,
    this.cover,
    this.genre,
    this.cast,
    this.rating,
    this.year,
  });

  final String seriesId;
  final Map<String, String> seasonNumbers;
  final List<XtreamEpisodeDto> episodes;
  final String? plot;
  final String? cover;
  final String? genre;
  final String? cast;
  final double? rating;
  final int? year;
}

/// Xtream `get_vod_info` yanıtı (film ayrıntıları).
class XtreamVodInfoDto {
  const XtreamVodInfoDto({
    this.plot,
    this.movieImage,
    this.durationSeconds,
    this.rating,
    this.year,
    this.containerExtension,
    this.genre,
    this.cast,
  });

  final String? plot;
  final String? movieImage;
  final int? durationSeconds;
  final double? rating;
  final int? year;
  final String? containerExtension;
  final String? genre;
  final String? cast;
}

// -----------------------------------------------------------------------------
// Toleranslı alan okuyucular
// -----------------------------------------------------------------------------

String? _str(Object? value) {
  if (value == null) return null;
  final s = value.toString().trim();
  return s.isEmpty ? null : s;
}

int? _int(Object? value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  final s = value.toString().trim();
  if (s.isEmpty) return null;
  return int.tryParse(s) ?? double.tryParse(s)?.toInt();
}

int? _parseYear(String? text) {
  if (text == null) return null;
  // Yalnızca rakamlardan bağımsız dört haneli bir yıl kabul edilir. Uzun bir
  // sayının (ör. Unix zaman damgası "1720045678") içinden yıl çıkarmak
  // yanlışlıkla "2004" gibi değerler üretiyordu.
  final match = RegExp(
    r'(?<!\d)(19\d{2}|20\d{2})(?!\d)',
  ).firstMatch(text.trim());
  if (match == null) return null;
  final year = int.tryParse(match.group(0)!);
  if (year == null || year < 1900 || year > 2100) return null;
  return year;
}

/// Xtream `rating` alanı "7.2" veya "7.2 / 10" gibi gelebilir.
double? _parseRating(Object? value) {
  if (value is num) return value.toDouble();
  final s = _str(value);
  if (s == null) return null;
  final match = RegExp(r'\d+(?:[.,]\d+)?').firstMatch(s);
  if (match == null) return null;
  return double.tryParse(match.group(0)!.replaceAll(',', '.'));
}

Object? _decode(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return null;
  try {
    return jsonDecode(trimmed);
  } on FormatException {
    // Bazı sunucular JSON öncesi/sonrası çöp karakter döndürebilir.
    final start = trimmed.indexOf(RegExp(r'[\[{]'));
    if (start > 0) {
      return jsonDecode(trimmed.substring(start));
    }
    rethrow;
  }
}

List<Map<String, dynamic>> _asMapList(Object? decoded) {
  if (decoded is List) {
    return decoded.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }
  if (decoded is Map) {
    // Bazı sunucular listeyi {"1": {...}} biçiminde sarmalar.
    final map = Map<String, dynamic>.from(decoded);
    for (final value in map.values) {
      if (value is List) {
        return value
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
      if (value is Map) {
        return value.values
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    }
  }
  return const [];
}

// -----------------------------------------------------------------------------
// Ayrıştırıcılar
// -----------------------------------------------------------------------------

XtreamAccountDto parseXtreamAccount(String jsonText) {
  final decoded = _decode(jsonText);
  if (decoded is! Map) {
    return const XtreamAccountDto(auth: false, status: 'Unknown');
  }
  final map = Map<String, dynamic>.from(decoded);
  final userInfo = map['user_info'];
  final serverInfo = map['server_info'];
  final user = userInfo is Map ? Map<String, dynamic>.from(userInfo) : const <String, dynamic>{};
  final server = serverInfo is Map ? Map<String, dynamic>.from(serverInfo) : const <String, dynamic>{};
  final authValue = user['auth'];
  final auth = authValue == true ||
      authValue == 1 ||
      authValue == '1' ||
      (user['status']?.toString().toLowerCase() == 'active');
  final status = _str(user['status']) ?? (auth ? 'Active' : 'Invalid');
  String? serverUrl;
  final host = _str(server['url']);
  if (host != null) {
    final httpsPort = _int(server['https_port']);
    final port = _int(server['port']);
    final protocol = _str(server['server_protocol']) ?? 'http';
    final usePort = httpsPort ?? port;
    serverUrl = usePort == null ? '$protocol://$host' : '$protocol://$host:$usePort';
  }
  return XtreamAccountDto(
    auth: auth,
    status: status,
    username: _str(user['username']),
    expiry: _str(user['exp_date']),
    maxConnections: _int(user['max_connections']),
    activeConnections: _int(user['active_cons']),
    serverUrl: serverUrl,
  );
}

List<XtreamCategoryDto> parseXtreamCategories(String jsonText) {
  final list = _asMapList(_decode(jsonText));
  return [
    for (final row in list)
      if (_str(row['category_id']) != null || _str(row['category_name']) != null)
        XtreamCategoryDto(
          id: _str(row['category_id']) ?? '0',
          name: _str(row['category_name']) ?? 'Other',
        ),
  ];
}

List<XtreamLiveStreamDto> parseXtreamLiveStreams(String jsonText) {
  final list = _asMapList(_decode(jsonText));
  final result = <XtreamLiveStreamDto>[];
  for (final row in list) {
    final id = _str(row['stream_id']);
    final name = _str(row['name']);
    if (id == null || name == null) continue;
    result.add(
      XtreamLiveStreamDto(
        streamId: id,
        name: name,
        categoryId: _str(row['category_id']) ?? '0',
        num: _int(row['num']),
        icon: _str(row['stream_icon']),
        epgChannelId: _str(row['epg_channel_id']),
        tvArchive: _int(row['tv_archive']) == 1,
      ),
    );
  }
  return result;
}

List<XtreamVodStreamDto> parseXtreamVodStreams(String jsonText) {
  final list = _asMapList(_decode(jsonText));
  final result = <XtreamVodStreamDto>[];
  for (final row in list) {
    final id = _str(row['stream_id']);
    final name = _str(row['name']);
    if (id == null || name == null) continue;
    result.add(
      XtreamVodStreamDto(
        streamId: id,
        name: name,
        categoryId: _str(row['category_id']) ?? '0',
        icon: _str(row['stream_icon']),
        rating: _parseRating(row['rating']),
        containerExtension: _str(row['container_extension']),
        // `added` bir zaman damgasıdır; yıl olarak kullanılmaz. Yıl yoksa
        // posterde gösterilmez, ayrıntı yanıtı gelince güncellenir.
        year:
            _parseYear(_str(row['year'])) ??
            _parseYear(_str(row['releaseDate'])),
      ),
    );
  }
  return result;
}

List<XtreamSeriesDto> parseXtreamSeries(String jsonText) {
  final list = _asMapList(_decode(jsonText));
  final result = <XtreamSeriesDto>[];
  for (final row in list) {
    final id = _str(row['series_id']);
    final name = _str(row['name']);
    if (id == null || name == null) continue;
    final releaseDate = _str(row['releaseDate']);
    result.add(
      XtreamSeriesDto(
        seriesId: id,
        name: name,
        categoryId: _str(row['category_id']) ?? '0',
        cover: _str(row['cover']),
        plot: _str(row['plot']),
        cast: _str(row['cast']),
        genre: _str(row['genre']),
        releaseDate: releaseDate,
        rating: _parseRating(row['rating']),
        episodeRunTime: _int(row['episode_run_time']),
        year: _parseYear(releaseDate) ?? _parseYear(_str(row['year'])),
      ),
    );
  }
  return result;
}

XtreamSeriesInfoDto parseXtreamSeriesInfo(
  String jsonText, {
  required String seriesId,
}) {
  final decoded = _decode(jsonText);
  final info = decoded is Map ? Map<String, dynamic>.from(decoded) : const <String, dynamic>{};
  final seasons = <String, String>{};
  final seasonsRaw = info['seasons'];
  if (seasonsRaw is List) {
    for (final season in seasonsRaw.whereType<Map>()) {
      final number = _int(season['season_number']);
      final name = _str(season['name']);
      if (number != null && name != null) seasons['$number'] = name;
    }
  }

  final episodes = <XtreamEpisodeDto>[];
  final episodesRaw = info['episodes'];
  if (episodesRaw is Map) {
    episodesRaw.forEach((seasonKey, value) {
      if (value is! List) return;
      final mapSeason = int.tryParse(seasonKey.toString());
      for (final raw in value.whereType<Map>()) {
        final row = Map<String, dynamic>.from(raw);
        final id = _str(row['id']);
        final title = _str(row['title']);
        if (id == null) continue;
        final season = _int(row['season']) ?? mapSeason ?? 0;
        final episodeNum = _int(row['episode_num']) ?? 0;
        final episodeInfo = row['info'] is Map
            ? Map<String, dynamic>.from(row['info'] as Map)
            : const <String, dynamic>{};
        final durationSeconds = _int(episodeInfo['duration_seconds']);
        episodes.add(
          XtreamEpisodeDto(
            id: id,
            seriesId: seriesId,
            season: season,
            episodeNum: episodeNum,
            title: title ?? '${season}x$episodeNum',
            containerExtension: _str(row['container_extension']),
            plot: _str(episodeInfo['plot']),
            durationSeconds: (durationSeconds != null && durationSeconds > 0)
                ? durationSeconds
                : _durationFromText(_str(episodeInfo['duration'])),
            image: _str(episodeInfo['movie_image']),
            rating: _parseRating(episodeInfo['rating']),
          ),
        );
      }
    });
  }
  episodes.sort((a, b) {
    final s = a.season.compareTo(b.season);
    return s != 0 ? s : a.episodeNum.compareTo(b.episodeNum);
  });
  final infoRaw = info['info'];
  final seriesInfo = infoRaw is Map
      ? Map<String, dynamic>.from(infoRaw)
      : const <String, dynamic>{};
  return XtreamSeriesInfoDto(
    seriesId: seriesId,
    seasonNumbers: seasons,
    episodes: episodes,
    plot: _str(seriesInfo['plot']) ?? _str(seriesInfo['description']),
    cover: _str(seriesInfo['cover']),
    genre: _str(seriesInfo['genre']),
    cast: _str(seriesInfo['cast']),
    rating: _parseRating(seriesInfo['rating']),
    year:
        _parseYear(_str(seriesInfo['releaseDate'])) ??
        _parseYear(_str(seriesInfo['releasedate'])) ??
        _parseYear(_str(seriesInfo['year'])),
  );
}

/// Xtream `get_vod_info` yanıtını ayrıştırır.
XtreamVodInfoDto parseXtreamVodInfo(String jsonText) {
  final decoded = _decode(jsonText);
  final map = decoded is Map
      ? Map<String, dynamic>.from(decoded)
      : const <String, dynamic>{};
  final infoRaw = map['info'];
  final info = infoRaw is Map
      ? Map<String, dynamic>.from(infoRaw)
      : const <String, dynamic>{};
  final dataRaw = map['movie_data'];
  final data = dataRaw is Map
      ? Map<String, dynamic>.from(dataRaw)
      : const <String, dynamic>{};
  final duration = _int(info['duration_secs']);
  return XtreamVodInfoDto(
    plot: _str(info['plot']) ?? _str(info['description']),
    movieImage:
        _str(info['movie_image']) ??
        _str(info['cover_big']) ??
        _str(data['stream_icon']),
    durationSeconds: (duration != null && duration > 0)
        ? duration
        : _durationFromText(_str(info['duration'])),
    rating: _parseRating(info['rating']),
    year:
        _parseYear(_str(info['releasedate'])) ??
        _parseYear(_str(info['release_date'])) ??
        _parseYear(_str(info['year'])) ??
        _parseYear(_str(data['year'])),
    containerExtension: _str(data['container_extension']),
    genre: _str(info['genre']),
    cast: _str(info['cast']),
  );
}

/// "01:23:45" veya "45:12" biçimindeki süreyi saniyeye çevirir.
int? _durationFromText(String? text) {
  if (text == null) return null;
  final parts = text.split(':').map((p) => int.tryParse(p.trim())).toList();
  if (parts.any((p) => p == null)) return null;
  var seconds = 0;
  for (final part in parts) {
    seconds = seconds * 60 + part!;
  }
  return seconds > 0 ? seconds : null;
}
