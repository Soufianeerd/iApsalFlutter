import 'package:flutter_test/flutter_test.dart';
import 'package:iapsal_flutter/calculators/calcul_salaire.dart';
import 'package:iapsal_flutter/calculators/credit_impot_conjoncturel.dart';
import 'package:iapsal_flutter/calculators/parametres_paie.dart';
import 'package:iapsal_flutter/models/salaire.dart';

/// Crédit d'impôt conjoncturel — validité temporelle et barèmes.
///
/// ## Le défaut que ces tests ferment
///
/// Le moteur portait le CIC sur un champ `cicStatut` déclaré au niveau de
/// chaque période de paie, avec `projet` pour valeur par défaut. Le défaut
/// s'appliquait aux onze périodes du référentiel : le crédit était donc versé
/// sans interruption de 2022 à 2026, jusqu'à 27,13 € par mois accordés là où
/// aucun texte n'en prévoyait.
///
/// La correction ne consiste pas à changer une valeur par défaut. Elle
/// consiste à donner au dispositif ses propres dates, parce qu'un dispositif
/// temporaire est défini par ses bornes autant que par son barème.
///
/// ## Les deux dispositifs
///
/// | | CIC 2023 | CIC 2026 |
/// |---|---|---|
/// | Texte | loi du 5 juillet 2023 | projet de loi n° 8775 |
/// | Statut | promulgué | **en commission** au 13/08/2026 |
/// | Période | année d'imposition 2023 entière | 01/06/2026 → 31/12/2026 |
/// | Barème | plein, plafond 54,25 € | moitié, plafond 27,13 € |
///
/// L'ACD précise que les crédits dus au titre de janvier à juillet 2023
/// devaient être bonifiés rétroactivement au plus tard fin août 2023 : le
/// dispositif 2023 couvre bien l'année entière. L'application iOS le
/// conditionne à `iMois >= 6`, ce qui prive le salarié de cinq mois. Ce
/// comportement n'est pas reproduit — voir le groupe CIC_LEGACY.
Salaire creer({
  required DateTime date,
  double brut = 3000,
  ModeMoteur mode = ModeMoteur.apsal,
}) {
  final s = Salaire();
  s.datePaie = date;
  s.iAnnee = date.year;
  s.iMois = date.month;
  s.dBrut = brut;
  s.dHMC = 173;
  s.iclasse = 100;
  s.iMutualite = 1;
  s.facteurBonusMalus = 1.00;
  s.santeAuTravailApplicable = true;
  s.bCalculCI = true;
  s.modeMoteur = mode;
  return s;
}

void main() {
  final moteur = CalculSalaire();

  double cic(
    DateTime d, {
    double brut = 3000,
    ModeMoteur mode = ModeMoteur.apsal,
  }) {
    final s = creer(date: d, brut: brut, mode: mode);
    moteur.calculBrutNet(s);
    return s.dCIC;
  }

  // ── CIC_PERIOD : la matrice temporelle ────────────────────────────
  group('CIC_PERIOD — validité temporelle', () {
    test('CIC_PERIOD_2022 — aucun dispositif en 2022', () {
      for (final m in [1, 6, 12]) {
        expect(
          ReferentielCic.pour(DateTime(2022, m, 1)),
          isNull,
          reason: 'mois $m',
        );
        expect(cic(DateTime(2022, m, 1)), 0, reason: 'mois $m');
      }
    });

    test('CIC_PERIOD_2023_JANVIER — couvert, malgré un vote en juillet', () {
      // Rétroactivité confirmée par l'ACD : janvier à juillet 2023 bonifiés
      // au plus tard fin août 2023.
      final r = ReferentielCic.pour(DateTime(2023, 1, 1));
      expect(r, isNotNull);
      expect(r!.formule, FormuleCic.plein2023);
      expect(cic(DateTime(2023, 1, 1)), greaterThan(0));
    });

    test('CIC_PERIOD_2023_AOUT — couvert', () {
      expect(
        ReferentielCic.pour(DateTime(2023, 8, 1))?.formule,
        FormuleCic.plein2023,
      );
      expect(cic(DateTime(2023, 8, 1)), greaterThan(0));
    });

    test('CIC_PERIOD_2023_BORNES — 1er janvier et 31 décembre inclus', () {
      expect(ReferentielCic.pour(DateTime(2023, 1, 1)), isNotNull);
      expect(ReferentielCic.pour(DateTime(2023, 12, 31)), isNotNull);
      expect(ReferentielCic.pour(DateTime(2022, 12, 31)), isNull);
      expect(ReferentielCic.pour(DateTime(2024, 1, 1)), isNull);
    });

    test('CIC_PERIOD_2024 — dispositif éteint', () {
      for (final m in [1, 6, 12]) {
        expect(cic(DateTime(2024, m, 1)), 0, reason: 'mois $m');
      }
    });

    test('CIC_PERIOD_2025 — toujours éteint', () {
      for (final m in [1, 6, 12]) {
        expect(cic(DateTime(2025, m, 1)), 0, reason: 'mois $m');
      }
    });

    test('CIC_PERIOD_2026_JANVIER — hors fenêtre du projet 8775', () {
      expect(ReferentielCic.pour(DateTime(2026, 1, 1)), isNull);
      expect(cic(DateTime(2026, 1, 1)), 0);
    });

    test('CIC_PERIOD_2026_MAI — dernier mois non couvert', () {
      expect(ReferentielCic.pour(DateTime(2026, 5, 31)), isNull);
      expect(cic(DateTime(2026, 5, 1)), 0);
    });

    test('CIC_PERIOD_2026_JUIN — premier mois couvert', () {
      expect(
        ReferentielCic.pour(DateTime(2026, 6, 1))?.formule,
        FormuleCic.demi2026,
      );
      expect(cic(DateTime(2026, 6, 1)), closeTo(10.16, 0.005));
    });

    test('CIC_PERIOD_2026_DECEMBRE — dernier mois couvert', () {
      expect(ReferentielCic.pour(DateTime(2026, 12, 31)), isNotNull);
      expect(cic(DateTime(2026, 12, 1)), closeTo(10.16, 0.005));
    });

    test('CIC_PERIOD_2027 — le projet ne déborde pas sur 2027', () {
      expect(ReferentielCic.pour(DateTime(2027, 1, 1)), isNull);
    });
  });

  // ── CIC_2023_OFFICIAL : le barème plein ───────────────────────────
  group('CIC_2023_OFFICIAL — barème plein, loi du 5 juillet 2023', () {
    final bareme = BaremeCic();

    // Tranche par tranche, aux bornes. Les montants sont recalculés à la main
    // depuis les fractions publiées, jamais repris du code.
    final attendus = <double, double>{
      1124.99: 0.00,
      1125: 0.00,
      1200: 2.40, // 75 × 4/125
      1250: 4.00, // 125 × 4/125
      1300: 4.18, // 50 × 3/850 + 4 = 4,17647 → cent supérieur
      2000: 6.65, // 750 × 3/850 + 4 = 6,64705
      2100: 7.00, // 850 × 3/850 + 4
      3000: 20.32, // 900 × 37/2500 + 7 = 13,32 + 7
      4600: 44.00, // 2500 × 37/2500 + 7 = 37 + 7
      5000: 44.00,
      9500: 44.00,
      9925: 48.00, // 425 × 4/425 + 44
      14175: 48.00,
      14916: 54.25, // 741 × 3/356 + 48 = 54,24438 → cent supérieur
      20000: 54.25,
    };

    attendus.forEach((brut, attendu) {
      test('CIC_2023 — ${brut.toStringAsFixed(2)} € → '
          '${attendu.toStringAsFixed(2)} €', () {
        expect(bareme.plein2023(brut), closeTo(attendu, 0.0005));
      });
    });

    test('CIC_2023 — plafond 54,25 €, jamais 27,13 €', () {
      // Confondre les deux dispositifs diviserait le crédit 2023 par deux.
      expect(bareme.plein2023(50000), closeTo(54.25, 0.0005));
      expect(bareme.plein2023(50000), isNot(closeTo(27.13, 0.01)));
    });

    test('CIC_2023 — barème croissant sur tout le domaine', () {
      double precedent = -1;
      for (int b = 1000; b <= 16000; b += 25) {
        final v = bareme.plein2023(b.toDouble());
        expect(v, greaterThanOrEqualTo(precedent), reason: 'brut $b');
        precedent = v;
      }
    });
  });

  // ── CIC_2026_PROJET : le demi-barème ──────────────────────────────
  group(
    'CIC_2026_PROJET — projet n° 8775, structure 2023 divisée par deux',
    () {
      final bareme = BaremeCic();

      // Sept points relevés sur l'application iOS en service, période 6/2026.
      final releves = <double, double>{
        1200: 1.20,
        1300: 2.09,
        2000: 3.33,
        3000: 10.16,
        4000: 17.56,
        5000: 22.00,
      };

      releves.forEach((brut, attendu) {
        test('CIC_2026 — ${brut.toStringAsFixed(0)} € → '
            '${attendu.toStringAsFixed(2)} €', () {
          expect(bareme.demi2026(brut), closeTo(attendu, 0.0005));
        });
      });

      test('CIC_2026 — plateaux à 22 €, 24 € et plafond 27,13 €', () {
        expect(bareme.demi2026(6000), closeTo(22.00, 0.0005));
        expect(bareme.demi2026(12000), closeTo(24.00, 0.0005));
        expect(bareme.demi2026(20000), closeTo(27.13, 0.0005));
      });

      test('CIC_2026 — sous 1 125 € le crédit est nul', () {
        expect(bareme.demi2026(1000), 0);
      });
    },
  );

  // ── CIC_MODE : force juridique ────────────────────────────────────
  group('CIC_MODE — un projet de loi n\'est pas une loi', () {
    test('CIC_MODE_LEGAL_2026 — le crédit du projet 8775 est écarté', () {
      final s = creer(
        date: DateTime(2026, 8, 1),
        brut: 5000,
        mode: ModeMoteur.legal,
      );
      moteur.calculBrutNet(s);
      expect(s.dCIC, 0);
      expect(s.dispositionNonPromulgueeAppliquee, isFalse);
      expect(s.avertissements, contains(CalculSalaire.avertissementCicEcarte));
    });

    test('CIC_MODE_APSAL_2026 — appliqué, mais signalé', () {
      final s = creer(date: DateTime(2026, 8, 1), brut: 5000);
      moteur.calculBrutNet(s);
      expect(s.dCIC, closeTo(22.00, 0.005));
      expect(s.dispositionNonPromulgueeAppliquee, isTrue);
      expect(s.avertissements, contains(CalculSalaire.avertissementCicProjet));
    });

    test('CIC_MODE_LEGAL_2023 — le crédit promulgué est versé dans les deux '
        'modes', () {
      // Le mode « légal » n'écarte pas un texte promulgué. Si ce test tombe,
      // c'est que le mode a été confondu avec « ne rien verser ».
      final legal = creer(
        date: DateTime(2023, 8, 1),
        brut: 5000,
        mode: ModeMoteur.legal,
      );
      final apsal = creer(date: DateTime(2023, 8, 1), brut: 5000);
      moteur.calculBrutNet(legal);
      moteur.calculBrutNet(apsal);
      expect(legal.dCIC, closeTo(44.00, 0.005));
      expect(apsal.dCIC, closeTo(44.00, 0.005));
      expect(legal.dispositionNonPromulgueeAppliquee, isFalse);
      expect(
        legal.avertissements,
        isNot(contains(CalculSalaire.avertissementCicEcarte)),
      );
    });

    test('CIC_MODE_SILENCE — hors fenêtre, aucun avertissement', () {
      // Il n'y a pas d'écart à expliquer quand il n'y a pas de dispositif.
      final s = creer(
        date: DateTime(2025, 6, 1),
        brut: 5000,
        mode: ModeMoteur.legal,
      );
      moteur.calculBrutNet(s);
      expect(s.dCIC, 0);
      expect(
        s.avertissements,
        isNot(contains(CalculSalaire.avertissementCicEcarte)),
      );
      expect(
        s.avertissements,
        isNot(contains(CalculSalaire.avertissementCicProjet)),
      );
    });
  });

  // ── CIC_LEGACY : le comportement iOS, documenté et NON reproduit ──
  group('CIC_LEGACY — écarts avec l\'application iOS, assumés', () {
    test('CIC_LEGACY_2023_MOIS_1_A_5 — l\'iOS ne verse rien, nous si', () {
      // `CalculSalaire.swift` : `if iAnnee == 2023 && iMois >= 6`.
      // L'ACD prévoit la bonification rétroactive des mois de janvier à
      // juillet 2023. Le comportement iOS prive le salarié de cinq mois de
      // crédit ; il n'est pas reproduit.
      for (final m in [1, 2, 3, 4, 5]) {
        expect(
          cic(DateTime(2023, m, 1), brut: 5000),
          closeTo(44.00, 0.005),
          reason: 'mois $m',
        );
      }
    });

    test('CIC_LEGACY_2023_MONTANT — barème plein, pas le demi-barème 2026', () {
      // L'ancienne implémentation Flutter divisait par deux en toute période,
      // y compris 2023. Elle versait donc 22 € au lieu de 44 €.
      expect(cic(DateTime(2023, 8, 1), brut: 5000), closeTo(44.00, 0.005));
      expect(cic(DateTime(2026, 8, 1), brut: 5000), closeTo(22.00, 0.005));
    });

    test('CIC_LEGACY_SOURCES — chaque dispositif cite son texte', () {
      // Une règle sans source n'est pas vérifiable. Le test empêche qu'un
      // dispositif soit ajouté sans référence.
      for (final r in ReferentielCic.toutes) {
        expect(r.source.trim(), isNotEmpty);
        expect(
          r.source.length,
          greaterThan(40),
          reason: 'source trop vague pour être vérifiée : ${r.source}',
        );
      }
    });

    test('CIC_LEGACY_NON_CHEVAUCHEMENT — les fenêtres sont disjointes', () {
      for (int annee = 2022; annee <= 2027; annee++) {
        for (int mois = 1; mois <= 12; mois++) {
          final d = DateTime(annee, mois, 1);
          final n = ReferentielCic.toutes.where((r) => r.couvre(d)).length;
          expect(
            n,
            lessThanOrEqualTo(1),
            reason: '$annee-$mois couvert par $n dispositifs',
          );
        }
      }
    });
  });
}
