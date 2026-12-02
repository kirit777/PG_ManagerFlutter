import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pg_manager/core/constants/app_constants.dart';
import 'package:pg_manager/core/services/firebase_bootstrap_service.dart';
import 'package:pg_manager/core/services/hive_cache_service.dart';
import 'package:pg_manager/core/services/local_storage_service.dart';
import 'package:pg_manager/core/theme/app_theme.dart';
import 'package:pg_manager/presentation/providers/theme_provider.dart';
import 'package:pg_manager/presentation/routes/app_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  final sharedPreferences = await SharedPreferences.getInstance();
  final hiveCacheService = HiveCacheService();
  await hiveCacheService.initialize();

  final firebaseBootstrapService = FirebaseBootstrapService();
  await firebaseBootstrapService.initialize();

  runApp(
    ProviderScope(
      overrides: [
        localStorageServiceProvider.overrideWithValue(
          LocalStorageService(sharedPreferences),
        ),
        hiveCacheServiceProvider.overrideWithValue(hiveCacheService),
        firebaseBootstrapServiceProvider.overrideWithValue(
          firebaseBootstrapService,
        ),
      ],
      child: const PgManagerApp(),
    ),
  );
}

class PgManagerApp extends ConsumerWidget {
  const PgManagerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: router,
      supportedLocales: AppConstants.supportedLocales,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}