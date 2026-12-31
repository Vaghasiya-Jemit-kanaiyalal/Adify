import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:postermint/data/contracts/models.dart';
import 'package:postermint/data/remote/supabase_config.dart';
import 'package:postermint/data/remote/supabase_repositories.dart';
import 'package:postermint/features/editor/editor_history.dart';
import 'package:postermint/features/export/photo_validator.dart';

void main() {
  group('EditorHistory undo/redo & memory cap', () {
    test('supports undo/redo and clears redo branch on new push', () {
      final EditorHistory<String> h = EditorHistory<String>('v1', maxDepth: 3);
      h.push('v2');
      h.push('v3');
      expect(h.undo(), 'v2');
      expect(h.undo(), 'v1');
      expect(h.canUndo, isFalse);
      expect(h.redo(), 'v2');

      h.push('v2b');
      expect(h.canRedo, isFalse);
      expect(h.current, 'v2b');
    });

    test('caps undo depth to protect low-end RAM devices', () {
      final EditorHistory<int> h = EditorHistory<int>(0, maxDepth: 3);
      for (int i = 1; i <= 10; i++) {
        h.push(i);
      }
      expect(h.undoDepth, 3);
      expect(h.current, 10);
    });
  });

  group('PhotoValidator magic bytes & SVG block (S-08)', () {
    test('accepts valid PNG, JPEG, and WebP magic bytes', () {
      final Uint8List png = Uint8List.fromList(<int>[
        0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, 0, 0,
      ]);
      final Uint8List jpeg = Uint8List.fromList(<int>[0xFF, 0xD8, 0xFF, 0xE0]);
      final Uint8List webp = Uint8List.fromList(<int>[
        0x52, 0x49, 0x46, 0x46, 0, 0, 0, 0, 0x57, 0x45, 0x42, 0x50,
      ]);

      expect(PhotoValidator.validateBytes(png, fileName: 'a.png'), isA<ValidPhoto>());
      expect(PhotoValidator.validateBytes(jpeg, fileName: 'a.jpg'), isA<ValidPhoto>());
      expect(PhotoValidator.validateBytes(webp, fileName: 'a.webp'), isA<ValidPhoto>());
    });

    test('rejects SVG even if disguised with PNG bytes', () {
      final Uint8List png = Uint8List.fromList(<int>[
        0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
      ]);
      final PhotoValidationResult res =
          PhotoValidator.validateBytes(png, fileName: 'xss.svg');
      expect(res, isA<InvalidPhoto>());
    });

    test('rejects fake .png with plain text content', () {
      final Uint8List fake = Uint8List.fromList('<svg></svg>'.codeUnits);
      expect(
        PhotoValidator.validateBytes(fake, fileName: 'fake.png'),
        isA<InvalidPhoto>(),
      );
    });
  });

  group('Billing & config safety (S-01)', () {
    test('EntitlementInfo checks expiry timestamp', () {
      final EntitlementInfo active = EntitlementInfo(
        plan: PlanTier.pro,
        status: 'active',
        expiresAt: DateTime.now().toUtc().add(const Duration(days: 5)),
      );
      final EntitlementInfo expired = EntitlementInfo(
        plan: PlanTier.pro,
        status: 'active',
        expiresAt: DateTime.now().toUtc().subtract(const Duration(days: 1)),
      );
      expect(active.isPro, isTrue);
      expect(expired.isPro, isFalse);
      expect(const EntitlementInfo.free().isPro, isFalse);
    });

    test('obfuscatedAccountIdFor produces deterministic 64-char SHA-256 hex', () {
      final String a = SupabaseBillingRepository.obfuscatedAccountIdFor('u_1');
      final String b = SupabaseBillingRepository.obfuscatedAccountIdFor('u_1');
      final String c = SupabaseBillingRepository.obfuscatedAccountIdFor('u_2');
      expect(a.length, 64);
      expect(a, b);
      expect(a, isNot(c));
    });

    test('SupabaseConfig stays unconfigured when dart-define not supplied', () {
      expect(SupabaseConfig.isConfigured, isFalse);
    });
  });
}
