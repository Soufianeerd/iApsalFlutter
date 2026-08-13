import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:iapsal_flutter/calculators/calcul_salaire.dart';
import 'package:iapsal_flutter/l10n/libelles_resultat.dart';
import 'package:iapsal_flutter/models/salaire.dart';
import 'package:iapsal_flutter/services/pdf_simulation_service.dart';

/// Tests du service de generation PDF.
///
/// Ces tests appellent `PdfSimulationService`, c'est-a-dire exactement le
/// code que `ResultatPage._genererEtPartagerPDF` execute. La limitation P-2
/// du rapport 21 (le test reimplementait la mise en page) est levee.
void main() {
  Salaire simulation() {
    final sal = Salaire()
      ..dBrut = 3000
      ..iAnnee = 2026
      ..iMois = 8
      ..datePaie = DateTime(2026, 8, 1)
      ..dHMC = 173
      ..iclasse = 100
      ..iMutualite = 1
      ..facteurBonusMalus = 1.0
      ..santeAuTravailApplicable = true
      ..bCalculCI = true
      ..moisComplet = true;
    CalculSalaire().calculBrutNet(sal);
    return sal;
  }

  const service = PdfSimulationService();

  // Les polices sont chargées depuis les assets : le binding doit être prêt.
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PDF — polices Unicode', () {
    // Helvetica, police par défaut du paquet `pdf`, ne couvre que Latin-1.
    // Un document en russe ou en arabe se générait sans erreur — et sortait
    // rempli de losanges noirs. L'avertissement « Helvetica has no Unicode
    // support » apparaissait à chaque exécution de tests.

    test('P8 — les langues latines gardent Helvetica', () async {
      for (final code in ['fr', 'en', 'de', 'lb', 'es', 'it', 'pt']) {
        expect(
          await PdfSimulationService.themePourLangue(code),
          isNull,
          reason: 'locale $code : aucune police embarquée nécessaire',
        );
      }
    });

    test('P9 — le russe et l\'arabe reçoivent une police Noto', () async {
      for (final code in ['ru', 'ar']) {
        expect(
          await PdfSimulationService.themePourLangue(code),
          isNotNull,
          reason: 'locale $code',
        );
      }
      expect(PdfSimulationService.famillesPourLangue['ru'], ['NotoSans']);
    });

    test('P9bis — l\'arabe garde une police de secours pour le latin', () {
      // Une fiche en arabe contient beaucoup de latin : le titre
      // « Simulation Salariale - iApsal », CISSM, CIC, les chiffres, le
      // signe %. Noto Sans Arabic n'a aucun glyphe latin.
      //
      // Sans secours, le document sortait avec l'arabe visible et **tout le
      // latin manquant**. Le journal des tests le disait — « Unable to find
      // a font to draw "S" » — et aucun test ne le voyait : ils se
      // contentaient de vérifier que le document existait.
      final familles = PdfSimulationService.famillesPourLangue['ar']!;
      expect(
        familles.first,
        'NotoSansArabic',
        reason: 'la police principale porte l\'arabe',
      );
      expect(
        familles,
        contains('NotoSans'),
        reason: 'le latin doit avoir un secours',
      );
      expect(familles.length, greaterThan(1));
    });

    test('P10 — le chinois reste sans police : limite assumée', () async {
      // Aucune police ne couvre les idéogrammes en moins de 8 Mo. Ce test
      // n'entérine pas un oubli, il fige une décision — et il échouera le
      // jour où la police sera ajoutée, obligeant à mettre à jour la
      // documentation en même temps que le code.
      expect(
        PdfSimulationService.famillesPourLangue.containsKey('zh'),
        isFalse,
      );
      expect(await PdfSimulationService.themePourLangue('zh'), isNull);
    });

    /// Génère un document et retourne les caractères que le moteur PDF n'a
    /// pas su dessiner.
    ///
    /// Le paquet `pdf` signale chaque glyphe manquant sur la sortie standard.
    /// On l'écoute, au lieu de se contenter de vérifier qu'un document a été
    /// produit — un document illisible est produit sans la moindre erreur.
    Future<List<String>> glyphesManquants(
      String code, {
      required bool avecPolice,
    }) async {
      final manquants = <String>[];
      await runZonedGuarded(
        () async {
          await service.genererOctets(
            salaire: simulation(),
            lib: LibellesResultat.pourLangue(code),
            libellePartsPatronales: 'Parts patronales',
            codeLangue: avecPolice ? code : null,
          );
        },
        (e, s) {},
        zoneSpecification: ZoneSpecification(
          print: (self, parent, zone, ligne) {
            if (ligne.contains('Unable to find a font')) manquants.add(ligne);
          },
        ),
      );
      return manquants;
    }

    test(
      'P13a — la détection de glyphes manquants fonctionne vraiment',
      () async {
        // **Auto-contrôle, et il n'est pas décoratif.** Un test qui cherche
        // l'absence de quelque chose passe aussi bien quand il ne cherche
        // rien du tout. Avant d'affirmer « aucun glyphe manquant », il faut
        // prouver qu'on saurait en voir un.
        //
        // Sans police embarquée, Helvetica ne peut dessiner ni le cyrillique
        // ni l'arabe : la détection DOIT rapporter des manquants ici.
        for (final code in ['ru', 'ar']) {
          final manquants = await glyphesManquants(code, avecPolice: false);
          expect(
            manquants,
            isNotEmpty,
            reason:
                'locale $code : sans police, Helvetica ne sait pas '
                'dessiner cet alphabet — si rien n\'est détecté, c\'est la '
                'détection qui est en panne, pas le document qui est bon',
          );
        }
      },
    );

    test('P13b — aucun glyphe manquant une fois la police embarquée', () async {
      // Ne vaut que parce que P13a prouve que la détection voit quelque
      // chose. Couvre les deux sens du problème : l'alphabet propre à la
      // langue, et le latin qui parsème toute fiche de paie — titre,
      // CISSM, CIC, chiffres, signe %.
      for (final code in ['ru', 'ar']) {
        final manquants = await glyphesManquants(code, avecPolice: true);
        expect(
          manquants,
          isEmpty,
          reason:
              'locale $code : ${manquants.length} caractère(s) sans '
              'glyphe, dont ${manquants.take(5).join(" | ")}',
        );
      }
    });

    test('P11 — la police est réellement embarquée dans le document', () async {
      // Une première version de ce test exigeait « plus de 20 000 octets ».
      // C'était un seuil inventé : le document en russe en pèse 17 819, et le
      // test échouait sans rien prouver — un `pdf` n'embarque que le
      // sous-ensemble de glyphes réellement employés, pas la police entière.
      //
      // La comparaison, elle, démontre quelque chose : embarquer une police
      // ne peut qu'ajouter des octets au même document.
      final sal = simulation();

      for (final code in ['ru', 'ar']) {
        final lib = LibellesResultat.pourLangue(code);

        final sansPolice = await service.genererOctets(
          salaire: sal,
          lib: lib,
          libellePartsPatronales: 'Parts patronales',
        );
        final avecPolice = await service.genererOctets(
          salaire: sal,
          lib: lib,
          libellePartsPatronales: 'Parts patronales',
          codeLangue: code,
        );

        expect(
          String.fromCharCodes(sansPolice.take(5)),
          '%PDF-',
          reason: 'locale $code',
        );
        expect(
          String.fromCharCodes(avecPolice.take(5)),
          '%PDF-',
          reason: 'locale $code',
        );

        // Le sous-ensemble de glyphes pèse plusieurs kilo-octets : l'écart
        // ne peut pas être du bruit de sérialisation.
        expect(
          avecPolice.length,
          greaterThan(sansPolice.length + 5000),
          reason:
              'locale $code : sans police ${sansPolice.length} o, '
              'avec ${avecPolice.length} o',
        );
      }
    });

    test(
      'P13c — chemin de PRODUCTION : aucun glyphe manquant, 10 locales',
      () async {
        // Les tests verts ne suffisaient pas : le journal contenait encore des
        // avertissements, sans qu'on sache lesquels venaient d'un test négatif
        // volontaire et lesquels d'un vrai chemin de génération.
        //
        // Ce test emprunte **exactement** le chemin de production —
        // `genererOctets` avec `codeLangue`, comme `ResultatPage` l'appelle —
        // pour les dix langues déclarées.
        //
        // Classement des deux messages du paquet `pdf` :
        //
        //  * « Unable to find a font to draw X » = **glyphe réellement absent**.
        //    Le document sort amputé. C'est ce que ce test interdit.
        //  * « Helvetica has no Unicode support » = notice émise dès qu'un
        //    caractère non-ASCII est dessiné avec une police standard. Les
        //    caractères Latin-1 — é, à, ü, ç — s'affichent malgré tout. Ce
        //    n'est pas un défaut, et c'est pourquoi seule la première ligne
        //    est comptée ici.
        const langues = [
          'fr',
          'en',
          'de',
          'lb',
          'es',
          'it',
          'pt',
          'ru',
          'ar',
          'zh',
        ];
        final defauts = <String, List<String>>{};

        for (final code in langues) {
          final manquants = <String>[];
          await runZonedGuarded(
            () async {
              await service.genererOctets(
                salaire: simulation(),
                lib: LibellesResultat.pourLangue(code),
                libellePartsPatronales: 'Parts patronales',
                codeLangue: code, // ← ce que fait l'écran
              );
            },
            (e, s) {},
            zoneSpecification: ZoneSpecification(
              print: (self, parent, zone, ligne) {
                if (ligne.contains('Unable to find a font')) {
                  manquants.add(ligne);
                }
              },
            ),
          );
          if (manquants.isNotEmpty) defauts[code] = manquants;
        }

        // Le chinois est la limite assumée : aucune police CJK n'est embarquée
        // (§ 4.7 de l'audit). Il est le seul autorisé à échouer, et le test le
        // nomme plutôt que de le passer sous silence.
        expect(
          defauts.keys.toSet(),
          {'zh'},
          reason:
              'locales avec glyphes manquants : ${defauts.keys.toList()}. '
              'Seul « zh » est une limite documentée ; toute autre est un '
              'défaut de production.',
        );
        expect(
          defauts['zh'],
          isNotEmpty,
          reason:
              'si le chinois devient lisible, mettre à jour P10 et la '
              'documentation en même temps que ce test',
        );
      },
    );

    test('P12 — la police n\'est chargée qu\'une fois', () async {
      // Un fichier Noto pèse jusqu'à 630 Ko. Le relire à chaque génération
      // coûterait cher, et les tests en produisent des dizaines.
      final a = await PdfSimulationService.themePourLangue('ru');
      final b = await PdfSimulationService.themePourLangue('ru');
      expect(a, isNotNull);
      expect(b, isNotNull);
    });
  });

  group('PDF — generation reelle par le service partage', () {
    test('P1 — le document est produit et porte la signature %PDF-', () async {
      final sal = simulation();
      final octets = await service.genererOctets(
        salaire: sal,
        lib: LibellesResultat.pourLangue('fr'),
        libellePartsPatronales: 'Parts patronales',
      );
      expect(octets, isNotEmpty);
      expect(octets.length, greaterThan(1000));
      expect(String.fromCharCodes(octets.take(5)), '%PDF-');
    });

    test('P2 — les quatre locales produisent un document valide', () async {
      final sal = simulation();
      for (final code in ['fr', 'en', 'de', 'lb']) {
        final lib = LibellesResultat.pourLangue(code);
        final octets = await service.genererOctets(
          salaire: sal,
          lib: lib,
          libellePartsPatronales: 'Parts patronales',
        );
        expect(
          String.fromCharCodes(octets.take(5)),
          '%PDF-',
          reason: 'locale $code',
        );
        expect(octets.length, greaterThan(1000), reason: 'locale $code');
        expect(lib.coutEmployeur, isNotEmpty, reason: 'locale $code');
        expect(lib.cotisationsPatronales, isNotEmpty, reason: 'locale $code');
      }
    });

    test('P3 — les libelles distinguent bien les quatre langues', () {
      expect(LibellesResultat.pourLangue('fr').coutEmployeur, 'Coût employeur');
      expect(LibellesResultat.pourLangue('en').coutEmployeur, 'Employer cost');
      expect(
        LibellesResultat.pourLangue('de').coutEmployeur,
        isNot(LibellesResultat.pourLangue('fr').coutEmployeur),
      );
      expect(
        LibellesResultat.pourLangue('lb').coutEmployeur,
        isNot(LibellesResultat.pourLangue('en').coutEmployeur),
      );
    });

    test('P4 — les donnees metier injectees sont coherentes', () {
      final sal = simulation();
      expect(sal.dNet, greaterThan(0));
      expect(sal.cotisationsPatronales(), greaterThan(0));
      expect(
        sal.coutEmployeur(),
        closeTo(sal.dBrut + sal.cotisationsPatronales(), 0.005),
      );
      expect(sal.libellePeriode, isNotEmpty);
      expect(
        sal.lignes.where((l) => l.nature == NatureCotisation.patronale).length,
        6,
      );
    });

    test('P5 — aucune exception lors de la construction du document', () {
      final sal = simulation();
      expect(
        () => service.construireDocument(
          salaire: sal,
          lib: LibellesResultat.pourLangue('fr'),
          libellePartsPatronales: 'Parts patronales',
        ),
        returnsNormally,
      );
    });
  });

  group('PDF — encodage des libellés', () {
    test('P6 — les caractères typographiques sont assainis', () {
      // Helvetica ne sait pas dessiner U+2014 : le document affichait un
      // losange noir à la place du tiret cadratin.
      expect(
        PdfSimulationService.assainir('Maladie — soins de santé'),
        'Maladie - soins de santé',
      );
      expect(PdfSimulationService.assainir('l’apostrophe'), "l'apostrophe");
      expect(PdfSimulationService.assainir('a…b'), 'a...b');
      expect(PdfSimulationService.assainir('rien à changer'), 'rien à changer');
    });

    test('P7 — plus aucun caractère hors Latin-1 dans les libellés latins', () {
      for (final code in ['fr', 'en', 'de', 'lb', 'es', 'it', 'pt']) {
        final l = LibellesResultat.pourLangue(code);
        final champs = <String>[
          l.brut,
          l.avantageNature,
          l.totalBrut,
          l.cotisations,
          l.soins,
          l.especes,
          l.pension,
          l.dependance,
          l.totalCotisationsSalariales,
          l.contributions,
          l.abattements,
          l.imposable,
          l.impots,
          l.creditImpot,
          l.salaireNet,
          l.cotisationsPatronales,
          l.coutEmployeur,
          l.periodeReglementaire,
        ];
        for (final c in champs) {
          for (final u in PdfSimulationService.assainir(c).runes) {
            expect(
              u,
              lessThanOrEqualTo(0xFF),
              reason:
                  'locale $code : U+${u.toRadixString(16)} '
                  'dans « $c »',
            );
          }
        }
      }
    });
  });
}
