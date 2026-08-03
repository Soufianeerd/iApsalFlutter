import 'package:flutter_test/flutter_test.dart';
import 'package:iapsal_flutter/calculators/calcul_salaire.dart';
import 'package:iapsal_flutter/calculators/parametres_paie.dart';
import 'package:iapsal_flutter/models/salaire.dart';
import 'package:iapsal_flutter/calculators/impots.dart';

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
      expect(ReferentielParametres.pourDate(DateTime(2026, 8, 1))!
          .tauxPensionSalarie, 0.085);
      expect(ReferentielParametres.pourDate(DateTime(2025, 6, 1))!
          .tauxPensionSalarie, 0.08);
      expect(ReferentielParametres.pourDate(DateTime(2024, 6, 1))!
          .tauxPensionSalarie, 0.08);
    });

    test('A5 — les quatre échéances 2023 sont distinctes', () {
      expect(ReferentielParametres.pourDate(DateTime(2023, 1, 10))!
          .plafondCotisable, 11936.98);
      expect(ReferentielParametres.pourDate(DateTime(2023, 2, 10))!
          .plafondCotisable, 12235.34);
      expect(ReferentielParametres.pourDate(DateTime(2023, 4, 10))!
          .plafondCotisable, 12541.18);
      expect(ReferentielParametres.pourDate(DateTime(2023, 9, 10))!
          .plafondCotisable, 12854.64);
    });

    test('A6 — les deux échéances 2025 sont distinctes', () {
      expect(ReferentielParametres.pourDate(DateTime(2025, 1, 10))!
          .plafondCotisable, 13188.96);
      expect(ReferentielParametres.pourDate(DateTime(2025, 5, 10))!
          .plafondCotisable, 13518.68);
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
        expect(s.dCotisMutuPatr, greaterThan(0),
            reason: 'classe 4 nulle pour $d');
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
      expect(ReferentielParametres.pourDate(DateTime(2026, 8, 1))!
          .tauxAccidentBase, 0.0065);
      expect(ReferentielParametres.pourDate(DateTime(2025, 6, 1))!
          .tauxAccidentBase, 0.0070);
      expect(ReferentielParametres.pourDate(DateTime(2024, 6, 1))!
          .tauxAccidentBase, 0.0070);
      expect(ReferentielParametres.pourDate(DateTime(2023, 6, 1))!
          .tauxAccidentBase, 0.0075);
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
      expect(s.dCotisSATPatr, closeTo(3000 * 0.0014, 0.01));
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
        expect(s.dCotisDep, greaterThanOrEqualTo(0),
            reason: 'dépendance négative pour brut=$brut');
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
  group('F. CISSM — art. 139quater L.I.R.', () {
    test('F1 — 81 € à partir de 2025', () {
      for (final d in [DateTime(2025, 6, 1), DateTime(2026, 8, 1)]) {
        final p = ReferentielParametres.pourDate(d)!;
        expect(p.cissmMontantMax, 81.0, reason: 'millésime $d');
      }
    });

    test('F2 — 70 € jusqu\'en 2024', () {
      expect(ReferentielParametres.pourDate(DateTime(2024, 6, 1))!
          .cissmMontantMax, 70.0);
      expect(ReferentielParametres.pourDate(DateTime(2023, 6, 1))!
          .cissmMontantMax, 70.0);
    });

    test('F3 — exemple officiel ACD n°1 (janvier 2025, 2 637,79 €)', () {
      // Temps plein sur janvier 2025 : 184 h théoriques.
      final s = creer(
        date: DateTime(2025, 1, 15),
        brut: 2637.79,
        heures: 184,
        credits: false,
      );
      moteur.calculBrutNet(s);
      expect(s.dCISSM, closeTo(81.00, 0.01));
    });

    test('F4 — exemple officiel ACD n°2 (3 165,35 € → 58,68 €)', () {
      final s = creer(
        date: DateTime(2025, 1, 15),
        brut: 3165.35,
        heures: 184,
        credits: false,
      );
      moteur.calculBrutNet(s);
      expect(s.dCISSM, closeTo(58.68, 0.01));
    });

    test('F5 — exemple officiel ACD n°3 : mi-temps proratisé (40,50 €)', () {
      final s = creer(
        date: DateTime(2025, 1, 15),
        brut: 1318.90,
        heures: 92,
        credits: false,
      );
      moteur.calculBrutNet(s);
      expect(s.dCISSM, closeTo(40.50, 0.01));
    });

    test('F6 — au-delà de 3 600 € fictifs, aucun CISSM', () {
      final s = creer(date: DateTime(2026, 8, 1), brut: 5000, heures: 173);
      moteur.calculBrutNet(s);
      expect(s.dCISSM, 0);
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
      final attendu = s.dCotisSoinsPatr +
          s.dCotisEspecesPatr +
          s.dCotisPensionPatr +
          s.dCotisMutuPatr +
          s.dCotisASACPatr +
          s.dCotisSATPatr;
      expect(s.cotisationsPatronales(), closeTo(attendu, 0.001));
      // Elle ne doit PAS contenir les retenues du salarié.
      expect(s.cotisationsPatronales(),
          isNot(closeTo(attendu + s.partsTrav(), 0.001)));
    });

    test('H2 — coût employeur = brut + cotisations patronales', () {
      final s = creer(date: DateTime(2026, 8, 1));
      moteur.calculBrutNet(s);
      expect(s.coutEmployeur(),
          closeTo(s.dBrut + s.cotisationsPatronales(), 0.001));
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
      expect(s.lignes.where((l) => l.nature == NatureCotisation.salariale).length,
          4);
      expect(s.lignes.where((l) => l.nature == NatureCotisation.patronale).length,
          6);
    });
  });

  // ═══════════════════════════════════════════════════════════════════
  group('I. Plafond et minimum cotisable', () {
    test('I1 — brut au plafond : assiette non écrêtée', () {
      final s = creer(date: DateTime(2026, 8, 1), brut: 13856.63);
      moteur.calculBrutNet(s);
      expect(s.dCotisCMS, closeTo(13856.63 * 0.028, 0.02));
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
      expect(s.dCotisCMS, closeTo(2771.33 * 0.028, 0.02));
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
      final s = creer(date: DateTime(2026, 8, 1), tauxManuel: true, txImpot: 15);
      moteur.calculBrutNet(s);
      expect(s.dImpot, greaterThan(0));
      expect(s.dImpot, closeTo(s.dimposable * 0.15, 1.0));
    });

    test('K7 — les trois classes d\'impôt produisent des résultats distincts',
        () {
      final impots = <double>[];
      for (final c in [100, 200, 300]) {
        final s = creer(date: DateTime(2026, 8, 1), brut: 5000, classe: c);
        moteur.calculBrutNet(s);
        impots.add(s.dImpot);
      }
      expect(impots.toSet().length, 3);
    });
  });

  // ═══════════════════════════════════════════════════════════════════
  group('L. Barème d\'impôt — cohérence interne après correction', () {
    test('L1 — l\'impôt est croissant avec le revenu imposable', () {
      double precedent = -1;
      for (double brut = 1000; brut <= 20000; brut += 250) {
        final s = creer(date: DateTime(2026, 8, 1), brut: brut);
        moteur.calculBrutNet(s);
        expect(s.dImpot, greaterThanOrEqualTo(precedent - 0.01),
            reason: 'impôt non monotone à brut=$brut');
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
        expect((s2.dImpot - s1.dImpot).abs(), lessThan(25),
            reason: 'saut d\'impôt anormal entre $brut et ${brut + 10}');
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
      expect(moteur.calculBrutNet(creer(date: DateTime(2026, 8, 1), avNat: -1)), isFalse);
      expect(moteur.calculBrutNet(creer(date: DateTime(2026, 8, 1), deduc: -1)), isFalse);
    });

    test('N6 — heures négatives ou invraisemblables refusées', () {
      expect(moteur.calculBrutNet(creer(date: DateTime(2026, 8, 1), heures: -5)), isFalse);
      expect(moteur.calculBrutNet(creer(date: DateTime(2026, 8, 1), heures: 800)), isFalse);
    });

    test('N7 — taux d\'impôt manuel hors [0 ; 100] refusé', () {
      for (final t in [-1.0, 101.0, 150.0]) {
        final s = creer(date: DateTime(2026, 8, 1), tauxManuel: true, txImpot: t);
        expect(moteur.calculBrutNet(s), isFalse, reason: 'taux $t');
      }
      final ok = creer(date: DateTime(2026, 8, 1), tauxManuel: true, txImpot: 15);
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
      expect(s.dCotisCMS, closeTo(2771.33 * 0.028, 0.02));
    });

    test('O2 — brut exactement au minimum', () {
      final s = creer(date: DateTime(2026, 8, 1), brut: 2771.33);
      moteur.calculBrutNet(s);
      expect(s.dCotisCMS, closeTo(2771.33 * 0.028, 0.02));
    });

    test('O3 — brut au-dessus du minimum : assiette inchangée', () {
      final s = creer(date: DateTime(2026, 8, 1), brut: 3000);
      moteur.calculBrutNet(s);
      expect(s.dCotisCMS, closeTo(3000 * 0.028, 0.02));
    });

    test('O4 — temps partiel : minimum proratisé aux heures', () {
      final s = creer(date: DateTime(2026, 8, 1), brut: 1000, heures: 86.5);
      s.typeTempsTravail = TypeTempsTravail.tempsPartiel;
      s.heuresContractuelles = 86.5;
      s.minimumCotisableApplicable = true;
      moteur.calculBrutNet(s);
      expect(s.minimumCotisableApplique, closeTo(2771.33 * 86.5 / 173, 0.02));
    });

    test('O5 — minimum désactivé : aucun plancher', () {
      final s = creer(date: DateTime(2026, 8, 1), brut: 1000);
      s.minimumCotisableApplicable = false;
      s.motifNonApplicationMinimum = 'Profil exclu';
      moteur.calculBrutNet(s);
      expect(s.minimumCotisableApplique, 0);
      expect(s.dCotisCMS, closeTo(1000 * 0.028, 0.02));
    });

    test('O6 — le minimum cotisable est DÉSACTIVÉ par défaut', () {
      // Régression trouvée en production : un brut de 1 300 € cotisait sur
      // 2 703,74 € parce que le plancher était actif par défaut. Un salarié
      // ordinaire — un temps partiel, par exemple — cotise sur sa
      // rémunération réelle. L'application Swift ne l'applique pas non plus.
      final s = creer(date: DateTime(2026, 6, 1), brut: 1300);
      expect(s.minimumCotisableApplicable, isFalse,
          reason: 'le plancher ne doit jamais être actif sans demande '
              'explicite');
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
      expect(s.dCotisCMS, closeTo(2771.33 * 0.028, 0.02));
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
      expect(s.coutEmployeur(), closeTo(3000 + s.cotisationsPatronales(), 0.01));
      expect(s.valeurTotaleRemuneration(), closeTo(s.coutEmployeur(), 0.01));
    });

    test('Q2 — brut + avantage : l\'avantage entre dans les ASSIETTES', () {
      final sans = creer(date: DateTime(2026, 8, 1), brut: 3000);
      final avec = creer(date: DateTime(2026, 8, 1), brut: 3000, avNat: 500);
      moteur.calculBrutNet(sans);
      moteur.calculBrutNet(avec);
      // Assiette élargie : cotisations salariales et patronales augmentent.
      expect(avec.dCotisCMS, greaterThan(sans.dCotisCMS));
      expect(avec.cotisationsPatronales(),
          greaterThan(sans.cotisationsPatronales()));
      expect(avec.dimposable, greaterThan(sans.dimposable));
    });

    test('Q3 — l\'avantage n\'entre PAS dans le coût employeur en numéraire',
        () {
      final s = creer(date: DateTime(2026, 8, 1), brut: 3000, avNat: 500);
      moteur.calculBrutNet(s);
      expect(s.coutEmployeur(), closeTo(3000 + s.cotisationsPatronales(), 0.01));
      // ... mais il entre dans la valeur totale.
      expect(s.valeurTotaleRemuneration(),
          closeTo(s.coutEmployeur() + 500, 0.01));
    });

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
      expect(s.dCotisCMS, closeTo(13856.63 * 0.028, 0.02));
      expect(s.coutEmployeur(),
          closeTo(20000 + s.cotisationsPatronales(), 0.01));
    });

    test('Q6 — avantage avec déduction fiscale', () {
      final sans = creer(date: DateTime(2026, 8, 1), brut: 3000, avNat: 500);
      final avec =
          creer(date: DateTime(2026, 8, 1), brut: 3000, avNat: 500, deduc: 200);
      moteur.calculBrutNet(sans);
      moteur.calculBrutNet(avec);
      // La déduction réduit l'imposable, pas les assiettes sociales.
      expect(avec.dimposable, closeTo(sans.dimposable - 200, 0.01));
      expect(avec.dCotisCMS, closeTo(sans.dCotisCMS, 0.001));
      expect(avec.cotisationsPatronales(),
          closeTo(sans.cotisationsPatronales(), 0.001));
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
        expect(impotPour(montant.toDouble(), 200), closeTo(valeur, 0.005),
            reason: 'imposable $montant');
      });
    });

    test('R2 — la borne du taux de 32 % est bien 6765', () {
      // 6765 : dernier point du 32 % ; 6770 : premier point du 34 %.
      expect(impotPour(6765, 200), closeTo(965.10, 0.005));
      expect(impotPour(6770, 200), closeTo(966.90, 0.005));
      // La progression passe de 1,70 € à 1,80 € par palier de 5 €.
      expect(impotPour(6770, 200) - impotPour(6765, 200),
          closeTo(1.80, 0.005));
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
        test('S — $bareme classe $classe : croissant, sans saut anormal',
            () {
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
          expect(ruptures, 0,
              reason: "l'impôt ne doit jamais décroître quand "
                  "l'imposable augmente");
          // 2,30 € par palier de 5 € correspond au taux marginal maximal
          // (46 %). Au-delà, une borne serait mal placée.
          expect(sautMax, lessThanOrEqualTo(2.31),
              reason: 'saut de ${sautMax.toStringAsFixed(2)} € — '
                  'borne probablement erronée');
        });
      }
    }
  });

  // ═══════════════════════════════════════════════════════════════════
  group('T. CIC — parité avec l\'application iOS publiée', () {
    // Comportement relevé sur l'application en service, période 6/2026,
    // classe 1, bonus-malus 0,85. Le fichier `CalculSalaire.swift` fourni
    // limite le CIC à 2023 ; le binaire distribué l'applique sans condition
    // d'année et divise le résultat par deux.
    //
    // Aucune base légale identifiée : le CIC était une mesure conjoncturelle
    // de 2023, abrogée depuis. Reproduit sur demande explicite du
    // propriétaire du produit. Ces tests figent la règle observée.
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
        final moitie = (plein / 2 * 100).ceil() / 100;
        expect(cas(brut).dCIC, closeTo(moitie, 0.005),
            reason: 'brut $brut');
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
}
