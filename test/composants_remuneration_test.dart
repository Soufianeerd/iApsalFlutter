import 'package:flutter_test/flutter_test.dart';
import 'package:iapsal_flutter/calculators/composants_remuneration.dart';

/// Oracles officiels CCSS — décomposition de la rémunération.
///
/// SOURCE : CCSS, « Declare wages »,
/// https://ccss.public.lu/en/employeurs/secteur-prive/remuneration.html
/// consultée le 11/08/2026. Statut : OFFICIAL_ADMINISTRATIVE_RULE.
///
/// La matrice est transcrite **case par case** depuis le tableau officiel, et
/// non déduite du projet Swift.
void main() {
  group('CM. Matrice CCSS — les 42 cases, une par une', () {
    // Le tableau officiel « Overview of elements to declare and contribution
    // bases » compte 5 lignes × 7 colonnes. On y ajoute la majoration des
    // heures supplémentaires, qui n'y figure pas parce qu'elle n'est pas
    // déclarée — d'où 6 × 7 = 42 cases.

    /// Attendu officiel, ligne par ligne, dans l'ordre du tableau :
    /// espèces, soins, mutualité, pension, accident, dépendance, santé trav.
    const attendu = <ComposantRemuneration, List<bool>>{
      // « Base wage | Yes | Yes | Yes | Yes | Yes | Yes | Yes »
      ComposantRemuneration.salaireBase: [
        true,
        true,
        true,
        true,
        true,
        true,
        true,
      ],

      // « Supplements/accessories payable monthly in cash |
      //   Yes | Yes | Yes | Yes | Yes | Yes | Yes »
      ComposantRemuneration.complementsMensuelsEspeces: [
        true,
        true,
        true,
        true,
        true,
        true,
        true,
      ],

      // « Payment for overtime hours, excluding surcharges on these hours |
      //   No | Yes | No | No | No | Yes | No »
      ComposantRemuneration.heuresSupplementaires: [
        false,
        true,
        false,
        false,
        false,
        true,
        false,
      ],

      // « Surcharges on overtime hours (40%) are not declared. »
      ComposantRemuneration.majorationHeuresSupplementaires: [
        false,
        false,
        false,
        false,
        false,
        false,
        false,
      ],

      // « Gratuities, financial participation, benefits in cash or in kind |
      //   No | Yes | No | Yes | Yes | Yes | Yes »
      ComposantRemuneration.gratificationsParticipationsAvantages: [
        false,
        true,
        false,
        true,
        true,
        true,
        true,
      ],

      // « Unemployment due to extreme weather/cyclical economic factors;
      //   short-time work | Yes | Yes | Yes | Yes | No | Yes | No »
      ComposantRemuneration.chomage: [
        true,
        true,
        true,
        true,
        false,
        true,
        false,
      ],
    };

    const ordre = <BrancheCotisation>[
      BrancheCotisation.maladieEspeces,
      BrancheCotisation.maladieSoins,
      BrancheCotisation.mutualite,
      BrancheCotisation.pension,
      BrancheCotisation.accident,
      BrancheCotisation.dependance,
      BrancheCotisation.santeTravail,
    ];

    test('CM1 — chaque case correspond au tableau du CCSS', () {
      var verifiees = 0;
      attendu.forEach((composant, ligne) {
        for (var i = 0; i < ordre.length; i++) {
          expect(
            MatriceAssiettesCcss.contribue(composant, ordre[i]),
            ligne[i],
            reason: '$composant × ${ordre[i]}',
          );
          verifiees++;
        }
      });
      expect(verifiees, 42, reason: '6 lignes × 7 branches');
    });

    test(
      'CM2 — la matrice couvre tous les composants et toutes les branches',
      () {
        // Ajouter un composant ou une branche sans le rattacher à la matrice
        // ferait échouer ce test au lieu de produire une assiette muette.
        for (final c in ComposantRemuneration.values) {
          expect(
            () => MatriceAssiettesCcss.branchesDe(c),
            returnsNormally,
            reason: '$c',
          );
        }
        expect(ordre.toSet(), BrancheCotisation.values.toSet());
        expect(attendu.keys.toSet(), ComposantRemuneration.values.toSet());
      },
    );

    test('CM3 — la majoration de 40 % n\'entre dans aucune assiette', () {
      // « Surcharges on overtime hours (40%) are not declared. »
      for (final b in BrancheCotisation.values) {
        expect(
          MatriceAssiettesCcss.contribue(
            ComposantRemuneration.majorationHeuresSupplementaires,
            b,
          ),
          isFalse,
          reason: '$b',
        );
      }
      expect(
        MatriceAssiettesCcss.branchesDe(
          ComposantRemuneration.majorationHeuresSupplementaires,
        ),
        isEmpty,
      );
    });

    test('CM4 — la dépendance reçoit tout ce qui est déclaré', () {
      // Seule colonne à ne porter que des « Yes » sur les cinq lignes
      // déclarées : le CCSS range la dépendance sur l'assiette des soins de
      // santé, elle-même la plus large.
      for (final c in ComposantRemuneration.values) {
        final declare =
            c != ComposantRemuneration.majorationHeuresSupplementaires;
        expect(
          MatriceAssiettesCcss.contribue(c, BrancheCotisation.dependance),
          declare,
          reason: '$c',
        );
        expect(
          MatriceAssiettesCcss.contribue(c, BrancheCotisation.maladieSoins),
          declare,
          reason: '$c',
        );
      }
    });
  });

  group('CR. Projection des composants dans les assiettes', () {
    test('CR1 — à brut total égal, les assiettes diffèrent', () {
      // Le cœur de l'étape 6 : un scalaire ne suffit pas. Trois salariés à
      // 3 000 € de brut versé, trois jeux d'assiettes différents.
      const toutEnBase = ComposantsRemuneration(salaireBase: 3000);
      const avecHeuresSup = ComposantsRemuneration(
        salaireBase: 2500,
        heuresSupplementaires: 500,
      );
      const avecGratification = ComposantsRemuneration(
        salaireBase: 2500,
        gratificationsParticipationsAvantages: 500,
      );

      for (final c in [toutEnBase, avecHeuresSup, avecGratification]) {
        expect(c.totalVerse, 3000, reason: 'même brut versé');
      }

      // Maladie espèces : les heures sup et les gratifications en sortent.
      expect(toutEnBase.assietteBrute(BrancheCotisation.maladieEspeces), 3000);
      expect(
        avecHeuresSup.assietteBrute(BrancheCotisation.maladieEspeces),
        2500,
      );
      expect(
        avecGratification.assietteBrute(BrancheCotisation.maladieEspeces),
        2500,
      );

      // Pension : les heures sup en sortent, les gratifications y restent.
      expect(toutEnBase.assietteBrute(BrancheCotisation.pension), 3000);
      expect(avecHeuresSup.assietteBrute(BrancheCotisation.pension), 2500);
      expect(avecGratification.assietteBrute(BrancheCotisation.pension), 3000);

      // Soins et dépendance : tout y entre.
      for (final c in [toutEnBase, avecHeuresSup, avecGratification]) {
        expect(c.assietteBrute(BrancheCotisation.maladieSoins), 3000);
        expect(c.assietteBrute(BrancheCotisation.dependance), 3000);
      }

      // Mutualité : ni heures sup ni gratifications.
      expect(toutEnBase.assietteBrute(BrancheCotisation.mutualite), 3000);
      expect(avecHeuresSup.assietteBrute(BrancheCotisation.mutualite), 2500);
      expect(
        avecGratification.assietteBrute(BrancheCotisation.mutualite),
        2500,
      );
    });

    test('CR2 — la majoration est versée mais ne cotise nulle part', () {
      const c = ComposantsRemuneration(
        salaireBase: 2000,
        heuresSupplementaires: 200,
        majorationHeuresSupplementaires: 80, // 40 % de 200
      );
      expect(c.totalVerse, 2280, reason: 'le salarié reçoit bien 2 280 €');

      expect(
        c.assietteBrute(BrancheCotisation.maladieSoins),
        2200,
        reason: 'heures sup incluses, majoration exclue',
      );
      expect(c.assietteBrute(BrancheCotisation.dependance), 2200);
      expect(
        c.assietteBrute(BrancheCotisation.pension),
        2000,
        reason: 'ni heures sup ni majoration',
      );
      expect(c.assietteBrute(BrancheCotisation.maladieEspeces), 2000);
      expect(c.assietteBrute(BrancheCotisation.accident), 2000);
    });

    test('CR3 — le chômage sort de l\'accident et de la santé au travail', () {
      const c = ComposantsRemuneration(salaireBase: 1800, chomage: 400);
      expect(c.assietteBrute(BrancheCotisation.accident), 1800);
      expect(c.assietteBrute(BrancheCotisation.santeTravail), 1800);
      expect(c.assietteBrute(BrancheCotisation.maladieEspeces), 2200);
      expect(c.assietteBrute(BrancheCotisation.pension), 2200);
      expect(c.assietteBrute(BrancheCotisation.mutualite), 2200);
    });

    test('CR4 — reconstitution depuis le modèle historique', () {
      final c = ComposantsRemuneration.depuisModeleHistorique(
        brut: 3000,
        avantageNature: 500,
      );
      expect(c.salaireBase, 3000);
      expect(c.gratificationsParticipationsAvantages, 500);
      expect(c.totalVerse, 3500);

      // L'avantage en nature suit la ligne « gratifications » : il sort de
      // l'assiette « maladie espèces » — ce que le moteur faisait déjà — ET
      // de l'assiette « mutualité » — ce qu'il ne faisait pas.
      expect(c.assietteBrute(BrancheCotisation.maladieEspeces), 3000);
      expect(
        c.assietteBrute(BrancheCotisation.mutualite),
        3000,
        reason:
            'écart avec le moteur historique, voir '
            'docs/legacy-compatibility.md',
      );
      expect(c.assietteBrute(BrancheCotisation.maladieSoins), 3500);
      expect(c.assietteBrute(BrancheCotisation.pension), 3500);
      expect(c.assietteBrute(BrancheCotisation.accident), 3500);
      expect(c.assietteBrute(BrancheCotisation.dependance), 3500);
      expect(c.assietteBrute(BrancheCotisation.santeTravail), 3500);
    });

    test('CR5 — cas dégénérés', () {
      const vide = ComposantsRemuneration();
      expect(vide.totalVerse, 0);
      for (final b in BrancheCotisation.values) {
        expect(vide.assietteBrute(b), 0, reason: '$b');
      }

      // Les sept assiettes sont toujours produites, même nulles.
      expect(vide.assiettesBrutes.length, 7);
      expect(
        vide.assiettesBrutes.keys.toSet(),
        BrancheCotisation.values.toSet(),
      );
    });

    test('CR6 — aucune assiette ne dépasse le total versé', () {
      const c = ComposantsRemuneration(
        salaireBase: 2000,
        complementsMensuelsEspeces: 300,
        heuresSupplementaires: 150,
        majorationHeuresSupplementaires: 60,
        gratificationsParticipationsAvantages: 400,
        chomage: 90,
      );
      for (final b in BrancheCotisation.values) {
        expect(
          c.assietteBrute(b),
          lessThanOrEqualTo(c.totalVerse),
          reason: '$b',
        );
        expect(c.assietteBrute(b), greaterThanOrEqualTo(0), reason: '$b');
      }
      // La majoration n'entre nulle part : aucune assiette n'atteint le total.
      for (final b in BrancheCotisation.values) {
        expect(c.assietteBrute(b), lessThan(c.totalVerse), reason: '$b');
      }
    });

    test('CR7 — copyWith ne touche que le champ visé', () {
      const c = ComposantsRemuneration(salaireBase: 1000);
      final d = c.copyWith(heuresSupplementaires: 100);
      expect(d.salaireBase, 1000);
      expect(d.heuresSupplementaires, 100);
      expect(c.heuresSupplementaires, 0, reason: 'l\'original est immuable');
    });
  });
}
