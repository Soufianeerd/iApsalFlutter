import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iapsal_flutter/l10n/app_localizations.dart';
import 'package:iapsal_flutter/l10n/delegue_lb.dart';
import 'package:iapsal_flutter/l10n/libelles_resultat.dart';
import 'package:iapsal_flutter/services/preferences_langue.dart';
import 'package:iapsal_flutter/views/langue_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('L1. Catalogue des langues', () {
    test('L1 — dix langues déclarées, sans doublon de code', () {
      expect(languesDisponibles.length, 10);
      final codes = languesDisponibles.map((l) => l.code).toSet();
      expect(codes.length, 10);
      expect(
        codes,
        containsAll([
          'fr',
          'de',
          'lb',
          'en',
          'pt',
          'it',
          'es',
          'ru',
          'zh',
          'ar',
        ]),
      );
    });

    test('L1 — chaque langue a une traduction RÉELLE, pas un repli', () {
      // Le défaut historique : dix langues déclarées, quatre traduites.
      // Deux langues distinctes ne doivent pas partager le même libellé.
      final vus = <String, String>{};
      for (final langue in languesDisponibles) {
        final l = LibellesResultat.pourLangue(langue.code);
        expect(l.salaireNet, isNotEmpty, reason: langue.code);
        expect(l.coutEmployeur, isNotEmpty, reason: langue.code);
        expect(
          l.mentionPerimetre.length,
          greaterThan(100),
          reason: 'mention de périmètre trop courte : ${langue.code}',
        );
        final precedent = vus[l.salaireNet];
        expect(
          precedent,
          isNull,
          reason:
              '${langue.code} partage le libellé de $precedent '
              '— repli au lieu d\'une traduction',
        );
        vus[l.salaireNet] = langue.code;
      }
    });

    test('L1 — le nom natif est écrit dans sa propre langue', () {
      expect(PreferencesLangue.pourCode('ru')!.nomNatif, 'Русский');
      expect(PreferencesLangue.pourCode('zh')!.nomNatif, '中文');
      expect(PreferencesLangue.pourCode('ar')!.nomNatif, 'العربية');
      expect(PreferencesLangue.pourCode('lb')!.nomNatif, 'Lëtzebuergesch');
    });
  });

  group('L2. Résolution de la locale', () {
    test('L2 — le choix explicite prime sur le système', () {
      expect(
        PreferencesLangue.resoudre(const Locale('de'), const Locale('en')),
        const Locale('de'),
      );
    });

    test('L2 — sans choix, la langue du système s\'applique', () {
      expect(
        PreferencesLangue.resoudre(null, const Locale('zh')),
        const Locale('zh'),
      );
    });

    test('L2 — une langue système non traduite retombe sur le français', () {
      expect(
        PreferencesLangue.resoudre(null, const Locale('ja')),
        const Locale('fr'),
      );
      expect(PreferencesLangue.resoudre(null, null), const Locale('fr'));
    });

    test('L2 — le code pays est ignoré : pt_BR donne pt, pas français', () {
      expect(
        PreferencesLangue.resoudre(null, const Locale('pt', 'BR')),
        const Locale('pt'),
      );
      expect(
        PreferencesLangue.resoudre(null, const Locale('zh', 'Hant')),
        const Locale('zh'),
      );
    });

    test('L2 — un choix invalide ne casse pas la résolution', () {
      expect(
        PreferencesLangue.resoudre(const Locale('xx'), const Locale('de')),
        const Locale('de'),
      );
    });
  });

  group('L3. Persistance de la préférence', () {
    test('L3 — le choix est relu après redémarrage', () async {
      final p1 = PreferencesLangue();
      await p1.charger();
      expect(p1.automatique, isTrue);

      await p1.definir(const Locale('ru'));
      expect(p1.choix, const Locale('ru'));

      final p2 = PreferencesLangue();
      await p2.charger();
      expect(
        p2.choix,
        const Locale('ru'),
        reason: 'la préférence doit survivre au redémarrage',
      );
    });

    test('L3 — revenir à l\'automatique efface le choix persisté', () async {
      final p1 = PreferencesLangue();
      await p1.charger();
      await p1.definir(const Locale('it'));
      await p1.definir(null);

      final p2 = PreferencesLangue();
      await p2.charger();
      expect(p2.automatique, isTrue);
    });

    test('L3 — une langue non supportée est refusée, pas corrigée', () async {
      final p = PreferencesLangue();
      await p.charger();
      expect(() => p.definir(const Locale('ja')), throwsArgumentError);
      expect(p.automatique, isTrue);
    });

    test('L3 — une valeur persistée devenue invalide est ignorée', () async {
      SharedPreferences.setMockInitialValues({'langue_choisie': 'ja'});
      final p = PreferencesLangue();
      await p.charger();
      expect(
        p.automatique,
        isTrue,
        reason:
            'une langue retirée du catalogue ne doit pas bloquer '
            'le démarrage',
      );
    });
  });

  group('L4. Écran de sélection', () {
    Future<PreferencesLangue> ouvrir(WidgetTester t, {Locale? locale}) async {
      final prefs = PreferencesLangue();
      await prefs.charger();
      await t.pumpWidget(
        MaterialApp(
          locale: locale ?? const Locale('fr'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            DelegueMaterialLb(),
            DelegueCupertinoLb(),
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: languesDisponibles
              .map((l) => l.locale)
              .toList(growable: false),
          home: LanguePage(preferences: prefs),
        ),
      );
      await t.pumpAndSettle();
      return prefs;
    }

    /// La liste est défilante : les dernières langues ne sont pas
    /// construites tant qu'on n'a pas fait défiler jusqu'à elles.
    Future<void> versLangue(WidgetTester t, String code) async {
      await t.scrollUntilVisible(
        find.byKey(Key('langue_$code')),
        200,
        scrollable: find.byType(Scrollable).first,
        maxScrolls: 40,
      );
      await t.pumpAndSettle();
    }

    testWidgets('L4 — les 10 langues et l\'option automatique sont offertes', (
      t,
    ) async {
      await ouvrir(t);
      expect(find.byKey(const Key('langueAutomatique')), findsOneWidget);
      for (final langue in languesDisponibles) {
        await versLangue(t, langue.code);
        expect(
          find.byKey(Key('langue_${langue.code}')),
          findsOneWidget,
          reason: langue.code,
        );
      }
    });

    testWidgets('L4 — sélectionner une langue met à jour la préférence', (
      t,
    ) async {
      final prefs = await ouvrir(t);
      await t.tap(find.byKey(const Key('langue_de')));
      await t.pumpAndSettle();
      expect(prefs.choix, const Locale('de'));

      await t.tap(find.byKey(const Key('langueAutomatique')));
      await t.pumpAndSettle();
      expect(prefs.automatique, isTrue);
    });

    testWidgets('L4 — le titre suit la langue affichée', (t) async {
      await ouvrir(t, locale: const Locale('de'));
      expect(find.text('Sprache'), findsWidgets);
      await ouvrir(t, locale: const Locale('ru'));
      expect(find.text('Язык'), findsWidgets);
    });

    testWidgets('L4 — l\'arabe s\'affiche de droite à gauche', (t) async {
      await ouvrir(t, locale: const Locale('ar'));
      await versLangue(t, 'ar');
      final texte = t.widget<Text>(
        find.descendant(
          of: find.byKey(const Key('langue_ar')),
          matching: find.byType(Text),
        ),
      );
      expect(texte.textDirection, TextDirection.rtl);
      expect(languesDroiteAGauche, contains('ar'));
    });

    testWidgets('L4 — chaque langue s\'affiche sans exception', (t) async {
      for (final langue in languesDisponibles) {
        await ouvrir(t, locale: langue.locale);
        expect(t.takeException(), isNull, reason: langue.code);
        // Le nom natif de la langue affichée doit être atteignable.
        await versLangue(t, langue.code);
        expect(find.text(langue.nomNatif), findsWidgets, reason: langue.code);
      }
    });
  });
}
