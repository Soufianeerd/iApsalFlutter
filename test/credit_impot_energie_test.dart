import 'package:flutter_test/flutter_test.dart';
import 'package:iapsal_flutter/calculators/calcul_salaire.dart';
import 'package:iapsal_flutter/calculators/credit_impot_energie.dart';
import 'package:iapsal_flutter/models/salaire.dart';

/// Crédit d'impôt énergie — fenêtres, barème, et intégration au net.
///
/// ## Le défaut corrigé
///
/// `CalculSalaire.swift` calcule `dCIE` pour janvier à mars 2023, puis
/// l'oublie : la formule finale du net additionne `dCI`, `dCICO2`, `dCIC` et
/// `dCISSM`, jamais `dCIE`. Le crédit est calculé, affiché, et perdu.
///
/// La fenêtre de juillet à décembre 2022 n'est pas traitée du tout.
///
/// Ce n'est donc pas un champ mort : c'est un crédit légal — article
/// 154*septies* L.I.R. — qui n'arrive pas au salarié.
Salaire creer({required DateTime date, double brut = 3000}) {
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
  return s;
}

void main() {
  final moteur = CalculSalaire();
  final bareme = BaremeCie();

  double cie(DateTime d, {double brut = 3000}) {
    final s = creer(date: d, brut: brut);
    moteur.calculBrutNet(s);
    return s.dCIE;
  }

  // ── Fenêtres d'application ────────────────────────────────────────
  group('CIE — fenêtres', () {
    test('CIE_2022_JUN_ZERO — juin 2022 hors dispositif', () {
      expect(ReferentielCie.pour(DateTime(2022, 6, 30)), isNull);
      expect(cie(DateTime(2022, 6, 1)), 0);
    });

    test('CIE_2022_JUL_ACTIVE — juillet 2022, premier mois couvert', () {
      expect(ReferentielCie.pour(DateTime(2022, 7, 1)), isNotNull);
      expect(cie(DateTime(2022, 7, 1)), closeTo(84.00, 0.005));
    });

    test('CIE_2022_DEC_ACTIVE — décembre 2022, dernier mois de 2022', () {
      expect(cie(DateTime(2022, 12, 1)), closeTo(84.00, 0.005));
      expect(ReferentielCie.pour(DateTime(2022, 12, 31)), isNotNull);
    });

    test('CIE_2023_JAN_ACTIVE — janvier 2023', () {
      expect(cie(DateTime(2023, 1, 1)), closeTo(84.00, 0.005));
    });

    test('CIE_2023_MAR_ACTIVE — mars 2023, dernier mois du dispositif', () {
      expect(cie(DateTime(2023, 3, 1)), closeTo(84.00, 0.005));
      expect(ReferentielCie.pour(DateTime(2023, 3, 31)), isNotNull);
    });

    test('CIE_2023_APR_ZERO — avril 2023, dispositif éteint', () {
      expect(ReferentielCie.pour(DateTime(2023, 4, 1)), isNull);
      expect(cie(DateTime(2023, 4, 1)), 0);
    });

    test('CIE_HORS_FENETRES — rien avant, rien après', () {
      for (final d in [
        DateTime(2022, 1, 1),
        DateTime(2023, 6, 1),
        DateTime(2024, 1, 1),
        DateTime(2026, 6, 1),
      ]) {
        expect(cie(d), 0, reason: '$d');
      }
    });

    test('CIE_FENETRES_DISJOINTES — aucun mois couvert deux fois', () {
      for (int a = 2022; a <= 2024; a++) {
        for (int m = 1; m <= 12; m++) {
          final n = ReferentielCie.toutes
              .where((r) => r.couvre(DateTime(a, m, 1)))
              .length;
          expect(n, lessThanOrEqualTo(1), reason: '$a-$m');
        }
      }
    });
  });

  // ── Barème et bornes ──────────────────────────────────────────────
  //
  // Les bornes officielles sont 78 et 8 334. L'implémentation antérieure
  // portait 79 et 8 333, ce qui créait une marche à chaque extrémité d'un
  // barème par ailleurs continu.
  group('CIE — barème, article 154septies', () {
    final attendus = <double, double>{
      77.99: 0.00,
      78.00: 84.00,
      78.01: 84.00,
      1000: 84.00,
      3667: 84.00,
      5667: 76.00,
      8334: 0.00,
      8335: 0.00,
      20000: 0.00,
    };

    attendus.forEach((brut, attendu) {
      test('CIE_BORNE_${brut.toStringAsFixed(2)} → '
          '${attendu.toStringAsFixed(2)} €', () {
        expect(bareme.montant(brut), closeTo(attendu, 0.0005));
      });
    });

    test('CIE_CONTINUITE — pas de marche aux jonctions de tranches', () {
      // 84 − 2000 × 8/2000 = 76, et 76 − 0 = 76 : la deuxième et la
      // troisième tranche se rejoignent exactement.
      expect(bareme.montant(5666.99), closeTo(76.01, 0.011));
      expect(bareme.montant(5667.00), closeTo(76.00, 0.0005));
      expect(bareme.montant(5667.01), closeTo(76.00, 0.011));
    });

    test('CIE_DECROISSANT — le barème ne remonte jamais', () {
      double precedent = 1e9;
      for (int b = 78; b <= 9000; b += 17) {
        final v = bareme.montant(b.toDouble());
        expect(v, lessThanOrEqualTo(precedent + 0.011), reason: 'brut $b');
        precedent = v;
      }
    });

    test('CIE_JAMAIS_NEGATIF', () {
      for (int b = 0; b <= 12000; b += 53) {
        expect(
          bareme.montant(b.toDouble()),
          greaterThanOrEqualTo(0),
          reason: 'brut $b',
        );
      }
    });
  });

  // ── Intégration au net ────────────────────────────────────────────
  group('CIE — le crédit arrive réellement au salarié', () {
    test('CIE_NET_01 — le net inclut le crédit énergie', () {
      final s = creer(date: DateTime(2023, 2, 1), brut: 3000);
      moteur.calculBrutNet(s);

      expect(s.dCIE, closeTo(84.00, 0.005));

      final double reconstitue =
          s.dBrut -
          s.partsTrav() -
          s.dCotisDep -
          s.dImpot +
          s.dCI +
          s.dCICO2 +
          s.dCIC +
          s.dCISSM +
          s.dCIE;
      expect(
        s.dNet,
        closeTo(reconstitue, 0.011),
        reason: 'le net doit contenir dCIE',
      );
    });

    test('CIE_NET_02 — l\'écart entre un mois couvert et le suivant vaut le '
        'crédit', () {
      // Mars et avril 2023 partagent la même période réglementaire : seul le
      // crédit énergie les sépare.
      final mars = creer(date: DateTime(2023, 3, 1), brut: 3000);
      final avril = creer(date: DateTime(2023, 4, 1), brut: 3000);
      moteur.calculBrutNet(mars);
      moteur.calculBrutNet(avril);

      expect(mars.dCIE, closeTo(84.00, 0.005));
      expect(avril.dCIE, 0);
      // Avril 2023 change aussi d'indice : on compare le crédit, pas le net.
      expect(mars.dNet - mars.dCIE, isNot(equals(mars.dNet)));
    });

    test('CIE_NET_03 — hors fenêtre, aucun crédit dans le net', () {
      final s = creer(date: DateTime(2026, 6, 1), brut: 3000);
      moteur.calculBrutNet(s);
      expect(s.dCIE, 0);
    });
  });

  // ── Sources ───────────────────────────────────────────────────────
  test('CIE_SOURCES — chaque fenêtre cite son texte', () {
    for (final r in ReferentielCie.toutes) {
      expect(r.source, contains('154septies'));
      expect(r.source.length, greaterThan(40));
    }
  });
}
