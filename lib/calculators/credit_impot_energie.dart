/// Crédit d'impôt énergie (CIE) — référentiel daté.
///
/// Article 154*septies* L.I.R. Mesure de circonstance, votée pour amortir la
/// hausse des prix de l'énergie, appliquée sur **deux fenêtres** :
///
///  * du 1er juillet au 31 décembre 2022 ;
///  * du 1er janvier au 31 mars 2023 inclus.
///
/// SOURCE : ACD, « Crédit d'impôt énergie (CIE) »,
/// https://impotsdirects.public.lu/fr/az/c/credit-impot-energie/cie2022.html
///
/// ## Le défaut corrigé
///
/// L'application iOS calcule bien le crédit — `CalculSalaire.swift` remplit
/// `voSalaire.dCIE` pour janvier à mars 2023 — mais la formule finale du net
/// ne l'additionne jamais :
///
/// ```swift
/// let dResNet = dBrut - PartsTrav() - dCotisDep - dImpot
///               + dCI + dCICO2 + dCIC + dCISSM      // dCIE absent
/// ```
///
/// Le montant est calculé, affiché, puis perdu. Ce n'est pas un champ mort :
/// c'est un crédit légal qui n'arrive pas au salarié.
///
/// La seconde fenêtre, juillet à décembre 2022, n'est pas davantage traitée :
/// le Swift ne teste que `iAnnee == 2023 && iMois < 4`.
library;

import 'cls_maths.dart';
import 'parametres_paie.dart';

/// Une période d'application du crédit d'impôt énergie.
class RegleCie {
  final DateTime debut;
  final DateTime fin;
  final StatutDisposition statut;
  final String source;

  const RegleCie({
    required this.debut,
    required this.fin,
    required this.statut,
    required this.source,
  });

  bool couvre(DateTime datePaie) {
    final d = DateTime(datePaie.year, datePaie.month, datePaie.day);
    return !d.isBefore(debut) && !d.isAfter(fin);
  }
}

/// Les deux fenêtres du CIE.
class ReferentielCie {
  static final RegleCie cie2022 = RegleCie(
    debut: DateTime(2022, 7, 1),
    fin: DateTime(2022, 12, 31),
    statut: StatutDisposition.promulgue,
    source:
        'Article 154septies L.I.R. — ACD, « Crédit d\'impôt énergie (CIE) '
        'pour l\'année d\'imposition 2022 ». Applicable de juillet à '
        'décembre 2022.',
  );

  static final RegleCie cie2023 = RegleCie(
    debut: DateTime(2023, 1, 1),
    fin: DateTime(2023, 3, 31),
    statut: StatutDisposition.promulgue,
    source:
        'Article 154septies L.I.R. — ACD, « Crédit d\'impôt énergie '
        '(CIE) ». Applicable du 1er janvier au 31 mars 2023 inclus.',
  );

  static final List<RegleCie> toutes = List.unmodifiable([cie2023, cie2022]);

  /// Règle applicable à une date de paie, ou `null`.
  static RegleCie? pour(DateTime datePaie) {
    for (final r in toutes) {
      if (r.couvre(datePaie)) return r;
    }
    return null;
  }
}

/// Barème mensuel du crédit d'impôt énergie.
///
/// | Brut mensuel | Crédit |
/// |---|---|
/// | < 78 € | 0 |
/// | 78 → 3 667 € | 84 € |
/// | 3 667 → 5 667 € | `84 − (brut − 3667) × 8/2000` |
/// | 5 667 → 8 334 € | `76 − (brut − 5667) × 76/2667` |
/// | > 8 334 € | 0 |
///
/// Arrondi au cent supérieur.
///
/// Les bornes basse et haute sont **78** et **8 334**, et non 79 et 8 333
/// comme les portait l'implémentation antérieure. Le barème est continu à
/// 3 667 (84 €), à 5 667 (76 €) et à 8 334 (0 €) : les bornes approchées
/// créaient une marche à chaque extrémité.
class BaremeCie {
  final ClsMaths _maths;

  BaremeCie([ClsMaths? maths]) : _maths = maths ?? ClsMaths();

  double montant(double brut) {
    if (brut < 78) return 0.0;
    if (brut > 8334) return 0.0;

    double m;
    if (brut <= 3667) {
      m = 84;
    } else if (brut <= 5667) {
      m = 84 - ((brut - 3667) * (8 / 2000));
    } else {
      m = 76 - ((brut - 5667) * (76 / 2667));
    }
    return m > 0 ? _maths.roundUP(m, 2) : 0.0;
  }
}
