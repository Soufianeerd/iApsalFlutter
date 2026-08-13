import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:iapsal_flutter/calculators/cls_maths.dart';
import 'package:iapsal_flutter/calculators/fiche_retenue.dart';

/// Absence de fiche de retenue — règle des 33 %.
///
/// SOURCE : ACD, « Pourquoi avoir besoin d'une fiche de retenue d'impôt »,
/// page mise à jour le 13/11/2025. Statut : `OFFICIAL_ADMINISTRATIVE_RULE`
/// sur le principe **et** sur la formule.
void main() {
  final calc = RetenueSansFiche();
  final maths = ClsMaths();

  ResultatSansFiche r(double semiNet) =>
      calc.calculer(semiNet: semiNet, baremeFiscal: 'bareme2025');

  group('NF. Retenue sans fiche de retenue valide', () {
    test('NF01 — au-delà du point de bascule, le barème l\'emporte', () {
      final x = r(20000);
      expect(x.retenueBareme, greaterThan(x.minimum33));
      expect(x.plancherApplique, isFalse);
      expect(
        x.retenue,
        closeTo(x.retenueBareme, 0.051),
        reason: 'à l\'arrondi au dixième près',
      );
    });

    test('NF02 — sur la plage courante, le plancher de 33 % l\'emporte', () {
      // Résultat frappant : sur toute la plage des salaires ordinaires, ce
      // n'est pas le barème qui s'applique mais le plancher. Le « minimum »
      // est en réalité la règle dominante.
      for (final s in [1000.0, 2000.0, 3000.0, 5000.0, 8000.0, 12000.0]) {
        final x = r(s);
        expect(x.plancherApplique, isTrue, reason: 'semi-net $s');
        expect(
          x.retenue,
          closeTo(maths.planchierDixCentimes(s * 0.33), 0.005),
          reason: 'semi-net $s',
        );
      }
    });

    test('NF03 — le point de bascule se situe vers 12 575 €', () {
      // En dessous, les 33 % ; au-dessus, le barème.
      expect(r(12574.00).plancherApplique, isTrue);
      expect(r(12575.00).plancherApplique, isFalse);
    });

    test('NF04 — autour de la bascule, le maximum reste correct', () {
      // Le barème est une fonction en **escalier** — il ne bouge que tous
      // les 5 € — tandis que les 33 % sont continus. La bascule n'est donc
      // pas franche : juste après 12 575 €, les 33 % repassent devant.
      //
      // Ce test verrouille le fait que le moteur prend bien le maximum à
      // chaque point, et non une bascule décidée une fois pour toutes.
      for (final s in [12574.00, 12574.99, 12575.00, 12575.01, 12576.00]) {
        final x = r(s);
        final attendu = maths.planchierDixCentimes(
          max(x.retenueBareme, x.minimum33),
        );
        expect(x.retenue, closeTo(attendu, 0.005), reason: 'semi-net $s');
      }
      expect(
        r(12576.00).plancherApplique,
        isTrue,
        reason: 'les 33 % repassent devant : le barème n\'a pas bougé',
      );
    });

    test('NF05 — floor5 pour le barème, semi-net BRUT pour les 33 %', () {
      // Le point que la source impose de distinguer. Le RGD rattache le
      // multiple inférieur de 5 € à la base du **barème** ; l'ACD définit le
      // plancher comme « 33 % de la rémunération semi-nette », sans arrondi
      // préalable.
      final x = r(3004.99);
      expect(x.baseBareme, 3000.0, reason: 'le barème travaille sur 3 000 €');
      expect(
        x.minimum33,
        closeTo(3004.99 * 0.33, 0.0001),
        reason: 'les 33 % portent sur 3 004,99 €',
      );
      expect(x.minimum33, closeTo(991.6467, 0.0001));

      // Appliquer les 33 % à la base arrondie donnerait 990,00 € : 1,65 € de
      // moins. L'écart n'est pas anecdotique.
      expect(x.minimum33 - 3000.0 * 0.33, closeTo(1.6467, 0.0001));
    });

    test('NF06 — la retenue finale est un multiple de 0,10 €', () {
      for (final s in [1000.0, 3002.47, 12575.01, 20004.99]) {
        final v = r(s).retenue;
        expect(
          (v * 10 - (v * 10).roundToDouble()).abs(),
          lessThan(1e-6),
          reason: 'semi-net $s → $v',
        );
      }
    });

    test('NF07 — l\'ordre du plancher à 0,10 € est SANS EFFET', () {
      // La question restait ouverte : arrondir avant ou après le `max` ?
      // Elle se dissout, et pas par mesure : `planchierDixCentimes` est
      // monotone croissante, et pour toute fonction monotone
      // `f(max(a, b)) = max(f(a), f(b))` — le maximum vaut a ou b, et son
      // image est la plus grande des deux images.
      //
      // Aucun mode alternatif n'est donc nécessaire.
      final alea = Random(11);
      for (var i = 0; i < 20000; i++) {
        final a = alea.nextDouble() * 3000;
        final b = alea.nextDouble() * 3000;
        expect(
          maths.planchierDixCentimes(max(a, b)),
          max(maths.planchierDixCentimes(a), maths.planchierDixCentimes(b)),
          reason: 'a=$a b=$b',
        );
      }
      // Cas adverses : deux valeurs dans le même dixième de centime.
      for (var k = 0; k < 2000; k++) {
        final a = k / 1000.0;
        for (final d in [0.0, 1e-9, 0.0001, 0.05, 0.1]) {
          expect(
            maths.planchierDixCentimes(max(a, a + d)),
            max(
              maths.planchierDixCentimes(a),
              maths.planchierDixCentimes(a + d),
            ),
          );
        }
      }
    });

    test('NF08 — cas dégénérés', () {
      expect(r(0).retenue, 0);
      expect(r(0).minimum33, 0);
      expect(r(-100).minimum33, 0, reason: 'aucun plancher négatif');
      expect(r(-100).retenue, greaterThanOrEqualTo(0));
    });
  });

  group('AB. Abattements fiscaux — chacun nommé, aucun dispersé', () {
    test('AB1 — le total est la somme des composantes nommées', () {
      const a = AbattementsFiscaux(
        deductionsFiche: 41.25,
        exemptions: 10.00,
        autresAbattementsFiche: 5.00,
      );
      expect(a.total, closeTo(56.25, 0.005));
      expect(a.detail.length, 4);
      expect(a.detail.values.reduce((x, y) => x + y), closeTo(a.total, 0.005));
    });

    test('AB2 — un seul point d\'entrée réduit le revenu imposable', () {
      const a = AbattementsFiscaux(deductionsFiche: 100, amvpMensuel: 750);
      expect(a.appliquerA(3000), closeTo(2150, 0.005));
      expect(a.appliquerA(500), 0, reason: 'jamais de base négative');
    });

    test('AB3 — les quatre modes de fiche sont distincts', () {
      expect(ModeFicheRetenue.values.length, 4);
      expect(ModeFicheRetenue.values, contains(ModeFicheRetenue.sansFiche));
    });
  });

  group('AMVP. Abattement de maintien dans la vie professionnelle', () {
    // SOURCE : loi du 19/12/2025, Mémorial A n° 623, article 129g L.I.R. ;
    // newsletter ACD du 25/02/2026 — « un maximum de 9 000 euros par an et
    // de 750 euros par mois », « à partir de l'année d'imposition 2026 ».
    // Statut : LEGAL_CONFIRMED.

    const fiche750 = AbattementMaintienVieProfessionnelle(
      montantJournalier: 30.00,
      montantMensuel: 750.00,
    );

    test('AMVP01 — avant 2026, l\'abattement n\'existe pas', () {
      expect(fiche750.abattementMensuelPour(2025), 0);
      expect(fiche750.abattementMensuelPour(2024), 0);
      expect(AbattementMaintienVieProfessionnelle.premiereAnnee, 2026);
    });

    test('AMVP02 — fiche 2026 sans AMVP : aucun abattement', () {
      const absent = AbattementMaintienVieProfessionnelle.absent;
      expect(absent.estRenseigne, isFalse);
      expect(absent.abattementMensuelPour(2026), 0);

      final a = AbattementsFiscaux.depuisFiche(annee: 2026, amvp: absent);
      expect(a.amvpMensuel, 0);
      expect(a.total, 0);
    });

    test('AMVP03 — 750 €/mois réduit la base imposable d\'autant', () {
      expect(fiche750.abattementMensuelPour(2026), 750.00);
      final a = AbattementsFiscaux.depuisFiche(annee: 2026, amvp: fiche750);
      expect(a.amvpMensuel, 750.00);
      expect(a.appliquerA(3000), closeTo(2250.00, 0.005));
    });

    test('AMVP04 — les plafonds publiés sont vérifiés, pas rabotés', () {
      // Une fiche dépassant le plafond n'est pas corrigée en silence : le
      // moteur refuse de l'appliquer. Raboter une instruction de
      // l'administration serait pire que de la refuser.
      const trop = AbattementMaintienVieProfessionnelle(montantMensuel: 800);
      expect(trop.respectePlafonds, isFalse);
      expect(
        trop.abattementMensuelPour(2026),
        0,
        reason: 'refus, et non écrêtement à 750',
      );

      const limite = AbattementMaintienVieProfessionnelle(montantMensuel: 750);
      expect(limite.respectePlafonds, isTrue);
      expect(limite.abattementMensuelPour(2026), 750.00);

      const tropAnnuel = AbattementMaintienVieProfessionnelle(
        montantAnnuel: 9001,
      );
      expect(tropAnnuel.respectePlafonds, isFalse);
      const limiteAnnuelle = AbattementMaintienVieProfessionnelle(
        montantAnnuel: 9000,
      );
      expect(limiteAnnuelle.respectePlafonds, isTrue);

      expect(AbattementMaintienVieProfessionnelle.maximumMensuel, 750.00);
      expect(AbattementMaintienVieProfessionnelle.maximumAnnuel, 9000.00);
    });

    test('AMVP05 — montant négatif rejeté', () {
      const negatif = AbattementMaintienVieProfessionnelle(montantMensuel: -1);
      expect(negatif.respectePlafonds, isFalse);
      expect(negatif.abattementMensuelPour(2026), 0);
    });

    test(
      'AMVP06 — le montant journalier est représenté sans être confondu',
      () {
        // L'exemple officiel FPE porte 30,00 €/jour et 750,00 €/mois. Les deux
        // coexistent sur la fiche ; seul le mensuel sert au calcul mensuel.
        expect(fiche750.montantJournalier, 30.00);
        expect(fiche750.montantMensuel, 750.00);
        expect(
          fiche750.abattementMensuelPour(2026),
          750.00,
          reason: 'le journalier ne se cumule pas au mensuel',
        );
      },
    );

    test('AMVP07 — l\'AMVP n\'entre dans aucun total social', () {
      // C'est un abattement de **revenu imposable**. La structure elle-même
      // interdit toute confusion : `AbattementsFiscaux` n'est jamais
      // consultée par la construction des assiettes CCSS.
      final a = AbattementsFiscaux.depuisFiche(annee: 2026, amvp: fiche750);
      expect(a.detail['AMVP'], 750.00);
      expect(
        a.detail.keys.length,
        4,
        reason: 'quatre composantes fiscales, aucune sociale',
      );
    });

    test('AMVP08 — même brut, AMVP 0 contre 750 : seule la base bouge', () {
      final sans = AbattementsFiscaux.depuisFiche(
        annee: 2026,
        amvp: AbattementMaintienVieProfessionnelle.absent,
      );
      final avec = AbattementsFiscaux.depuisFiche(annee: 2026, amvp: fiche750);

      const semiNet = 3000.0;
      expect(sans.appliquerA(semiNet), closeTo(3000.00, 0.005));
      expect(avec.appliquerA(semiNet), closeTo(2250.00, 0.005));
      expect(
        sans.appliquerA(semiNet) - avec.appliquerA(semiNet),
        closeTo(750.00, 0.005),
      );
    });

    test(
      'AMVP09 — il se cumule avec les autres abattements, sans les noyer',
      () {
        final a = AbattementsFiscaux.depuisFiche(
          annee: 2026,
          deductionsFiche: 41.25,
          exemptions: 10.00,
          amvp: fiche750,
        );
        expect(a.total, closeTo(801.25, 0.005));
        expect(a.detail['déductions de la fiche'], 41.25);
        expect(a.detail['exemptions'], 10.00);
        expect(a.detail['AMVP'], 750.00);
      },
    );

    test('AMVP10 — l\'abattement ne peut pas rendre la base négative', () {
      final a = AbattementsFiscaux.depuisFiche(annee: 2026, amvp: fiche750);
      expect(a.appliquerA(700), 0);
      expect(a.appliquerA(0), 0);
    });
  });
}
