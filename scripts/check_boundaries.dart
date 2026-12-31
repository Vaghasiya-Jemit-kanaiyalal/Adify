import 'dart:io';

/// Mechanical CI check enforcing PosterMint's strict module boundaries (`AGENTS.md`).
///
/// Run: `dart run scripts/check_boundaries.dart`
/// Exit code 0 = clean, 1 = boundary violation found.
void main() {
  final List<String> violations = <String>[];

  // 1. packages/renderer must stay pure Dart (zero UI, DB, network, plugin imports).
  _scanDir(
    Directory('packages/renderer/lib'),
    forbiddenPatterns: <RegExp>[
      RegExp(r"""import\s+['"]package:flutter/"""),
      RegExp(r"""import\s+['"]package:supabase_flutter/"""),
      RegExp(r"""import\s+['"]package:supabase/"""),
      RegExp(r"""import\s+['"]package:drift/"""),
      RegExp(r"""import\s+['"]package:http/"""),
      RegExp(r"""import\s+['"]package:dio/"""),
      RegExp(r"""import\s+['"]dart:io['"]"""),
      RegExp(r"""import\s+['"]dart:html['"]"""),
      RegExp(r"""import\s+['"]dart:ui['"]"""),
    ],
    reason: 'packages/renderer must remain pure Dart with no UI/DB/network/IO',
    violations: violations,
  );

  // 2. lib/features must never bypass repository contracts.
  _scanDir(
    Directory('lib/features'),
    forbiddenPatterns: <RegExp>[
      RegExp(r"""import\s+['"]package:supabase_flutter/"""),
      RegExp(r"""import\s+['"]package:supabase/"""),
      RegExp(r"""import\s+['"]package:drift/"""),
      RegExp(r"""import\s+['"].*data/remote/"""),
      RegExp(r"""import\s+['"].*data/local/"""),
      RegExp(r"""import\s+['"].*data/repositories/"""),
    ],
    reason: 'lib/features must depend on repository contracts, not remote/local adapters',
    violations: violations,
  );

  // 3. lib/core must never import features or remote adapters.
  _scanDir(
    Directory('lib/core'),
    forbiddenPatterns: <RegExp>[
      RegExp(r"""import\s+['"].*features/"""),
      RegExp(r"""import\s+['"].*data/remote/"""),
    ],
    reason: 'lib/core must not depend on features or data/remote',
    violations: violations,
  );

  if (violations.isNotEmpty) {
    stderr.writeln('BOUNDARY CHECK FAILED (${violations.length} violations):');
    for (final String v in violations) {
      stderr.writeln('  - $v');
    }
    exit(1);
  }

  stdout.writeln('BOUNDARY CHECK PASSED: 0 forbidden cross-layer imports.');
}

void _scanDir(
  Directory dir, {
  required List<RegExp> forbiddenPatterns,
  required String reason,
  required List<String> violations,
}) {
  if (!dir.existsSync()) {
    return;
  }
  for (final FileSystemEntity entity in dir.listSync(recursive: true)) {
    if (entity is! File || !entity.path.endsWith('.dart')) {
      continue;
    }
    final List<String> lines = entity.readAsLinesSync();
    for (int i = 0; i < lines.length; i++) {
      final String line = lines[i].trim();
      for (final RegExp pattern in forbiddenPatterns) {
        if (pattern.hasMatch(line)) {
          violations.add('${entity.path}:${i + 1} -> "$line" ($reason)');
        }
      }
    }
  }
}
