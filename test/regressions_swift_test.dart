import 'package:flutter_test/flutter_test.dart';
import 'package:iapsal_flutter/calculators/calcul_salaire.dart';
import 'package:iapsal_flutter/calculators/cls_maths.dart';
import 'package:iapsal_flutter/calculators/parametres_paie.dart';
import 'package:iapsal_flutter/models/salaire.dart';

/// Défauts de l'application iOS, corrigés et verrouillés.
///
/// Ces tests ne mesurent pas une conformité réglementaire — d'autres fichiers
/// s'en chargent. Ils empêchent la **réintroduction** de trois défauts précis
/// relevés dans `CalculSalaire.swift`, que l'on pourrait recréer sans le
/// vouloir en cherchant à « retrouver les chiffres d'Apsal ».
///
/// La règle qui gouverne ce fichier : **un écart avec l'application iOS n'est
/// pas une régression.** Quand la source officielle et l'application publiée
/// se contredisent, c'est la source qui gagne, et l'écart devient un test.
Salaire creer({
  required DateTime date,
  double brut = 3000,
  int mutualite = 1,
  double bonusMalus = 1.00,
  bool santeTravail = true,
  bool nouvelAffilie = false,
}) {
  final s = Salaire();
  s.datePaie = date;
  s.iAnnee = date.year;
  s.iMois = date.month;
  s.dBrut = brut;
  s.dHMC = 173;
  s.iclasse = 100;
  s.iMutualite = mutualite;
  s.nouvelAffilieMutualite = nouvelAffilie;
  s.facteurBonusMalus = bonusMalus;
  s.santeAuTravailApplicable = santeTravail;
  s.bCalculCI = true;
  return s;
}

/// Oracle d'une cotisation en arithmétique entière : centimes d'assiette,
/// taux exprimé en fraction `num / den`. Aucun `double` ne participe à la
/// décision du dernier centime.
double cotisationExacte(int assietteCents, int num, int den) {
  final int milliemes = (assietteCents * num * 10) ~/ den;
  return ((milliemes + 5) ~/ 10) / 100;
}

void main() {
  final moteur = CalculSalaire();
  final juin2026 = DateTime(2026, 6, 1);

  // Taux publiés par le CCSS pour 2026, en fractions exactes.
  const mutualiteCcss = <int, List<int>>{
    1: [23, 10000], // 0,23 %
    2: [95, 10000], // 0,95 %
    3: [156, 10000], // 1,56 %
    4: [266, 10000], // 2,66 %
  };

  // ── MUTU_REG : chaque classe paie son propre taux ─────────────────
  //
  // DÉFAUT SWIFT. `Salaire.swift` déclare `iMutualite = 1` et
  // `Brut_Net.swift` y écrit 1 à 4 — la variable est donc à base 1. Mais
  // `CalculSalaire.swift` écrit `switch (voSalaire.iMutualite + 1)`.
  // Chaque classe lit le taux de la suivante, et la classe 4 tombe dans
  // `default` en laissant `txMutu` à zéro.
  group('MUTU_REG — sélection de la classe de mutualité', () {
    for (final classe in [1, 2, 3, 4]) {
      final f = mutualiteCcss[classe]!;

      test('MUTU_REG_0$classe — classe $classe paie le taux de la classe '
          '$classe', () {
        final s = creer(date: juin2026, brut: 3000, mutualite: classe);
        moteur.calculBrutNet(s);

        expect(
          s.dCotisMutuPatr,
          closeTo(cotisationExacte(300000, f[0], f[1]), 0.0005),
          reason: 'classe $classe : ${f[0] / 100} % sur 3 000 €',
        );
        expect((s.tauxMutualiteApplique * 10000).round(), f[0]);
      });
    }

    test('MUTU_REG_05 — une classe hors barème est refusée, jamais ramenée '
        'à zéro', () {
      // Le danger n'est pas l'erreur : c'est le silence. Un taux nul
      // passerait inaperçu sur une fiche, alors qu'il fausse le coût
      // employeur de plusieurs dizaines d'euros.
      for (final invalide in [0, 5, -1, 99]) {
        final s = creer(date: juin2026, mutualite: invalide);
        final ok = moteur.calculBrutNet(s);

        expect(ok, isFalse, reason: 'classe $invalide acceptée');
        expect(
          s.avertissements.join(' '),
          contains('mutualité'),
          reason: 'classe $invalide : le refus doit être explicite',
        );
      }
    });

    test('MUTU_REG_06 — le nouvel affilié cotise en classe 2', () {
      // Art. 6 des statuts de la Mutualité des employeurs.
      final s = creer(
        date: juin2026,
        brut: 3000,
        mutualite: 1,
        nouvelAffilie: true,
      );
      moteur.calculBrutNet(s);
      final f = mutualiteCcss[2]!;
      expect(
        s.dCotisMutuPatr,
        closeTo(cotisationExacte(300000, f[0], f[1]), 0.0005),
      );
    });
  });

  // ── LEGACY_SWIFT_MUTUALITY_OFFSET ─────────────────────────────────
  group('LEGACY_SWIFT_MUTUALITY_OFFSET — décalage iOS, non reproduit', () {
    /// Ce qu'aurait produit `switch (iMutualite + 1)` : chaque classe lit la
    /// suivante, et la classe 4 ne lit rien.
    double? tauxSwift(ParametresPaie p, int classeChoisie) =>
        p.tauxMutualite(classeChoisie + 1); // null pour la classe 4

    test('LEGACY_01 — les classes 1 à 3 diffèrent du taux iOS', () {
      final p = ReferentielParametres.pourDate(juin2026)!;
      for (final classe in [1, 2, 3]) {
        final s = creer(date: juin2026, brut: 3000, mutualite: classe);
        moteur.calculBrutNet(s);

        final double decale = tauxSwift(p, classe)!;
        expect(
          s.tauxMutualiteApplique,
          isNot(closeTo(decale, 1e-9)),
          reason: 'classe $classe : le moteur applique le taux décalé',
        );
        expect(
          s.tauxMutualiteApplique,
          closeTo(p.tauxMutualite(classe)!, 1e-12),
        );
      }
    });

    test(
      'LEGACY_02 — la classe 4 cotise réellement, elle ne tombe pas à 0',
      () {
        // Dans l'iOS, `iMutualite + 1 == 5` n'a pas de `case` : `txMutu` reste
        // à sa valeur d'initialisation, zéro. L'employeur le plus lourdement
        // taxé ne paie rien.
        final p = ReferentielParametres.pourDate(juin2026)!;
        expect(tauxSwift(p, 4), isNull, reason: 'reproduction du trou iOS');

        final s = creer(date: juin2026, brut: 3000, mutualite: 4);
        moteur.calculBrutNet(s);

        expect(s.dCotisMutuPatr, greaterThan(0));
        expect(
          s.dCotisMutuPatr,
          closeTo(cotisationExacte(300000, 266, 10000), 0.0005),
        );
      },
    );

    test('LEGACY_03 — écart chiffré sur le cas 3 000 € de juin 2026', () {
      // Le cas relevé sur l'application : elle facture 28,50 € de mutualité
      // (0,95 %, classe 2) là où la classe 1 en doit 6,90 € (0,23 %).
      final s = creer(date: juin2026, brut: 3000, mutualite: 1);
      moteur.calculBrutNet(s);
      expect(s.dCotisMutuPatr, closeTo(6.90, 0.005));
      expect(s.dCotisMutuPatr, isNot(closeTo(28.50, 0.01)));
    });
  });

  // ── ACC_BONUS : le facteur bonus-malus traverse le calcul ─────────
  //
  // DÉFAUT SWIFT. `Brut_Net.swift` renseigne `loSalaire.iBonus`, et
  // `CalculSalaire.swift` ne lit jamais cette variable. Le menu « Bonus » de
  // l'écran iOS est décoratif.
  //
  // Note du CCSS sous la table des taux : « Le taux de cotisation unique est
  // multiplié par un facteur bonus-malus déterminé et renseigné par
  // l'Association d'assurance accident. »
  group('ACC_BONUS — facteur bonus-malus réellement appliqué', () {
    // base 0,65 % en 2026 ; taux effectif en dix-millièmes de pourcent
    const attendus = <String, List<num>>{
      'ACC_BONUS_085': [0.85, 5525], // 0,5525 %
      'ACC_BONUS_100': [1.00, 6500], // 0,6500 %
      'ACC_BONUS_110': [1.10, 7150], // 0,7150 %
      'ACC_BONUS_130': [1.30, 8450], // 0,8450 %
      'ACC_BONUS_150': [1.50, 9750], // 0,9750 %
    };

    attendus.forEach((id, v) {
      final double facteur = v[0].toDouble();
      final int dixMillioniemes = v[1].toInt();

      test('$id — taux effectif ${dixMillioniemes / 10000} %', () {
        final p = ReferentielParametres.pourDate(juin2026)!;
        expect((p.tauxAccident(facteur) * 1000000).round(), dixMillioniemes);

        final s = creer(date: juin2026, brut: 3000, bonusMalus: facteur);
        moteur.calculBrutNet(s);

        // 3 000 € × taux, en arithmétique entière : 300 000 cents × n / 1e6.
        expect(
          s.dCotisASACPatr,
          closeTo(cotisationExacte(300000, dixMillioniemes, 1000000), 0.0005),
        );
      });
    });

    test('ACC_BONUS_DISTINCTS — les cinq facteurs donnent cinq montants', () {
      final montants = <double>{};
      for (final f in FacteurBonusMalus.valeurs) {
        final s = creer(date: juin2026, brut: 3000, bonusMalus: f);
        moteur.calculBrutNet(s);
        montants.add(s.dCotisASACPatr);
      }
      expect(
        montants.length,
        5,
        reason: 'un facteur est ignoré : c\'est le défaut iOS',
      );
    });

    test('ACC_BONUS_PRECISION — 0,5525 % n\'est pas arrondi à 0,55 % avant '
        'le calcul', () {
      // Sur 3 000 €, l'écart entre les deux lectures est de 8 centimes par
      // mois. Arrondir le taux avant de multiplier introduirait cette erreur
      // sur chaque fiche.
      final s = creer(date: juin2026, brut: 3000, bonusMalus: 0.85);
      moteur.calculBrutNet(s);
      expect(s.dCotisASACPatr, closeTo(16.58, 0.005));
      expect(
        s.dCotisASACPatr,
        isNot(closeTo(16.50, 0.005)),
        reason: 'un taux arrondi à 0,55 % donnerait 16,50 €',
      );
    });
  });

  // ── SAT : santé au travail ────────────────────────────────────────
  //
  // DÉFAUT SWIFT. `let SAT: Double = 0.0011` est une constante, hors du
  // `switch` par millésime : le taux de 0,11 % en vigueur jusqu'en 2019
  // s'applique encore en 2026. L'écran, lui, affiche 0,14.
  group('SAT — santé au travail', () {
    test('SAT_2026 — 0,14 %, et non les 0,11 % figés du Swift', () {
      final s = creer(date: juin2026, brut: 3000, santeTravail: true);
      moteur.calculBrutNet(s);
      expect(
        s.dCotisSATPatr,
        closeTo(cotisationExacte(300000, 14, 10000), 0.0005),
      );
      expect(s.dCotisSATPatr, closeTo(4.20, 0.005));
      expect(
        s.dCotisSATPatr,
        isNot(closeTo(3.30, 0.005)),
        reason: '3,30 € correspond à 0,11 %',
      );
    });

    test('SAT_NON_ASSUJETTI — l\'employeur non assujetti ne paie rien', () {
      final s = creer(date: juin2026, brut: 3000, santeTravail: false);
      moteur.calculBrutNet(s);
      expect(s.dCotisSATPatr, 0);
    });
  });

  // ── UI_RATE == ENGINE_RATE ────────────────────────────────────────
  //
  // Le défaut de fond du Swift n'est pas d'avoir un mauvais taux : c'est
  // d'en **afficher un et d'en appliquer un autre**. Ce groupe interdit
  // structurellement cette situation.
  group('UI_RATE — le taux affiché est le taux appliqué', () {
    final maths = ClsMaths();

    test('UI_RATE_01 — chaque ligne se recalcule depuis son assiette et son '
        'taux', () {
      for (final classe in [1, 2, 3, 4]) {
        for (final bonus in FacteurBonusMalus.valeurs) {
          final s = creer(
            date: juin2026,
            brut: 3456.78,
            mutualite: classe,
            bonusMalus: bonus,
          );
          moteur.calculBrutNet(s);

          // Les dix lignes, sans exception — y compris la dépendance, dont
          // l'abattement est déjà incorporé à l'assiette publiée.
          expect(s.lignes.length, 10);
          for (final l in s.lignes) {
            expect(
              l.montant,
              closeTo(maths.montantCotisation(l.assiette, l.taux), 0.0005),
              reason:
                  'classe $classe, bonus $bonus — « ${l.libelle} » : '
                  'affiché ${l.montant}, recalculé depuis le taux affiché '
                  '${maths.montantCotisation(l.assiette, l.taux)}',
            );
          }
        }
      }
    });

    test('UI_RATE_02 — la ligne accident porte le taux effectif, bonus '
        'compris', () {
      final s = creer(date: juin2026, brut: 3000, bonusMalus: 0.85);
      moteur.calculBrutNet(s);
      final ligne = s.lignes.firstWhere(
        (l) => l.libelle.contains('Assurance accident'),
      );
      expect(
        (ligne.taux * 1000000).round(),
        5525,
        reason: 'la ligne doit montrer 0,5525 %, pas la base 0,65 %',
      );
    });

    test('UI_RATE_03 — la ligne mutualité nomme la classe réellement '
        'appliquée', () {
      for (final classe in [1, 2, 3, 4]) {
        final s = creer(date: juin2026, brut: 3000, mutualite: classe);
        moteur.calculBrutNet(s);
        final ligne = s.lignes.firstWhere(
          (l) => l.libelle.startsWith('Mutualité'),
        );
        expect(ligne.libelle, contains('classe $classe'));
        expect(ligne.taux, closeTo(s.tauxMutualiteApplique, 1e-12));
      }
    });
  });
  // ── DEP_150H : seuil de l'abattement dépendance ───────────────────
  //
  // DÉFAUT SWIFT. `CalculSalaire.swift` prorate systématiquement :
  // `dDeducDep = dDeducDep * dHMC / 173`. Le CCSS ne prévoit la
  // proratisation que **si les heures déclarées sont inférieures à 150**.
  // À 150 heures et au-delà, l'abattement est intégral.
  //
  // L'écart joue contre le salarié : à 160 heures, l'iOS ampute l'abattement
  // de 7 %, donc majore l'assiette de dépendance, donc la cotisation.
  group('DEP_150H — seuil de l\'abattement dépendance', () {
    // 3 000 € en juin 2026 : abattement complet 692,83 €.
    //   base = 3 000 − 692,83 = 2 307,17 → × 1,40 % = 32,30 €
    const double cotisationAbattementComplet = 32.30;

    for (final h in [150.0, 160.0, 172.0, 173.0]) {
      test('DEP_150H_${h.toInt()} — ${h.toInt()} h : abattement intégral', () {
        final s = creer(date: juin2026, brut: 3000)..dHMC = h;
        moteur.calculBrutNet(s);
        expect(
          s.dCotisDep,
          closeTo(cotisationAbattementComplet, 0.005),
          reason: 'à $h h l\'abattement ne doit pas être proratisé',
        );
      });
    }

    test('DEP_150H_149 — 149 h : abattement proratisé', () {
      // 692,83 × 149 / 173 = 596,7147… → 596,71
      // base = 3 000 − 596,71 = 2 403,29 → × 1,40 % = 33,65 €
      final s = creer(date: juin2026, brut: 3000)..dHMC = 149;
      moteur.calculBrutNet(s);
      expect(s.dCotisDep, closeTo(33.65, 0.005));
      expect(
        s.dCotisDep,
        greaterThan(cotisationAbattementComplet),
        reason: 'un abattement réduit augmente la cotisation',
      );
    });

    test(
      'DEP_150H_FRONTIERE — 149 h et 150 h ne donnent pas le même montant',
      () {
        final a = creer(date: juin2026, brut: 3000)..dHMC = 149;
        final b = creer(date: juin2026, brut: 3000)..dHMC = 150;
        moteur.calculBrutNet(a);
        moteur.calculBrutNet(b);
        expect(
          a.dCotisDep,
          isNot(closeTo(b.dCotisDep, 0.005)),
          reason: 'le seuil de 150 h doit être franc',
        );
      },
    );

    test('DEP_150H_LEGACY — le prorata systématique du Swift est écarté', () {
      // Ce que l'iOS calculerait à 160 h : 692,83 × 160 / 173 = 640,77
      //   base = 2 359,23 → × 1,40 % = 33,03 €
      final s = creer(date: juin2026, brut: 3000)..dHMC = 160;
      moteur.calculBrutNet(s);
      expect(
        s.dCotisDep,
        isNot(closeTo(33.03, 0.005)),
        reason: 'valeur produite par le prorata systématique',
      );
      expect(s.dCotisDep, closeTo(cotisationAbattementComplet, 0.005));
    });
  });

  // ── EMPLOYER_SEPARATION ───────────────────────────────────────────
  //
  // DÉFAUT SWIFT. `Salaire.PartsPtronales()` additionne `dCotisCMS`,
  // `dCotisCME` et `dCotisCMP` — les champs **salariés** — aux lignes
  // patronales, et `dCotisSecuPatr` reste à zéro. Les deux côtés partagent
  // donc les mêmes objets. Tant que les taux coïncident le total est juste ;
  // le jour où ils divergent, la structure ne peut plus l'exprimer.
  group('EMPLOYER_SEPARATION — parts salariale et patronale distinctes', () {
    test(
      'EMP_SEP_01 — modifier une part salariale ne touche pas le patronal',
      () {
        final s = creer(date: juin2026, brut: 3000);
        moteur.calculBrutNet(s);
        final double patronalAvant = s.cotisationsPatronales();

        s.dCotisCMS = 999;
        expect(
          s.cotisationsPatronales(),
          closeTo(patronalAvant, 0.0005),
          reason: 'les deux totaux partagent un champ',
        );
      },
    );

    test('EMP_SEP_02 — et réciproquement', () {
      final s = creer(date: juin2026, brut: 3000);
      moteur.calculBrutNet(s);
      final double salarialAvant = s.partsTrav();

      s.dCotisPensionPatr = 999;
      expect(s.partsTrav(), closeTo(salarialAvant, 0.0005));
    });

    test('EMP_SEP_03 — montants égaux, champs distincts', () {
      // En 2026 les taux maladie et pension sont symétriques : les montants
      // coïncident. Ce n'est pas une raison pour partager les objets.
      final s = creer(date: juin2026, brut: 3000);
      moteur.calculBrutNet(s);
      expect(s.dCotisCMS, closeTo(s.dCotisSoinsPatr, 0.0005));
      expect(s.dCotisCMP, closeTo(s.dCotisPensionPatr, 0.0005));

      s.dCotisSoinsPatr = 0;
      expect(
        s.dCotisCMS,
        greaterThan(0),
        reason: 'un seul et même champ pour les deux côtés',
      );
    });

    test('EMP_SEP_04 — le coût employeur n\'inclut aucune part salariale', () {
      final s = creer(date: juin2026, brut: 3000);
      moteur.calculBrutNet(s);
      expect(
        s.coutEmployeur(),
        closeTo(s.dBrut + s.cotisationsPatronales(), 0.0005),
      );
      // 3 000 + 84 + 7,50 + 255 + 16,58(bonus 1,00 → 19,50) + 6,90 + 4,20
      expect(s.coutEmployeur(), greaterThan(s.dBrut));
    });
  });
}
