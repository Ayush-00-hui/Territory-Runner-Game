import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Design System Lint & Token Hygiene Tests', () {
    final libDir = Directory('lib');

    test('lib/ contains zero colored or non-neutral BoxShadow glows', () {
      expect(libDir.existsSync(), isTrue);

      final violations = <String>[];
      final coloredShadowRegex = RegExp(
        r'BoxShadow\s*\(\s*color:\s*(AppColors\.(accent|primary|rival|warning|error|info|gold)|(?!(Colors\.black|Color\(0x[0-9a-fA-F]*000000\))))',
      );

      for (final entity in libDir.listSync(recursive: true)) {
        if (entity is File && entity.path.endsWith('.dart')) {
          final content = entity.readAsStringSync();
          if (coloredShadowRegex.hasMatch(content)) {
            final lines = entity.readAsLinesSync();
            for (var i = 0; i < lines.length; i++) {
              if (coloredShadowRegex.hasMatch(lines[i])) {
                violations.add('${entity.path}:${i + 1} -> ${lines[i].trim()}');
              }
            }
          }
        }
      }

      expect(
        violations,
        isEmpty,
        reason:
            'Zero-glow violation: colored/non-neutral BoxShadow found:\n${violations.join('\n')}',
      );
    });

    test('lib/ contains zero hard-coded fontSize declarations outside theme', () {
      expect(libDir.existsSync(), isTrue);

      final violations = <String>[];
      final fontSizeRegex = RegExp(r'\bfontSize:\s*(\d+(\.\d+)?)');

      for (final entity in libDir.listSync(recursive: true)) {
        if (entity is File && entity.path.endsWith('.dart')) {
          final normalized = entity.path.replaceAll('\\', '/');
          // Allow theme typography definition file and offscreen image generator
          if (normalized.contains('lib/ui/theme/app_text.dart')) {
            continue;
          }

          final lines = entity.readAsLinesSync();
          for (var i = 0; i < lines.length; i++) {
            final line = lines[i];
            if (line.trim().startsWith('//') || line.trim().startsWith('*')) {
              continue;
            }
            if (fontSizeRegex.hasMatch(line)) {
              violations.add('$normalized:${i + 1} -> ${line.trim()}');
            }
          }
        }
      }

      expect(
        violations,
        isEmpty,
        reason:
            'Hardcoded fontSize violations found in UI code:\n${violations.take(15).join('\n')}\n...total ${violations.length} violations.',
      );
    });
  });
}
