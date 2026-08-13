import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iapsal_flutter/calculators/calcul_salaire.dart';
import 'package:iapsal_flutter/calculators/parametres_paie.dart';
import 'package:iapsal_flutter/l10n/libelles_resultat.dart';
import 'package:iapsal_flutter/models/salaire.dart';
import 'package:iapsal_flutter/services/horloge.dart';
import 'package:iapsal_flutter/views/brut_net_page.dart';
import 'package:iapsal_flutter/views/net_brut_page.dart';
import 'package:iapsal_flutter/views/resultat_page.dart';
import 'package:iapsal_flutter/views/historique_page.dart';
import 'package:iapsal_flutter/views/home_page.dart';
import 'package:iapsal_flutter/views/infos_page.dart';
import 'package:iapsal_flutter/l10n/app_localizations.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:iapsal_flutter/l10n/delegue_lb.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

Widget enveloppe(Widget enfant, {Locale locale = const Locale('fr')}) {
  return MaterialApp(
    locale: locale,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      DelegueMaterialLb(),
      DelegueCupertinoLb(),
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: const [
      Locale('fr'),
      Locale('en'),
      Locale('de'),
      Locale('lb'),
    ],
    home: MediaQuery(
      data: const MediaQueryData(size: Size(1200, 4000)),
      child: enfant,
    ),
  );
}

Salaire salaireCalcule({DateTime? date, int mutualite = 1, double avNat = 0}) {
  final s = Salaire()
    ..datePaie = date ?? DateTime(2026, 8, 1)
    ..iAnnee = 2026
    ..iMois = 8
    ..dBrut = 3000
    ..dAvNat = avNat
    ..dHMC = 173
    ..iclasse = 100
    ..iMutualite = mutualite
    ..facteurBonusMalus = 1.00
    ..santeAuTravailApplicable = true
    ..bCalculCI = true;
  CalculSalaire().calculBrutNet(s);
  return s;
}

Future<void> defileVers(WidgetTester t, Finder cible) async {
  await t.scrollUntilVisible(
    cible,
    250,
    scrollable: find.byType(Scrollable).first,
    maxScrolls: 60,
  );
  await t.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('W1. Écrans de saisie', () {
    Future<void> versBouton(WidgetTester t) async {
      final bouton = find.byKey(const Key('boutonCalculer'));
      await t.scrollUntilVisible(
        bouton,
        300,
        scrollable: find.byType(Scrollable).first,
        maxScrolls: 80,
      );
      await t.pumpAndSettle();
    }

    testWidgets('Brut → Net : champs, listes et bouton présents', (t) async {
      await t.pumpWidget(enveloppe(const BrutNetPage()));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('champMontant')), findsOneWidget);
      expect(find.byKey(const Key('champHeures')), findsOneWidget);
      expect(find.byType(DropdownButtonFormField<int>), findsWidgets);
      await versBouton(t);
      expect(find.byKey(const Key('boutonCalculer')), findsOneWidget);
    });

    testWidgets('Net → Brut : champs et bouton présents', (t) async {
      await t.pumpWidget(enveloppe(const NetBrutPage()));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('champMontant')), findsOneWidget);
      await versBouton(t);
      expect(find.byKey(const Key('boutonCalculer')), findsOneWidget);
    });

    testWidgets('la date par défaut est le MOIS COURANT', (t) async {
      await t.pumpWidget(enveloppe(const BrutNetPage()));
      await t.pumpAndSettle();
      final maintenant = DateTime.now();
      final attendue = ReferentielParametres.pourAnneeMois(
        maintenant.year,
        maintenant.month,
      );
      expect(
        attendue,
        isNotNull,
        reason: 'la date du jour doit être couverte par le référentiel',
      );
      expect(
        find.textContaining(attendue!.libellePeriode, skipOffstage: false),
        findsWidgets,
      );
      expect(
        find.textContaining('${maintenant.year}', skipOffstage: false),
        findsWidgets,
      );
    });

    testWidgets('les cinq facteurs bonus-malus sont proposés', (t) async {
      await t.pumpWidget(enveloppe(const BrutNetPage()));
      await t.pumpAndSettle();
      final liste = find.byType(DropdownButtonFormField<double>);
      await t.scrollUntilVisible(
        liste,
        300,
        scrollable: find.byType(Scrollable).first,
        maxScrolls: 80,
      );
      await t.pumpAndSettle();
      expect(liste, findsOneWidget);
      expect(FacteurBonusMalus.valeurs.length, 5);
    });

    testWidgets('les champs métier sont accessibles à l\'utilisateur', (
      t,
    ) async {
      await t.pumpWidget(enveloppe(const BrutNetPage()));
      await t.pumpAndSettle();
      for (final cle in [
        'choixTempsTravail',
        'interrupteurMoisComplet',
        'interrupteurRevenuNonPeriodique',
        'interrupteurMinimumCotisable',
        'interrupteurNouvelAffilie',
      ]) {
        final f = find.byKey(Key(cle));
        await t.scrollUntilVisible(
          f,
          300,
          scrollable: find.byType(Scrollable).first,
          maxScrolls: 80,
        );
        await t.pumpAndSettle();
        expect(f, findsOneWidget, reason: 'contrôle manquant : $cle');
      }
    });

    testWidgets('champ montant vide : message d\'erreur, aucun calcul', (
      t,
    ) async {
      await t.pumpWidget(enveloppe(const BrutNetPage()));
      await t.pumpAndSettle();
      await versBouton(t);
      await t.tap(find.byKey(const Key('boutonCalculer')));
      await t.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.byType(ResultatPage), findsNothing);
    });

    testWidgets('mois incomplet : calcul refusé avec explication', (t) async {
      await t.pumpWidget(enveloppe(const BrutNetPage()));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('champMontant')), '3000');
      final inter = find.byKey(const Key('interrupteurMoisComplet'));
      await t.scrollUntilVisible(
        inter,
        300,
        scrollable: find.byType(Scrollable).first,
        maxScrolls: 80,
      );
      await t.pumpAndSettle();
      await t.tap(inter);
      await t.pumpAndSettle();
      await versBouton(t);
      await t.tap(find.byKey(const Key('boutonCalculer')));
      await t.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.textContaining('Hors périmètre'), findsWidgets);
      expect(find.byType(ResultatPage), findsNothing);
    });

    testWidgets('revenu non périodique : calcul refusé', (t) async {
      await t.pumpWidget(enveloppe(const BrutNetPage()));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('champMontant')), '3000');
      final inter = find.byKey(const Key('interrupteurRevenuNonPeriodique'));
      await t.scrollUntilVisible(
        inter,
        300,
        scrollable: find.byType(Scrollable).first,
        maxScrolls: 80,
      );
      await t.pumpAndSettle();
      await t.tap(inter);
      await t.pumpAndSettle();
      await versBouton(t);
      await t.tap(find.byKey(const Key('boutonCalculer')));
      await t.pumpAndSettle();
      expect(find.textContaining('mensuelle ordinaire'), findsWidgets);
      expect(find.byType(ResultatPage), findsNothing);
    });

    testWidgets('saisie valide : navigation vers le résultat', (t) async {
      await t.pumpWidget(enveloppe(const BrutNetPage()));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('champMontant')), '3000');
      await versBouton(t);
      await t.tap(find.byKey(const Key('boutonCalculer')));
      await t.pumpAndSettle();
      expect(find.byType(ResultatPage), findsOneWidget);
    });
  });

  group('W2. Navigation', () {
    testWidgets('la page d\'accueil expose les 5 onglets', (t) async {
      await t.pumpWidget(enveloppe(const HomePage()));
      await t.pumpAndSettle();
      final barre = t.widget<BottomNavigationBar>(
        find.byType(BottomNavigationBar),
      );
      expect(barre.items.length, 5);
    });
  });

  group('W3. Écran résultat', () {
    testWidgets('affiche le détail salarial ET patronal', (t) async {
      final s = salaireCalcule();
      await t.pumpWidget(enveloppe(ResultatPage(salaire: s, titre: 'Test')));
      await t.pumpAndSettle();
      expect(
        find.textContaining('Cotisations salariales', skipOffstage: false),
        findsWidgets,
      );
      expect(
        find.textContaining('Cotisations patronales', skipOffstage: false),
        findsWidgets,
      );
      expect(
        find.textContaining('Coût employeur', skipOffstage: false),
        findsWidgets,
      );
    });

    testWidgets('affiche la période réglementaire', (t) async {
      final s = salaireCalcule();
      await t.pumpWidget(enveloppe(ResultatPage(salaire: s, titre: 'Test')));
      await t.pumpAndSettle();
      expect(
        find.textContaining('01/06/2026', skipOffstage: false),
        findsWidgets,
      );
    });

    testWidgets('affiche les six lignes patronales avec leur taux', (t) async {
      final s = salaireCalcule();
      expect(
        s.lignes.where((l) => l.nature == NatureCotisation.patronale).length,
        6,
      );
      await t.pumpWidget(enveloppe(ResultatPage(salaire: s, titre: 'Test')));
      await t.pumpAndSettle();
      expect(
        find.textContaining('Mutualité', skipOffstage: false),
        findsWidgets,
      );
      expect(
        find.textContaining('accident', skipOffstage: false),
        findsWidgets,
      );
    });

    testWidgets('affiche la mention de périmètre', (t) async {
      final s = salaireCalcule();
      await t.pumpWidget(enveloppe(ResultatPage(salaire: s, titre: 'Test')));
      await t.pumpAndSettle();
      expect(
        find.textContaining('mensuelle ordinaire', skipOffstage: false),
        findsWidgets,
      );
    });

    testWidgets('le curseur est présent', (t) async {
      final s = salaireCalcule();
      await t.pumpWidget(enveloppe(ResultatPage(salaire: s, titre: 'Test')));
      await t.pumpAndSettle();
      expect(find.byType(Slider, skipOffstage: false), findsWidgets);
    });
  });

  group('W4. Localisation de l\'écran résultat', () {
    for (final cas in [
      ['fr', 'Cotisations patronales'],
      ['en', 'Employer contributions'],
      ['de', 'Arbeitgeberbeiträge'],
      ['lb', 'Patronalcotisatiounen'],
    ]) {
      testWidgets('locale ${cas[0]} : libellés traduits', (t) async {
        final s = salaireCalcule();
        await t.pumpWidget(
          enveloppe(
            ResultatPage(salaire: s, titre: 'Test'),
            locale: Locale(cas[0]),
          ),
        );
        await t.pumpAndSettle();
        expect(
          find.textContaining(cas[1], skipOffstage: false),
          findsWidgets,
          reason: 'locale ${cas[0]}',
        );
      });
    }

    testWidgets('locale non déclarée (it) : repli sur le français', (t) async {
      final s = salaireCalcule();
      await t.pumpWidget(
        enveloppe(
          ResultatPage(salaire: s, titre: 'Test'),
          locale: const Locale('it'),
        ),
      );
      await t.pumpAndSettle();
      // 'it' n'est plus déclarée : Flutter retombe sur la première locale
      // supportée, le français.
      expect(
        find.textContaining('Cotisations patronales', skipOffstage: false),
        findsWidgets,
      );
    });

    testWidgets('locale non déclarée : aucune exception', (t) async {
      final s = salaireCalcule();
      await t.pumpWidget(
        enveloppe(
          ResultatPage(salaire: s, titre: 'Test'),
          locale: const Locale('ar'),
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });

    test('les libellés existent pour les quatre locales déclarées', () {
      for (final l in ['fr', 'en', 'de', 'lb']) {
        expect(LibellesResultat.pourLangue(l).salaireNet, isNotEmpty);
      }
    });
  });

  group('W5. Historique', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    testWidgets('historique vide : message dédié', (t) async {
      await t.pumpWidget(enveloppe(const HistoriquePage()));
      await t.pumpAndSettle();
      expect(find.byType(ListTile), findsNothing);
    });

    testWidgets('une entrée corrompue n\'empêche pas les autres', (t) async {
      final bon = salaireCalcule()
        ..titreSauvegarde = 'Simulation valide'
        ..dateSauvegarde = '02/08/2026';
      SharedPreferences.setMockInitialValues({
        'historique_salaires': [
          jsonEncode(bon.toJson()),
          '{ ceci n est pas du JSON',
          jsonEncode({
            'titreSauvegarde': 'v1 ancienne',
            'iAnnee': 2025,
            'iMois': 6,
            'dBrut': 2500.0,
            'iBonus': 2,
          }),
        ],
      });
      await t.pumpWidget(enveloppe(const HistoriquePage()));
      await t.pumpAndSettle();
      expect(find.text('Simulation valide'), findsOneWidget);
      expect(find.text('v1 ancienne'), findsOneWidget);
    });

    testWidgets('réouverture d\'une simulation sauvegardée', (t) async {
      final bon = salaireCalcule()..titreSauvegarde = 'A rouvrir';
      SharedPreferences.setMockInitialValues({
        'historique_salaires': [jsonEncode(bon.toJson())],
      });
      await t.pumpWidget(enveloppe(const HistoriquePage()));
      await t.pumpAndSettle();
      await t.tap(find.text('A rouvrir'));
      await t.pumpAndSettle();
      expect(find.byType(ResultatPage), findsOneWidget);
    });
  });

  group('W6. Robustesse de la désérialisation', () {
    test('champ manquant, type incorrect, date invalide', () {
      final cas = <Map<String, dynamic>>[
        {},
        {'iAnnee': 'pas un nombre'},
        {'datePaie': 'date-invalide'},
        {'schemaVersion': 2, 'facteurBonusMalus': 'x'},
        {'iBonus': 99},
      ];
      for (final j in cas) {
        final s = Salaire.fromJson(j);
        expect(s, isNotNull);
        expect(s.datePaieEffective, isNotNull);
      }
    });

    test('migration v1 documentée comme présumée', () {
      final s = Salaire.fromJson({'iAnnee': 2025, 'iMois': 6, 'iBonus': 3});
      expect(s.facteurBonusMalus, 1.10);
      expect(s.avertissements.join(), contains('déduit'));
    });
  });

  // ═══════════════════════════════════════════════════════════════════
  group('W7. Horloge injectable — date par défaut', () {
    Future<void> ouvrir(WidgetTester tester, DateTime instant) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: BrutNetPage(horloge: horlogeFigee(instant)),
        ),
      );
      await tester.pumpAndSettle();
    }

    for (final cas in <DateTime>[
      DateTime(2026, 5, 31),
      DateTime(2026, 6, 1),
      DateTime(2026, 8, 2),
      DateTime(2026, 12, 31),
      DateTime(2027, 1, 1),
    ]) {
      testWidgets(
        'W7 — ${cas.day}/${cas.month}/${cas.year} : mois et année par défaut',
        (tester) async {
          await ouvrir(tester, cas);
          final mois = tester.widget<DropdownButton<int>>(
            find.byKey(const Key('choixMois')),
          );
          expect(
            mois.value,
            cas.month,
            reason: 'mois attendu ${cas.month} au ${cas.day}/${cas.month}',
          );
          // Toute valeur affichée doit exister dans la liste : c'est ce
          // contrôle qui a révélé le plantage du sélecteur.
          expect(
            mois.items!.where((e) => e.value == mois.value).length,
            1,
            reason: 'la valeur affichée doit exister exactement une fois',
          );
        },
      );
    }

    testWidgets('W7 — les 12 mois sont proposés', (tester) async {
      await ouvrir(tester, DateTime(2026, 8, 2));
      final mois = tester.widget<DropdownButton<int>>(
        find.byKey(const Key('choixMois')),
      );
      expect(mois.items!.map((e) => e.value).toList(), [
        1,
        2,
        3,
        4,
        5,
        6,
        7,
        8,
        9,
        10,
        11,
        12,
      ]);
    });
  });

  // ═══════════════════════════════════════════════════════════════════
  group('W8. Coût employeur — désambiguïsation explicite', () {
    testWidgets('W8 — la définition du coût employeur est affichée', (t) async {
      final s = salaireCalcule();
      await t.pumpWidget(enveloppe(ResultatPage(salaire: s, titre: 'Test')));
      await t.pumpAndSettle();
      final def = t.widget<Text>(
        find.byKey(const Key('definitionCoutEmployeur'), skipOffstage: false),
      );
      expect(def.data, contains('cotisations patronales'));
      expect(def.data, contains('brut'));
    });

    testWidgets('W8 — la valeur totale et sa définition apparaissent '
        'uniquement avec un avantage en nature', (t) async {
      // Cles distinctes : sans elles, Flutter reutilise l'etat de la page
      // precedente et le second pumpWidget ne reconstruit rien.
      final sans = salaireCalcule();
      await t.pumpWidget(
        enveloppe(
          ResultatPage(
            key: const ValueKey('sansAvNat'),
            salaire: sans,
            titre: 'Test',
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(
        find.byKey(const Key('definitionValeurTotale'), skipOffstage: false),
        findsNothing,
      );

      final avec = salaireCalcule(avNat: 200);
      await t.pumpWidget(
        enveloppe(
          ResultatPage(
            key: const ValueKey('avecAvNat'),
            salaire: avec,
            titre: 'Test',
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(
        find.byKey(const Key('definitionValeurTotale'), skipOffstage: false),
        findsOneWidget,
      );
    });

    test('W8 — les deux notions sont numériquement distinctes', () {
      final s = salaireCalcule(avNat: 200);
      expect(
        s.coutEmployeur(),
        closeTo(s.dBrut + s.cotisationsPatronales(), 0.005),
      );
      expect(
        s.valeurTotaleRemuneration(),
        closeTo(s.dBrut + s.dAvNat + s.cotisationsPatronales(), 0.005),
      );
      // L'avantage en nature ne doit pas gonfler le décaissement.
      expect(
        s.valeurTotaleRemuneration() - s.coutEmployeur(),
        closeTo(s.dAvNat, 0.005),
      );
    });

    test('W8 — les quatre locales portent les deux définitions', () {
      for (final code in ['fr', 'en', 'de', 'lb']) {
        final l = LibellesResultat.pourLangue(code);
        expect(l.definitionCoutEmployeur, isNotEmpty, reason: code);
        expect(l.definitionValeurTotale, isNotEmpty, reason: code);
        expect(
          l.definitionCoutEmployeur,
          isNot(l.definitionValeurTotale),
          reason: code,
        );
      }
    });
  });

  // ═══════════════════════════════════════════════════════════════════
  group('W9. Entrée « Assimilé » — parcours Swift restitué', () {
    /// [cle] force la reconstruction complète : sans elle, Flutter réutilise
    /// l'état de la page précédente et la pile de navigation reste en place.
    Future<void> ouvrirBrutNet(WidgetTester t, {String cle = 'bn'}) async {
      await t.pumpWidget(
        enveloppe(
          BrutNetPage(
            key: ValueKey(cle),
            horloge: horlogeFigee(DateTime(2026, 8, 2)),
          ),
        ),
      );
      await t.pumpAndSettle();
    }

    Future<void> ouvrirNetBrut(WidgetTester t) async {
      await t.pumpWidget(
        enveloppe(NetBrutPage(horloge: horlogeFigee(DateTime(2026, 8, 2)))),
      );
      await t.pumpAndSettle();
    }

    /// Libellé affiché par l'entrée portant [valeur], lu dans l'arbre.
    String libelleDe(WidgetTester t, int valeur) {
      final item = t
          .widgetList<DropdownMenuItem<int>>(
            find.byType(DropdownMenuItem<int>, skipOffstage: false),
          )
          .firstWhere((w) => w.value == valeur);
      return (item.child as Text).data!;
    }

    /// Ouvre le menu et sélectionne l'entrée portant [valeur].
    ///
    /// Le sélecteur est plus bas que le premier écran : sans défilement,
    /// le tap manque sa cible et le menu ne s'ouvre jamais.
    Future<void> choisir(WidgetTester t, int valeur) async {
      final libelle = libelleDe(t, valeur);
      await defileVers(t, find.byKey(const Key('choixClasseImpot')));
      await t.tap(find.byKey(const Key('choixClasseImpot')));
      await t.pumpAndSettle();
      await t.tap(find.text(libelle).last);
      await t.pumpAndSettle();
    }

    testWidgets('W9 — les quatre entrées sont proposées, comme en Swift', (
      t,
    ) async {
      await ouvrirBrutNet(t);
      final valeurs = t
          .widgetList<DropdownMenuItem<int>>(
            find.byType(DropdownMenuItem<int>, skipOffstage: false),
          )
          .map((w) => w.value)
          .toSet();
      expect(valeurs, containsAll([100, 200, 300]));
      expect(
        valeurs,
        contains(BrutNetPage.classeAssimile),
        reason: 'l\'entrée « Assimilé » du menu Swift doit exister',
      );
    });

    testWidgets('W9 — « Assimilé » active le taux manuel et prend le focus', (
      t,
    ) async {
      await ouvrirBrutNet(t);
      await defileVers(t, find.byKey(const Key('champTauxManuel')));
      // Avant : le taux manuel est inactif.
      expect(
        t
            .widget<TextFormField>(find.byKey(const Key('champTauxManuel')))
            .enabled,
        isFalse,
      );
      await choisir(t, BrutNetPage.classeAssimile);
      expect(
        t
            .widget<TextFormField>(find.byKey(const Key('champTauxManuel')))
            .enabled,
        isTrue,
        reason: 'le champ de taux manuel doit être activé',
      );
      // Le focus est porté par l'EditableText sous-jacent.
      final editable = t.widget<EditableText>(
        find.descendant(
          of: find.byKey(const Key('champTauxManuel')),
          matching: find.byType(EditableText),
        ),
      );
      expect(
        editable.focusNode.hasFocus,
        isTrue,
        reason:
            'le focus doit être placé sur le champ, comme '
            'becomeFirstResponder() en Swift',
      );
    });

    testWidgets('W9 — aucun calcul avec un taux manuel vide', (t) async {
      await ouvrirBrutNet(t);
      await defileVers(t, find.byKey(const Key('champMontant')));
      await t.enterText(find.byKey(const Key('champMontant')), '3000');
      await choisir(t, BrutNetPage.classeAssimile);
      await defileVers(t, find.byKey(const Key('boutonCalculer')));
      await t.tap(find.byKey(const Key('boutonCalculer')));
      await t.pumpAndSettle();
      // Aucune navigation : on est resté sur l'écran de saisie.
      expect(find.byKey(const Key('boutonCalculer')), findsOneWidget);
      expect(find.byType(ResultatPage), findsNothing);
    });

    testWidgets('W9 — aucun calcul avec un taux manuel illisible', (t) async {
      await ouvrirBrutNet(t);
      await defileVers(t, find.byKey(const Key('champMontant')));
      await t.enterText(find.byKey(const Key('champMontant')), '3000');
      await choisir(t, BrutNetPage.classeAssimile);
      await t.enterText(find.byKey(const Key('champTauxManuel')), 'abc');
      await defileVers(t, find.byKey(const Key('boutonCalculer')));
      await t.tap(find.byKey(const Key('boutonCalculer')));
      await t.pumpAndSettle();
      expect(find.byType(ResultatPage), findsNothing);
    });

    testWidgets('W9 — les classes 1, 1a et 2 continuent de fonctionner', (
      t,
    ) async {
      await ouvrirBrutNet(t, cle: 'classes');
      await defileVers(t, find.byKey(const Key('champMontant')));
      await t.enterText(find.byKey(const Key('champMontant')), '3000');
      await choisir(t, 300);
      await defileVers(t, find.byKey(const Key('boutonCalculer')));
      await t.tap(find.byKey(const Key('boutonCalculer')));
      await t.pumpAndSettle();

      final page = t.widget<ResultatPage>(find.byType(ResultatPage));
      expect(page.salaire.iclasse, 300);
      expect(
        page.salaire.swTxImpots,
        isFalse,
        reason:
            'choisir une vraie classe ne doit pas activer le taux '
            'manuel',
      );
      expect(page.salaire.dNet, greaterThan(0));
    });

    testWidgets('W9 — revenir sur une vraie classe après « Assimilé » '
        'la transmet bien au moteur', (t) async {
      await ouvrirBrutNet(t, cle: 'retour');
      await defileVers(t, find.byKey(const Key('champMontant')));
      await t.enterText(find.byKey(const Key('champMontant')), '3000');

      await choisir(t, BrutNetPage.classeAssimile);
      await choisir(t, 200);
      // L'interrupteur de taux manuel reste actif : c'est le comportement
      // Swift, où choisir une autre classe ne le désactive pas.
      await t.enterText(find.byKey(const Key('champTauxManuel')), '20');

      await defileVers(t, find.byKey(const Key('boutonCalculer')));
      await t.tap(find.byKey(const Key('boutonCalculer')));
      await t.pumpAndSettle();

      final page = t.widget<ResultatPage>(find.byType(ResultatPage));
      expect(page.salaire.iclasse, 200);
      expect(page.salaire.dTxImpot, 20);
    });

    testWidgets('W9 — « Assimilé » ne modifie pas la classe transmise', (
      t,
    ) async {
      await ouvrirBrutNet(t, cle: 'conserve');
      await defileVers(t, find.byKey(const Key('champMontant')));
      await t.enterText(find.byKey(const Key('champMontant')), '3000');

      await choisir(t, 200);
      await choisir(t, BrutNetPage.classeAssimile);
      await t.enterText(find.byKey(const Key('champTauxManuel')), '15');

      await defileVers(t, find.byKey(const Key('boutonCalculer')));
      await t.tap(find.byKey(const Key('boutonCalculer')));
      await t.pumpAndSettle();

      final page = t.widget<ResultatPage>(find.byType(ResultatPage));
      // La classe reste celle choisie avant « Assimilé » — comportement Swift.
      expect(page.salaire.iclasse, 200);
      expect(page.salaire.swTxImpots, isTrue);
      expect(page.salaire.dTxImpot, 15);
    });

    testWidgets('W9 — l\'écran Net→Brut propose aussi « Assimilé »', (t) async {
      await ouvrirNetBrut(t);
      final valeurs = t
          .widgetList<DropdownMenuItem<int>>(
            find.byType(DropdownMenuItem<int>, skipOffstage: false),
          )
          .map((w) => w.value)
          .toSet();
      expect(valeurs, containsAll([100, 200, 300]));
      expect(valeurs, contains(NetBrutPage.classeAssimile));
    });

    test('W9 — le libellé existe dans les dix langues', () {
      final vus = <String>{};
      for (final code in [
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
      ]) {
        final l = BrutNetPage.libelleAssimile(code);
        expect(l, isNotEmpty, reason: code);
        vus.add(l);
      }
      // Au moins huit libellés distincts : pas de repli massif.
      expect(vus.length, greaterThanOrEqualTo(8));
    });
  });

  // ═══════════════════════════════════════════════════════════════════
  group('W10. Écran Infos — paramètres datés, plus de valeurs figées', () {
    Future<void> ouvrir(WidgetTester t, DateTime instant, String cle) async {
      await t.pumpWidget(
        enveloppe(
          InfosPage(key: ValueKey(cle), horloge: horlogeFigee(instant)),
        ),
      );
      await t.pumpAndSettle();
    }

    Future<void> attendre(WidgetTester t, String texte) async {
      await t.scrollUntilVisible(
        find.textContaining(texte, skipOffstage: false),
        250,
        scrollable: find.byType(Scrollable).first,
        maxScrolls: 80,
      );
      expect(
        find.textContaining(texte, skipOffstage: false),
        findsWidgets,
        reason: texte,
      );
    }

    testWidgets('W10 — au 01/06/2026 : indice 992,24 et SSM 2.771,33', (
      t,
    ) async {
      // Valeurs officielles CCSS, échéance du 01.06.2026.
      await ouvrir(t, DateTime(2026, 8, 3), 'juin2026');
      await attendre(t, '992,24');
      await attendre(t, '2.771,33');
      await attendre(t, '13.856,63');
      await attendre(t, '166.279,56');
    });

    testWidgets('W10 — au 01/01/2026 : indice 968,04 et SSM 2.703,74', (
      t,
    ) async {
      await ouvrir(t, DateTime(2026, 3, 15), 'janv2026');
      await attendre(t, '968,04');
      await attendre(t, '2.703,74');
      await attendre(t, '13.518,68');
      await attendre(t, '162.224,16');
    });

    testWidgets('W10 — les montants dérivés suivent le SSM', (t) async {
      // 2 771,33 × 0,80 = 2 217,06 · × 0,75 = 2 078,49 · × 1,20 = 3 325,59
      await ouvrir(t, DateTime(2026, 8, 3), 'derives');
      await attendre(t, '2.217,06');
      await attendre(t, '2.078,49');
      await attendre(t, '3.325,59');
    });

    test('W10 — le formatage tronque, il n\'arrondit pas', () {
      // 2 703,74 × 1,20 = 3 244,488 → « 3.244,48 », pas « 3.244,49 ».
      expect(InfosPage.formaterEuros(3244.488), '3.244,48');
      expect(InfosPage.formaterEuros(2703.74), '2.703,74');
      expect(InfosPage.formaterEuros(162224.16), '162.224,16');
      expect(InfosPage.formaterEuros(992.24), '992,24');
    });
  });
}
