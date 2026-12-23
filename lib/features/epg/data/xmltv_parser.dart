import 'dart:io';

import 'package:xml/xml_events.dart';

import '../../../core/utils/text_encoding.dart';

/// XMLTV ayrıştırılmış program kaydı (henüz veritabanına yazılmamış).
class EpgProgrammeDraft {
  const EpgProgrammeDraft({
    required this.channelId,
    required this.startUtc,
    required this.endUtc,
    required this.title,
    this.description,
    this.category,
  });

  final String channelId;
  final DateTime startUtc;
  final DateTime endUtc;
  final String title;
  final String? description;
  final String? category;
}

/// XMLTV ayrıştırma sonucu.
class ParsedEpg {
  const ParsedEpg({required this.programmes, required this.channelNames});

  final List<EpgProgrammeDraft> programmes;

  /// XMLTV `channel/@id` (küçük harf) → görünen ad.
  final Map<String, String> channelNames;
}

/// Gzip'li ya da düz XMLTV baytlarını metne çevirir.
///
/// UTF-8 geçersizse Windows-1254'e düşer; Türkçe program adları bozulmaz.
String decodeXmltvBytes(List<int> bytes) {
  if (bytes.length >= 2 && bytes[0] == 0x1f && bytes[1] == 0x8b) {
    return decodeTextBytes(gzip.decode(bytes));
  }
  return decodeTextBytes(bytes);
}

/// XMLTV Tarih biçimlerini UTC'ye çevirir.
///
/// `YYYYMMDDhhmmss +HHMM`, `YYYYMMDDhhmmss`, `YYYYMMDDhhmm +HHMM` ve ISO-8601
/// biçimlerini destekler. Saat dilimi belirtilmemişse UTC kabul edilir.
DateTime? parseXmltvDate(String? raw) {
  if (raw == null) return null;
  final s = raw.trim();
  if (s.isEmpty) return null;

  final compact = RegExp(
    r'^(\d{4})(\d{2})(\d{2})(\d{2})(\d{2})(\d{2})?\s*(Z|[+-]\d{2}:?\d{2})?$',
  ).firstMatch(s);
  if (compact != null) {
    final year = int.parse(compact.group(1)!);
    final month = int.parse(compact.group(2)!);
    final day = int.parse(compact.group(3)!);
    final hour = int.parse(compact.group(4)!);
    final minute = int.parse(compact.group(5)!);
    final second = int.tryParse(compact.group(6) ?? '') ?? 0;
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    if (hour > 23 || minute > 59 || second > 59) return null;
    final base = DateTime.utc(year, month, day, hour, minute, second);
    // 31 Şubat gibi takvimde olmayan tarihler DateTime.utc tarafından
    // sessizce kaydırılır; bileşenlerin geri okunması bunu yakalar.
    if (base.year != year ||
        base.month != month ||
        base.day != day ||
        base.hour != hour ||
        base.minute != minute ||
        base.second != second) {
      return null;
    }
    final tz = compact.group(7);
    if (tz == null || tz == 'Z') return base;
    final sign = tz.startsWith('-') ? -1 : 1;
    final digits = tz.substring(1).replaceAll(':', '');
    final offHours = int.parse(digits.substring(0, 2));
    final offMinutes = int.parse(digits.substring(2, 4));
    if (offHours > 23 || offMinutes > 59) return null;
    final offset = Duration(hours: offHours, minutes: offMinutes);
    return sign > 0 ? base.subtract(offset) : base.add(offset);
  }

  // ISO-8601: saat dilimi belirtilmemişse yerel saat değil UTC kabul edilir.
  final iso = RegExp(
    r'^\d{4}-\d{2}-\d{2}[T ]\d{2}:\d{2}(:\d{2}(\.\d+)?)?$',
  ).hasMatch(s);
  final parsed = DateTime.tryParse(iso ? '${s}Z' : s);
  return parsed?.toUtc();
}

String? _localName(String name) {
  final colon = name.indexOf(':');
  return colon == -1 ? name : name.substring(colon + 1);
}

/// XMLTV belgesini olay tabanlı (DOM oluşturmadan) ayrıştırır.
///
/// Çok büyük EPG dosyalarında bellek kullanımını düşük tutmak için
/// `parseEvents` akışı kullanılır. Girdi isolate içinde çağrılmalıdır.
ParsedEpg parseXmltv(String xml) {
  final programmes = <EpgProgrammeDraft>[];
  final channelNames = <String, String>{};

  String? currentChannelId;
  String? currentChannelDisplayName;
  bool inProgramme = false;
  String? programmeChannel;
  DateTime? programmeStart;
  DateTime? programmeEnd;
  String? programmeTitle;
  String? programmeDescription;
  String? programmeCategory;
  String? activeField;
  final textBuffer = StringBuffer();

  void resetField() {
    activeField = null;
    textBuffer.clear();
  }

  void finishProgramme() {
    if (!inProgramme) return;
    final title = (programmeTitle ?? '').trim();
    final channel = programmeChannel;
    final start = programmeStart;
    final end = programmeEnd;
    if (channel != null &&
        start != null &&
        end != null &&
        end.isAfter(start) &&
        title.isNotEmpty) {
      programmes.add(
        EpgProgrammeDraft(
          channelId: channel,
          startUtc: start,
          endUtc: end,
          title: title,
          description: _nullIfBlank(programmeDescription),
          category: _nullIfBlank(programmeCategory),
        ),
      );
    }
    inProgramme = false;
    programmeChannel = null;
    programmeStart = null;
    programmeEnd = null;
    programmeTitle = null;
    programmeDescription = null;
    programmeCategory = null;
    resetField();
  }

  for (final event in parseEvents(xml)) {
    if (event is XmlStartElementEvent) {
      final local = _localName(event.name) ?? '';
      if (local == 'channel') {
        finishProgramme();
        currentChannelId =
            _attr(event, 'id')?.trim().toLowerCase();
        currentChannelDisplayName = null;
        resetField();
        continue;
      }
      if (local == 'display-name' && currentChannelId != null && !inProgramme) {
        activeField = 'display-name';
        textBuffer.clear();
        continue;
      }
      if (local == 'programme') {
        finishProgramme();
        currentChannelId = null;
        inProgramme = true;
        programmeChannel = _attr(event, 'channel')?.trim().toLowerCase();
        programmeStart = parseXmltvDate(_attr(event, 'start'));
        programmeEnd = parseXmltvDate(_attr(event, 'stop'));
        resetField();
        continue;
      }
      if (inProgramme) {
        if ((local == 'title' ||
                local == 'desc' ||
                local == 'category' ||
                local == 'sub-title') &&
            !event.isSelfClosing) {
          activeField ??= local;
          if (activeField == local) textBuffer.clear();
        }
      }
      continue;
    }

    if (event is XmlTextEvent || event is XmlCDATAEvent) {
      final text = event is XmlTextEvent
          ? event.value
          : (event as XmlCDATAEvent).value;
      if (activeField != null) textBuffer.write(text);
      continue;
    }

    if (event is XmlEndElementEvent) {
      final local = _localName(event.name) ?? '';
      if (local == 'display-name' && activeField == 'display-name') {
        final name = textBuffer.toString().trim();
        if (currentChannelId != null &&
            currentChannelDisplayName == null &&
            name.isNotEmpty) {
          currentChannelDisplayName = name;
          channelNames[currentChannelId] = name;
        }
        resetField();
        continue;
      }
      if (local == 'channel') {
        currentChannelId = null;
        currentChannelDisplayName = null;
        resetField();
        continue;
      }
      if (inProgramme && activeField == local) {
        final value = textBuffer.toString().trim();
        switch (local) {
          case 'title':
            programmeTitle ??= value;
          case 'desc':
          case 'sub-title':
            programmeDescription ??= value;
          case 'category':
            programmeCategory ??= value;
        }
        resetField();
        continue;
      }
      if (local == 'programme') {
        finishProgramme();
      }
    }
  }
  finishProgramme();

  return ParsedEpg(programmes: programmes, channelNames: channelNames);
}

String? _attr(XmlStartElementEvent event, String name) {
  for (final attr in event.attributes) {
    if (attr.name.toLowerCase() == name) return attr.value;
  }
  return null;
}

String? _nullIfBlank(String? value) {
  final trimmed = value?.trim();
  if (trimmed == null || trimmed.isEmpty) return null;
  return trimmed.length > 2000 ? trimmed.substring(0, 2000) : trimmed;
}
