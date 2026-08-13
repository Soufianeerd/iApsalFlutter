import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:device_preview/device_preview.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'l10n/app_localizations.dart';
import 'l10n/delegue_lb.dart';
import 'services/preferences_langue.dart';
import 'views/home_page.dart';

final PreferencesLangue preferencesLangue = PreferencesLangue();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // La preference est relue avant le premier rendu : sans cela l'ecran
  // s'afficherait une fraction de seconde dans la langue du systeme avant
  // de basculer sur le choix de l'utilisateur.
  await preferencesLangue.charger();
  runApp(
    DevicePreview(
      enabled: !kReleaseMode,
      builder: (context) => const IApsalApp(),
    ),
  );
}

class IApsalApp extends StatelessWidget {
  const IApsalApp({super.key, PreferencesLangue? preferences})
    : _preferences = preferences;

  final PreferencesLangue? _preferences;

  @override
  Widget build(BuildContext context) {
    final prefs = _preferences ?? preferencesLangue;
    return AnimatedBuilder(
      animation: prefs,
      builder: (context, _) => _construire(context, prefs),
    );
  }

  Widget _construire(BuildContext context, PreferencesLangue prefs) {
    const Color primaryPurple = Color(0xFF6B2B8E);

    final baseInputDecoration = InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      isDense: true,
      filled: true,
    );

    return MaterialApp(
      // DevicePreview prime en developpement ; en production c'est le choix
      // de l'utilisateur, et a defaut la langue du systeme.
      locale: DevicePreview.locale(context) ?? prefs.choix,
      localeResolutionCallback: (systeme, supportees) =>
          PreferencesLangue.resoudre(prefs.choix, systeme),
      builder: DevicePreview.appBuilder,
      title: 'iApsal',
      debugShowCheckedModeBanner: false,

      // Les délégués « lb » viennent AVANT les délégués globaux : Flutter ne
      // fournit pas le luxembourgeois pour Material ni Cupertino.
      localizationsDelegates: const [
        AppLocalizations.delegate,
        DelegueMaterialLb(),
        DelegueCupertinoLb(),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      // Les dix langues sont declarees parce que les dix sont desormais
      // reellement traduites, y compris l'ecran de resultat et le PDF.
      // La liste vient de `languesDisponibles` : une seule source de verite,
      // partagee avec le selecteur de langue.
      supportedLocales: languesDisponibles
          .map((l) => l.locale)
          .toList(growable: false),

      theme: ThemeData(
        brightness: Brightness.light,
        primaryColor: primaryPurple,
        scaffoldBackgroundColor: Colors.grey[100],
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryPurple,
          brightness: Brightness.light,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: primaryPurple,
          elevation: 1,
          centerTitle: true,
          titleTextStyle: TextStyle(
            color: primaryPurple,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        cardTheme: CardThemeData(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        inputDecorationTheme: baseInputDecoration.copyWith(
          fillColor: Colors.grey.shade200,
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(55),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        useMaterial3: true,
      ),

      darkTheme: ThemeData(
        brightness: Brightness.dark,
        primaryColor: primaryPurple,
        scaffoldBackgroundColor: Colors.black,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryPurple,
          brightness: Brightness.dark,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.black,
          foregroundColor: primaryPurple,
          elevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(
            color: primaryPurple,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        cardTheme: CardThemeData(
          color: const Color(0xFF1C1C1E),
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        inputDecorationTheme: baseInputDecoration.copyWith(
          fillColor: const Color(0xFF2C2C2E),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide.none,
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(55),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        useMaterial3: true,
      ),

      themeMode: ThemeMode.system,
      home: const HomePage(),
    );
  }
}
