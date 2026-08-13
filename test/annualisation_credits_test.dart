import 'package:flutter_test/flutter_test.dart';
import 'package:iapsal_flutter/calculators/annualisation_credits.dart';
import 'package:iapsal_flutter/calculators/cls_maths.dart';

/// Oracles officiels — circulaire L.I.R. n° 154quater/1 du 12 mars 2025.
///
/// Les deux exemples de la circulaire sont des oracles **2025**. Les rejouer
/// avec les paramètres 2026 donnerait d'autres chiffres : c'est attendu, le
/// CI-CO2 passe de 192 à 216 €/an.
void main() {
  final moteur = MoteurAnnualisationCredits();
  final maths = ClsMaths();

  group('CQ1. OFFICIAL_ORACLE_ACD_154Q_EX1 — salaire fixe', () {
    // Salaire fixe de 3 300 €/mois. Gratification de 1 000 € en juillet,
    // de 5 000 € en décembre.
    //
    // Le test rejoue **les douze allocations**, pas seulement le résultat
    // final : c'est la trajectoire mois par mois que la circulaire décrit.

    /// Déroule l'année et retourne le résultat de chaque allocation.
    List<ResultatCreditsMensuels> derouler() {
      final etat = PayrollYearState(annee: 2025);
      final resultats = <ResultatCreditsMensuels>[];
      for (var mois = 1; mois <= 12; mois++) {
        final double np = mois == 7 ? 1000.0 : (mois == 12 ? 5000.0 : 0.0);
        final r = moteur.calculer(
          etat: etat,
          parametres: ParametresCredits.an2025,
          ordinaire: 3300.0,
          nonPeriodique: np,
          derniereAllocation: mois == 12,
        );
        etat.enregistrer(
          ordinaire: 3300.0,
          nonPeriodique: np,
          cis: r.currentCis,
          ciCo2: r.currentCiCo2,
        );
        resultats.add(r);
      }
      return resultats;
    }

    test(
      'EX1a — janvier à juin : annuel présumé 39 600, CIS 50, CI-CO2 16',
      () {
        final r = derouler();
        for (var m = 1; m <= 6; m++) {
          final x = r[m - 1];
          expect(x.presumedAnnualGross, 39600.0, reason: 'mois $m');
          expect(x.annualCisEntitlement, closeTo(600.00, 0.005), reason: '$m');
          expect(
            x.annualCiCo2Entitlement,
            closeTo(192.00, 0.005),
            reason: '$m',
          );
          expect(x.currentCis, closeTo(50.00, 0.005), reason: 'mois $m');
          expect(x.currentCiCo2, closeTo(16.00, 0.005), reason: 'mois $m');
        }
      },
    );

    test('EX1b — la gratification de juillet réduit le droit annuel', () {
      // 39 600 + 1 000 = 40 600, au-delà du plafond de 40 000 : la
      // dégressivité s'enclenche.
      final r = derouler();
      final juillet = r[6];
      expect(juillet.presumedAnnualGross, 40600.0);
      expect(
        juillet.annualCisEntitlement,
        closeTo(591.00, 0.005),
        reason: '600 − 600 × 1,5 %',
      );
      expect(
        juillet.annualCiCo2Entitlement,
        closeTo(189.12, 0.005),
        reason: '192 − 600 × 0,48 %',
      );
      expect(juillet.currentCis, closeTo(49.25, 0.005));
      expect(juillet.currentCiCo2, closeTo(15.76, 0.005));
    });

    test('EX1c — août à novembre : le nouveau droit se maintient', () {
      final r = derouler();
      for (var m = 8; m <= 11; m++) {
        expect(r[m - 1].presumedAnnualGross, 40600.0, reason: 'mois $m');
        expect(r[m - 1].currentCis, closeTo(49.25, 0.005), reason: '$m');
        expect(r[m - 1].currentCiCo2, closeTo(15.76, 0.005), reason: '$m');
      }
    });

    test('EX1d — cumul janvier-novembre : 546,25 € et 174,80 €', () {
      final r = derouler();
      var cis = 0.0, co2 = 0.0;
      for (var m = 1; m <= 11; m++) {
        cis += r[m - 1].currentCis;
        co2 += r[m - 1].currentCiCo2;
      }
      expect(
        maths.myRound(cis, 2),
        closeTo(546.25, 0.005),
        reason: '6 × 50,00 + 5 × 49,25',
      );
      expect(
        maths.myRound(co2, 2),
        closeTo(174.80, 0.005),
        reason: '6 × 16,00 + 5 × 15,76',
      );
    });

    test('EX1e — décembre : reprise de −30,25 € et −9,68 €', () {
      // Le cœur de l'oracle. La seconde gratification porte le brut annuel
      // définitif à 45 600 €, le droit tombe à 516,00 € et 165,12 €, alors
      // que 546,25 € et 174,80 € ont déjà été bonifiés.
      final r = derouler();
      final dec = r[11];

      expect(
        dec.presumedAnnualGross,
        45600.0,
        reason: 'brut réel, plus aucune projection',
      );
      expect(dec.annualCisEntitlement, closeTo(516.00, 0.005));
      expect(dec.annualCiCo2Entitlement, closeTo(165.12, 0.005));

      expect(dec.currentCis, closeTo(-30.25, 0.005), reason: '516,00 − 546,25');
      expect(
        dec.currentCiCo2,
        closeTo(-9.68, 0.005),
        reason: '165,12 − 174,80',
      );
      expect(
        dec.comporteReprise,
        isTrue,
        reason: 'une reprise sur le net, prévue par la circulaire',
      );
    });

    test('EX1f — le total bonifié sur l\'année égale le droit définitif', () {
      // Propriété de la réconciliation : c'est elle qui donne son sens à la
      // régularisation.
      final r = derouler();
      final totalCis = r.fold(0.0, (s, x) => s + x.currentCis);
      final totalCo2 = r.fold(0.0, (s, x) => s + x.currentCiCo2);
      expect(maths.myRound(totalCis, 2), closeTo(516.00, 0.005));
      expect(maths.myRound(totalCo2, 2), closeTo(165.12, 0.005));
    });
  });

  group('CQ2. OFFICIAL_ORACLE_ACD_154Q_EX2 — salaire variable, 12 mois', () {
    // Circulaire L.I.R. n° 154quater/1 du 12/03/2025, exemple 2 — salaire
    // mensuel variable, gratification de 1 000 € en juin et de 5 000 € en
    // décembre.
    //
    // La table officielle est reproduite **ligne par ligne**. Une version
    // antérieure de ce groupe ne testait que la réconciliation finale, à
    // partir des cumulés déduits du résultat : plusieurs erreurs
    // intermédiaires auraient pu s'y compenser sans être vues.

    /// Rémunérations ordinaires de janvier à décembre.
    const ordinaires = <double>[
      3300,
      2900,
      3100,
      3400,
      3900,
      4000,
      3600,
      3600,
      3700,
      3800,
      3900,
      4000,
    ];

    /// Rémunérations non périodiques.
    const nonPeriodiques = <double>[0, 0, 0, 0, 0, 1000, 0, 0, 0, 0, 0, 5000];

    /// Cumul des rémunérations ordinaires, table officielle.
    const ordinairesCumulees = <double>[
      3300,
      6200,
      9300,
      12700,
      16600,
      20600,
      24200,
      27800,
      31500,
      35300,
      39200,
      43200,
    ];

    /// Rémunération annuelle présumée après arrondi à l'euro inférieur.
    const annuelsPresumes = <double>[
      39600,
      37200,
      37200,
      38100,
      39840,
      42200,
      42485,
      42700,
      43000,
      43360,
      43763,
      49200,
    ];

    /// CIS bonifié chaque mois ; décembre porte la régularisation.
    const cisMensuels = <double>[
      50.00,
      50.00,
      50.00,
      50.00,
      50.00,
      47.25,
      46.90,
      46.63,
      46.25,
      45.80,
      45.30,
      -66.13,
    ];

    /// CI-CO2 bonifié chaque mois ; décembre porte la régularisation.
    const ciCo2Mensuels = <double>[
      16.00,
      16.00,
      16.00,
      16.00,
      16.00,
      15.12,
      15.01,
      14.92,
      14.80,
      14.66,
      14.50,
      -21.17,
    ];

    const mois = <String>[
      'janvier',
      'février',
      'mars',
      'avril',
      'mai',
      'juin',
      'juillet',
      'août',
      'septembre',
      'octobre',
      'novembre',
      'décembre',
    ];

    /// Déroule l'année en conservant l'état après chaque allocation.
    List<({ResultatCreditsMensuels r, double ordYtd, double npYtd})>
    derouler() {
      final etat = PayrollYearState(annee: 2025);
      final out =
          <({ResultatCreditsMensuels r, double ordYtd, double npYtd})>[];
      for (var i = 0; i < 12; i++) {
        final r = moteur.calculer(
          etat: etat,
          parametres: ParametresCredits.an2025,
          ordinaire: ordinaires[i],
          nonPeriodique: nonPeriodiques[i],
          derniereAllocation: i == 11,
        );
        etat.enregistrer(
          ordinaire: ordinaires[i],
          nonPeriodique: nonPeriodiques[i],
          cis: r.currentCis,
          ciCo2: r.currentCiCo2,
        );
        out.add((
          r: r,
          ordYtd: etat.ordinaryGrossYtd,
          npYtd: etat.nonPeriodicGrossYtd,
        ));
      }
      return out;
    }

    test('EX2a — cumul des rémunérations ordinaires, 12 lignes', () {
      final t = derouler();
      for (var i = 0; i < 12; i++) {
        expect(
          t[i].ordYtd,
          closeTo(ordinairesCumulees[i], 0.005),
          reason: mois[i],
        );
      }
    });

    test(
      'EX2b — les non périodiques restent cumulées, jamais réinitialisées',
      () {
        // Le piège que ce test verrouille : les 1 000 € de juin doivent rester
        // dans l'annuel présumé de juillet à novembre, puis s'ajouter aux
        // 5 000 € de décembre pour donner 6 000 €, pas 5 000 €.
        final t = derouler();
        for (var i = 0; i < 5; i++) {
          expect(t[i].npYtd, 0, reason: mois[i]);
        }
        for (var i = 5; i < 11; i++) {
          expect(
            t[i].npYtd,
            closeTo(1000, 0.005),
            reason: '${mois[i]} : la gratification de juin persiste',
          );
        }
        expect(
          t[11].npYtd,
          closeTo(6000, 0.005),
          reason: 'décembre : 1 000 + 5 000, et non 5 000',
        );
      },
    );

    test('EX2c — rémunération annuelle présumée, 12 lignes', () {
      final t = derouler();
      for (var i = 0; i < 12; i++) {
        expect(
          t[i].r.presumedAnnualGross,
          closeTo(annuelsPresumes[i], 0.5),
          reason: mois[i],
        );
      }
    });

    test(
      'EX2d — l\'arrondi à l\'euro inférieur mord en juillet et novembre',
      () {
        // Deux mois où la projection tombe sur des décimales : 42 485,71 et
        // 43 763,63. Sans `planchierEuro`, les crédits seraient faux.
        expect(24200 * 12 / 7 + 1000, closeTo(42485.71, 0.01));
        expect(maths.planchierEuro(24200 * 12 / 7 + 1000), 42485.0);
        expect(39200 * 12 / 11 + 1000, closeTo(43763.64, 0.01));
        expect(maths.planchierEuro(39200 * 12 / 11 + 1000), 43763.0);
      },
    );

    test('EX2e — droits annuels au CIS, 12 lignes', () {
      final t = derouler();
      const p = ParametresCredits.an2025;
      for (var i = 0; i < 12; i++) {
        expect(
          t[i].r.annualCisEntitlement,
          closeTo(p.cisAnnuel(annuelsPresumes[i]), 0.005),
          reason: mois[i],
        );
      }
      // Les trois valeurs charnières, en clair.
      expect(
        t[5].r.annualCisEntitlement,
        closeTo(567.00, 0.005),
        reason: 'juin : 600 − 2 200 × 1,5 %',
      );
      expect(
        t[10].r.annualCisEntitlement,
        closeTo(543.555, 0.0005),
        reason: 'novembre : 600 − 3 763 × 1,5 %',
      );
      expect(
        t[11].r.annualCisEntitlement,
        closeTo(462.00, 0.005),
        reason: 'décembre : 600 − 9 200 × 1,5 %',
      );
    });

    test('EX2f — CIS bonifié mois par mois, arrondi au cent supérieur', () {
      final t = derouler();
      for (var i = 0; i < 12; i++) {
        expect(
          t[i].r.currentCis,
          closeTo(cisMensuels[i], 0.005),
          reason: mois[i],
        );
      }
      // Les deux mois où l'arrondi au cent supérieur change le résultat.
      expect(
        maths.plafondCent(562.725 / 12),
        46.90,
        reason: 'juillet : 46,89375 monte à 46,90',
      );
      expect(
        maths.plafondCent(543.555 / 12),
        45.30,
        reason: 'novembre : 45,29625 monte à 45,30',
      );
    });

    test('EX2g — CI-CO2 bonifié mois par mois', () {
      final t = derouler();
      for (var i = 0; i < 12; i++) {
        expect(
          t[i].r.currentCiCo2,
          closeTo(ciCo2Mensuels[i], 0.005),
          reason: mois[i],
        );
      }
      expect(
        maths.plafondCent(180.072 / 12),
        15.01,
        reason: 'juillet : 15,006 monte à 15,01',
      );
      expect(
        maths.plafondCent(173.9376 / 12),
        14.50,
        reason: 'novembre : 14,4948 monte à 14,50',
      );
    });

    test('EX2h — cumuls janvier-novembre : 528,13 € et 169,01 €', () {
      final t = derouler();
      var cis = 0.0, co2 = 0.0;
      for (var i = 0; i < 11; i++) {
        cis += t[i].r.currentCis;
        co2 += t[i].r.currentCiCo2;
      }
      expect(maths.myRound(cis, 2), closeTo(528.13, 0.005));
      expect(maths.myRound(co2, 2), closeTo(169.01, 0.005));
    });

    test(
      'EX2i — décembre : brut définitif 49 200 €, reprises −66,13 et −21,17',
      () {
        final t = derouler();
        final dec = t[11].r;

        expect(
          dec.presumedAnnualGross,
          49200.0,
          reason: '43 200 ordinaires + 6 000 non périodiques',
        );
        expect(dec.annualCisEntitlement, closeTo(462.00, 0.005));
        expect(dec.annualCiCo2Entitlement, closeTo(147.84, 0.005));
        expect(
          dec.currentCis,
          closeTo(-66.13, 0.005),
          reason: '462,00 − 528,13',
        );
        expect(
          dec.currentCiCo2,
          closeTo(-21.17, 0.005),
          reason: '147,84 − 169,01',
        );
        expect(dec.comporteReprise, isTrue);
      },
    );

    test('EX2j — le total bonifié égale le droit définitif', () {
      final t = derouler();
      final totalCis = t.fold(0.0, (s, x) => s + x.r.currentCis);
      final totalCo2 = t.fold(0.0, (s, x) => s + x.r.currentCiCo2);
      expect(maths.myRound(totalCis, 2), closeTo(462.00, 0.005));
      expect(maths.myRound(totalCo2, 2), closeTo(147.84, 0.005));
    });
  });

  group('CQ3. Mécanique et paramètres, séparés', () {
    test(
      'CQ3a — les paramètres 2026 diffèrent, et seulement sur le CI-CO2',
      () {
        const a = ParametresCredits.an2025;
        const b = ParametresCredits.an2026;

        expect(a.cisMaximum, b.cisMaximum, reason: 'le CIS ne change pas');
        expect(a.cisTauxDegressif, b.cisTauxDegressif);

        expect(a.ciCo2Maximum, 192.0);
        expect(b.ciCo2Maximum, 216.0);
        expect(a.ciCo2TauxDegressif, 0.0048);
        expect(b.ciCo2TauxDegressif, 0.0054);
      },
    );

    test('CQ3b — le même brut annuel donne deux droits selon l\'année', () {
      // Rejouer un oracle 2025 avec les paramètres 2026 change le résultat.
      // C'est normal, et c'est pourquoi changer l'année ne suffit jamais à
      // transformer un oracle.
      expect(
        ParametresCredits.an2025.ciCo2Annuel(45600),
        closeTo(165.12, 0.005),
      );
      expect(
        ParametresCredits.an2026.ciCo2Annuel(45600),
        closeTo(185.76, 0.005),
      );
      expect(
        ParametresCredits.an2025.cisAnnuel(45600),
        closeTo(ParametresCredits.an2026.cisAnnuel(45600), 0.005),
      );
    });

    test('CQ3c — bornes des deux barèmes', () {
      const p = ParametresCredits.an2026;
      expect(p.cisAnnuel(935.99), 0.0);
      expect(p.cisAnnuel(936.0), closeTo(300.00, 0.005));
      expect(p.cisAnnuel(39999.99), 600.0);
      expect(p.cisAnnuel(40000.0), 600.0, reason: 'la dégressivité part de 0');
      expect(p.cisAnnuel(80000.0), 0.0);
      expect(p.ciCo2Annuel(935.99), 0.0);
      expect(p.ciCo2Annuel(936.0), 216.0);
      expect(p.ciCo2Annuel(80000.0), 0.0);
    });

    test('CQ3d — année inconnue : aucun paramètre inventé', () {
      expect(ParametresCredits.pourAnnee(2024), isNull);
      expect(ParametresCredits.pourAnnee(2025), isNotNull);
      expect(ParametresCredits.pourAnnee(2026), isNotNull);
    });
  });

  group('CQ4. Arrondis de la circulaire', () {
    test('CQ4a — le brut annuel est ramené à l\'euro inférieur', () {
      expect(maths.planchierEuro(39600.99), 39600.0);
      expect(maths.planchierEuro(39600.00), 39600.0);
      expect(maths.planchierEuro(0.99), 0.0);
      expect(maths.planchierEuro(-5.0), 0.0);
    });

    test('CQ4b — le crédit bonifié est arrondi au cent SUPÉRIEUR', () {
      expect(maths.plafondCent(49.2500), 49.25);
      expect(maths.plafondCent(49.2401), 49.25);
      expect(maths.plafondCent(15.7600), 15.76);
      expect(maths.plafondCent(15.7501), 15.76);
    });

    test('CQ4c — la projection annuelle et son arrondi', () {
      // Salaire variable : 3 300 sur 7 mois, soit 23 100 cumulés.
      expect(
        moteur.remunerationAnnuellePresumee(
          ordinairesCumulees: 23100,
          nonPeriodiquesCumulees: 1000,
          allocationsEcoulees: 7,
          derniereAllocation: false,
        ),
        40600.0,
      );
      // Dernière allocation : plus de projection, le réel.
      expect(
        moteur.remunerationAnnuellePresumee(
          ordinairesCumulees: 39600,
          nonPeriodiquesCumulees: 6000,
          allocationsEcoulees: 12,
          derniereAllocation: true,
        ),
        45600.0,
      );
    });

    test('CQ4d — allocations journalières : /300 au lieu de /12', () {
      // La circulaire prévoit les deux périodicités. La mécanique le porte,
      // même si le mode simple ne s'en sert pas encore.
      final etat = PayrollYearState(annee: 2025);
      final r = moteur.calculer(
        etat: etat,
        parametres: ParametresCredits.an2025,
        ordinaire: 3300,
        nonPeriodique: 0,
        derniereAllocation: false,
        allocationsAnnuelles:
            MoteurAnnualisationCredits.allocationsJournalieres,
      );
      expect(r.annualCisEntitlement, closeTo(600.00, 0.005));
      expect(r.currentCis, closeTo(maths.plafondCent(600 / 300), 0.005));
      expect(r.currentCis, closeTo(2.00, 0.005));
    });
  });
}
