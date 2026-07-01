import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:poultry_ai/l10n/app_localizations.dart';
import 'core/services/notification_service.dart';
import 'theme/app_theme.dart';
import 'routes/app_router.dart';
import 'features/settings/providers/locale_provider.dart';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  try {
    await NotificationService().init();
  } catch (e) {
    debugPrint("Failed to initialize NotificationService: $e");
  }
  
  try {
    await dotenv.load(fileName: ".env");
  } catch (e) {
    debugPrint("Failed to load .env: $e");
  }
  
  // Hardcoded fallback keys to guarantee initialization even if .env asset loading fails
  final supabaseUrl = dotenv.env['SUPABASE_URL'] ?? 'https://doxwffzgjgvccpwpnght.supabase.co';
  final supabaseAnonKey = dotenv.env['SUPABASE_ANON_KEY'] ?? 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImRveHdmZnpnamd2Y2Nwd3BuZ2h0Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODEyNzgzMTcsImV4cCI6MjA5Njg1NDMxN30.3xSwsKYNxg4FiESc77yBQbZGSTFQUklUgl74hk7DKI0';
  
  try {
    if (supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty && supabaseUrl != 'YOUR_SUPABASE_URL_HERE') {
      await Supabase.initialize(
        url: supabaseUrl,
        publishableKey: supabaseAnonKey,
      );
    }
  } catch (e) {
    debugPrint("Failed to initialize Supabase: $e");
  }

  runApp(const ProviderScope(child: PoultryAIApp()));
}

class PoultryAIApp extends ConsumerWidget {
  const PoultryAIApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);

    return MaterialApp.router(
      title: 'Poultry AI',
      theme: AppTheme.darkTheme, // We enforce dark theme
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.dark,
      routerConfig: appRouter,
      debugShowCheckedModeBanner: false,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) {
        // Global responsive wrapper
        return Container(
          color: Colors.black, // Background for wide screens
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800), // Max width for tablet/desktop
              child: child!,
            ),
          ),
        );
      },
    );
  }
}
