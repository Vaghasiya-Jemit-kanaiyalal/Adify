import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app_router.dart';
import 'app/mobile_preview_frame.dart';
import 'app/providers.dart';
import 'core/l10n/app_strings.dart';
import 'core/security/log_redactor.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/go_poster_splash.dart';
import 'data/remote/supabase_config.dart';
import 'features/export/export_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Remove any leftover temp exports from previous sessions (`S-17`).
  unawaited(const ExportService().cleanupTempExports());

  if (SupabaseConfig.isConfigured) {
    SupabaseConfig.assertSafeClientKey();
    await Supabase.initialize(
      url: SupabaseConfig.url,
      anonKey: SupabaseConfig.anonKey,
    );
    AppLogger.info('Boot', 'Supabase initialized with public anon config');
  }

  runApp(const ProviderScope(child: PosterMintApp()));
}

class PosterMintApp extends ConsumerWidget {
  const PosterMintApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLanguage language = ref.watch(appLanguageProvider);
    return MaterialApp.router(
      title: 'GO Poster',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      locale: Locale(language.code),
      supportedLocales: const <Locale>[
        Locale('en'),
        Locale('hi'),
        Locale('gu'),
      ],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: appRouter,
      builder: (BuildContext context, Widget? child) {
        if (child == null) {
          return const SizedBox.shrink();
        }
        return MobilePreviewFrame(
          child: GoPosterSplashOverlay(child: child),
        );
      },
    );
  }
}
