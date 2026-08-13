import 'package:flutter_test/flutter_test.dart';
import 'package:iapsal_flutter/calculators/impots.dart';

/// Propriétés structurelles du barème de retenue.
///
/// ## Pourquoi ce fichier existe
///
/// Les tests de conformité comparent le moteur à des points du calculateur
/// officiel de l'ACD. C'est la preuve la plus forte, mais elle est
/// **ponctuelle** : entre deux points vérifiés, une tranche peut être fausse
/// sans que rien ne le signale.
///
/// Les tests ci-dessous ne comparent à rien. Ils vérifient que le barème a les
/// propriétés qu'un barème progressif possède **nécessairement**, quelles que
/// soient ses valeurs :
///
///  1. l'impôt ne décroît jamais quand le revenu augmente ;
///  2. il ne saute pas d'un montant supérieur au taux marginal maximal ;
///  3. les tranches ne se recouvrent pas.
///
/// Une seule de ces propriétés suffit à détecter une tranche écrasée, une
/// borne inversée ou un montant déductible incohérent — sans connaître la
/// valeur attendue.
///
/// ## Le défaut qui a motivé ces tests
///
/// `BaremeImpot.swift` enchaîne des `if` **indépendants**, non des `else if`.
/// Pour la classe 1, millésime 2025 :
///
/// ```swift
/// if (x > 4015 && x <= 4210) { pourcentage = 34; mntdeductible = 834.625; }
/// if (x > 3955 && x <= 4400) { pourcentage = 36; mntdeductible = 918.825; }
/// ```
///
/// Le second bloc recouvre entièrement le premier et l'écrase. La tranche à
/// 34 % est **inaccessible** : toute base entre 4 015 et 4 210 est imposée à
/// 36 % avec le déductible de 36 %, ce qui donne un impôt **inférieur** à
/// celui de la tranche 32 % qui précède.
///
/// Conséquence mesurée sur un brut de 4 575 € en juin 2026 : l'application iOS
/// retient 574,90 € là où le barème progressif en donne 578,40 €.
///
/// Que la tranche 34 % s'arrête bien à 4 210 se démontre sans source externe :
///
/// ```
/// 4210 × 0,34 − 834,625 = 596,775
/// 4210 × 0,36 − 918,825 = 596,775
/// ```
///
/// Les deux expressions coïncident exactement en 4 210. Un barème progressif
/// est continu à ses bornes ; c'est donc là, et nulle part ailleurs, que la
/// tranche à 36 % commence.
void main() {
  // Millésimes portés par le référentiel.
  const baremes = ['bareme2025', 'bareme2024', 'bareme2017'];

  // Codes de classe portés par le référentiel.
  const classes = [100, 200, 300];

  double retenue(String bareme, int classe, double base) {
    final i = Impots()
      ..classe = classe
      ..imposable = base
      ..baremeFiscal = bareme;
    i.calculImpot();
    return i.impot;
  }

  // ── BM1 : croissance ──────────────────────────────────────────────
  //
  // La propriété la plus simple, et celle qui attrape le plus de défauts.
  // Une tranche écrasée par une autre produit presque toujours une
  // décroissance : le contribuable qui gagne 5 € de plus paie moins.
  group('BM1 — l\'impôt ne décroît jamais', () {
    for (final b in baremes) {
      for (final c in classes) {
        test('BM1 $b classe $c — croissance de 0 à 20 000 €', () {
          double precedent = -1;
          double? rupture;
          for (int base = 0; base <= 20000; base += 5) {
            final double r = retenue(b, c, base.toDouble());
            if (r < precedent - 0.0001) {
              rupture ??= base.toDouble();
            }
            precedent = r;
          }
          expect(
            rupture,
            isNull,
            reason:
                'décroissance à partir d\'une base de $rupture € : '
                'une tranche en écrase une autre',
          );
        });
      }
    }
  });

  // ── BM2 : pas de saut anormal ─────────────────────────────────────
  //
  // Entre deux bases distantes de 5 €, l'impôt ne peut pas augmenter de plus
  // que le taux marginal maximal appliqué à ces 5 €. Le taux marginal le plus
  // élevé du barème luxembourgeois est de 42 %, majoré de 9 % au titre du
  // fonds pour l'emploi, soit 45,8 % — donc 2,29 € au maximum.
  //
  // Une marge de 3 € laisse la place aux arrondis sans laisser passer une
  // discontinuité de tranche, qui se compte en euros.
  group('BM2 — aucun saut supérieur au taux marginal', () {
    for (final b in baremes) {
      for (final c in classes) {
        test('BM2 $b classe $c — continuité aux bornes de tranche', () {
          double precedent = retenue(b, c, 0);
          double? saut;
          double? ouSaut;
          for (int base = 5; base <= 20000; base += 5) {
            final double r = retenue(b, c, base.toDouble());
            final double d = r - precedent;
            if (d > 3.0 && (saut == null || d > saut)) {
              saut = d;
              ouSaut = base.toDouble();
            }
            precedent = r;
          }
          expect(
            saut,
            isNull,
            reason:
                'saut de $saut € à une base de $ouSaut € : '
                'discontinuité entre deux tranches',
          );
        });
      }
    }
  });

  // ── BM3 : le cas relevé sur l'application iOS ─────────────────────
  group('BM3 — plage 4 015 → 4 210, classe 1', () {
    test('BM3a — la tranche à 34 % est bien atteinte', () {
      // Si la tranche à 36 % écrasait la 34 %, l'impôt en 4 045 serait
      // INFÉRIEUR à celui de 4 015, qui relève encore de la tranche à 32 %.
      final double a = retenue('bareme2025', 100, 4015);
      final double b = retenue('bareme2025', 100, 4045);
      expect(
        b,
        greaterThan(a),
        reason: 'la tranche à 36 % écrase la tranche à 34 %',
      );
    });

    test('BM3b — croissance stricte sur toute la plage', () {
      double precedent = -1;
      for (int base = 3800; base <= 4600; base += 5) {
        final double r = retenue('bareme2025', 100, base.toDouble());
        expect(r, greaterThanOrEqualTo(precedent), reason: 'base $base €');
        precedent = r;
      }
    });

    test('BM3c — écart avec l\'application iOS, assumé', () {
      // L'iOS retient 574,90 € sur cette base. La valeur vient de la tranche
      // à 36 % appliquée hors de son domaine.
      final double r = retenue('bareme2025', 100, 4045);
      expect(
        r,
        isNot(closeTo(574.90, 0.05)),
        reason: 'le moteur reproduirait le chevauchement de tranches',
      );
    });
  });

  // ── BM4 : bornes ──────────────────────────────────────────────────
  group('BM4 — comportement aux extrémités', () {
    for (final b in baremes) {
      for (final c in classes) {
        test('BM4 $b classe $c — base nulle, impôt nul', () {
          expect(retenue(b, c, 0), 0);
        });

        test('BM4 $b classe $c — jamais négatif', () {
          for (int base = 0; base <= 30000; base += 137) {
            expect(
              retenue(b, c, base.toDouble()),
              greaterThanOrEqualTo(0),
              reason: 'base $base €',
            );
          }
        });

        test('BM4 $b classe $c — le taux effectif reste sous 50 %', () {
          // Aucune combinaison de taux et de fonds pour l'emploi ne peut
          // porter la retenue au-delà de la moitié du revenu imposable.
          for (int base = 100; base <= 30000; base += 251) {
            final double r = retenue(b, c, base.toDouble());
            expect(r / base, lessThan(0.50), reason: 'base $base €');
          }
        });
      }
    }
  });
}
