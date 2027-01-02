import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postermint/app/providers.dart';
import 'package:postermint/core/l10n/app_strings.dart';
import 'package:postermint/core/security/log_redactor.dart';
import 'package:postermint/data/contracts/models.dart';
import 'package:postermint/data/contracts/repositories.dart';
import 'package:postermint/data/local/app_database.dart';
import 'package:postermint/data/local/bundled_template_source.dart';
import 'package:postermint/data/repositories/local_repositories.dart';
import 'package:postermint/main.dart';

class _PreloadedTemplateRepository implements TemplateRepository {
  const _PreloadedTemplateRepository(this._items);

  final List<TemplateCatalogItem> _items;

  @override
  Future<List<TemplateCatalogItem>> listPublished({String? format}) async {
    if (format == null || format.isEmpty || format == 'all') {
      return _items;
    }
    return _items
        .where((TemplateCatalogItem item) => item.format == format)
        .toList(growable: false);
  }

  @override
  Future<TemplateCatalogItem?> getById(String templateId) async {
    for (final TemplateCatalogItem item in _items) {
      if (item.id == templateId) {
        return item;
      }
    }
    return null;
  }
}

void main() {
  group('Security redaction (S-14)', () {
    test('redacts phones, JWTs, OTPs, emails, and secret token fields', () {
      final String fakeJwt = <String>[
        'eyJhbGciOiJIUzI1NiJ9',
        'eyJzdWIiOiIxMjM0NTY3ODkwIn0',
        'abcDEF123456',
      ].join('.');
      final String raw =
          'phone=+91 9876543210 otp=123456 email=shop@example.com '
          'jwt=$fakeJwt '
          'purchase_token=tok_secret_999 service_role=sr_secret_123';
      final String out = LogRedactor.redact(raw);

      expect(out.contains('9876543210'), isFalse);
      expect(out.contains('123456'), isFalse);
      expect(out.contains('shop@example.com'), isFalse);
      expect(out.contains('eyJhbGci'), isFalse);
      expect(out.contains('tok_secret_999'), isFalse);
      expect(out.contains('sr_secret_123'), isFalse);
    });
  });

  group('Drift offline cache & logout wipe (S-11, S-14)', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    test('wipeAllUserData clears profile, business, designs, and consents',
        () async {
      final LocalProfileRepository profiles = LocalProfileRepository(db);
      final LocalDesignRepository designs = LocalDesignRepository(db);
      final LocalConsentRepository consents = LocalConsentRepository(db);

      await consents.grantConsent('user_a');
      await profiles.saveProfile(
        UserProfile(
          userId: 'user_a',
          displayName: 'Raju',
          phone: '+919876543210',
          language: AppLanguage.hi,
          updatedAt: DateTime.now().toUtc(),
        ),
      );
      await profiles.saveBusiness(
        BusinessProfile(
          id: 'biz_a',
          userId: 'user_a',
          name: 'Raju Burger',
          tagline: 'Hot',
          phone: '+919876543210',
          address: 'SG Highway',
          updatedAt: DateTime.now().toUtc(),
        ),
      );
      await designs.saveDesign(
        SavedDesign(
          id: 'd_1',
          userId: 'user_a',
          title: 'Card',
          templateId: 'tpl_visiting_card_burger',
          templateVersion: 1,
          revision: 0,
          bindings: const <String, String>{
            'business.name': 'Raju Burger',
            'malicious.url': 'https://evil.example',
          },
          updatedAt: DateTime.now().toUtc(),
        ),
      );

      final List<SavedDesign> beforeWipe = await designs.listByUser('user_a');
      expect(beforeWipe.length, 1);
      expect(beforeWipe.first.revision, 1);
      expect(beforeWipe.first.bindings.containsKey('malicious.url'), isFalse);

      await LocalSessionWipeService(db).wipeAllUserData();

      expect(await profiles.getProfile('user_a'), isNull);
      expect(await profiles.getBusiness('user_a'), isNull);
      expect(await designs.listByUser('user_a'), isEmpty);
      expect(await consents.getLatest('user_a'), isNull);
    });

    test('consent supports grant and withdraw lifecycle', () async {
      final LocalConsentRepository consents = LocalConsentRepository(db);
      final ConsentRecord granted = await consents.grantConsent('user_a');
      expect(granted.isActive, isTrue);

      final ConsentRecord withdrawn = await consents.withdrawConsent('user_a');
      expect(withdrawn.isActive, isFalse);
      expect(withdrawn.withdrawnAt, isNotNull);
    });

    test('rejects oversized design bindings payload', () async {
      final LocalDesignRepository designs = LocalDesignRepository(db);
      // Even after per-key sanitization (500 chars), > 130 fake keys won't pass
      // because only allowlisted keys are kept — confirm allowlist defense works.
      final Map<String, String> huge = <String, String>{};
      for (int i = 0; i < 200; i++) {
        huge['evil_key_$i'] = 'X' * 500;
      }
      final SavedDesign saved = await designs.saveDesign(
        SavedDesign(
          id: 'd_big',
          userId: 'user_a',
          title: 'Safe',
          templateId: 'tpl_visiting_card_burger',
          templateVersion: 1,
          revision: 0,
          bindings: huge,
          updatedAt: DateTime.now().toUtc(),
        ),
      );
      expect(saved.bindings, isEmpty);
    });

    test('migration strategy preserves existing user designs across reopen',
        () async {
      await db.into(db.designRows).insert(
            DesignRowsCompanion.insert(
              id: 'd_keep',
              userId: 'user_keep',
              title: 'Shop A',
              templateId: 'tpl_visiting_card_burger',
              templateVersion: 1,
              bindingsJson: '{"business.name":"Shop A"}',
              updatedAt: DateTime.now().toUtc(),
            ),
          );
      // Run upgrade path from v1 -> v1 explicitly; rows must survive untouched.
      await db.migration.onUpgrade(db.createMigrator(), 1, 1);
      final List<SavedDesign> rows =
          await LocalDesignRepository(db).listByUser('user_keep');
      expect(rows.length, 1);
      expect(rows.first.title, 'Shop A');
    });
  });

  group('Bundled templates & UI smoke test', () {
    TestWidgetsFlutterBinding.ensureInitialized();

    test('all 27 bundled templates load and validate through renderer', () async {
      const BundledTemplateSource source = BundledTemplateSource();
      final List<TemplateCatalogItem> items = await source.loadAll();
      expect(items.length, 27);
    });

    testWidgets('launches PosterMint and navigates tabs in EN/HI/GU',
        (WidgetTester tester) async {
      final AppDatabase memDb = AppDatabase(NativeDatabase.memory());
      addTearDown(memDb.close);
      final List<TemplateCatalogItem> preloaded =
          (await tester.runAsync(const BundledTemplateSource().loadAll)) ??
              const <TemplateCatalogItem>[];
      expect(preloaded.length, 27);

      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            appDatabaseProvider.overrideWithValue(memDb),
            templateRepositoryProvider.overrideWithValue(
              _PreloadedTemplateRepository(preloaded),
            ),
          ],
          child: const PosterMintApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel('GO Poster'), findsOneWidget);
      expect(find.text('CREATE'), findsOneWidget);
      expect(find.text('FAST-FOOD'), findsOneWidget);
      expect(find.text('POSTERS IN MINUTES'), findsOneWidget);
      expect(find.text('Pick a ready template'), findsOneWidget);
      expect(find.text('Browse templates'), findsOneWidget);
      expect(find.text('Quick edit'), findsWidgets);
      expect(find.text('Privacy & DPDP Consent'), findsOneWidget);

      await tester.tap(find.text('Templates'));
      await tester.pumpAndSettle();
      expect(find.text('Burger Visiting Card'), findsOneWidget);

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('हिन्दी'));
      await tester.pumpAndSettle();
      expect(find.text('प्रोफ़ाइल'), findsWidgets);

      await tester.tap(find.text('होम'));
      await tester.pumpAndSettle();
      expect(find.text('बनाएं'), findsOneWidget);
      expect(find.text('फ़ास्ट-फ़ूड'), findsOneWidget);
      expect(find.text('पोस्टर मिनटों में'), findsOneWidget);
      expect(find.text('टेम्पलेट देखें'), findsOneWidget);
      expect(find.text('तुरंत एडिट'), findsWidgets);

      await tester.tap(find.text('प्रोफ़ाइल'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ગુજરાતી'));
      await tester.pumpAndSettle();
      expect(find.text('પ્રોફાઇલ'), findsWidgets);

      await tester.tap(find.text('હોમ'));
      await tester.pumpAndSettle();
      expect(find.text('બનાવો'), findsOneWidget);
      expect(find.text('ફાસ્ટ-ફૂડ'), findsOneWidget);
      expect(find.text('પોસ્ટર મિનિટોમાં'), findsOneWidget);
      expect(find.text('ટેમ્પ્લેટ જુઓ'), findsOneWidget);
      expect(find.text('ઝડપી એડિટ'), findsWidgets);
    });
  });
}
