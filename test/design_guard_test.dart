import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Tasarım sistemi koruması: gradyan, gölge, blur ve tema dışı renk
/// literalleri kaynak kodda bulunmamalıdır.
void main() {
  test('lib altında yasaklı görsel efektler ve sabit renkler yoktur', () {
    final root = Directory('lib');
    expect(root.existsSync(), isTrue);
    final offenders = <String>[];
    final forbidden = <RegExp>[
      RegExp(r'\bLinearGradient\b'),
      RegExp(r'\bRadialGradient\b'),
      RegExp(r'\bSweepGradient\b'),
      RegExp(r'\bBoxShadow\b'),
      RegExp(r'\bBackdropFilter\b'),
      RegExp(r'\bImageFilter\b'),
      RegExp(r'\bShadow\('),
      RegExp(r'\bColor\(0x'),
    ];
    for (final entity in root.listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final path = entity.path.replaceAll('\\', '/');
      if (path.endsWith('.g.dart') ||
          path.startsWith('lib/core/theme/') ||
          path.startsWith('lib/l10n/gen/')) {
        continue;
      }
      final lines = entity.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (line.trimLeft().startsWith('//')) continue;
        for (final pattern in forbidden) {
          if (pattern.hasMatch(line)) {
            offenders.add('$path:${i + 1}: ${line.trim()}');
          }
        }
      }
    }
    expect(offenders, isEmpty, reason: offenders.join('\n'));
  });
}
