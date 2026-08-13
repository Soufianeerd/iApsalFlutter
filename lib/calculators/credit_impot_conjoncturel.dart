/// Crédit d'impôt conjoncturel (CIC) — référentiel daté.
///
/// Le CIC n'est pas une règle permanente du droit luxembourgeois. C'est une
/// mesure de circonstance, votée pour une période bornée, puis éteinte. Deux
/// dispositifs distincts portent ce nom, et **les confondre fausse le net** :
///
///  * le **CIC 2023**, institué par la loi du 5 juillet 2023 pour l'année
///    d'imposition 2023, barème plein, plafond 54,25 €/mois ;
///  * le **CIC 2026** du projet de loi n° 8775, prévu du 01/06/2026 au
///    31/12/2026, reprenant la structure de 2023 divisée par deux, plafond
///    27,13 €/mois — **non promulgué à ce jour**.
///
/// Entre les deux, rien : ni 2024, ni 2025, ni janvier à mai 2026.
///
/// ## Pourquoi un référentiel plutôt qu'un statut
///
/// La version précédente portait un `StatutDisposition cicStatut` sur chaque
/// période de paie, avec `projet` pour valeur par défaut. Le défaut s'appliquait
/// aux onze périodes, et le moteur versait donc le CIC de 2022 à 2026 sans
/// interruption — jusqu'à 27,13 € par mois accordés là où aucun texte n'en
/// prévoyait.
///
/// La leçon est structurelle : la validité temporelle d'un dispositif ne se
/// modélise pas par un drapeau porté par autre chose. Elle se modélise par ses
/// propres dates.
library;

import 'cls_maths.dart';
import 'parametres_paie.dart';

/// Barème applicable à un dispositif CIC.
enum FormuleCic {
  /// Barème plein de la loi du 5 juillet 2023. Plafond 54,25 €/mois.
  plein2023,

  /// Barème du projet n° 8775 : structure 2023 divisée par deux.
  /// Plafond 27,13 €/mois après arrondi au cent supérieur.
  demi2026,
}

/// Un dispositif CIC, borné dans le temps et qualifié juridiquement.
class RegleCic {
  /// Premier jour de paie couvert.
  final DateTime debut;

  /// Dernier jour de paie couvert, inclus.
  final DateTime fin;

  final FormuleCic formule;

  /// Force juridique du texte instituant le dispositif.
  final StatutDisposition statut;

  /// Référence exacte du texte, telle qu'un juriste la vérifierait.
  final String source;

  const RegleCic({
    required this.debut,
    required this.fin,
    required this.formule,
    required this.statut,
    required this.source,
  });

  bool couvre(DateTime datePaie) {
    final d = DateTime(datePaie.year, datePaie.month, datePaie.day);
    return !d.isBefore(debut) && !d.isAfter(fin);
  }
}

/// Les dispositifs CIC connus, du plus récent au plus ancien.
class ReferentielCic {
  /// CIC 2023 — **loi du 5 juillet 2023**, année d'imposition 2023.
  ///
  /// L'ACD précise que les crédits dus au titre de **janvier à juillet 2023**
  /// devaient être bonifiés rétroactivement au plus tard fin août 2023. Le
  /// dispositif couvre donc l'année entière, et non les seuls mois postérieurs
  /// au vote.
  ///
  /// C'est le point sur lequel l'application iOS se trompe : elle conditionne
  /// le calcul à `iAnnee == 2023 && iMois >= 6`, ce qui prive le salarié des
  /// cinq premiers mois. La rétroactivité est explicite dans la publication de
  /// l'ACD ; le comportement iOS n'est donc pas reproduit.
  static final RegleCic cic2023 = RegleCic(
    debut: DateTime(2023, 1, 1),
    fin: DateTime(2023, 12, 31),
    formule: FormuleCic.plein2023,
    statut: StatutDisposition.promulgue,
    source:
        'Loi du 5 juillet 2023, année d\'imposition 2023. '
        'ACD, « Crédit d\'impôt conjoncture salarié » — '
        'impotsdirects.public.lu/fr/az/c/credit-impot-conjoncture/'
        'credit-impot-conjoncture-salarie.html. '
        'Bonification rétroactive des mois de janvier à juillet 2023 '
        'au plus tard fin août 2023.',
  );

  /// CIC 2026 — **projet de loi n° 8775**, du 01/06/2026 au 31/12/2026.
  ///
  /// Statut au 13 août 2026 : « Projet de loi — En commission » à la Chambre
  /// des Députés. Le texte n'est **pas** promulgué.
  ///
  /// Que l'application iOS l'implémente déjà ne change rien à sa force
  /// juridique : une anticipation n'est pas une promulgation.
  static final RegleCic cic2026Projet = RegleCic(
    debut: DateTime(2026, 6, 1),
    fin: DateTime(2026, 12, 31),
    formule: FormuleCic.demi2026,
    statut: StatutDisposition.projet,
    source:
        'Projet de loi n° 8775 (Resilienzpak 2026), déposé le 22/07/2026. '
        'Chambre des Députés, dossier parlementaire 8775 — statut '
        '« En commission » au 13/08/2026. Application prévue du 01/06/2026 '
        'au 31/12/2026.',
  );

  static final List<RegleCic> toutes = List.unmodifiable([
    cic2026Projet,
    cic2023,
  ]);

  /// Dispositif applicable à une date de paie, ou `null` s'il n'en existe pas.
  ///
  /// `null` est une réponse pleine et entière : la plupart des mois de
  /// l'histoire récente ne sont couverts par aucun CIC.
  static RegleCic? pour(DateTime datePaie) {
    for (final r in toutes) {
      if (r.couvre(datePaie)) return r;
    }
    return null;
  }
}

/// Barèmes du CIC.
///
/// Les deux formules partagent la même structure en huit tranches. Celle de
/// 2026 en est la moitié exacte, tranche par tranche — ce que le projet 8775
/// écrit littéralement en divisant chaque expression par deux.
class BaremeCic {
  final ClsMaths _maths;

  BaremeCic([ClsMaths? maths]) : _maths = maths ?? ClsMaths();

  /// Barème plein, loi du 5 juillet 2023.
  ///
  /// | Brut mensuel | Crédit |
  /// |---|---|
  /// | < 1 125 | 0 |
  /// | 1 125 → 1 250 | `(brut − 1125) × 4/125` |
  /// | 1 250 → 2 100 | `(brut − 1250) × 3/850 + 4` |
  /// | 2 100 → 4 600 | `(brut − 2100) × 37/2500 + 7` |
  /// | 4 600 → 9 500 | 44 |
  /// | 9 500 → 9 925 | `(brut − 9500) × 4/425 + 44` |
  /// | 9 925 → 14 175 | 48 |
  /// | 14 175 → 14 916 | `(brut − 14175) × 3/356 + 48` |
  /// | > 14 916 | 54,25 |
  ///
  /// Arrondi au cent supérieur.
  double plein2023(double brut) {
    double m;
    if (brut < 1125) {
      m = 0;
    } else if (brut <= 1250) {
      m = (brut - 1125) * (4 / 125);
    } else if (brut <= 2100) {
      m = ((brut - 1250) * (3 / 850)) + 4;
    } else if (brut <= 4600) {
      m = ((brut - 2100) * (37 / 2500)) + 7;
    } else if (brut <= 9500) {
      m = 44;
    } else if (brut <= 9925) {
      m = ((brut - 9500) * (4 / 425)) + 44;
    } else if (brut <= 14175) {
      m = 48;
    } else if (brut <= 14916) {
      m = ((brut - 14175) * (3 / 356)) + 48;
    } else {
      m = 54.25;
    }
    return _maths.roundUP(m, 2);
  }

  /// Barème du projet n° 8775 : chaque tranche de 2023 divisée par deux.
  ///
  /// L'arrondi au cent supérieur intervient **une seule fois, à la fin**, sur
  /// la moitié du montant brut de la formule — et non sur la moitié d'un
  /// montant déjà arrondi.
  ///
  /// La distinction est ici sans effet : `plafondCent(x)` étant un multiple
  /// entier de centimes, sa moitié tombe sur un centime ou sur un demi-centime,
  /// et dans les deux cas le second arrondi donne le même résultat que
  /// l'arrondi direct. Elle est néanmoins écrite dans le bon ordre, parce que
  /// l'équivalence tient à une propriété du barème et non à la règle générale.
  double demi2026(double brut) {
    if (brut < 1125) return 0.0;
    double m;
    if (brut <= 1250) {
      m = (brut - 1125) * (4 / 125);
    } else if (brut <= 2100) {
      m = ((brut - 1250) * (3 / 850)) + 4;
    } else if (brut <= 4600) {
      m = ((brut - 2100) * (37 / 2500)) + 7;
    } else if (brut <= 9500) {
      m = 44;
    } else if (brut <= 9925) {
      m = ((brut - 9500) * (4 / 425)) + 44;
    } else if (brut <= 14175) {
      m = 48;
    } else if (brut <= 14916) {
      m = ((brut - 14175) * (3 / 356)) + 48;
    } else {
      m = 54.25;
    }
    return _maths.roundUP(m / 2, 2);
  }

  /// Applique le barème d'une règle donnée.
  double selon(FormuleCic formule, double brut) {
    switch (formule) {
      case FormuleCic.plein2023:
        return plein2023(brut);
      case FormuleCic.demi2026:
        return demi2026(brut);
    }
  }
}
