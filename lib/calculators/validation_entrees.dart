import '../models/salaire.dart';
import 'parametres_paie.dart';

/// Une erreur de validation portant sur un champ précis.
class ErreurValidation {
  final String champ;
  final String message;
  const ErreurValidation(this.champ, this.message);

  @override
  String toString() => '$champ : $message';
}

/// Résultat d'une validation d'entrées.
class ResultatValidation {
  final List<ErreurValidation> erreurs;
  const ResultatValidation(this.erreurs);

  bool get valide => erreurs.isEmpty;
  List<String> get messages => erreurs.map((e) => e.message).toList();
}

/// Validation stricte des saisies.
///
/// Principe : **aucune hypothèse silencieuse**. Une entrée invalide n'est
/// jamais corrigée automatiquement ; elle empêche le calcul et produit un
/// message compréhensible par l'utilisateur.
class ValidationEntrees {
  /// Borne haute de vraisemblance des heures mensuelles déclarées.
  /// 31 jours × 24 h = 744 ; au-delà la saisie est nécessairement erronée.
  static const double heuresMaximales = 744.0;

  static ResultatValidation valider(Salaire s, {bool pourNetBrut = false}) {
    final List<ErreurValidation> e = [];

    bool nombreInvalide(double v) => v.isNaN || v.isInfinite;

    // ── Période ────────────────────────────────────────────────────
    final DateTime d = s.datePaieEffective;
    if (!ReferentielParametres.estCouverte(d)) {
      e.add(
        ErreurValidation(
          'datePaie',
          'Période non couverte : le référentiel légal démarre au 01/01/2022. '
              'Date demandée : ${d.day.toString().padLeft(2, '0')}/'
              '${d.month.toString().padLeft(2, '0')}/${d.year}.',
        ),
      );
    }

    // ── Montants ───────────────────────────────────────────────────
    if (nombreInvalide(s.dBrut)) {
      e.add(
        const ErreurValidation('dBrut', 'Le brut n\'est pas un nombre valide.'),
      );
    } else if (!pourNetBrut && s.dBrut < 0) {
      e.add(
        const ErreurValidation(
          'dBrut',
          'Le salaire brut ne peut pas être négatif.',
        ),
      );
    }

    if (nombreInvalide(s.dNet)) {
      e.add(
        const ErreurValidation('dNet', 'Le net n\'est pas un nombre valide.'),
      );
    } else if (pourNetBrut && s.dNet <= 0) {
      e.add(
        const ErreurValidation(
          'dNet',
          'Le net recherché doit être strictement positif.',
        ),
      );
    }

    if (nombreInvalide(s.dAvNat)) {
      e.add(
        const ErreurValidation(
          'dAvNat',
          'L\'avantage en nature n\'est pas un nombre valide.',
        ),
      );
    } else if (s.dAvNat < 0) {
      e.add(
        const ErreurValidation(
          'dAvNat',
          'L\'avantage en nature ne peut pas être négatif.',
        ),
      );
    }

    if (nombreInvalide(s.dDeduc)) {
      e.add(
        const ErreurValidation(
          'dDeduc',
          'La déduction n\'est pas un nombre valide.',
        ),
      );
    } else if (s.dDeduc < 0) {
      e.add(
        const ErreurValidation(
          'dDeduc',
          'La déduction ne peut pas être négative.',
        ),
      );
    }

    // ── Heures ─────────────────────────────────────────────────────
    if (nombreInvalide(s.dHMC)) {
      e.add(
        const ErreurValidation(
          'dHMC',
          'Le nombre d\'heures n\'est pas un nombre valide.',
        ),
      );
    } else if (s.dHMC < 0) {
      e.add(
        const ErreurValidation(
          'dHMC',
          'Le nombre d\'heures ne peut pas être négatif.',
        ),
      );
    } else if (s.dHMC > heuresMaximales) {
      e.add(
        ErreurValidation(
          'dHMC',
          'Nombre d\'heures invraisemblable (${s.dHMC.toStringAsFixed(2)} h) : '
              'maximum accepté ${heuresMaximales.toStringAsFixed(0)} h.',
        ),
      );
    }

    // ── Classe d'impôt ─────────────────────────────────────────────
    if (s.iclasse != 100 && s.iclasse != 200 && s.iclasse != 300) {
      e.add(
        ErreurValidation(
          'iclasse',
          'Classe d\'impôt invalide (${s.iclasse}). '
              'Valeurs admises : 100 (classe 1), 200 (classe 2), 300 (classe 1a).',
        ),
      );
    }

    // ── Taux d'impôt manuel ────────────────────────────────────────
    if (s.swTxImpots) {
      if (nombreInvalide(s.dTxImpot)) {
        e.add(
          const ErreurValidation(
            'dTxImpot',
            'Le taux d\'impôt n\'est pas un nombre valide.',
          ),
        );
      } else if (s.dTxImpot < 0 || s.dTxImpot > 100) {
        e.add(
          ErreurValidation(
            'dTxImpot',
            'Le taux d\'impôt manuel doit être compris entre 0 et 100 '
                '(valeur saisie : ${s.dTxImpot}).',
          ),
        );
      }
    }

    // ── Mutualité ──────────────────────────────────────────────────
    // Aucun repli silencieux : la classe 2 des nouveaux affiliés doit être
    // demandée explicitement.
    if (!s.nouvelAffilieMutualite && (s.iMutualite < 1 || s.iMutualite > 4)) {
      e.add(
        ErreurValidation(
          'iMutualite',
          'Classe de mutualité invalide (${s.iMutualite}). '
              'Valeurs admises : 1, 2, 3 ou 4. '
              'Pour un nouvel affilié, cochez explicitement l\'option correspondante.',
        ),
      );
    }

    // ── Assurance accident ─────────────────────────────────────────
    if (!FacteurBonusMalus.estValide(s.facteurBonusMalus)) {
      e.add(
        ErreurValidation(
          'facteurBonusMalus',
          'Facteur bonus-malus invalide (${s.facteurBonusMalus}). '
              'Valeurs légales : 0,85 · 1,00 · 1,10 · 1,30 · 1,50.',
        ),
      );
    }

    // ── Périmètre : rémunération non périodique ────────────────────
    if (s.remunerationNonPeriodiquePresente) {
      e.add(
        const ErreurValidation(
          'remunerationNonPeriodique',
          'Hors périmètre : cette simulation ne couvre qu\'une rémunération '
              'mensuelle ordinaire. Les primes, bonus, gratifications, treizièmes '
              'mois et heures supplémentaires modifient le CISSM et la retenue '
              'et ne sont pas pris en charge.',
        ),
      );
    }

    // ── Périmètre : mois incomplet ─────────────────────────────────
    if (!s.moisComplet) {
      e.add(
        const ErreurValidation(
          'moisComplet',
          'Hors périmètre : les entrées ou sorties en cours de mois et les mois '
              'incomplets ne sont pas pris en charge (proratisation du minimum '
              'cotisable non implémentée).',
        ),
      );
    }

    return ResultatValidation(e);
  }
}
