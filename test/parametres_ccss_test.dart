import 'package:flutter_test/flutter_test.dart';
import 'package:iapsal_flutter/calculators/parametres_paie.dart';

/// Oracle CCSS — transcription de la table officielle « Paramètres sociaux ».
///
/// SOURCE UNIQUE :
///   https://ccss.public.lu/fr/parametres-sociaux.html
///   page portant la mention « Dernière modification le 29.05.2026 »,
///   consultée le 13/08/2026.
///
/// ## Pourquoi ce fichier existe
///
/// Les taux de cotisation et les plafonds sont les seules entrées du moteur
/// qu'aucun raisonnement ne permet de retrouver : ils sont fixés chaque
/// décembre par le conseil d'administration de la Mutualité des employeurs et
/// publiés. Une coquille sur un de ces nombres est invisible — le moteur
/// continue de calculer, simplement il calcule faux, et sur toutes les fiches.
///
/// Les groupes ci-dessous transcrivent la page publiée et rien d'autre. Ils ne
/// vérifient pas que le moteur calcule bien : ils vérifient que **ce qu'il
/// applique est ce que le CCSS a publié**.
///
/// ## Un avertissement, appuyé sur un cas réel
///
/// La mutualité classe 1 vaut **0,01 %** en 2024, contre 0,72 % en 2023 et
/// 0,07 % en 2025. Classes 1 et 2 y sont identiques, ce qui n'arrive aucune
/// autre année. C'est bien la valeur publiée. J'avais pris ces nombres pour
/// une corruption de saisie et j'avais tort : la table du CCSS les confirme.
///
/// D'où la règle : **on ne « corrige » jamais un taux parce qu'il surprend.**
/// On le compare à la source. Ce fichier rend cette comparaison automatique.
///
/// ## Unité
///
/// Tout est exprimé en **centièmes de pourcent** (points de base), l'unité de
/// la table publiée : 0,23 % → 23, 5,60 % → 560, 17 % → 1700. Cela évite de
/// comparer des `double` entre eux, et cela permet de relire le fichier en
/// regard de la page sans conversion mentale.
int bp(double taux) => (taux * 10000).round();

/// Une ligne annuelle de la table des taux.
class TauxAnnuelsCcss {
  final int annee;
  final int soinsTotal;
  final int especesTotal;
  final int dependance;
  final int pensionTotal;
  final int accident;
  final int mutualite1;
  final int mutualite2;
  final int mutualite3;
  final int mutualite4;
  final int santeTravail;

  const TauxAnnuelsCcss({
    required this.annee,
    required this.soinsTotal,
    required this.especesTotal,
    required this.dependance,
    required this.pensionTotal,
    required this.accident,
    required this.mutualite1,
    required this.mutualite2,
    required this.mutualite3,
    required this.mutualite4,
    required this.santeTravail,
  });
}

/// Colonnes 2022 à 2026 de la table publiée, recopiées telles quelles.
///
/// Le taux « Accident » est le **taux unique avant bonus-malus**. La note de
/// bas de table est explicite : « Le taux de cotisation unique est multiplié
/// par un facteur bonus-malus déterminé et renseigné par l'Association
/// d'assurance accident. » Le facteur n'est donc pas optionnel.
const List<TauxAnnuelsCcss> tableTauxCcss = [
  TauxAnnuelsCcss(
    annee: 2026,
    soinsTotal: 560,
    especesTotal: 50,
    dependance: 140,
    pensionTotal: 1700,
    accident: 65,
    mutualite1: 23,
    mutualite2: 95,
    mutualite3: 156,
    mutualite4: 266,
    santeTravail: 14,
  ),
  TauxAnnuelsCcss(
    annee: 2025,
    soinsTotal: 560,
    especesTotal: 50,
    dependance: 140,
    pensionTotal: 1600,
    accident: 70,
    mutualite1: 7,
    mutualite2: 99,
    mutualite3: 148,
    mutualite4: 264,
    santeTravail: 14,
  ),
  TauxAnnuelsCcss(
    annee: 2024,
    soinsTotal: 560,
    especesTotal: 50,
    dependance: 140,
    pensionTotal: 1600,
    accident: 70,
    // Classes 1 et 2 à 0,01 % : valeur publiée, voir l'avertissement en tête.
    mutualite1: 1,
    mutualite2: 1,
    mutualite3: 42,
    mutualite4: 136,
    santeTravail: 14,
  ),
  TauxAnnuelsCcss(
    annee: 2023,
    soinsTotal: 560,
    especesTotal: 50,
    dependance: 140,
    pensionTotal: 1600,
    accident: 75,
    mutualite1: 72,
    mutualite2: 122,
    mutualite3: 176,
    mutualite4: 284,
    santeTravail: 14,
  ),
  TauxAnnuelsCcss(
    annee: 2022,
    soinsTotal: 560,
    especesTotal: 50,
    dependance: 140,
    pensionTotal: 1600,
    accident: 75,
    mutualite1: 60,
    mutualite2: 113,
    mutualite3: 166,
    mutualite4: 298,
    santeTravail: 14,
  ),
];

/// Une échéance de la table « Nombre indice, salaire social minimum
/// non-qualifié, minimum et maximum cotisable ».
class EcheanceCcss {
  final DateTime debut;
  final double indice;
  final double salaireSocialMinimum;
  final int minimumCotisableCents;
  final int maximumCotisableCents;

  const EcheanceCcss({
    required this.debut,
    required this.indice,
    required this.salaireSocialMinimum,
    required this.minimumCotisableCents,
    required this.maximumCotisableCents,
  });
}

/// Les onze échéances couvertes par le moteur, recopiées de la table publiée.
final List<EcheanceCcss> tableEcheancesCcss = [
  EcheanceCcss(
    debut: DateTime(2026, 6, 1),
    indice: 992.24,
    salaireSocialMinimum: 2771.33,
    minimumCotisableCents: 277133,
    maximumCotisableCents: 1385663,
  ),
  EcheanceCcss(
    debut: DateTime(2026, 1, 1),
    indice: 968.04,
    salaireSocialMinimum: 2703.74,
    minimumCotisableCents: 270374,
    maximumCotisableCents: 1351868,
  ),
  EcheanceCcss(
    debut: DateTime(2025, 5, 1),
    indice: 968.04,
    salaireSocialMinimum: 2703.74,
    minimumCotisableCents: 270374,
    maximumCotisableCents: 1351868,
  ),
  EcheanceCcss(
    debut: DateTime(2025, 1, 1),
    indice: 944.43,
    salaireSocialMinimum: 2637.79,
    minimumCotisableCents: 263779,
    maximumCotisableCents: 1318896,
  ),
  EcheanceCcss(
    debut: DateTime(2024, 1, 1),
    indice: 944.43,
    salaireSocialMinimum: 2570.93,
    minimumCotisableCents: 257093,
    maximumCotisableCents: 1285464,
  ),
  EcheanceCcss(
    debut: DateTime(2023, 9, 1),
    indice: 944.43,
    salaireSocialMinimum: 2570.93,
    minimumCotisableCents: 257093,
    maximumCotisableCents: 1285464,
  ),
  EcheanceCcss(
    debut: DateTime(2023, 4, 1),
    indice: 921.40,
    salaireSocialMinimum: 2508.24,
    minimumCotisableCents: 250824,
    maximumCotisableCents: 1254118,
  ),
  EcheanceCcss(
    debut: DateTime(2023, 2, 1),
    indice: 898.93,
    salaireSocialMinimum: 2447.07,
    minimumCotisableCents: 244707,
    maximumCotisableCents: 1223534,
  ),
  EcheanceCcss(
    debut: DateTime(2023, 1, 1),
    indice: 877.01,
    salaireSocialMinimum: 2387.40,
    minimumCotisableCents: 238740,
    maximumCotisableCents: 1193698,
  ),
  EcheanceCcss(
    debut: DateTime(2022, 4, 1),
    indice: 877.01,
    salaireSocialMinimum: 2313.38,
    minimumCotisableCents: 231338,
    maximumCotisableCents: 1156688,
  ),
  EcheanceCcss(
    debut: DateTime(2022, 1, 1),
    indice: 855.62,
    salaireSocialMinimum: 2256.95,
    minimumCotisableCents: 225695,
    maximumCotisableCents: 1128477,
  ),
];

void main() {
  // ── CC1 : les taux appliqués sont ceux publiés ────────────────────
  //
  // Les taux ne changent pas en cours d'année : chaque période du
  // référentiel doit porter les taux de son millésime, quelle que soit
  // l'échéance d'indice à laquelle elle correspond.
  group('CC1 — taux de cotisation, table CCSS 2022-2026', () {
    for (final attendu in tableTauxCcss) {
      final periodes = ReferentielParametres.toutes
          .where((p) => p.dateDebut.year == attendu.annee)
          .toList();

      test('${attendu.annee} — au moins une période couverte', () {
        expect(
          periodes,
          isNotEmpty,
          reason: 'aucune période pour ${attendu.annee}',
        );
      });

      for (final p in periodes) {
        final ou = '${attendu.annee} — ${p.libellePeriode}';

        test('$ou — maladie soins 5,60 % au total', () {
          expect(
            bp(p.tauxMaladieSoinsSalarie + p.tauxMaladieSoinsEmployeur),
            attendu.soinsTotal,
          );
        });

        test('$ou — maladie espèces 0,50 % au total', () {
          expect(
            bp(p.tauxEspecesSalarie + p.tauxEspecesEmployeur),
            attendu.especesTotal,
          );
        });

        test('$ou — dépendance', () {
          expect(bp(p.tauxDependance), attendu.dependance);
        });

        test('$ou — pension, part salariale + part patronale', () {
          expect(
            bp(p.tauxPensionSalarie + p.tauxPensionEmployeur),
            attendu.pensionTotal,
          );
        });

        test('$ou — pension répartie à parts égales', () {
          expect(
            bp(p.tauxPensionSalarie),
            bp(p.tauxPensionEmployeur),
            reason: 'les deux parts de pension sont égales au Luxembourg',
          );
        });

        test('$ou — accident, taux unique AVANT bonus-malus', () {
          expect(bp(p.tauxAccidentBase), attendu.accident);
        });

        test('$ou — mutualité classe 1', () {
          expect(bp(p.tauxMutualite1), attendu.mutualite1);
        });
        test('$ou — mutualité classe 2', () {
          expect(bp(p.tauxMutualite2), attendu.mutualite2);
        });
        test('$ou — mutualité classe 3', () {
          expect(bp(p.tauxMutualite3), attendu.mutualite3);
        });
        test('$ou — mutualité classe 4', () {
          expect(bp(p.tauxMutualite4), attendu.mutualite4);
        });

        test('$ou — santé au travail', () {
          expect(bp(p.tauxSanteTravail), attendu.santeTravail);
        });
      }
    }
  });

  // ── CC2 : indice, SSM et bornes cotisables ────────────────────────
  group('CC2 — échéances CCSS : indice, SSM, minimum et maximum', () {
    for (final attendu in tableEcheancesCcss) {
      final d = attendu.debut;
      final cle =
          '${d.day.toString().padLeft(2, '0')}/'
          '${d.month.toString().padLeft(2, '0')}/${d.year}';

      test('$cle — période présente au référentiel', () {
        final p = ReferentielParametres.pourDate(d);
        expect(p, isNotNull, reason: 'échéance $cle absente du référentiel');
        expect(
          p!.dateDebut,
          d,
          reason: 'la période trouvée ne commence pas à $cle',
        );
      });

      test('$cle — nombre indice', () {
        final p = ReferentielParametres.pourDate(d)!;
        expect((p.indice * 100).round(), (attendu.indice * 100).round());
      });

      test('$cle — salaire social minimum', () {
        final p = ReferentielParametres.pourDate(d)!;
        expect(
          (p.salaireSocialMinimum * 100).round(),
          (attendu.salaireSocialMinimum * 100).round(),
        );
      });

      test('$cle — minimum cotisable = SSM', () {
        final p = ReferentielParametres.pourDate(d)!;
        expect(
          (p.minimumCotisable * 100).round(),
          attendu.minimumCotisableCents,
        );
      });

      test('$cle — maximum cotisable = 5 × SSM', () {
        final p = ReferentielParametres.pourDate(d)!;
        expect(
          (p.plafondCotisable * 100).round(),
          attendu.maximumCotisableCents,
        );
      });

      // Le maximum cotisable vaut cinq fois le SSM — mais cinq fois le SSM
      // **non arrondi**, pas cinq fois le SSM publié au centime. Les deux
      // diffèrent : 2 771,33 × 5 = 13 856,65, quand le CCSS publie 13 856,63.
      //
      // Le SSM est le produit du salaire de référence à l'indice 100 par le
      // nombre indice ; l'arrondi au centime intervient une fois sur le SSM
      // et une fois sur le plafond, jamais en cascade. D'où un écart pouvant
      // atteindre deux centimes, dans les deux sens.
      test('$cle — le plafond reste à deux centimes de 5 × le SSM', () {
        final ecart =
            attendu.maximumCotisableCents - attendu.minimumCotisableCents * 5;
        expect(
          ecart.abs(),
          lessThanOrEqualTo(2),
          reason:
              'écart de $ecart centimes : l\'un des deux nombres est '
              'probablement mal recopié',
        );
      });
    }

    // Garde-fou contre une « simplification » future du référentiel.
    //
    // Il est tentant de supprimer `plafondCotisable` et de le calculer par
    // `minimumCotisable * 5`. Ce test existe pour que cette idée échoue tout
    // de suite plutôt qu'en production : le raccourci est faux sur au moins
    // une échéance, donc il est faux.
    test('CC2y — le plafond ne se déduit PAS de 5 × le SSM publié', () {
      final divergentes = tableEcheancesCcss
          .where((e) => e.maximumCotisableCents != e.minimumCotisableCents * 5)
          .length;
      expect(
        divergentes,
        greaterThan(0),
        reason:
            'si plus aucune échéance ne diverge, revérifier la table '
            'publiée avant de simplifier quoi que ce soit',
      );
    });

    test('CC2z — le référentiel ne couvre QUE ces onze échéances', () {
      expect(
        ReferentielParametres.toutes.length,
        tableEcheancesCcss.length,
        reason:
            'une période a été ajoutée ou retirée sans mettre à jour '
            'la transcription de la table CCSS',
      );
    });
  });

  // ── CC3 : le bonus-malus n'est pas décoratif ──────────────────────
  //
  // L'application iOS lit le sélecteur de bonus et ne s'en sert jamais : le
  // taux accident brut part directement dans le calcul. La note du CCSS ne
  // laisse pourtant aucune latitude. Ce groupe fige le fait que le facteur
  // traverse bien le calcul.
  group('CC3 — facteur bonus-malus appliqué au taux accident', () {
    final p = ReferentielParametres.pourDate(DateTime(2026, 6, 1))!;

    test('CC3a — bonus 0,85 sur la base 0,65 % donne 0,5525 %', () {
      expect((p.tauxAccident(0.85) * 1000000).round(), 5525);
    });

    test('CC3b — facteur neutre 1,00 laisse la base inchangée', () {
      expect(bp(p.tauxAccident(1.00)), bp(p.tauxAccidentBase));
    });

    test('CC3c — malus 1,50 majore réellement', () {
      expect((p.tauxAccident(1.50) * 1000000).round(), 9750);
    });

    test('CC3d — les cinq facteurs publiés donnent cinq taux distincts', () {
      final taux = <int>{
        for (final f in [0.85, 1.00, 1.10, 1.30, 1.50])
          (p.tauxAccident(f) * 1000000).round(),
      };
      expect(
        taux.length,
        5,
        reason: 'un facteur bonus-malus est ignoré quelque part',
      );
    });
  });

  // ── CC4 : classe de mutualité ─────────────────────────────────────
  group('CC4 — sélection de la classe de mutualité', () {
    final p = ReferentielParametres.pourDate(DateTime(2026, 6, 1))!;

    test('CC4a — la classe 1 rend bien le taux de la classe 1', () {
      expect(bp(p.tauxMutualite(1)!), 23);
    });

    test('CC4b — aucun décalage d\'indice entre les quatre classes', () {
      expect([1, 2, 3, 4].map((c) => bp(p.tauxMutualite(c)!)).toList(), [
        23,
        95,
        156,
        266,
      ]);
    });

    test('CC4c — une classe inexistante retourne null, sans repli', () {
      expect(p.tauxMutualite(0), isNull);
      expect(p.tauxMutualite(5), isNull);
    });

    // Art. 6 des statuts de la Mutualité : « Tout nouvel affilié paie les
    // cotisations de la classe 2. »
    test('CC4d — nouvel affilié en classe 2', () {
      expect(bp(p.tauxMutualiteNouvelAffilie), bp(p.tauxMutualite2));
    });
  });
}
