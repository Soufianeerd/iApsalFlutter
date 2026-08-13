import 'package:flutter_test/flutter_test.dart';
import 'package:iapsal_flutter/calculators/composants_remuneration.dart';
import 'package:iapsal_flutter/calculators/impots.dart';
import 'package:iapsal_flutter/calculators/remuneration_non_periodique.dart';

/// Oracles officiels ACD — rémunérations non périodiques.
///
/// SOURCE : ACD, « Calcul de la charge fiscale grevant une gratification »,
/// https://impotsdirects.public.lu/fr/salpens/charg_grat.html
/// page mise à jour le 13/02/2025, consultée le 11/08/2026.
///
/// Données de l'exemple, reprises telles quelles :
///
/// ```
/// année d'imposition          2025
/// classe d'impôt              2
/// gratification brute         2 000,00 €
/// rémunération ordinaire      3 500,00 € / mois
/// FD inscrit sur la fiche       495,00 € / an
/// semi-net annuel ordinaire  36 864,00 €  = 42 000 − 4 641 − 495
/// ```
void main() {
  double impotMensuel(double imposable, int classe, String bareme) {
    final i = Impots()
      ..classe = classe
      ..imposable = imposable
      ..baremeFiscal = bareme;
    i.calculImpot();
    return i.impot;
  }

  group(
    'NP. Oracle officiel ACD — gratification 2025 (OFFICIAL_ORACLE_ACD)',
    () {
      const gratificationBrute = 2000.00;
      const classe = 200; // classe d'impôt 2
      const semiNetAnnuelOrdinaire = 36864.00;

      test(
        'NP1 — les cotisations retenues sont soins + pension, PAS espèces',
        () {
          // « assurance maladie: 2,80% de 2.000,00 € = 56,00 €
          //    assurance pension: 8,00% de 2.000,00 € = 160,00 € »
          //
          // La maladie espèces (0,25 %) n'apparaît pas. C'est une **confirmation
          // croisée** de la matrice CCSS, obtenue depuis une source fiscale
          // indépendante : la ligne « gratifications » y porte « Non » en
          // maladie espèces.
          const grat = ComposantsRemuneration(
            gratificationsParticipationsAvantages: gratificationBrute,
          );

          expect(
            grat.assietteBrute(BrancheCotisation.maladieSoins),
            gratificationBrute,
          );
          expect(
            grat.assietteBrute(BrancheCotisation.pension),
            gratificationBrute,
          );
          expect(
            grat.assietteBrute(BrancheCotisation.maladieEspeces),
            0,
            reason:
                'l\'ACD ne déduit pas la maladie espèces de la '
                'gratification, la matrice CCSS non plus',
          );

          // Taux 2025 : soins 2,80 %, pension 8,00 %.
          expect(gratificationBrute * 0.028, 56.00);
          expect(gratificationBrute * 0.08, 160.00);
        },
      );

      test('NP2 — la chaîne complète reproduit les 186,90 € de l\'ACD', () {
        const cotisations = 216.00; // 56,00 + 160,00
        final r = CalculNonPeriodique().calculer(
          brut: gratificationBrute,
          cotisationsDeductibles: cotisations,
          classe: classe,
          semiNetAnnuelOrdinaire: semiNetAnnuelOrdinaire,
          annee: 2025,
        );

        expect(r.abouti, isTrue, reason: r.motifIndisponible ?? '');
        expect(
          r.semiNet,
          closeTo(1784.00, 0.005),
          reason: 'gratification semi-nette',
        );
        expect(
          r.baseArrondie,
          1780.00,
          reason: 'arrondissement au multiple inférieur de 5 €',
        );
        expect(
          r.taux,
          0.105,
          reason:
              'classe 2, échelon 36 000, tranche '
              '1 600,00 – 1 799,99 €',
        );
        expect(
          r.impot,
          closeTo(186.90, 0.005),
          reason: '10,50 % × 1 780,00 €, puis multiple inférieur de 0,10 €',
        );
      });

      test('NP3 — les déductions de la fiche ne s\'appliquent pas', () {
        // « remarque: les déductions ne s'appliquent qu'aux rémunérations
        //   périodiques » — le FD de 495 €/an ne réduit pas la gratification.
        //
        // La classe n'expose aucun paramètre de déduction : l'omission est
        // structurelle, pas un oubli d'appel.
        final r = CalculNonPeriodique().calculer(
          brut: gratificationBrute,
          cotisationsDeductibles: 216.00,
          classe: classe,
          semiNetAnnuelOrdinaire: semiNetAnnuelOrdinaire,
          annee: 2025,
        );
        expect(r.semiNet, closeTo(2000.00 - 216.00, 0.005));
        expect(
          r.semiNet,
          isNot(closeTo(2000.00 - 216.00 - 41.25, 0.005)),
          reason: 'le FD mensuel de 41,25 € ne doit pas être soustrait',
        );
      });

      test('NP4 — l\'échelon retenu est l\'échelon INFÉRIEUR', () {
        // « Si la rémunération ordinaire se situe entre deux échelons
        //   (36.864,00 €), il est fait état de l'échelon inférieur. »
        final b = ReferentielBaremesNonPeriodiques.pourAnnee(2025)!;
        expect(b.echelonRetenu(classe, 36864.00), 36000.0);
        expect(
          b.echelonRetenu(classe, 36000.00),
          36000.0,
          reason: 'borne incluse',
        );
        expect(
          b.echelonRetenu(classe, 35999.99),
          isNull,
          reason: 'aucun échelon inférieur transcrit sous 36 000',
        );
      });

      test('NP5 — la tranche non périodique est bornée des deux côtés', () {
        final b = ReferentielBaremesNonPeriodiques.pourAnnee(2025)!;
        double? t(double v) => b.taux(
          classe: classe,
          semiNetAnnuelOrdinaire: semiNetAnnuelOrdinaire,
          semiNetNonPeriodique: v,
        );

        expect(t(1600.00), 0.105, reason: 'borne inférieure incluse');
        expect(t(1780.00), 0.105);
        expect(t(1799.99), 0.105, reason: 'borne supérieure incluse');
        expect(t(1599.99), isNull, reason: 'hors tranche, case non transcrite');
        expect(t(1800.00), isNull, reason: 'hors tranche, case non transcrite');
      });
    },
  );

  group('NB. Barème non périodique — état de la transcription', () {
    test('NB1 — le tarif est daté, pas millésimé, et incomplet', () {
      final b = ReferentielBaremesNonPeriodiques.tarifDepuis2025;
      expect(b.validFrom, DateTime(2025, 1, 1));
      expect(
        b.validUntil,
        isNull,
        reason: 'aucune adaptation tarifaire publiée depuis',
      );
      expect(
        b.complet,
        isFalse,
        reason: 'une seule case du Mémorial est transcrite',
      );
      expect(b.source, contains('Mémorial'));
      expect(b.cellules.length, 1);
    });

    test('NB2 — 2026 est couverte par le tarif de 2025, pas vide', () {
      // Correction d'une erreur de modélisation. L'ACD publie « barèmes
      // applicables **à partir de** l'année d'imposition 2025 » : le tarif
      // reste en vigueur tant qu'aucune adaptation ne le remplace.
      //
      // Modéliser un « barème 2026 vide » revenait à affirmer qu'aucun tarif
      // ne s'applique en 2026 — faux, et plus dangereux qu'une lacune.
      final t2025 = ReferentielBaremesNonPeriodiques.pourAnnee(2025);
      final t2026 = ReferentielBaremesNonPeriodiques.pourAnnee(2026);
      final t2027 = ReferentielBaremesNonPeriodiques.pourAnnee(2027);

      expect(t2025, isNotNull);
      expect(
        identical(t2025, t2026),
        isTrue,
        reason: 'le même objet, pas une copie',
      );
      expect(
        identical(t2025, t2027),
        isTrue,
        reason: 'validUntil est nul : le tarif court toujours',
      );

      // Et il produit bien un taux en 2026.
      expect(
        t2026!.taux(
          classe: 200,
          semiNetAnnuelOrdinaire: 36864,
          semiNetNonPeriodique: 1780,
        ),
        0.105,
      );
    });

    test('NB2bis — aucun tarif avant 2025', () {
      expect(ReferentielBaremesNonPeriodiques.pourAnnee(2024), isNull);
      expect(
        ReferentielBaremesNonPeriodiques.tarifDepuis2025.couvreAnnee(2024),
        isFalse,
      );
      expect(
        ReferentielBaremesNonPeriodiques.tarifDepuis2025.couvreAnnee(2025),
        isTrue,
      );
    });

    test('NB2ter — tarif fiscal et taux sociaux ont deux calendriers', () {
      // Le piège : croire qu'une gratification 2026 se calcule entièrement
      // « comme en 2025 ». Le tarif fiscal, oui. Les cotisations, non — la
      // pension salarié passe de 8,00 % à 8,50 %.
      //
      // Même gratification, même tarif, deux semi-nets différents.
      const brut = 2000.0;
      const cotis2025 = 56.00 + 160.00; // 2,80 % + 8,00 %
      final cotis2026 = brut * 0.028 + brut * 0.085; // 2,80 % + 8,50 %

      final r2025 = CalculNonPeriodique().calculer(
        brut: brut,
        cotisationsDeductibles: cotis2025,
        classe: 200,
        semiNetAnnuelOrdinaire: 36864,
        annee: 2025,
      );
      final r2026 = CalculNonPeriodique().calculer(
        brut: brut,
        cotisationsDeductibles: cotis2026,
        classe: 200,
        semiNetAnnuelOrdinaire: 36864,
        annee: 2026,
      );

      expect(r2025.semiNet, closeTo(1784.00, 0.005));
      expect(
        r2026.semiNet,
        closeTo(1774.00, 0.005),
        reason: '2 000 − 56 − 170 : la pension à 8,50 % coûte 10 € de plus',
      );
      expect(
        r2025.taux,
        r2026.taux,
        reason: 'même tarif fiscal des deux côtés',
      );
      expect(
        r2026.impot,
        isNot(equals(r2025.impot)),
        reason: 'mais pas le même impôt',
      );
    });

    test('NB3 — une case absente donne un motif, jamais un zéro', () {
      // Le piège serait de renvoyer 0 € d'impôt faute de taux. Le résultat
      // porte explicitement l'impossibilité.
      final r = CalculNonPeriodique().calculer(
        brut: 2000,
        cotisationsDeductibles: 216,
        classe: 100, // classe 1 : aucune case transcrite
        semiNetAnnuelOrdinaire: 36864,
        annee: 2025,
      );
      expect(r.abouti, isFalse);
      expect(r.impot, isNull);
      expect(r.taux, isNull);
      expect(r.motifIndisponible, isNotNull);
      expect(r.motifIndisponible, contains('non transcrite'));
      // Les étapes déjà franchies restent lisibles pour le diagnostic.
      expect(r.semiNet, closeTo(1784.00, 0.005));
      expect(r.baseArrondie, 1780.00);
    });

    test('NB4 — année inconnue : refus explicite', () {
      final r = CalculNonPeriodique().calculer(
        brut: 2000,
        cotisationsDeductibles: 216,
        classe: 200,
        semiNetAnnuelOrdinaire: 36864,
        annee: 2019,
      );
      expect(r.abouti, isFalse);
      expect(r.motifIndisponible, contains('2019'));
    });
  });

  group('NM. Oracles mensuels du même exemple ACD', () {
    // Le document donne aussi deux retenues mensuelles. Elles éprouvent le
    // barème périodique **déjà implémenté** contre une source officielle
    // fraîche — deux points de plus que les 1 327 de la campagne ACD.

    test('NM1 — rémunération ordinaire : semi-net 3 072,00 € → 71,50 €', () {
      // « la rémunération ordinaire mensuelle semi-nette s'élève à
      //   36.864 € / 12 = 3.072,00 € et la retenue d'impôt mensuelle
      //   s'élève en classe d'impôt 2 à 71,50 € »
      expect(36864.00 / 12, closeTo(3072.00, 0.005));
      expect(impotMensuel(3072.00, 200, 'bareme2025'), closeTo(71.50, 0.005));
    });

    test('NM2 — gratification échelonnée : semi-net 3 220,25 € → 87,60 €', () {
      // Second tableau du document : brut 3 666,67 €, cotisations 405,17 €,
      // FD 41,25 €, semi-net 3 220,25 €, arrondi 3 220,00 €, impôt 87,60 €.
      const brut = 3666.67;
      const cotisations = 405.17; // 0,25 % + 2,80 % + 8,00 %
      const fd = 41.25; // 495 / 12
      expect(brut - cotisations - fd, closeTo(3220.25, 0.005));
      expect(impotMensuel(3220.25, 200, 'bareme2025'), closeTo(87.60, 0.005));
    });

    test('NM3 — l\'écart entre les deux voies est bien celui de l\'ACD', () {
      // « a) versement unique : (12 × 71,50) + 186,90 = 1 044,90 €
      //   b) versement échelonné : 12 × 87,60 = 1 051,20 €
      //   différence : 6,30 € »
      //
      // Ce test vaut démonstration : additionner une gratification au brut
      // périodique **change le résultat**. La chaîne séparée n'est pas un
      // raffinement, c'est la règle.
      final versementUnique =
          12 * impotMensuel(3072.00, 200, 'bareme2025') + 186.90;
      final versementEchelonne = 12 * impotMensuel(3220.25, 200, 'bareme2025');

      expect(versementUnique, closeTo(1044.90, 0.005));
      expect(versementEchelonne, closeTo(1051.20, 0.005));
      expect(versementEchelonne - versementUnique, closeTo(6.30, 0.005));
    });
  });
}
