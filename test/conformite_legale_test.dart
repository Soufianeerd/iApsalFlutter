import 'package:flutter_test/flutter_test.dart';
import 'package:iapsal_flutter/calculators/calcul_salaire.dart';
import 'package:iapsal_flutter/calculators/parametres_paie.dart';
import 'package:iapsal_flutter/models/salaire.dart';
import 'package:iapsal_flutter/calculators/impots.dart';
import 'package:iapsal_flutter/calculators/cls_maths.dart';
import 'package:iapsal_flutter/calculators/composants_remuneration.dart';
import 'package:iapsal_flutter/calculators/credit_impot_conjoncturel.dart';

/// Oracle légal — sources officielles :
///  * CCSS, « Paramètres sociaux », consulté le 01/08/2026
///  * AAA, « Système bonus-malus version 2026 »
///  * ACD, « CIS et CI-CO2 salarié à partir de l'année d'imposition 2026 »
///  * ACD, « Exemples de calcul du CISSM » (11/02/2025 et 12/03/2024)
///
/// Les valeurs attendues proviennent de ces sources, JAMAIS de l'application
/// Swift lorsque celle-ci est juridiquement incorrecte.

Salaire creer({
  required DateTime date,
  double brut = 3000,
  double heures = 173,
  double avNat = 0,
  double deduc = 0,
  int classe = 100,
  int mutualite = 1,
  double bonusMalus = 1.00,
  bool santeTravail = true,
  bool credits = true,
  bool tauxManuel = false,
  double txImpot = 0,
}) {
  final s = Salaire();
  s.datePaie = date;
  s.iAnnee = date.year;
  s.iMois = date.month;
  s.dBrut = brut;
  s.dHMC = heures;
  s.dAvNat = avNat;
  s.dDeduc = deduc;
  s.iclasse = classe;
  s.iMutualite = mutualite;
  s.facteurBonusMalus = bonusMalus;
  s.santeAuTravailApplicable = santeTravail;
  s.bCalculCI = credits;
  s.swTxImpots = tauxManuel;
  s.dTxImpot = txImpot;
  return s;
}

/// Oracle exact d'une cotisation, en **arithmétique entière pure**.
///
/// [assietteCents] est l'assiette en centimes ; le taux est la fraction
/// `num / den`, jamais un `double`. On reproduit la règle du moteur —
/// troncature au millième, puis arrondi commercial au centime — sans qu'aucune
/// virgule flottante ne participe à la décision.
///
/// Écrire l'attendu sous la forme `closeTo(2771.33 * 0.028, 0.02)` avait deux
/// défauts. La tolérance de deux centimes rendait le test **aveugle à une
/// erreur d'un centime** — exactement celle que `_cotisation` commettait une
/// fois sur 167. Et l'expression elle-même passait par les `double` dont on
/// cherche à se protéger.
///
/// Trois oracles se sont déjà révélés faux dans ce projet pour cette raison :
/// F7, X5 et une première version de Z4.
double cotisationAttendue(int assietteCents, int num, int den) {
  // millièmes = assiette(€) × taux × 1000 = cents × num × 10 / den
  final int milliemes = (assietteCents * num * 10) ~/ den;
  return ((milliemes + 5) ~/ 10) / 100;
}

double _impotDirect(double imposable, int classe, String bareme) {
  final i = Impots()
    ..classe = classe
    ..imposable = imposable
    ..baremeFiscal = bareme;
  i.calculImpot();
  return i.impot;
}

void main() {
  final moteur = CalculSalaire();

  // ═══════════════════════════════════════════════════════════════════
  group('A. Paramètres datés — périodes réglementaires', () {
    test('A1 — août 2026 utilise les paramètres du 01/06/2026', () {
      final p = ReferentielParametres.pourDate(DateTime(2026, 8, 1))!;
      expect(p.indice, 992.24);
      expect(p.salaireSocialMinimum, 2771.33);
      expect(p.minimumCotisable, 2771.33);
      expect(p.plafondCotisable, 13856.63);
      expect(p.abattementDependanceComplet, closeTo(692.83, 0.005));
    });

    test('A2 — 31 mai 2026 et 1er juin 2026 sont deux périodes distinctes', () {
      final mai = ReferentielParametres.pourDate(DateTime(2026, 5, 31))!;
      final juin = ReferentielParametres.pourDate(DateTime(2026, 6, 1))!;
      expect(mai.plafondCotisable, 13518.68);
      expect(juin.plafondCotisable, 13856.63);
      expect(mai.salaireSocialMinimum, 2703.74);
      expect(juin.salaireSocialMinimum, 2771.33);
    });

    test('A3 — janvier 2026 n\'utilise PAS les paramètres de juin', () {
      final p = ReferentielParametres.pourDate(DateTime(2026, 1, 15))!;
      expect(p.plafondCotisable, 13518.68);
      expect(p.indice, 968.04);
    });

    test('A4 — pension à 8,50 % en 2026, 8,00 % en 2025 et avant', () {
      expect(
        ReferentielParametres.pourDate(
          DateTime(2026, 8, 1),
        )!.tauxPensionSalarie,
        0.085,
      );
      expect(
        ReferentielParametres.pourDate(
          DateTime(2025, 6, 1),
        )!.tauxPensionSalarie,
        0.08,
      );
      expect(
        ReferentielParametres.pourDate(
          DateTime(2024, 6, 1),
        )!.tauxPensionSalarie,
        0.08,
      );
    });

    test('A5 — les quatre échéances 2023 sont distinctes', () {
      expect(
        ReferentielParametres.pourDate(DateTime(2023, 1, 10))!.plafondCotisable,
        11936.98,
      );
      expect(
        ReferentielParametres.pourDate(DateTime(2023, 2, 10))!.plafondCotisable,
        12235.34,
      );
      expect(
        ReferentielParametres.pourDate(DateTime(2023, 4, 10))!.plafondCotisable,
        12541.18,
      );
      expect(
        ReferentielParametres.pourDate(DateTime(2023, 9, 10))!.plafondCotisable,
        12854.64,
      );
    });

    test('A6 — les deux échéances 2025 sont distinctes', () {
      expect(
        ReferentielParametres.pourDate(DateTime(2025, 1, 10))!.plafondCotisable,
        13188.96,
      );
      expect(
        ReferentielParametres.pourDate(DateTime(2025, 5, 10))!.plafondCotisable,
        13518.68,
      );
    });

    test('A7 — période antérieure à 2022 non couverte', () {
      expect(ReferentielParametres.pourDate(DateTime(2021, 6, 1)), isNull);
      final s = creer(date: DateTime(2021, 6, 1));
      expect(moteur.calculBrutNet(s), isFalse);
      expect(s.avertissements, isNotEmpty);
    });
  });

  // ═══════════════════════════════════════════════════════════════════
  group('B. Mutualité des employeurs — correspondance directe', () {
    test('B1 — taux 2026 conformes à la table CCSS', () {
      final p = ReferentielParametres.pourDate(DateTime(2026, 8, 1))!;
      expect(p.tauxMutualite(1), 0.0023);
      expect(p.tauxMutualite(2), 0.0095);
      expect(p.tauxMutualite(3), 0.0156);
      expect(p.tauxMutualite(4), 0.0266);
    });

    test('B2 — la classe 4 ne produit JAMAIS une cotisation nulle', () {
      for (final d in [
        DateTime(2026, 8, 1),
        DateTime(2025, 6, 1),
        DateTime(2024, 6, 1),
        DateTime(2023, 6, 1),
        DateTime(2022, 6, 1),
      ]) {
        final s = creer(date: d, mutualite: 4);
        moteur.calculBrutNet(s);
        expect(
          s.dCotisMutuPatr,
          greaterThan(0),
          reason: 'classe 4 nulle pour $d',
        );
      }
    });

    test('B3 — les quatre classes sont croissantes et distinctes', () {
      final montants = <double>[];
      for (int c = 1; c <= 4; c++) {
        final s = creer(date: DateTime(2026, 8, 1), mutualite: c);
        moteur.calculBrutNet(s);
        montants.add(s.dCotisMutuPatr);
      }
      for (int i = 1; i < 4; i++) {
        expect(montants[i], greaterThan(montants[i - 1]));
      }
    });

    test('B4 — taux historiques CCSS 2024 (0,01 / 0,01 / 0,42 / 1,36)', () {
      final p = ReferentielParametres.pourDate(DateTime(2024, 6, 1))!;
      expect(p.tauxMutualite(1), 0.0001);
      expect(p.tauxMutualite(3), 0.0042);
      expect(p.tauxMutualite(4), 0.0136);
    });
  });

  // ═══════════════════════════════════════════════════════════════════
  group('C. Assurance accident — taux de base × bonus-malus', () {
    test('C1 — les cinq facteurs 2026 donnent les taux officiels', () {
      final p = ReferentielParametres.pourDate(DateTime(2026, 8, 1))!;
      expect(p.tauxAccident(0.85), closeTo(0.005525, 1e-9));
      expect(p.tauxAccident(1.00), closeTo(0.006500, 1e-9));
      expect(p.tauxAccident(1.10), closeTo(0.007150, 1e-9));
      expect(p.tauxAccident(1.30), closeTo(0.008450, 1e-9));
      expect(p.tauxAccident(1.50), closeTo(0.009750, 1e-9));
    });

    test('C2 — taux de base historiques CCSS', () {
      expect(
        ReferentielParametres.pourDate(DateTime(2026, 8, 1))!.tauxAccidentBase,
        0.0065,
      );
      expect(
        ReferentielParametres.pourDate(DateTime(2025, 6, 1))!.tauxAccidentBase,
        0.0070,
      );
      expect(
        ReferentielParametres.pourDate(DateTime(2024, 6, 1))!.tauxAccidentBase,
        0.0070,
      );
      expect(
        ReferentielParametres.pourDate(DateTime(2023, 6, 1))!.tauxAccidentBase,
        0.0075,
      );
    });

    test('C3 — les cinq facteurs donnent cinq montants croissants', () {
      final montants = <double>[];
      for (final f in FacteurBonusMalus.valeurs) {
        final s = creer(date: DateTime(2026, 8, 1), bonusMalus: f);
        moteur.calculBrutNet(s);
        montants.add(s.dCotisASACPatr);
      }
      for (int i = 1; i < montants.length; i++) {
        expect(montants[i], greaterThan(montants[i - 1]));
      }
    });

    test('C4 — un facteur hors barème est REFUSÉ, jamais corrigé', () {
      for (final f in FacteurBonusMalus.valeurs) {
        expect(FacteurBonusMalus.estValide(f), isTrue);
      }
      for (final f in [0.9, 1.2, 1.42, 0.0, -1.0, 2.0, double.nan]) {
        expect(FacteurBonusMalus.estValide(f), isFalse, reason: 'facteur $f');
      }
      final s = creer(date: DateTime(2026, 8, 1));
      s.facteurBonusMalus = 1.20;
      expect(moteur.calculBrutNet(s), isFalse);
      expect(s.avertissements.join(), contains('bonus-malus'));
      // La valeur saisie ne doit PAS avoir été modifiée par le moteur.
      expect(s.facteurBonusMalus, 1.20);
    });
  });

  // ═══════════════════════════════════════════════════════════════════
  group('D. Santé au travail', () {
    test('D1 — 0,14 % lorsque l\'employeur est concerné', () {
      final s = creer(date: DateTime(2026, 8, 1), santeTravail: true);
      moteur.calculBrutNet(s);
      expect(s.tauxSanteTravailApplique, 0.0014);
      expect(
        s.dCotisSATPatr,
        closeTo(cotisationAttendue(300000, 14, 10000), 0.0005),
      );
    });

    test('D2 — aucune cotisation pour un profil non concerné', () {
      final s = creer(date: DateTime(2026, 8, 1), santeTravail: false);
      moteur.calculBrutNet(s);
      expect(s.dCotisSATPatr, 0);
    });
  });

  // ═══════════════════════════════════════════════════════════════════
  group('E. Contribution dépendance', () {
    test('E1 — jamais négative, quel que soit le brut', () {
      for (final brut in [0.0, 1.0, 100.0, 500.0, 692.0, 700.0, 3000.0]) {
        final s = creer(date: DateTime(2026, 8, 1), brut: brut);
        moteur.calculBrutNet(s);
        expect(
          s.dCotisDep,
          greaterThanOrEqualTo(0),
          reason: 'dépendance négative pour brut=$brut',
        );
      }
    });

    test('E2 — brut négatif : dépendance nulle', () {
      final s = creer(date: DateTime(2026, 8, 1), brut: -500);
      moteur.calculBrutNet(s);
      expect(s.dCotisDep, 0);
    });

    test('E3 — abattement complet 692,83 € au 01/08/2026 à 173 h', () {
      final s = creer(date: DateTime(2026, 8, 1), brut: 3000, heures: 173);
      moteur.calculBrutNet(s);
      // 1,40 % × (3000 − 692,83) = 32,30 €
      expect(s.dCotisDep, closeTo(32.30, 0.02));
    });

    test('E4 — abattement complet dès 150 heures', () {
      final s150 = creer(date: DateTime(2026, 8, 1), heures: 150);
      final s173 = creer(date: DateTime(2026, 8, 1), heures: 173);
      moteur.calculBrutNet(s150);
      moteur.calculBrutNet(s173);
      expect(s150.dCotisDep, closeTo(s173.dCotisDep, 0.01));
    });

    test('E5 — abattement proratisé en dessous de 150 heures', () {
      final s100 = creer(date: DateTime(2026, 8, 1), heures: 100);
      final s173 = creer(date: DateTime(2026, 8, 1), heures: 173);
      moteur.calculBrutNet(s100);
      moteur.calculBrutNet(s173);
      // Abattement plus faible ⇒ cotisation plus élevée.
      expect(s100.dCotisDep, greaterThan(s173.dCotisDep));
    });

    test('E6 — la dépendance n\'est pas déductible fiscalement', () {
      final s = creer(date: DateTime(2026, 8, 1), brut: 3000);
      moteur.calculBrutNet(s);
      expect(s.dimposable, closeTo(3000 - s.partsTrav(), 0.01));
    });
  });

  // ═══════════════════════════════════════════════════════════════════
  group('F. CISSM — art. 139quater L.I.R., exemples officiels ACD', () {
    // Source de vérité : la loi. Le texte coordonné en vigueur au
    // 01/01/2026 fixe le maximum à 81 €, la dégressivité sur 3 000-3 600 €,
    // l'arrondi au cent supérieur, la référence à 173 h et la proratisation
    // sur les heures rémunérées.
    //
    // L'application iOS applique encore 70 € et une référence calendaire :
    // écart mesuré dans le groupe U, volontairement non reproduit ici.

    test('F1 — maximum 81 € à partir de l\'année d\'imposition 2025', () {
      for (final d in [DateTime(2025, 6, 1), DateTime(2026, 8, 1)]) {
        expect(
          ReferentielParametres.pourDate(d)!.cissmMontantMax,
          81.0,
          reason: 'millésime $d',
        );
      }
    });

    test('F2 — maximum 70 € jusqu\'à l\'année d\'imposition 2024', () {
      for (final d in [DateTime(2024, 6, 1), DateTime(2023, 6, 1)]) {
        expect(
          ReferentielParametres.pourDate(d)!.cissmMontantMax,
          70.0,
          reason: 'millésime $d',
        );
      }
    });

    test(
      'F3 — exemple officiel ACD n°1 : 2 637,79 € temps plein → 81,00 €',
      () {
        final s = creer(
          date: DateTime(2025, 6, 15),
          brut: 2637.79,
          heures: 173,
          credits: false,
        );
        moteur.calculBrutNet(s);
        expect(s.dCISSM, closeTo(81.00, 0.005));
      },
    );

    test(
      'F4 — exemple officiel ACD n°2 : 3 165,35 € temps plein → 58,68 €',
      () {
        // Dégressivité : 81 / 600 × (3 600 − 3 165,35) = 58,677…
        // arrondi au cent supérieur → 58,68.
        final s = creer(
          date: DateTime(2025, 6, 15),
          brut: 3165.35,
          heures: 173,
          credits: false,
        );
        moteur.calculBrutNet(s);
        expect(s.dCISSM, closeTo(58.68, 0.005));
      },
    );

    test('F5 — exemple officiel ACD n°3 : 1 318,90 € sur 86,5 h → 40,50 €', () {
      // Fictif temps plein = 1 318,90 × 173 / 86,5 = 2 637,80 → tranche 81 €.
      // Proratisation : 81 × 86,5 / 173 = 40,50.
      final s = creer(
        date: DateTime(2025, 6, 15),
        brut: 1318.90,
        heures: 86.5,
        credits: false,
      );
      moteur.calculBrutNet(s);
      expect(s.dCISSM, closeTo(40.50, 0.005));
    });

    test('F6 — bornes de la loi : 1 800, 3 000, 3 600', () {
      double c(double brut) {
        final s = creer(
          date: DateTime(2026, 8, 1),
          brut: brut,
          heures: 173,
          credits: false,
        );
        moteur.calculBrutNet(s);
        return s.dCISSM;
      }

      expect(c(1799.99), 0, reason: 'sous 1 800 € : aucun CISSM');
      expect(c(1800.00), closeTo(81.00, 0.005));
      expect(c(2999.99), closeTo(81.00, 0.005));
      expect(
        c(3000.00),
        closeTo(81.00, 0.005),
        reason: '81 / 600 × 600 = 81, plafonné',
      );
      expect(c(3600.00), 0, reason: 'à 3 600 € la dégressivité s\'annule');
      expect(c(3600.01), 0, reason: 'au-delà : aucun CISSM');
    });

    test('F7 — la dégressivité suit exactement 81 / 600 × (3 600 − brut)', () {
      // Oracle en arithmétique ENTIÈRE, exact par construction.
      //
      // Écrire `((81 / 600) * (3600 - brut) * 100).ceil() / 100` serait une
      // faute de méthode : cet oracle reproduirait le défaut même que le test
      // est censé détecter. Au brut 3 456 €, `19,44 × 100` vaut
      // 1944.0000000000002 en `double`, et l'oracle exigerait 19,45 €.
      //
      // On reste donc en centimes entiers de bout en bout :
      //   valeur (cents) = 81 × (360 000 − brutCents) / 600
      //   arrondi au cent supérieur = (numérateur + 599) ÷ 600
      double attendu(double brut) {
        final int brutCents = (brut * 100).round();
        final int numerateur = 81 * (360000 - brutCents);
        return ((numerateur + 599) ~/ 600) / 100;
      }

      expect(
        attendu(3456.0),
        19.44,
        reason: 'l\'oracle lui-même doit être exact',
      );

      for (final brut in [3050.0, 3200.0, 3456.0, 3500.0, 3599.0]) {
        final s = creer(
          date: DateTime(2026, 8, 1),
          brut: brut,
          heures: 173,
          credits: false,
        );
        moteur.calculBrutNet(s);
        expect(s.dCISSM, closeTo(attendu(brut), 0.005), reason: 'brut $brut');
      }
    });

    test('F8 — 3 456 € donne 19,44 € et non 19,45 €', () {
      // Le fictif d'un temps plein à 173 h vaut le brut lui-même : passer
      // par brut / 173 × 173 introduirait une erreur de représentation
      // binaire et donnerait 19,45.
      final s = creer(
        date: DateTime(2026, 8, 1),
        brut: 3456,
        heures: 173,
        credits: false,
      );
      moteur.calculBrutNet(s);
      expect(s.dCISSM, closeTo(19.44, 0.005));
    });
  });

  // ═══════════════════════════════════════════════════════════════════
  group('G. Crédits CIS et CI-CO2 — barème ACD 2026', () {
    test('G1 — CIS = 600 €/an (50 €/mois) entre 11 266 et 40 000 €', () {
      final s = creer(date: DateTime(2026, 8, 1), brut: 3000);
      moteur.calculBrutNet(s);
      expect(s.dCI, closeTo(50.00, 0.01));
    });

    test('G2 — CI-CO2 = 216 €/an (18 €/mois) jusqu\'à 40 000 €', () {
      final s = creer(date: DateTime(2026, 8, 1), brut: 3000);
      moteur.calculBrutNet(s);
      expect(s.dCICO2, closeTo(18.00, 0.01));
    });

    test('G3 — aucun crédit au-delà de 80 000 €/an', () {
      final s = creer(date: DateTime(2026, 8, 1), brut: 7000);
      moteur.calculBrutNet(s);
      expect(s.dCI, 0);
      expect(s.dCICO2, 0);
    });

    test('G4 — crédits désactivés : CIS et CI-CO2 nuls', () {
      final s = creer(date: DateTime(2026, 8, 1), credits: false);
      moteur.calculBrutNet(s);
      expect(s.dCI, 0);
      expect(s.dCICO2, 0);
    });
  });

  // ═══════════════════════════════════════════════════════════════════
  group('H. Sémantique salarial / patronal / coût employeur', () {
    test('H1 — la part patronale n\'inclut aucune retenue salariale', () {
      final s = creer(date: DateTime(2026, 8, 1));
      moteur.calculBrutNet(s);
      final attendu =
          s.dCotisSoinsPatr +
          s.dCotisEspecesPatr +
          s.dCotisPensionPatr +
          s.dCotisMutuPatr +
          s.dCotisASACPatr +
          s.dCotisSATPatr;
      expect(s.cotisationsPatronales(), closeTo(attendu, 0.001));
      // Elle ne doit PAS contenir les retenues du salarié.
      expect(
        s.cotisationsPatronales(),
        isNot(closeTo(attendu + s.partsTrav(), 0.001)),
      );
    });

    test('H2 — coût employeur = brut + cotisations patronales', () {
      final s = creer(date: DateTime(2026, 8, 1));
      moteur.calculBrutNet(s);
      expect(
        s.coutEmployeur(),
        closeTo(s.dBrut + s.cotisationsPatronales(), 0.001),
      );
    });

    test('H3 — cotisations salariales = maladie + pension + dépendance', () {
      final s = creer(date: DateTime(2026, 8, 1));
      moteur.calculBrutNet(s);
      expect(
        s.cotisationsSalariales(),
        closeTo(s.dCotisCMS + s.dCotisCME + s.dCotisCMP + s.dCotisDep, 0.001),
      );
    });

    test('H4 — chaque ligne porte assiette, taux, nature et période', () {
      final s = creer(date: DateTime(2026, 8, 1));
      moteur.calculBrutNet(s);
      expect(s.lignes, isNotEmpty);
      for (final l in s.lignes) {
        expect(l.periode, isNotEmpty);
        expect(l.assiette, greaterThanOrEqualTo(0));
        expect(l.taux, greaterThanOrEqualTo(0));
      }
      expect(
        s.lignes.where((l) => l.nature == NatureCotisation.salariale).length,
        4,
      );
      expect(
        s.lignes.where((l) => l.nature == NatureCotisation.patronale).length,
        6,
      );
    });
  });

  // ═══════════════════════════════════════════════════════════════════
  group('I. Plafond et minimum cotisable', () {
    test('I1 — brut au plafond : assiette non écrêtée', () {
      final s = creer(date: DateTime(2026, 8, 1), brut: 13856.63);
      moteur.calculBrutNet(s);
      expect(
        s.dCotisCMS,
        closeTo(cotisationAttendue(1385663, 28, 1000), 0.0005),
      );
    });

    test('I2 — au-delà du plafond, l\'assiette est écrêtée', () {
      final sPlafond = creer(date: DateTime(2026, 8, 1), brut: 13856.63);
      final sAuDela = creer(date: DateTime(2026, 8, 1), brut: 20000);
      moteur.calculBrutNet(sPlafond);
      moteur.calculBrutNet(sAuDela);
      expect(sAuDela.dCotisCMS, closeTo(sPlafond.dCotisCMS, 0.01));
      expect(sAuDela.dCotisCMP, closeTo(sPlafond.dCotisCMP, 0.01));
    });

    test('I3 — la dépendance n\'est PAS plafonnée', () {
      final sPlafond = creer(date: DateTime(2026, 8, 1), brut: 13856.63);
      final sAuDela = creer(date: DateTime(2026, 8, 1), brut: 20000);
      moteur.calculBrutNet(sPlafond);
      moteur.calculBrutNet(sAuDela);
      expect(sAuDela.dCotisDep, greaterThan(sPlafond.dCotisDep));
    });
  });

  // ═══════════════════════════════════════════════════════════════════
  group('J. Net → Brut', () {
    for (final cible in [1000.0, 1500.0, 2000.0, 2500.0, 3000.0, 4500.0]) {
      test('J — cible $cible € : converge et est revérifiée', () {
        final s = creer(date: DateTime(2026, 8, 1), brut: 0);
        s.dNet = cible;
        final r = moteur.rechercherBrutPourNet(s);

        expect(r.reussi, isTrue);
        expect(r.iterations, lessThanOrEqualTo(CalculSalaire.maxIterations));
        expect(r.brut, greaterThan(0));
        // Écart inférieur au centime près du pas de recherche.
        expect(r.ecart, lessThan(1.0));

        // Revérification indépendante par Brut → Net.
        final v = creer(date: DateTime(2026, 8, 1), brut: r.brut);
        moteur.calculBrutNet(v);
        expect(v.dNet, closeTo(r.netObtenu, 0.005));
      });
    }

    test('J7 — aller-retour Brut → Net → Brut', () {
      for (final brut in [1500.0, 2500.0, 4000.0, 6000.0]) {
        final a = creer(date: DateTime(2026, 8, 1), brut: brut);
        moteur.calculBrutNet(a);
        final netVise = a.dNet;

        final b = creer(date: DateTime(2026, 8, 1), brut: 0);
        b.dNet = netVise;
        final r = moteur.rechercherBrutPourNet(b);
        expect(r.reussi, isTrue);
        expect(r.brut, closeTo(brut, 1.0), reason: 'aller-retour brut=$brut');
      }
    });

    test('J8 — cible hors limites : échec propre, sans blocage', () {
      final s = creer(date: DateTime(2026, 8, 1), brut: 0);
      s.dNet = 100000000;
      final r = moteur.rechercherBrutPourNet(s);
      expect(r.reussi, isFalse);
      expect(r.message, isNotNull);
      expect(r.iterations, lessThanOrEqualTo(CalculSalaire.maxIterations));
    });

    test('J9 — cible nulle ou négative REFUSÉE (voir N9)', () {
      for (final cible in [0.0, -500.0]) {
        final s = creer(date: DateTime(2026, 8, 1), brut: 0);
        s.dNet = cible;
        final r = moteur.rechercherBrutPourNet(s);
        expect(r.reussi, isFalse, reason: 'cible $cible');
        expect(r.brut, 0);
      }
    });

    test('J10 — converge avec et sans crédits d\'impôt', () {
      for (final credits in [true, false]) {
        final s = creer(date: DateTime(2026, 8, 1), brut: 0, credits: credits);
        s.dNet = 2500;
        final r = moteur.rechercherBrutPourNet(s);
        expect(r.reussi, isTrue, reason: 'credits=$credits');
      }
    });
  });

  // ═══════════════════════════════════════════════════════════════════
  group('K. Heures et cas limites', () {
    test('K1 — 0, 100, 149, 150, 173 heures : calcul stable', () {
      for (final h in [0.0, 100.0, 149.0, 150.0, 173.0]) {
        final s = creer(date: DateTime(2026, 8, 1), heures: h);
        expect(moteur.calculBrutNet(s), isTrue, reason: 'heures=$h');
        expect(s.dNet.isFinite, isTrue);
        expect(s.dCotisDep, greaterThanOrEqualTo(0));
      }
    });

    test('K2 — heures nulles ramenées à 173', () {
      final s = creer(date: DateTime(2026, 8, 1), heures: 0);
      moteur.calculBrutNet(s);
      expect(s.dHMC, 173);
    });

    test('K3 — brut nul : le minimum cotisable s\'applique', () {
      // Un mois complet à temps plein déclaré à 0 € est incohérent : le
      // minimum cotisable relève l'assiette maladie et pension au SSM.
      // Seule la dépendance, non soumise au minimum, reste nulle.
      final s = creer(date: DateTime(2026, 8, 1), brut: 0)
        ..minimumCotisableApplicable = true;
      expect(moteur.calculBrutNet(s), isTrue);
      expect(s.minimumCotisableApplique, 2771.33);
      expect(
        s.dCotisCMS,
        closeTo(cotisationAttendue(277133, 28, 1000), 0.0005),
      );
      expect(s.dCotisDep, 0);
      expect(s.cotisationsPatronales(), greaterThan(0));
      expect(s.dNet.isFinite, isTrue);
    });

    test('K3b — brut nul et minimum désactivé : tout est nul', () {
      final s = creer(date: DateTime(2026, 8, 1), brut: 0);
      s.minimumCotisableApplicable = false;
      s.motifNonApplicationMinimum = 'Test : profil hors minimum';
      moteur.calculBrutNet(s);
      expect(s.dCotisCMS, 0);
      expect(s.dCotisDep, 0);
      expect(s.cotisationsPatronales(), 0);
    });

    test('K4 — avantages en nature intégrés aux assiettes', () {
      final sans = creer(date: DateTime(2026, 8, 1), brut: 3000);
      final avec = creer(date: DateTime(2026, 8, 1), brut: 3000, avNat: 500);
      moteur.calculBrutNet(sans);
      moteur.calculBrutNet(avec);
      // Soins et pension augmentent, espèces (brut seul) reste identique.
      expect(avec.dCotisCMS, greaterThan(sans.dCotisCMS));
      expect(avec.dCotisCMP, greaterThan(sans.dCotisCMP));
      expect(avec.dCotisCME, closeTo(sans.dCotisCME, 0.001));
    });

    test('K5 — déductions réduisent la base imposable', () {
      final sans = creer(date: DateTime(2026, 8, 1));
      final avec = creer(date: DateTime(2026, 8, 1), deduc: 200);
      moteur.calculBrutNet(sans);
      moteur.calculBrutNet(avec);
      expect(avec.dimposable, closeTo(sans.dimposable - 200, 0.01));
    });

    test('K6 — taux d\'impôt manuel appliqué', () {
      final s = creer(
        date: DateTime(2026, 8, 1),
        tauxManuel: true,
        txImpot: 15,
      );
      moteur.calculBrutNet(s);
      expect(s.dImpot, greaterThan(0));

      // Oracle exact, en centimes entiers. L'ancienne écriture,
      // `closeTo(s.dimposable * 0.15, 1.0)`, tolérait **un euro entier** :
      // elle vérifiait un ordre de grandeur, pas un montant.
      //
      // Règle réellement appliquée : `trunc(imposable × taux) / 100`, arrondi
      // au centime, puis ramené au multiple inférieur de 0,10 € comme toute
      // retenue d'impôt.
      final int impCents = (s.dimposable * 100).round(); // 265 350
      // imposable × 15 tronqué à l'euro, puis divisé par 100 : le résultat
      // est directement un nombre entier de centimes.
      final int cents = (impCents * 15) ~/ 100; // 39 802 → 398,02 €
      // Planchier à 0,10 € : multiple inférieur de 10 centimes.
      final double attendu = ((cents ~/ 10) * 10) / 100; // 398,00 €

      expect(s.dimposable, closeTo(2653.50, 0.005));
      expect(attendu, 398.00, reason: 'l\'oracle lui-même doit être exact');
      expect(s.dImpot, closeTo(attendu, 0.0005));
    });

    test(
      'K7 — les trois classes d\'impôt produisent des résultats distincts',
      () {
        final impots = <double>[];
        for (final c in [100, 200, 300]) {
          final s = creer(date: DateTime(2026, 8, 1), brut: 5000, classe: c);
          moteur.calculBrutNet(s);
          impots.add(s.dImpot);
        }
        expect(impots.toSet().length, 3);
      },
    );
  });

  // ═══════════════════════════════════════════════════════════════════
  group('L. Barème d\'impôt — cohérence interne après correction', () {
    test('L1 — l\'impôt est croissant avec le revenu imposable', () {
      double precedent = -1;
      for (double brut = 1000; brut <= 20000; brut += 250) {
        final s = creer(date: DateTime(2026, 8, 1), brut: brut);
        moteur.calculBrutNet(s);
        expect(
          s.dImpot,
          greaterThanOrEqualTo(precedent - 0.01),
          reason: 'impôt non monotone à brut=$brut',
        );
        precedent = s.dImpot;
      }
    });

    test('L2 — aucune tranche morte : chaque palier est atteignable', () {
      // La plage 3 955-4 400 était écrasée par une tranche mal bornée.
      final a = creer(date: DateTime(2026, 8, 1), brut: 4600);
      final b = creer(date: DateTime(2026, 8, 1), brut: 4900);
      moteur.calculBrutNet(a);
      moteur.calculBrutNet(b);
      expect(b.dImpot, greaterThan(a.dImpot));
    });

    test('L3 — pas de saut d\'impôt aberrant entre deux bruts voisins', () {
      for (double brut = 1500; brut <= 15000; brut += 100) {
        final s1 = creer(date: DateTime(2026, 8, 1), brut: brut);
        final s2 = creer(date: DateTime(2026, 8, 1), brut: brut + 10);
        moteur.calculBrutNet(s1);
        moteur.calculBrutNet(s2);
        expect(
          (s2.dImpot - s1.dImpot).abs(),
          lessThan(25),
          reason: 'saut d\'impôt anormal entre $brut et ${brut + 10}',
        );
      }
    });
  });

  // ═══════════════════════════════════════════════════════════════════
  group('M. Sérialisation et historique', () {
    test('M1 — aller-retour JSON v2', () {
      final s = creer(
        date: DateTime(2026, 8, 1),
        mutualite: 3,
        bonusMalus: 1.30,
        santeTravail: false,
      );
      final copie = Salaire.fromJson(s.toJson());
      expect(copie.iMutualite, 3);
      expect(copie.facteurBonusMalus, 1.30);
      expect(copie.santeAuTravailApplicable, isFalse);
      expect(copie.datePaieEffective.year, 2026);
      expect(copie.datePaieEffective.month, 8);
    });

    test('M2 — migration d\'une sauvegarde v1 (sans schemaVersion)', () {
      final v1 = {
        'titreSauvegarde': 'ancien',
        'iAnnee': 2025,
        'iMois': 6,
        'dBrut': 3000.0,
        'iMutualite': 2,
        'iBonus': 3,
      };
      final s = Salaire.fromJson(v1);
      expect(s.iMutualite, 2);
      expect(s.facteurBonusMalus, 1.10); // iBonus 3 → facteur 1,10
      expect(s.santeAuTravailApplicable, isTrue);
      expect(moteur.calculBrutNet(s), isTrue);
    });
  });

  // ═══════════════════════════════════════════════════════════════════
  group('N. Validations strictes — aucune hypothèse silencieuse', () {
    test('N1 — classe de mutualité invalide refusée', () {
      for (final c in [0, 5, -1, 99]) {
        final s = creer(date: DateTime(2026, 8, 1), mutualite: c);
        expect(moteur.calculBrutNet(s), isFalse, reason: 'classe $c');
        expect(s.avertissements.join(), contains('mutualité'));
      }
    });

    test('N2 — classe 2 des nouveaux affiliés seulement si demandée', () {
      final s = creer(date: DateTime(2026, 8, 1), mutualite: 0);
      s.nouvelAffilieMutualite = true;
      expect(moteur.calculBrutNet(s), isTrue);
      final p = ReferentielParametres.pourDate(DateTime(2026, 8, 1))!;
      expect(s.tauxMutualiteApplique, p.tauxMutualite2);
    });

    test('N3 — classe d\'impôt invalide refusée', () {
      for (final c in [0, 150, 400, -100]) {
        final s = creer(date: DateTime(2026, 8, 1), classe: c);
        expect(moteur.calculBrutNet(s), isFalse, reason: 'classe $c');
      }
    });

    test('N4 — brut négatif refusé', () {
      final s = creer(date: DateTime(2026, 8, 1), brut: -500);
      expect(moteur.calculBrutNet(s), isFalse);
      expect(s.avertissements.join(), contains('négatif'));
    });

    test('N5 — avantage en nature et déduction négatifs refusés', () {
      expect(
        moteur.calculBrutNet(creer(date: DateTime(2026, 8, 1), avNat: -1)),
        isFalse,
      );
      expect(
        moteur.calculBrutNet(creer(date: DateTime(2026, 8, 1), deduc: -1)),
        isFalse,
      );
    });

    test('N6 — heures négatives ou invraisemblables refusées', () {
      expect(
        moteur.calculBrutNet(creer(date: DateTime(2026, 8, 1), heures: -5)),
        isFalse,
      );
      expect(
        moteur.calculBrutNet(creer(date: DateTime(2026, 8, 1), heures: 800)),
        isFalse,
      );
    });

    test('N7 — taux d\'impôt manuel hors [0 ; 100] refusé', () {
      for (final t in [-1.0, 101.0, 150.0]) {
        final s = creer(
          date: DateTime(2026, 8, 1),
          tauxManuel: true,
          txImpot: t,
        );
        expect(moteur.calculBrutNet(s), isFalse, reason: 'taux $t');
      }
      final ok = creer(
        date: DateTime(2026, 8, 1),
        tauxManuel: true,
        txImpot: 15,
      );
      expect(moteur.calculBrutNet(ok), isTrue);
    });

    test('N8 — NaN et infini refusés', () {
      final a = creer(date: DateTime(2026, 8, 1))..dBrut = double.nan;
      expect(moteur.calculBrutNet(a), isFalse);
      final b = creer(date: DateTime(2026, 8, 1))..dBrut = double.infinity;
      expect(moteur.calculBrutNet(b), isFalse);
    });

    test('N9 — net cible négatif ou nul REFUSÉ (pas de brut ramené à 0)', () {
      for (final cible in [0.0, -500.0]) {
        final s = creer(date: DateTime(2026, 8, 1), brut: 0);
        s.dNet = cible;
        final r = moteur.rechercherBrutPourNet(s);
        expect(r.reussi, isFalse, reason: 'cible $cible');
        expect(r.message, isNotNull);
      }
    });

    test('N10 — rémunération non périodique : hors périmètre, refusée', () {
      final s = creer(date: DateTime(2026, 8, 1));
      s.remunerationNonPeriodiquePresente = true;
      expect(moteur.calculBrutNet(s), isFalse);
      expect(s.avertissements.join(), contains('mensuelle ordinaire'));
    });

    test('N11 — mois incomplet : hors périmètre, refusé', () {
      final s = creer(date: DateTime(2026, 8, 1));
      s.moisComplet = false;
      expect(moteur.calculBrutNet(s), isFalse);
    });
  });

  // ═══════════════════════════════════════════════════════════════════
  group('O. Minimum cotisable', () {
    test('O1 — temps plein sous le minimum : assiette relevée', () {
      final s = creer(date: DateTime(2026, 8, 1), brut: 2000)
        ..minimumCotisableApplicable = true;
      moteur.calculBrutNet(s);
      expect(s.minimumCotisableApplique, 2771.33);
      // Cotisation calculée sur le minimum, pas sur 2 000 €.
      expect(
        s.dCotisCMS,
        closeTo(cotisationAttendue(277133, 28, 1000), 0.0005),
      );
    });

    test('O2 — brut exactement au minimum', () {
      final s = creer(date: DateTime(2026, 8, 1), brut: 2771.33);
      moteur.calculBrutNet(s);
      expect(
        s.dCotisCMS,
        closeTo(cotisationAttendue(277133, 28, 1000), 0.0005),
      );
    });

    test('O3 — brut au-dessus du minimum : assiette inchangée', () {
      final s = creer(date: DateTime(2026, 8, 1), brut: 3000);
      moteur.calculBrutNet(s);
      expect(
        s.dCotisCMS,
        closeTo(cotisationAttendue(300000, 28, 1000), 0.0005),
      );
    });

    test('O4 — temps partiel : minimum proratisé aux heures', () {
      final s = creer(date: DateTime(2026, 8, 1), brut: 1000, heures: 86.5);
      s.typeTempsTravail = TypeTempsTravail.tempsPartiel;
      s.minimumCotisableApplicable = true;
      moteur.calculBrutNet(s);
      // 86,5 h sur 173 h, soit exactement la moitié : le minimum proratisé
      // vaut la moitié du SSM, 1 385,665 € — arrondi au centime, 1 385,67 €.
      // Oracle en centimes entiers plutôt qu'en `2771.33 * 86.5 / 173`.
      const int ssmCents = 277133;
      final double attendu = ((ssmCents + 1) ~/ 2) / 100;
      expect(attendu, 1385.67, reason: 'l\'oracle lui-même doit être exact');
      expect(s.minimumCotisableApplique, closeTo(attendu, 0.011));
    });

    test('O5 — minimum désactivé : aucun plancher', () {
      final s = creer(date: DateTime(2026, 8, 1), brut: 1000);
      s.minimumCotisableApplicable = false;
      s.motifNonApplicationMinimum = 'Profil exclu';
      moteur.calculBrutNet(s);
      expect(s.minimumCotisableApplique, 0);
      expect(
        s.dCotisCMS,
        closeTo(cotisationAttendue(100000, 28, 1000), 0.0005),
      );
    });

    test('O6 — le minimum cotisable est DÉSACTIVÉ par défaut', () {
      // Régression trouvée en production : un brut de 1 300 € cotisait sur
      // 2 703,74 € parce que le plancher était actif par défaut. Un salarié
      // ordinaire — un temps partiel, par exemple — cotise sur sa
      // rémunération réelle. L'application Swift ne l'applique pas non plus.
      final s = creer(date: DateTime(2026, 6, 1), brut: 1300);
      expect(
        s.minimumCotisableApplicable,
        isFalse,
        reason:
            'le plancher ne doit jamais être actif sans demande '
            'explicite',
      );
      moteur.calculBrutNet(s);
      expect(s.minimumCotisableApplique, 0);
      expect(s.dCotisCMS, closeTo(36.40, 0.005));
      expect(s.dCotisCME, closeTo(3.25, 0.005));
      expect(s.dCotisCMP, closeTo(110.50, 0.005));
      expect(s.partsTrav(), closeTo(150.15, 0.005));
      expect(s.dCotisDep, closeTo(8.50, 0.005));
    });

    test('O7 — activé explicitement, le plancher fonctionne toujours', () {
      final s = creer(date: DateTime(2026, 6, 1), brut: 1300)
        ..minimumCotisableApplicable = true;
      moteur.calculBrutNet(s);
      expect(s.minimumCotisableApplique, 2771.33);
      expect(
        s.dCotisCMS,
        closeTo(cotisationAttendue(277133, 28, 1000), 0.0005),
      );
    });

    test('O6 — la dépendance ignore le minimum cotisable', () {
      final s = creer(date: DateTime(2026, 8, 1), brut: 100);
      moteur.calculBrutNet(s);
      // Base dépendance = max(0 ; 100 - 692,83) = 0
      expect(s.dCotisDep, 0);
    });

    test('O7 — minimum différent avant et après une indexation', () {
      final avant = ReferentielParametres.pourDate(DateTime(2026, 5, 31))!;
      final apres = ReferentielParametres.pourDate(DateTime(2026, 6, 1))!;
      expect(avant.minimumCotisable, 2703.74);
      expect(apres.minimumCotisable, 2771.33);
    });
  });

  // ═══════════════════════════════════════════════════════════════════
  group('P. Heures décimales', () {
    test('P1 — les décimales sont conservées', () {
      for (final h in [99.5, 149.5, 150.0, 150.5, 172.5, 173.0]) {
        final s = creer(date: DateTime(2026, 8, 1), heures: h);
        expect(moteur.calculBrutNet(s), isTrue, reason: 'heures $h');
        expect(s.dHMC, h, reason: 'heures $h modifiées par le moteur');
      }
    });

    test('P2 — 149,5 h et 150,0 h donnent des abattements différents', () {
      final a = creer(date: DateTime(2026, 8, 1), heures: 149.5);
      final b = creer(date: DateTime(2026, 8, 1), heures: 150.0);
      moteur.calculBrutNet(a);
      moteur.calculBrutNet(b);
      expect(a.dCotisDep, greaterThan(b.dCotisDep));
    });
  });

  // ═══════════════════════════════════════════════════════════════════
  group('Q. Coût employeur et avantage en nature', () {
    test('Q1 — brut seul : coût = brut + cotisations patronales', () {
      final s = creer(date: DateTime(2026, 8, 1), brut: 3000);
      moteur.calculBrutNet(s);
      expect(
        s.coutEmployeur(),
        closeTo(3000 + s.cotisationsPatronales(), 0.01),
      );
      expect(s.valeurTotaleRemuneration(), closeTo(s.coutEmployeur(), 0.01));
    });

    test('Q2 — brut + avantage : l\'avantage entre dans les ASSIETTES', () {
      final sans = creer(date: DateTime(2026, 8, 1), brut: 3000);
      final avec = creer(date: DateTime(2026, 8, 1), brut: 3000, avNat: 500);
      moteur.calculBrutNet(sans);
      moteur.calculBrutNet(avec);
      // Assiette élargie : cotisations salariales et patronales augmentent.
      expect(avec.dCotisCMS, greaterThan(sans.dCotisCMS));
      expect(
        avec.cotisationsPatronales(),
        greaterThan(sans.cotisationsPatronales()),
      );
      expect(avec.dimposable, greaterThan(sans.dimposable));
    });

    test(
      'Q3 — l\'avantage n\'entre PAS dans le coût employeur en numéraire',
      () {
        final s = creer(date: DateTime(2026, 8, 1), brut: 3000, avNat: 500);
        moteur.calculBrutNet(s);
        expect(
          s.coutEmployeur(),
          closeTo(3000 + s.cotisationsPatronales(), 0.01),
        );
        // ... mais il entre dans la valeur totale.
        expect(
          s.valeurTotaleRemuneration(),
          closeTo(s.coutEmployeur() + 500, 0.01),
        );
      },
    );

    test('Q4 — avantage sans brut : net en espèces négatif, assumé', () {
      final s = creer(date: DateTime(2026, 8, 1), brut: 0, avNat: 500);
      expect(moteur.calculBrutNet(s), isTrue);
      // Cotisations dues sur l'assiette, aucun versement en espèces.
      expect(s.dCotisCMS, greaterThan(0));
      expect(s.netEnEspeces(), lessThan(0));
      expect(s.coutEmployeur(), closeTo(s.cotisationsPatronales(), 0.01));
    });

    test('Q5 — brut au-dessus du plafond : assiettes écrêtées', () {
      final s = creer(date: DateTime(2026, 8, 1), brut: 20000);
      moteur.calculBrutNet(s);
      expect(
        s.dCotisCMS,
        closeTo(cotisationAttendue(1385663, 28, 1000), 0.0005),
      );
      expect(
        s.coutEmployeur(),
        closeTo(20000 + s.cotisationsPatronales(), 0.01),
      );
    });

    test('Q6 — avantage avec déduction fiscale', () {
      final sans = creer(date: DateTime(2026, 8, 1), brut: 3000, avNat: 500);
      final avec = creer(
        date: DateTime(2026, 8, 1),
        brut: 3000,
        avNat: 500,
        deduc: 200,
      );
      moteur.calculBrutNet(sans);
      moteur.calculBrutNet(avec);
      // La déduction réduit l'imposable, pas les assiettes sociales.
      expect(avec.dimposable, closeTo(sans.dimposable - 200, 0.01));
      expect(avec.dCotisCMS, closeTo(sans.dCotisCMS, 0.001));
      expect(
        avec.cotisationsPatronales(),
        closeTo(sans.cotisationsPatronales(), 0.001),
      );
    });
  });

  // ═══════════════════════════════════════════════════════════════════
  group('R. Barème 2017 — correction A11, borne classe 2', () {
    double impotPour(double imposable, int classe) =>
        _impotDirect(imposable, classe, 'bareme2017');

    test('R1 — zone 6765-6795 : valeurs officielles ACD 2022 reproduites', () {
      // Oracle : calculateur ACD, année 2022, classe 2, salaire mensuel.
      const attendu = {
        6765: 965.10,
        6770: 966.90,
        6775: 968.70,
        6780: 970.50,
        6785: 972.40,
        6790: 974.20,
        6795: 976.00,
      };
      attendu.forEach((montant, valeur) {
        expect(
          impotPour(montant.toDouble(), 200),
          closeTo(valeur, 0.005),
          reason: 'imposable $montant',
        );
      });
    });

    test('R2 — la borne du taux de 32 % est bien 6765', () {
      // 6765 : dernier point du 32 % ; 6770 : premier point du 34 %.
      expect(impotPour(6765, 200), closeTo(965.10, 0.005));
      expect(impotPour(6770, 200), closeTo(966.90, 0.005));
      // La progression passe de 1,70 € à 1,80 € par palier de 5 €.
      expect(impotPour(6770, 200) - impotPour(6765, 200), closeTo(1.80, 0.005));
    });

    test('R3 — pas de régression sur les bornes voisines', () {
      expect(impotPour(6435, 200), closeTo(852.10, 0.005));
      expect(impotPour(6440, 200), closeTo(853.80, 0.005));
      expect(impotPour(7085, 200), closeTo(1081.50, 0.005));
      expect(impotPour(7090, 200), closeTo(1083.40, 0.005));
    });
  });

  // ═══════════════════════════════════════════════════════════════════
  group('S. Continuité et monotonie des trois barèmes', () {
    // Une borne fausse — le défaut A11 — se traduit soit par une rupture
    // de monotonie, soit par un saut anormal. Ce test balaie les trois
    // barèmes sur toute leur plage utile : 70 200 points de contrôle.
    for (final bareme in ['bareme2017', 'bareme2024', 'bareme2025']) {
      for (final classe in [100, 200, 300]) {
        test('S — $bareme classe $classe : croissant, sans saut anormal', () {
          double? precedent;
          var ruptures = 0;
          var sautMax = 0.0;
          for (var m = 1000; m <= 40000; m += 5) {
            final i = Impots()
              ..classe = classe
              ..imposable = m.toDouble()
              ..baremeFiscal = bareme;
            i.calculImpot();
            final v = i.impot;
            if (precedent != null) {
              final delta = v - precedent;
              if (delta < -0.001) ruptures++;
              if (delta > sautMax) sautMax = delta;
            }
            precedent = v;
          }
          expect(
            ruptures,
            0,
            reason:
                "l'impôt ne doit jamais décroître quand "
                "l'imposable augmente",
          );
          // 2,30 € par palier de 5 € correspond au taux marginal maximal
          // (46 %). Au-delà, une borne serait mal placée.
          expect(
            sautMax,
            lessThanOrEqualTo(2.31),
            reason:
                'saut de ${sautMax.toStringAsFixed(2)} € — '
                'borne probablement erronée',
          );
        });
      }
    }
  });

  // ═══════════════════════════════════════════════════════════════════
  group('T. CIC — parité avec l\'application iOS publiée', () {
    // Relevés sur l'application en service, période 6/2026, classe 1,
    // bonus-malus 0,85 — donc dans la fenêtre du CIC 2026.
    //
    // Base : projet de loi n° 8775, qui reprend la structure du barème 2023
    // divisée par deux. Le dispositif n'étant pas promulgué, ces montants ne
    // sont versés qu'en mode `apsal`, et toujours avec avertissement.
    Salaire cas(double brut) {
      final s = creer(date: DateTime(2026, 6, 1), brut: brut)
        ..facteurBonusMalus = 0.85;
      moteur.calculBrutNet(s);
      return s;
    }

    final releves = <double, double>{
      1200: 1.20,
      1300: 2.09,
      2000: 3.33,
      5000: 22.00,
    };

    releves.forEach((brut, attendu) {
      test('T — brut ${brut.toStringAsFixed(0)} € : CIC = '
          '${attendu.toStringAsFixed(2)} €', () {
        expect(cas(brut).dCIC, closeTo(attendu, 0.005));
      });
    });

    test('T — le CIC vaut exactement la moitié du barème d\'origine', () {
      // 1 200 → 2,40 ; 1 300 → 4,18 ; 2 000 → 6,65 ; 5 000 → 44,00
      final baremePlein = <double, double>{
        1200: 2.40,
        1300: 4.18,
        2000: 6.65,
        5000: 44.00,
      };
      baremePlein.forEach((brut, plein) {
        // Oracle entier : le barème plein est un nombre exact de centimes,
        // sa moitié s'obtient par division entière avec arrondi au cent
        // supérieur — `(c + 1) ~/ 2`. Écrire `(plein / 2 * 100).ceil() / 100`
        // ferait repasser l'attendu par les `double`, donc par le défaut
        // même que ce test doit détecter.
        final int pleinCents = (plein * 100).round();
        final double moitie = ((pleinCents + 1) ~/ 2) / 100;
        expect(cas(brut).dCIC, closeTo(moitie, 0.0005), reason: 'brut $brut');
      });
    });

    test('T — sous 1 125 € le CIC est nul', () {
      expect(cas(1000).dCIC, 0);
    });

    test('T — le CIC est bien ajouté au net', () {
      // Vérifié sur le point le plus documenté : 1 300 € → net 1 211,44 €
      // relevé sur l'application iOS.
      final s = cas(1300);
      expect(s.dCIC, closeTo(2.09, 0.005));
      expect(s.dNet, closeTo(1211.44, 0.005));
    });
  });

  // ═══════════════════════════════════════════════════════════════════
  group('U. Écart mesuré avec l\'application iOS — 6/2026, classe 1', () {
    // Relevés sur l'application iOS en service, 173 h, mutualité 1,
    // bonus-malus 0,85, santé au travail active.
    //
    // Ce groupe ne fixe PAS une référence à atteindre : il mesure un écart
    // connu et l'empêche de dériver sans qu'on le sache. La source de vérité
    // est la loi — voir le groupe F.
    Salaire cas(double brut) {
      final s = creer(date: DateTime(2026, 6, 1), brut: brut)
        ..facteurBonusMalus = 0.85;
      moteur.calculBrutNet(s);
      return s;
    }

    test('U1 — CIC : concordance avec l\'iOS sur six points sur sept', () {
      // Formules du projet de loi 8775, reproduites à l'identique par l'iOS.
      final releves = <double, double>{
        1200: 1.20,
        1300: 2.09,
        2000: 3.33,
        3000: 10.16,
        4527.77: 21.47,
        5000: 22.00,
      };
      releves.forEach((brut, attendu) {
        expect(cas(brut).dCIC, closeTo(attendu, 0.005), reason: 'brut $brut');
      });
    });

    test('U1bis — CIC à 4 000 € : 17,56 € exact contre 17,57 € affiché par '
        'l\'iOS', () {
      // Le septième point est le seul à diverger, d'un centime, et c'est
      // l'iOS qui a tort.
      //
      // Barème 8775, tranche 2 100-4 600 € :
      //   (4 000 − 2 100) × 37/2500 + 7 = 1 900 × 0,0148 + 7 = 35,12 exact.
      // Mais 37/2500 n'est pas représentable en binaire : le produit vaut
      // 35.120000000000005. L'ancien `roundUP` le faisait monter à 35,13,
      // puis 35,13 / 2 = 17,565 → 17,57.
      //
      // Vérification en centimes entiers, sans aucun `double` :
      //   1 900 € = 190 000 c ;  190 000 × 37 / 2 500 = 2 812 c ;  + 700 c
      //   = 3 512 c = 35,12 € ;  ÷ 2 = 1 756 c = 17,56 €.
      final int paliers = (190000 * 37) ~/ 2500 + 700; // 3512 centimes
      expect(paliers, 3512, reason: 'le barème donne 35,12 € exactement');
      expect(paliers % 2, 0, reason: '3 512 est pair : la moitié est exacte');
      expect(paliers ~/ 2, 1756, reason: 'la moitié vaut 17,56 €');

      expect(
        cas(4000).dCIC,
        closeTo(17.56, 0.005),
        reason: 'la valeur exacte prime sur l\'artefact iOS',
      );
      expect(cas(4000).dCIC, isNot(closeTo(17.57, 0.001)));
    });

    test('U2 — CIC nul sous 1 125 €', () {
      expect(cas(1000).dCIC, 0);
    });

    test('U3 — CISSM : écart assumé avec l\'iOS sur 1 800-3 600 €', () {
      // iOS : plafond 70 €, référence calendaire (176 h en juin 2026),
      // fictif tronqué à l'euro. Aucun de ces trois choix n'a de fondement
      // dans l'article 139quater. La loi est suivie ; l'écart est mesuré.
      final ecarts = <double, List<double>>{
        // brut : [valeur iOS, valeur légale attendue]
        2000: [70.00, 81.00],
        2345: [70.00, 81.00],
        3000: [63.94, 81.00],
        3456: [9.92, 19.44],
      };
      ecarts.forEach((brut, v) {
        final ios = v[0];
        final loi = v[1];
        expect(
          cas(brut).dCISSM,
          closeTo(loi, 0.005),
          reason: 'brut $brut : la loi doit primer',
        );
        expect(
          loi - ios,
          greaterThan(0),
          reason: 'brut $brut : la loi est plus favorable au salarié',
        );
      });
    });

    test('U4 — hors plage CISSM, iOS et loi concordent', () {
      for (final brut in [1000.0, 1234.0, 4000.0, 5000.0]) {
        expect(cas(brut).dCISSM, 0, reason: 'brut $brut');
      }
    });

    test('U5 — cotisations patronales : Flutter suit le barème CCSS 2026', () {
      // 2,80 + 0,25 + 8,50 + (0,65 × 0,85) + 0,23 + 0,14 = 12,4725 %.
      //
      // L'écran de paramètres d'Apsal totalise 11,96 %, mais avec les taux
      // 2025 (voir groupe X) : 8,00 % de pension, 0,70 % d'accident et 0,07 %
      // de mutualité. Ce n'est donc pas un désaccord sur 2026.
      //
      // Un relevé antérieur mentionnait 13,26 %. Ce chiffre n'est
      // reconstituable ni depuis les taux officiels 2026, ni depuis les
      // paramètres qu'Apsal affiche lui-même — écart de 1,30 pt d'origine
      // indéterminée. Signalé comme zone à éclaircir, jamais utilisé comme
      // référence.
      //
      // 124,73 € et non 124,72 € : chaque branche est arrondie séparément,
      // et la ligne accident vaut 5,525 € → 5,53 €. La valeur 124,72 €
      // relevée auparavant venait du défaut de `_cotisation` (§ 1 de la
      // spécification), qui tronquait 5 524,999… au lieu de 5 525 millièmes.
      final s = cas(1000);
      expect(
        s.dCotisASACPatr,
        closeTo(5.53, 0.0005),
        reason: '0,5525 % × 1 000 = 5,525 → 5,53',
      );
      expect(s.cotisationsPatronales(), closeTo(124.73, 0.0005));
      expect(s.cotisationsPatronales() / 1000, closeTo(0.12473, 0.000005));
    });

    test('U6 — le net se reconstitue ligne par ligne', () {
      for (final brut in [1000.0, 2000.0, 3000.0, 4000.0, 5000.0]) {
        final s = cas(brut);
        final reconstitue =
            s.dBrut -
            s.partsTrav() -
            s.dCotisDep -
            s.dImpot +
            s.dCI +
            s.dCICO2 +
            s.dCIC +
            s.dCISSM;
        expect(s.dNet, closeTo(reconstitue, 0.011), reason: 'brut $brut');
      }
    });
  });

  // ═══════════════════════════════════════════════════════════════════
  group('V. Arrondis monétaires — exactitude de ClsMaths', () {
    // `roundUP` décide du dernier centime du CISSM et du CIC. Il était
    // écrit `(dbVal * 100).ceilToDouble() / 100`, ce qui fait sauter un
    // centime entier quand `dbVal` vaut déjà un nombre exact de centimes
    // mais que sa représentation binaire dérive vers le haut.
    //
    // Ce groupe teste la fonction pour elle-même, et non plus seulement à
    // travers ses effets sur la fiche de paie.
    final m = ClsMaths();

    test('V1 — les deux valeurs de production ne sautent plus de centime', () {
      // 19,44 × 100 = 1944.0000000000002 → l'ancien code renvoyait 19,45.
      expect(
        19.44 * 100,
        greaterThan(1944.0),
        reason: 'le défaut binaire existe bien',
      );
      expect(m.roundUP(19.44, 2), 19.44);

      // 1 900 × 37/2500 + 7 = 35.120000000000005 → l'ancien renvoyait 35,13.
      final double bareme = 1900 * (37 / 2500) + 7;
      expect(bareme, greaterThan(35.12), reason: 'le défaut binaire existe');
      expect(m.roundUP(bareme, 2), 35.12);
      expect(m.roundUP(m.roundUP(bareme, 2) / 2, 2), 17.56);
    });

    test('V2 — la règle du cent supérieur reste stricte', () {
      // Une valeur franchement entre deux centimes doit toujours monter.
      expect(m.roundUP(17.565, 2), 17.57);
      expect(m.roundUP(58.677, 2), 58.68);
      expect(m.roundUP(0.001, 2), 0.01);
      expect(m.roundUP(0.0001, 2), 0.01);
      // Même un dépassement de 10⁻¹⁰ monte : la tolérance est calibrée à
      // 10⁻¹², c'est-à-dire au bruit binaire seul.
      expect(m.roundUP(19.4400000001, 2), 19.45);
    });

    test('V3 — une valeur déjà pile sur le centime est laissée intacte', () {
      for (int cents = 0; cents <= 2000; cents++) {
        final double euros = cents / 100;
        expect(
          m.roundUP(euros, 2),
          closeTo(euros, 1e-9),
          reason: '$cents centimes',
        );
      }
    });

    test('V4 — le résultat est toujours un multiple exact du centime', () {
      for (final v in [
        19.44,
        17.565,
        0.001,
        58.677,
        3.3333333333,
        1234.5678,
        13856.63,
        9999.995,
        0.0,
      ]) {
        final r = m.roundUP(v, 2);
        expect(
          (r * 100 - (r * 100).roundToDouble()).abs(),
          lessThan(1e-6),
          reason: 'roundUP($v) = $r n\'est pas un multiple du centime',
        );
      }
    });

    test('V5 — roundUP majore toujours, jamais de plus d\'un centime', () {
      for (final v in [
        0.001,
        19.44,
        17.565,
        58.677,
        74.25,
        13.5,
        0.135,
        22.0,
        1234.5678,
      ]) {
        final r = m.roundUP(v, 2);
        expect(r, greaterThanOrEqualTo(v - 1e-9), reason: 'roundUP($v) majore');
        expect(
          r - v,
          lessThan(0.01 + 1e-9),
          reason: 'roundUP($v) ne dépasse pas d\'un centime',
        );
      }
    });

    test('V6 — myRound est inchangé : arrondi commercial, 0,5 monte', () {
      // La correction du bruit binaire ne devait toucher que `roundUP`.
      // Sur 2,4 millions de valeurs monétaires vérifiées hors test, aucun
      // résultat de `myRound` ne change. On fige ici le comportement attendu.
      expect(m.myRound(2.674, 2), 2.67);
      expect(m.myRound(2.675, 2), 2.68);
      expect(m.myRound(2.676, 2), 2.68);
      expect(m.myRound(1211.4400000000003, 2), 1211.44);
      expect(m.myRound(0.125, 2), 0.13);
      expect(m.myRound(1234.5, 0), 1235.0);
      expect(m.myRound(3.14159, 3), 3.142);
    });

    test('V7 — les valeurs non finies traversent sans planter', () {
      // Une division par zéro en amont ne doit pas devenir une exception
      // ici : la fiche de paie doit rester affichable.
      expect(m.roundUP(double.nan, 2).isNaN, isTrue);
      expect(m.roundUP(double.infinity, 2), double.infinity);
      expect(m.myRound(double.nan, 2).isNaN, isTrue);
      expect(m.myRound(double.negativeInfinity, 2), double.negativeInfinity);
    });

    test('V8 — roundUP honore enfin son paramètre decPlace', () {
      // Il était déclaré et ignoré : 100 était codé en dur. Aucun appelant
      // du moteur ne passe autre chose que 2, donc le calcul de paie est
      // inchangé — vérifié sur 2 000 001 valeurs hors test. Ce test empêche
      // le paramètre de redevenir décoratif.
      expect(m.roundUP(3.14159, 0), 4.0);
      expect(m.roundUP(3.14159, 1), 3.2);
      expect(m.roundUP(3.14159, 2), 3.15);
      expect(m.roundUP(3.14159, 3), 3.142);
      // Et à 2 décimales, le comportement attendu par le moteur est intact.
      expect(m.roundUP(19.44, 2), 19.44);
    });
  });

  // ═══════════════════════════════════════════════════════════════════
  group('X. Taux confrontés à l\'écran de paramètres d\'Apsal', () {
    // Relevés sur les captures de l'écran « Parts Salariales / Parts
    // Patronales » de l'application Apsal en service.
    //
    // Ce groupe ne fige PAS Apsal comme référence : il fige la confrontation,
    // pour que ni Flutter ni le constat ne dérivent en silence. La source de
    // vérité reste le CCSS.
    final p = ReferentielParametres.pourDate(DateTime(2026, 8, 1))!;

    test('X1 — part salariale : les quatre taux sont identiques à Apsal', () {
      // Apsal :  Dépendance 1,4000 · Espèces 0,2500 · Soins 2,8000
      //          · Pension 8,5000
      expect(p.tauxDependance, 0.014);
      expect(p.tauxEspecesSalarie, 0.0025);
      expect(p.tauxMaladieSoinsSalarie, 0.028);
      expect(p.tauxPensionSalarie, 0.085);

      final total =
          p.tauxDependance +
          p.tauxEspecesSalarie +
          p.tauxMaladieSoinsSalarie +
          p.tauxPensionSalarie;
      expect(total, closeTo(0.1295, 1e-9), reason: '12,95 % comme Apsal');
    });

    test('X2 — part patronale : les trois taux d\'Apsal SONT ceux de 2025', () {
      // Les captures patronales montrent Pension 8,0000 · Accident 0,7000 ·
      // Mutualité classe 1 0,0700. Ce ne sont pas des divergences : ce sont
      // exactement les valeurs que Flutter porte pour ses deux périodes 2025.
      for (final d in [DateTime(2025, 3, 1), DateTime(2025, 7, 1)]) {
        final q = ReferentielParametres.pourDate(d)!;
        expect(q.tauxPensionEmployeur, 0.08, reason: '$d');
        expect(q.tauxAccidentBase, 0.007, reason: '$d');
        expect(q.tauxMutualite1, 0.0007, reason: '$d');
      }
    });

    test('X3 — et en 2026 ce sont les taux officiels CCSS', () {
      // Pension : le taux global passe de 24 % à 25,5 % au 01/01/2026, soit
      // 8,50 % pour chacune des trois parts (salarié, employeur, État).
      expect(p.tauxPensionEmployeur, 0.085);
      expect(p.tauxPensionSalarie, 0.085);
      expect(
        p.tauxPensionEmployeur,
        p.tauxPensionSalarie,
        reason: 'la loi impose la symétrie des deux parts',
      );

      // Accident : base 0,65 % depuis le 01/01/2026 (0,70 % en 2025).
      expect(p.tauxAccidentBase, 0.0065);

      // Mutualité : quatre classes 0,23 / 0,95 / 1,56 / 2,66 %.
      expect(p.tauxMutualite1, 0.0023);
      expect(p.tauxMutualite2, 0.0095);
      expect(p.tauxMutualite3, 0.0156);
      expect(p.tauxMutualite4, 0.0266);
    });

    test(
      'X4 — les captures mélangent deux périodes : le constat, pas la cause',
      () {
        // Fait établi : la capture SALARIALE montre Pension 8,5000, valeur de
        // 2026. Les captures PATRONALES montrent 8,0000, valeur de 2025.
        // Aucune période de Flutter ne porte simultanément ces deux valeurs —
        // et la loi ne le permettrait pas, puisqu'elle impose la symétrie.
        var trouve = 0;
        for (final d in [
          DateTime(2022, 2, 1),
          DateTime(2022, 6, 1),
          DateTime(2023, 1, 15),
          DateTime(2023, 3, 1),
          DateTime(2023, 6, 1),
          DateTime(2023, 10, 1),
          DateTime(2024, 6, 1),
          DateTime(2025, 3, 1),
          DateTime(2025, 7, 1),
          DateTime(2026, 3, 1),
          DateTime(2026, 8, 1),
        ]) {
          final q = ReferentielParametres.pourDate(d)!;
          if (q.tauxPensionSalarie == 0.085 && q.tauxPensionEmployeur == 0.08) {
            trouve++;
          }
          // Invariant à faire respecter partout : les deux parts sont égales.
          expect(q.tauxPensionEmployeur, q.tauxPensionSalarie, reason: '$d');
        }
        expect(
          trouve,
          0,
          reason: 'la combinaison 8,50 salarié / 8,00 employeur n\'existe pas',
        );

        // Deux lectures restent possibles, et les seules captures ne
        // permettent pas de trancher : soit elles ont été prises sur deux
        // périodes différentes, soit l'écran patronal d'Apsal n'a pas reçu la
        // mise à jour 2026. Dans les deux cas, Flutter porte correctement les
        // deux jeux de paramètres, datés — rien à corriger ici.
      },
    );

    test('X5 — le taux d\'accident suit bien le bonus-malus', () {
      // Apsal présente 0,70 % comme un taux figé. Les statuts de l'AAA
      // prévoient cinq facteurs ; Flutter les applique.
      //
      // NOTE DE MÉTHODE. La première version de ce test comparait
      // `0,0065 × 0,85` à `greaterThanOrEqualTo(0.005525)` et échouait :
      // le produit vaut 0.0055249999999999995, un demi-milliardième de point
      // sous le littéral. C'est le même défaut de représentation binaire que
      // le § 2.3 corrige dans `roundUP` — sauf qu'ici il était dans mon
      // propre oracle. Une borne exprimée par un littéral décimal ne se
      // compare pas strictement à un produit de `double` : il faut une
      // tolérance, ou rester en entiers.
      const double epsilon = 1e-12;

      for (final f in [0.85, 1.00, 1.10, 1.30, 1.50]) {
        final s = creer(date: DateTime(2026, 8, 1), brut: 1000)
          ..facteurBonusMalus = f;
        moteur.calculBrutNet(s);
        expect(s.dBrut, 1000);

        // 0,65 % × facteur, dans les bornes officielles de l'AAA.
        final taux = p.tauxAccidentBase * f;
        expect(taux, greaterThanOrEqualTo(0.005525 - epsilon), reason: 'f=$f');
        expect(taux, lessThanOrEqualTo(0.00975 + epsilon), reason: 'f=$f');
      }

      // Les deux extrêmes valent bien les taux publiés par l'AAA.
      expect(p.tauxAccidentBase * 0.85, closeTo(0.005525, epsilon));
      expect(p.tauxAccidentBase * 1.50, closeTo(0.00975, epsilon));

      // Contrôle en entiers, à l'abri du binaire : 65 × 85 = 5 525 et
      // 65 × 150 = 9 750, en cent-millièmes de point.
      expect(65 * 85, 5525);
      expect(65 * 150, 9750);
    });

    test('X6 — le taux affiché ne tronque plus le bonus-malus', () {
      // Défaut relevé sur le PDF livré : « Assurance accident (0.55 %) »
      // alors que le taux appliqué vaut 0,5525 %. Le calcul était juste —
      // 27,62 € sur 5 000 € — mais l'étiquette laissait attendre 27,50 €.
      LigneCotisation ligne(double taux) => LigneCotisation(
        libelle: 'Assurance accident',
        assiette: 5000,
        taux: taux,
        montant: 0,
        nature: NatureCotisation.patronale,
        periode: 'test',
      );

      expect(ligne(0.005525).tauxLibelle, '0.5525');
      expect(ligne(0.00715).tauxLibelle, '0.715');
      expect(ligne(0.00845).tauxLibelle, '0.845');
      expect(ligne(0.00975).tauxLibelle, '0.975');

      // Les taux à deux décimales ne gagnent pas de zéros parasites.
      expect(ligne(0.028).tauxLibelle, '2.80');
      expect(ligne(0.0025).tauxLibelle, '0.25');
      expect(ligne(0.085).tauxLibelle, '8.50');
      expect(ligne(0.0023).tauxLibelle, '0.23');
      expect(ligne(0.0014).tauxLibelle, '0.14');
      expect(ligne(0.014).tauxLibelle, '1.40');
      expect(ligne(0.0065).tauxLibelle, '0.65');
      expect(ligne(0.0).tauxLibelle, '0.00');

      // Cohérence affichage / montant : le taux imprimé, appliqué à
      // l'assiette, doit redonner le montant imprimé.
      final t = double.parse(ligne(0.005525).tauxLibelle) / 100;
      expect(5000 * t, closeTo(27.625, 1e-9));
    });
  });

  // ═══════════════════════════════════════════════════════════════════
  group('Y. Simulation PDF à 5 000 € — conformité ligne à ligne', () {
    // Contrôle de bout en bout sur le document livré : brut 5 000 €,
    // période 06/2026, classe 1, mutualité 1, bonus-malus 0,85,
    // santé au travail active, 173 h.
    Salaire cas() {
      final s = creer(date: DateTime(2026, 8, 1), brut: 5000)
        ..facteurBonusMalus = 0.85;
      moteur.calculBrutNet(s);
      return s;
    }

    test('Y1 — part salariale et base imposable', () {
      final s = cas();
      expect(s.dCotisCMS, closeTo(140.00, 0.005), reason: 'soins 2,80 %');
      expect(s.dCotisCME, closeTo(12.50, 0.005), reason: 'espèces 0,25 %');
      expect(s.dCotisCMP, closeTo(425.00, 0.005), reason: 'pension 8,50 %');
      expect(s.partsTrav(), closeTo(577.50, 0.005), reason: '11,55 %');
      expect(s.dimposable, closeTo(4422.50, 0.005));
    });

    test('Y2 — contribution dépendance sur assiette abattue', () {
      // (5 000 − 692,83) × 1,40 % = 60,30038 → 60,30
      final s = cas();
      expect(s.dCotisDep, closeTo(60.30, 0.005));
    });

    test('Y3 — les quatre crédits d\'impôt', () {
      final s = cas();
      // CIS : brut annuel 60 000 → 600 − (60 000 − 40 000) × 0,015 = 300 €/an
      expect(s.dCI, closeTo(25.00, 0.005));
      // CI-CO2 : 216 − (60 000 − 40 000) × 0,0054 = 108 €/an
      expect(s.dCICO2, closeTo(9.00, 0.005));
      // CIC : tranche 4 600 – 9 500 → 44 / 2
      expect(s.dCIC, closeTo(22.00, 0.005));
      // CISSM : brut au-delà de 3 600 €
      expect(s.dCISSM, 0);
    });

    test('Y4 — retenue d\'impôt arrondie au multiple inférieur de 0,10 €', () {
      final s = cas();
      expect(s.dImpot, closeTo(719.70, 0.005));
      // Règle ACD : la retenue est un multiple de 0,10 €.
      expect(
        (s.dImpot * 10 - (s.dImpot * 10).roundToDouble()).abs(),
        lessThan(1e-6),
        reason: 'la retenue doit tomber sur un dixième d\'euro',
      );
    });

    test('Y5 — le net se reconstitue exactement', () {
      final s = cas();
      final reconstitue = 5000 - 577.50 - 60.30 - 719.70 + 25.00 + 9.00 + 22.00;
      expect(reconstitue, closeTo(3698.50, 0.005));
      expect(s.dNet, closeTo(3698.50, 0.011));
    });

    test('Y6 — part patronale ligne à ligne', () {
      final s = cas();
      expect(s.dCotisSoinsPatr, closeTo(140.00, 0.005));
      expect(s.dCotisEspecesPatr, closeTo(12.50, 0.005));
      expect(s.dCotisPensionPatr, closeTo(425.00, 0.005));
      // 0,5525 % × 5 000 = 27,625 exactement → arrondi commercial 27,63.
      // Le PDF fourni affichait 27,62 : c'était le défaut de `_cotisation`,
      // qui tronquait 27 624,999… au lieu de 27 625 millièmes.
      expect(s.dCotisASACPatr, closeTo(27.63, 0.0005));
      expect(s.dCotisMutuPatr, closeTo(11.50, 0.005));
      expect(s.dCotisSATPatr, closeTo(7.00, 0.005));
      expect(s.cotisationsPatronales(), closeTo(623.63, 0.0005));
    });

    test('Y7 — coût employeur = brut + parts patronales', () {
      final s = cas();
      expect(
        s.coutEmployeur(),
        closeTo(5000 + s.cotisationsPatronales(), 0.005),
      );
    });
  });

  // ═══════════════════════════════════════════════════════════════════
  group('Z. Montant d\'une cotisation — arithmétique entière', () {
    // `_cotisation` faisait `myRound(trunc(assiette × taux × 1000) / 1000, 2)`.
    // Après la troncature la valeur est un multiple exact du millième ; ×100
    // elle tombe sur un DEMI-entier, et `floor(x + 0,5)` laissait le dernier
    // bit décider. Mesuré : 89 594 montants faux sur 14 900 010, soit une
    // ligne sur 167.
    final m = ClsMaths();

    /// Oracle exact, en arithmétique entière pure : aucun `double` ne
    /// participe à la décision du centime.
    ///
    /// [assietteCents] et le taux `num/den` sont des entiers ; on calcule
    /// les millièmes par division entière, puis `(m + 5) ~/ 10`.
    double attendu(int assietteCents, int num, int den) {
      // millièmes = assiette(€) × taux × 1000 = cents × num × 10 / den
      final int milliemes = (assietteCents * num * 10) ~/ den;
      return ((milliemes + 5) ~/ 10) / 100;
    }

    test('Z1 — le cas du PDF : 0,5525 % sur 5 000 € donne 27,63 €', () {
      expect(m.montantCotisation(5000, 0.0065 * 0.85), 27.63);
      expect(attendu(500000, 5525, 1000000), 27.63);

      // Le défaut d'origine, reproduit ici pour mémoire.
      final double bruite = 5000 * (0.0065 * 0.85) * 1000;
      expect(
        bruite,
        lessThan(27625.0),
        reason: 'le produit tombe sous les 27 625 millièmes exacts',
      );
      expect(
        bruite.truncateToDouble(),
        27624.0,
        reason: 'la troncature perdait un millième entier',
      );
    });

    test('Z2 — le demi-millième : 0,5525 % sur 102,27 € donne 0,57 €', () {
      // 0,565 € exactement → arrondi commercial 0,57. L'ancienne écriture
      // donnait 0,56 car 0,565 × 100 = 56.49999999999999.
      expect(m.montantCotisation(102.27, 0.0065 * 0.85), 0.57);
      expect(attendu(10227, 5525, 1000000), 0.57);
      expect(
        0.565 * 100,
        lessThan(56.5),
        reason: 'la cause du défaut, figée ici',
      );
    });

    test('Z3 — concordance avec l\'oracle entier sur tout le barème', () {
      // Balayage large mais borné, pour rester dans un temps de test
      // raisonnable : le balayage exhaustif (14,9 M de points) est décrit
      // dans SPEC_MOTEUR_PAIE_LUXEMBOURG.md § 1.3.
      final taux = <String, List<int>>{
        'accident 0,85': [5525, 1000000],
        'accident 1,10': [7150, 1000000],
        'accident 1,50': [9750, 1000000],
        'maladie soins': [28, 1000],
        'maladie espèces': [25, 10000],
        'pension': [85, 1000],
        'dépendance': [14, 1000],
        'mutualité 1': [23, 10000],
        'mutualité 4': [266, 10000],
        'santé au travail': [14, 10000],
      };

      taux.forEach((nom, f) {
        final int num = f[0];
        final int den = f[1];
        final double tauxDouble = num / den;
        // 1 000 assiettes réparties de 100 € à 15 000 €, au centime.
        for (int k = 0; k < 1000; k++) {
          final int cents = 10000 + k * 1493; // pas premier, évite les motifs
          if (cents > 1500000) break;
          expect(
            m.montantCotisation(cents / 100, tauxDouble),
            closeTo(attendu(cents, num, den), 1e-9),
            reason: '$nom, assiette ${cents / 100} €',
          );
        }
      });
    });

    test('Z4 — la règle d\'arrondi elle-même : le demi-centime monte', () {
      // Taux de 0,1 % : les millièmes valent l'assiette en cents divisée par
      // 100. Une assiette de 1 004,00 € donne donc 1 004 millièmes, et on
      // pilote ainsi le chiffre qui décide de l'arrondi.
      //
      //   1,004 € → 1,00     1,005 € → 1,01     1,009 € → 1,01
      const double taux = 0.001;
      expect(m.montantCotisation(1004.00, taux), 1.00);
      expect(
        m.montantCotisation(1005.00, taux),
        1.01,
        reason: 'le demi-centime monte',
      );
      expect(m.montantCotisation(1009.00, taux), 1.01);
      expect(m.montantCotisation(1010.00, taux), 1.01);
      expect(m.montantCotisation(1000.00, taux), 1.00);
      expect(m.montantCotisation(1001.00, taux), 1.00);

      // L'oracle entier dit la même chose.
      expect(attendu(100400, 1, 1000), 1.00);
      expect(attendu(100500, 1, 1000), 1.01);
      expect(attendu(100900, 1, 1000), 1.01);
      expect(attendu(101000, 1, 1000), 1.01);
    });

    test('Z5 — cas dégénérés : jamais d\'exception, jamais de NaN', () {
      expect(m.montantCotisation(0, 0.028), 0);
      expect(m.montantCotisation(-100, 0.028), 0);
      expect(m.montantCotisation(1000, 0), 0);
      expect(m.montantCotisation(1000, -0.01), 0);
      expect(m.montantCotisation(double.nan, 0.028), 0);
      expect(m.montantCotisation(double.infinity, 0.028), 0);
      expect(m.montantCotisation(1000, double.nan), 0);
    });

    test('Z6 — le résultat est toujours un multiple exact du centime', () {
      for (final a in [100.0, 1234.56, 5000.0, 13856.63]) {
        for (final t in [0.028, 0.0025, 0.085, 0.005525, 0.0023, 0.0014]) {
          final r = m.montantCotisation(a, t);
          expect(
            (r * 100 - (r * 100).roundToDouble()).abs(),
            lessThan(1e-6),
            reason: 'assiette $a, taux $t',
          );
        }
      }
    });
  });

  // ═══════════════════════════════════════════════════════════════════
  group('AA. Force juridique du CIC — modes du moteur', () {
    // Le CIC repose sur le projet de loi n° 8775, « en commission » à la
    // Chambre au 11/08/2026 : le texte n'est pas promulgué. Le moteur
    // l'appliquait sans réserve. Il le conditionne désormais au statut de la
    // période et au mode d'exécution.
    Salaire cas({ModeMoteur mode = ModeMoteur.apsal, double brut = 5000}) {
      final s = creer(date: DateTime(2026, 8, 1), brut: brut)
        ..facteurBonusMalus = 0.85
        ..modeMoteur = mode;
      moteur.calculBrutNet(s);
      return s;
    }

    test('AA1 — le CIC n\'existe que sur ses deux fenêtres', () {
      // Hors 2023 et hors juin-décembre 2026, aucun dispositif. C'est la
      // correction du défaut qui accordait le crédit sur les onze périodes.
      for (final d in [
        DateTime(2022, 6, 1),
        DateTime(2024, 6, 1),
        DateTime(2025, 6, 1),
        DateTime(2026, 1, 1),
        DateTime(2026, 5, 31),
      ]) {
        expect(ReferentielCic.pour(d), isNull, reason: '$d');
      }

      // 2023 : loi du 5 juillet 2023, promulguée, barème plein.
      final r23 = ReferentielCic.pour(DateTime(2023, 6, 1));
      expect(r23, isNotNull);
      expect(r23!.statut, StatutDisposition.promulgue);
      expect(r23.formule, FormuleCic.plein2023);

      // 2026 : projet n° 8775, non promulgué, demi-barème.
      final r26 = ReferentielCic.pour(DateTime(2026, 8, 1));
      expect(r26, isNotNull);
      expect(r26!.statut, StatutDisposition.projet);
      expect(r26.formule, FormuleCic.demi2026);
    });

    test('AA2 — mode apsal : le CIC est appliqué, mais signalé', () {
      final s = cas();
      expect(
        s.dCIC,
        closeTo(22.00, 0.005),
        reason: 'comportement de l\'application publiée, inchangé',
      );
      expect(s.dispositionNonPromulgueeAppliquee, isTrue);
      expect(s.avertissements, contains(CalculSalaire.avertissementCicProjet));
    });

    test('AA3 — mode légal : le CIC est écarté, et l\'écart est expliqué', () {
      final s = cas(mode: ModeMoteur.legal);
      expect(s.dCIC, 0);
      expect(s.dispositionNonPromulgueeAppliquee, isFalse);
      expect(s.avertissements, contains(CalculSalaire.avertissementCicEcarte));
    });

    test('AA4 — le mode ne déplace que le CIC : 22 € exactement', () {
      final a = cas(mode: ModeMoteur.apsal);
      final l = cas(mode: ModeMoteur.legal);

      // Tout le reste est identique.
      expect(l.partsTrav(), closeTo(a.partsTrav(), 0.0005));
      expect(l.dImpot, closeTo(a.dImpot, 0.0005));
      expect(l.dCotisDep, closeTo(a.dCotisDep, 0.0005));
      expect(l.dCI, closeTo(a.dCI, 0.0005));
      expect(l.dCICO2, closeTo(a.dCICO2, 0.0005));
      expect(l.dCISSM, closeTo(a.dCISSM, 0.0005));
      expect(
        l.cotisationsPatronales(),
        closeTo(a.cotisationsPatronales(), 0.0005),
      );

      // Seul le net diffère, et exactement du montant du CIC.
      expect(a.dNet - l.dNet, closeTo(a.dCIC, 0.011));
      expect(a.dCIC, closeTo(22.00, 0.005));
    });

    test('AA5 — le défaut est apsal : le comportement livré est préservé', () {
      // Basculer le défaut en `legal` changerait tous les résultats de
      // l'application. Ce test fige le choix, pour qu'il reste délibéré.
      expect(Salaire().modeMoteur, ModeMoteur.apsal);
      final s = creer(date: DateTime(2026, 8, 1), brut: 5000)
        ..facteurBonusMalus = 0.85;
      moteur.calculBrutNet(s);
      expect(s.dCIC, closeTo(22.00, 0.005));
    });

    test('AA6 — Net → Brut n\'empile pas des centaines d\'avertissements', () {
      // `rechercherBrutPourNet` rappelle le calcul des centaines de fois.
      // Sans nettoyage, chaque passage ajouterait une copie du message.
      final s = creer(date: DateTime(2026, 8, 1), brut: 0);
      s.dNet = 3698.50;
      final r = moteur.rechercherBrutPourNet(s);
      expect(r.reussi, isTrue);

      final occurrences = s.avertissements
          .where((a) => a == CalculSalaire.avertissementCicProjet)
          .length;
      expect(
        occurrences,
        lessThanOrEqualTo(1),
        reason: 'un message, pas ${r.iterations}',
      );
    });

    test('AA7 — un recalcul ne conserve pas un avertissement périmé', () {
      final s = creer(date: DateTime(2026, 8, 1), brut: 5000)
        ..facteurBonusMalus = 0.85;
      moteur.calculBrutNet(s);
      expect(s.avertissements, contains(CalculSalaire.avertissementCicProjet));

      // On repasse en mode légal : l'ancien message doit disparaître.
      s.modeMoteur = ModeMoteur.legal;
      moteur.calculBrutNet(s);
      expect(
        s.avertissements,
        isNot(contains(CalculSalaire.avertissementCicProjet)),
      );
      expect(s.avertissements, contains(CalculSalaire.avertissementCicEcarte));
      expect(s.dispositionNonPromulgueeAppliquee, isFalse);
    });

    test('AA8 — le mode survit à la sauvegarde et au rechargement', () {
      for (final mode in ModeMoteur.values) {
        final s = creer(date: DateTime(2026, 8, 1), brut: 5000)
          ..modeMoteur = mode;
        final relu = Salaire.fromJson(s.toJson());
        expect(relu.modeMoteur, mode, reason: '$mode');
      }
    });

    test('AA9 — une sauvegarde antérieure aux modes se relit en apsal', () {
      // Elle a été produite par un moteur qui appliquait le CIC : la relire
      // en mode légal changerait son résultat après coup.
      final s = creer(date: DateTime(2026, 8, 1), brut: 5000);
      final json = s.toJson()..remove('modeMoteur');
      expect(Salaire.fromJson(json).modeMoteur, ModeMoteur.apsal);
    });

    test('AA10 — hors fenêtre : aucun CIC, et aucun avertissement', () {
      // Le silence est ici la bonne réponse : il n'y a pas d'écart à
      // expliquer, puisqu'aucun dispositif n'existait en 2025.
      final s = creer(date: DateTime(2025, 6, 1), brut: 5000)
        ..facteurBonusMalus = 0.85;
      moteur.calculBrutNet(s);
      expect(s.dCIC, 0);
      expect(s.dispositionNonPromulgueeAppliquee, isFalse);
      expect(
        s.avertissements,
        isNot(contains(CalculSalaire.avertissementCicProjet)),
      );
      expect(
        s.avertissements,
        isNot(contains(CalculSalaire.avertissementCicEcarte)),
      );
    });
  });

  // ═══════════════════════════════════════════════════════════════════
  group('AB. Oracles officiels CCSS — abattement dépendance', () {
    // SOURCE : CCSS, « Assiettes de cotisation »,
    // https://ccss.public.lu/fr/assiettes-cotisation.html — consulté le
    // 11/08/2026. Statut : OFFICIAL_ADMINISTRATIVE_RULE.
    //
    // Texte : « L'assiette est par ailleurs réduite d'un abattement
    // correspondant à un quart du salaire social minimum pour un ouvrier non
    // qualifié âgé de 18 ans au moins (642,73 €). L'abattement est proratisé
    // en fonction du nombre d'heures déclarées par rapport à 173 heures, si
    // la durée du travail au service d'un employeur est inférieure à 150
    // heures pour un mois de calendrier. »
    //
    // Ce texte tranche un point resté supposé : l'abattement **est** défini
    // comme le quart du SSM, et le nombre publié en est la valeur arrondie.
    // Le paramètre versionné et son contrôle de cohérence sont donc le bon
    // design — la valeur publiée fait foi, le quart du SSM la contrôle.

    test('AB1 — exemple officiel : 100 h en janvier 2024 → 371,52 €', () {
      // « 100 X 642,73 / 173 = 371,52 EUR » — exemple textuel du CCSS.
      final s = creer(date: DateTime(2024, 1, 15), brut: 3000, heures: 100);
      moteur.calculBrutNet(s);

      // La contribution vaut 1,40 % de (brut − abattement proratisé).
      // On remonte à l'abattement effectivement appliqué.
      final p = ReferentielParametres.pourDate(DateTime(2024, 1, 15))!;
      expect(
        p.abattementDependanceComplet,
        closeTo(642.73, 0.005),
        reason: 'abattement complet 2024 publié par le CCSS',
      );

      final double attendu = cotisationAttendue(
        ((3000 - 371.52) * 100).round(),
        14,
        1000,
      );
      expect(
        s.dCotisDep,
        closeTo(attendu, 0.0005),
        reason: 'assiette = 3 000 − 371,52 = 2 628,48',
      );
    });

    test('AB2 — l\'abattement est complet dès 150 heures', () {
      // Le CCSS l'écrit explicitement : « Un salarié qui travaille 150 heures
      // au mois de janvier 2024 a droit à l'abattement intégral. »
      final p = ReferentielParametres.pourDate(DateTime(2024, 1, 15))!;
      final s150 = creer(date: DateTime(2024, 1, 15), brut: 3000, heures: 150);
      final s149 = creer(date: DateTime(2024, 1, 15), brut: 3000, heures: 149);
      moteur.calculBrutNet(s150);
      moteur.calculBrutNet(s149);

      final plein = cotisationAttendue(
        ((3000 - p.abattementDependanceComplet) * 100).round(),
        14,
        1000,
      );
      expect(
        s150.dCotisDep,
        closeTo(plein, 0.0005),
        reason: '150 h : abattement intégral',
      );
      expect(
        s149.dCotisDep,
        greaterThan(s150.dCotisDep),
        reason:
            '149 h : abattement réduit, donc assiette et cotisation '
            'plus élevées',
      );
    });

    test('AB3 — le même exemple transposé à juin 2026 : 400,48 €', () {
      // 100 × 692,83 / 173 = 400,479… → 400,48.
      final p = ReferentielParametres.pourDate(DateTime(2026, 8, 1))!;
      expect(p.abattementDependanceComplet, closeTo(692.83, 0.005));

      final s = creer(date: DateTime(2026, 8, 1), brut: 3000, heures: 100);
      moteur.calculBrutNet(s);
      final double attendu = cotisationAttendue(
        ((3000 - 400.48) * 100).round(),
        14,
        1000,
      );
      expect(s.dCotisDep, closeTo(attendu, 0.0005));
    });

    test('AB4 — la valeur publiée coïncide avec le quart du SSM, partout', () {
      // Garde-fou : si le CCSS publiait un jour une valeur qui n'est pas le
      // quart arrondi du SSM, ce test le dirait au lieu de laisser le moteur
      // diverger en silence.
      for (final d in [
        DateTime(2022, 2, 1),
        DateTime(2022, 6, 1),
        DateTime(2023, 1, 15),
        DateTime(2023, 3, 1),
        DateTime(2023, 6, 1),
        DateTime(2023, 10, 1),
        DateTime(2024, 6, 1),
        DateTime(2025, 3, 1),
        DateTime(2025, 7, 1),
        DateTime(2026, 3, 1),
        DateTime(2026, 8, 1),
      ]) {
        final p = ReferentielParametres.pourDate(d)!;
        expect(p.abattementConcordeAvecQuartSSM, isTrue, reason: '$d');
      }
    });
  });

  // ═══════════════════════════════════════════════════════════════════
  group('AC. Troncature au millième — réserve juridique, effet nul', () {
    // La réserve tenue depuis le § 4.5 de l'audit reste entière sur le plan
    // juridique : **aucun texte du CCSS ne prescrit une troncature des
    // cotisations à 0,001 €**. Statut : APSAL_LEGACY_COMPAT, jamais
    // LEGAL_CONFIRMED.
    //
    // Mais elle est **sans conséquence**, et c'est démontrable.
    //
    // L'arrondi commercial au centime ne dépend que du chiffre des
    // millièmes : 0,004x reste sous 0,005 et descend, 0,005x l'atteint et
    // monte. Tronquer au millième conserve précisément ce chiffre. La
    // troncature est donc **inerte** : elle ne peut pas changer le centime.
    //
    // Vérifié hors test sur 4 500 000 combinaisons (neuf taux du barème,
    // 0,01 € à 5 000 € au centime) : zéro écart.
    //
    // Conséquence pratique : **introduire un mode « légal » distinct pour
    // cette règle ajouterait de la complexité sans changer un seul montant.**
    // Ce groupe fige l'équivalence pour que la conclusion soit revérifiée si
    // la règle d'arrondi au centime venait à changer.

    /// Avec troncature au millième — comportement du moteur.
    int avecTroncature(int assietteCents, int num, int den) {
      final int milliemes = (assietteCents * num * 10) ~/ den;
      return (milliemes + 5) ~/ 10;
    }

    /// Sans troncature — arrondi commercial direct au centime, en entiers.
    /// On travaille au dix-millième pour ne rien perdre avant l'arrondi.
    int sansTroncature(int assietteCents, int num, int den) {
      final int dixMilliemes = (assietteCents * num * 100) ~/ den;
      return (dixMilliemes + 50) ~/ 100;
    }

    test(
      'AC1 — les deux voies donnent le même centime, sur tout le barème',
      () {
        final taux = <String, List<int>>{
          'accident 0,5525 %': [5525, 1000000],
          'accident 0,9750 %': [9750, 1000000],
          'maladie soins': [28, 1000],
          'maladie espèces': [25, 10000],
          'pension': [85, 1000],
          'dépendance': [14, 1000],
          'mutualité 1': [23, 10000],
          'mutualité 4': [266, 10000],
          'santé au travail': [14, 10000],
        };

        taux.forEach((nom, f) {
          for (int k = 0; k < 2000; k++) {
            final int cents = 1 + k * 251; // pas premier, jusqu'à ~5 000 €
            expect(
              avecTroncature(cents, f[0], f[1]),
              sansTroncature(cents, f[0], f[1]),
              reason: '$nom, assiette ${cents / 100} €',
            );
          }
        });
      },
    );

    test('AC2 — la raison : le chiffre des millièmes décide seul', () {
      // 0,004 9999 descend ; 0,005 0001 monte. Dans les deux cas la
      // troncature au millième laisse la décision inchangée.
      expect((4 + 5) ~/ 10, 0, reason: '4 millièmes → 0 centime de plus');
      expect((5 + 5) ~/ 10, 1, reason: '5 millièmes → 1 centime de plus');
      expect((9 + 5) ~/ 10, 1);
      expect((10 + 5) ~/ 10, 1);

      // Et au dix-millième, la même frontière tombe au même endroit.
      expect((49 + 50) ~/ 100, 0);
      expect((50 + 50) ~/ 100, 1);
      expect((99 + 50) ~/ 100, 1);
    });
  });

  // ═══════════════════════════════════════════════════════════════════
  group('AD. Assiette de la mutualité — matrice CCSS appliquée au moteur', () {
    // SOURCE : CCSS, « Declare wages », tableau « Overview of elements to
    // declare and contribution bases », consulté le 11/08/2026.
    // Statut : OFFICIAL_ADMINISTRATIVE_RULE.
    //
    // La ligne « Gratuities, financial participation, benefits in cash or in
    // kind » porte **No** en mutualité. Le moteur les y incluait.
    //
    // Écart mesuré : sur un avantage en nature de 500 €, classe 1 à 0,23 %,
    // 1,15 € par mois surfacturés à l'employeur.

    test('AD1 — l\'avantage en nature sort de l\'assiette mutualité', () {
      final sans = creer(date: DateTime(2026, 8, 1), brut: 3000);
      final avec = creer(date: DateTime(2026, 8, 1), brut: 3000, avNat: 500);
      moteur.calculBrutNet(sans);
      moteur.calculBrutNet(avec);

      expect(
        avec.dCotisMutuPatr,
        closeTo(sans.dCotisMutuPatr, 0.0005),
        reason: 'la mutualité ne bouge pas quand seul l\'avantage change',
      );
      expect(
        avec.dCotisMutuPatr,
        closeTo(cotisationAttendue(300000, 23, 10000), 0.0005),
        reason: '0,23 % sur 3 000 € de numéraire, pas sur 3 500 €',
      );
    });

    test('AD2 — les autres branches, elles, incluent bien l\'avantage', () {
      // Même ligne de la matrice : « No » en espèces et mutualité, « Yes »
      // partout ailleurs. Ce test empêche une correction trop large.
      final sans = creer(date: DateTime(2026, 8, 1), brut: 3000);
      final avec = creer(date: DateTime(2026, 8, 1), brut: 3000, avNat: 500);
      moteur.calculBrutNet(sans);
      moteur.calculBrutNet(avec);

      expect(avec.dCotisCMS, greaterThan(sans.dCotisCMS), reason: 'soins');
      expect(avec.dCotisCMP, greaterThan(sans.dCotisCMP), reason: 'pension');
      expect(avec.dCotisSoinsPatr, greaterThan(sans.dCotisSoinsPatr));
      expect(avec.dCotisPensionPatr, greaterThan(sans.dCotisPensionPatr));
      expect(
        avec.dCotisASACPatr,
        greaterThan(sans.dCotisASACPatr),
        reason: 'accident',
      );
      expect(
        avec.dCotisSATPatr,
        greaterThan(sans.dCotisSATPatr),
        reason: 'santé au travail',
      );
      expect(avec.dCotisDep, greaterThan(sans.dCotisDep), reason: 'dépendance');

      // Espèces : inchangé, comme la mutualité.
      expect(avec.dCotisCME, closeTo(sans.dCotisCME, 0.0005));
      expect(avec.dCotisEspecesPatr, closeTo(sans.dCotisEspecesPatr, 0.0005));
    });

    test('AD3 — mutualité et maladie espèces partagent la même assiette', () {
      // Constat de la matrice : les deux lignes sont identiques, case pour
      // case. Le moteur doit donc les asseoir sur la même base.
      // La vérification case par case de la matrice vit dans
      // composants_remuneration_test.dart, groupe CM. Ici on ne fige que
      // l'égalité des deux lignes, dont dépend l'assiette partagée.
      for (final c in ComposantRemuneration.values) {
        expect(
          MatriceAssiettesCcss.contribue(c, BrancheCotisation.mutualite),
          MatriceAssiettesCcss.contribue(c, BrancheCotisation.maladieEspeces),
          reason: '$c : les deux lignes doivent rester identiques',
        );
      }

      // Et dans le moteur, à taux égal, les deux montants se déduisent l'un
      // de l'autre.
      final s = creer(date: DateTime(2026, 8, 1), brut: 3000, avNat: 500);
      moteur.calculBrutNet(s);
      final baseEsp = s.dCotisCME / 0.0025;
      final baseMut = s.dCotisMutuPatr / 0.0023;
      expect(
        baseMut,
        closeTo(baseEsp, 1.0),
        reason: 'même assiette, à l\'arrondi près',
      );
    });

    test('AD4 — sans avantage en nature, rien ne change', () {
      // Non-régression : le cas courant reste identique au centime.
      final s = creer(date: DateTime(2026, 8, 1), brut: 5000)
        ..facteurBonusMalus = 0.85;
      moteur.calculBrutNet(s);
      expect(s.dCotisMutuPatr, closeTo(11.50, 0.0005));
      expect(s.cotisationsPatronales(), closeTo(623.63, 0.0005));
    });
  });
}
