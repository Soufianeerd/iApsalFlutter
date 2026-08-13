/// Rémunérations non périodiques — gratifications, participations, primes
/// occasionnelles.
///
/// SOURCE PRINCIPALE : ACD, « Calcul de la charge fiscale grevant une
/// gratification », https://impotsdirects.public.lu/fr/salpens/charg_grat.html
/// — page mise à jour le 13/02/2025, consultée le 11/08/2026.
/// Statut : `OFFICIAL_ADMINISTRATIVE_RULE`.
///
/// ## Pourquoi une chaîne séparée
///
/// Une gratification ne s'ajoute pas au brut périodique avant passage dans le
/// barème mensuel. Elle suit sa propre chaîne, et l'ACD montre que les deux
/// voies ne donnent pas le même impôt : sur le même cas, 1 044,90 € en
/// versement unique contre 1 051,20 € en versement échelonné — 6,30 € d'écart.
///
/// Deux différences de fond avec le périodique :
///
///  * **Les déductions de la fiche ne s'appliquent pas.** L'ACD l'écrit :
///    « les déductions ne s'appliquent qu'aux rémunérations périodiques ».
///  * **Les cotisations retenues ne sont pas les mêmes.** L'exemple déduit
///    la maladie soins (2,80 %) et la pension (8,00 %), mais **pas** la
///    maladie espèces (0,25 %) — ce qui confirme, depuis une source fiscale
///    indépendante, la ligne « gratifications » de la matrice CCSS.
library;

import 'cls_maths.dart';

/// Nature d'un élément de rémunération au regard du barème fiscal.
enum PeriodiciteRemuneration {
  /// Rémunération ordinaire : barème mensuel, déductions de la fiche
  /// applicables.
  periodique,

  /// Gratification, participation, prime occasionnelle : barème des
  /// rémunérations non périodiques, déductions **non** applicables.
  nonPeriodique,
}

/// Une case du barème des rémunérations non périodiques.
///
/// Le barème croise trois entrées : la classe d'impôt, l'échelon de
/// rémunération annuelle ordinaire semi-nette, et la tranche de rémunération
/// non périodique semi-nette.
class CelluleBaremeNonPeriodique {
  /// 100 = classe 1, 200 = classe 2, 300 = classe 1a.
  final int classe;

  /// Borne **inférieure** de l'échelon annuel semi-net.
  ///
  /// « Si la rémunération ordinaire se situe entre deux échelons
  /// (36 864,00 €), il est fait état de l'échelon inférieur. »
  final double echelonAnnuelSemiNet;

  /// Tranche de rémunération non périodique semi-nette, bornes incluses.
  final double nonPeriodiqueMin;
  final double nonPeriodiqueMax;

  /// Taux en fraction : 0,105 pour 10,50 %.
  final double taux;

  const CelluleBaremeNonPeriodique({
    required this.classe,
    required this.echelonAnnuelSemiNet,
    required this.nonPeriodiqueMin,
    required this.nonPeriodiqueMax,
    required this.taux,
  });

  bool couvre(double semiNetNonPeriodique) =>
      semiNetNonPeriodique >= nonPeriodiqueMin &&
      semiNetNonPeriodique <= nonPeriodiqueMax;
}

/// Tarif des rémunérations non périodiques, **daté et non millésimé**.
///
/// SOURCE : Mémorial A n° 590 du 24 décembre 2024, page 79. L'ACD le publie
/// sous l'intitulé « Barèmes d'impôt applicables **à partir de** l'année
/// d'imposition 2025 », et indique que la dernière adaptation tarifaire est
/// celle entrée en vigueur le 01/01/2025.
///
/// ## Pourquoi une plage de validité, et non un millésime
///
/// Une première version modélisait « barème 2025 » et « barème 2026 vide ».
/// C'était une erreur de lecture. L'ACD ne publie pas un tarif par année :
/// elle publie un tarif **applicable à partir d'une date**, qui reste en
/// vigueur tant qu'aucune adaptation ne le remplace. Laisser 2026 vide
/// revenait à affirmer qu'aucun tarif ne s'y applique — ce qui est faux, et
/// bien plus dangereux qu'une simple lacune.
///
/// [validUntil] reste `null` jusqu'à publication d'une adaptation. C'est ce
/// champ, et non l'année, qui portera le changement le jour venu.
///
/// > **ÉTAT DE LA TRANSCRIPTION.** Le tableau complet du Mémorial n'a **pas**
/// > été transcrit : seule la case démontrée par l'exemple officiel de l'ACD
/// > y figure. [complet] vaut donc `false`, et [taux] renvoie `null` hors de
/// > cette case — le moteur ne devine pas.
class BaremeNonPeriodique {
  final DateTime validFrom;
  final DateTime? validUntil;
  final String source;

  /// Vrai lorsque toutes les cases du Mémorial ont été transcrites.
  final bool complet;

  final List<CelluleBaremeNonPeriodique> cellules;

  const BaremeNonPeriodique({
    required this.validFrom,
    required this.validUntil,
    required this.source,
    required this.complet,
    required this.cellules,
  });

  /// Le tarif est-il en vigueur pour cette année d'imposition ?
  bool couvreAnnee(int annee) {
    if (annee < validFrom.year) return false;
    final fin = validUntil;
    return fin == null || annee <= fin.year;
  }

  /// Échelons annuels connus pour une classe, du plus petit au plus grand.
  List<double> echelonsDe(int classe) {
    final e =
        cellules
            .where((c) => c.classe == classe)
            .map((c) => c.echelonAnnuelSemiNet)
            .toSet()
            .toList()
          ..sort();
    return e;
  }

  /// Échelon retenu : **le plus grand échelon inférieur ou égal** au semi-net
  /// annuel ordinaire.
  ///
  /// Règle explicite de l'ACD : « il est fait état de l'échelon inférieur ».
  double? echelonRetenu(int classe, double semiNetAnnuelOrdinaire) {
    double? retenu;
    for (final e in echelonsDe(classe)) {
      if (e <= semiNetAnnuelOrdinaire) retenu = e;
    }
    return retenu;
  }

  /// Taux applicable, ou `null` si la case n'a pas été transcrite.
  ///
  /// **Renvoyer `null` est un résultat, pas un échec** : il signifie que le
  /// barème officiel n'a pas encore été saisi pour ce point. L'appelant doit
  /// le traiter comme une impossibilité de calculer, jamais comme un zéro.
  double? taux({
    required int classe,
    required double semiNetAnnuelOrdinaire,
    required double semiNetNonPeriodique,
  }) {
    final echelon = echelonRetenu(classe, semiNetAnnuelOrdinaire);
    if (echelon == null) return null;
    for (final c in cellules) {
      if (c.classe == classe &&
          c.echelonAnnuelSemiNet == echelon &&
          c.couvre(semiNetNonPeriodique)) {
        return c.taux;
      }
    }
    return null;
  }
}

/// Tarifs non périodiques en vigueur, par plage de dates.
///
/// **Le tarif fiscal et les paramètres sociaux ne suivent pas le même
/// calendrier**, et les confondre est une source d'erreur.
///
/// Le tarif ci-dessous vaut depuis 2025 et couvre 2026. Les cotisations qui
/// servent à obtenir le semi-net, elles, restent versionnées par période dans
/// `parametres_paie.dart` — la pension salarié passe de 8,00 % en 2025 à
/// 8,50 % en 2026. Une gratification versée en 2026 combine donc le **tarif
/// de 2025** et les **taux sociaux de 2026**.
class ReferentielBaremesNonPeriodiques {
  const ReferentielBaremesNonPeriodiques._();

  /// Tarif applicable à partir du 01/01/2025, sans fin de validité connue.
  ///
  /// Une seule case transcrite, celle que l'exemple officiel démontre :
  /// classe 2, échelon annuel semi-net 36 000 €, rémunération non périodique
  /// semi-nette de 1 600,00 € à 1 799,99 € → **10,50 %**.
  static final BaremeNonPeriodique tarifDepuis2025 = BaremeNonPeriodique(
    validFrom: DateTime(2025, 1, 1),
    validUntil: null,
    source:
        'Mémorial A n° 590 du 24/12/2024, p. 79 — barème de la retenue '
        'sur les rémunérations non périodiques, publié par l\'ACD comme '
        'applicable « à partir de l\'année d\'imposition 2025 ». Case unique '
        'transcrite depuis l\'exemple officiel ACD « Calcul de la charge '
        'fiscale grevant une gratification » (13/02/2025).',
    complet: false,
    cellules: const [
      CelluleBaremeNonPeriodique(
        classe: 200,
        echelonAnnuelSemiNet: 36000.0,
        nonPeriodiqueMin: 1600.0,
        nonPeriodiqueMax: 1799.99,
        taux: 0.105,
      ),
    ],
  );

  static final List<BaremeNonPeriodique> tarifs = [tarifDepuis2025];

  /// Tarif en vigueur pour l'année d'imposition, ou `null` si aucune plage ne
  /// la couvre.
  ///
  /// 2025 et 2026 renvoient **le même objet** : c'est le même tarif, pas une
  /// copie.
  static BaremeNonPeriodique? pourAnnee(int annee) {
    for (final t in tarifs) {
      if (t.couvreAnnee(annee)) return t;
    }
    return null;
  }
}

/// Issue d'un calcul de retenue sur rémunération non périodique.
class ResultatNonPeriodique {
  final double brut;
  final double cotisationsDeductibles;
  final double semiNet;
  final double baseArrondie;
  final double? taux;
  final double? impot;

  /// Renseigné lorsque le calcul n'a pas pu aboutir.
  final String? motifIndisponible;

  const ResultatNonPeriodique({
    required this.brut,
    required this.cotisationsDeductibles,
    required this.semiNet,
    required this.baseArrondie,
    this.taux,
    this.impot,
    this.motifIndisponible,
  });

  bool get abouti => impot != null;
}

/// Chaîne de calcul de la retenue sur une rémunération non périodique.
class CalculNonPeriodique {
  final ClsMaths _maths = ClsMaths();

  /// Calcule la retenue selon la chaîne officielle de l'ACD.
  ///
  /// Étapes, dans l'ordre du document :
  ///
  /// 1. brut moins les cotisations sociales **fiscalement déductibles** ;
  /// 2. **aucune déduction de la fiche** — elles ne visent que le périodique ;
  /// 3. aucune exemption dans l'exemple ;
  /// 4. arrondi de la base au multiple **inférieur de 5 €** ;
  /// 5. taux lu au barème, croisant classe, échelon annuel et tranche ;
  /// 6. impôt = taux × base arrondie ;
  /// 7. arrondi de la retenue au multiple **inférieur de 0,10 €**.
  ///
  /// [cotisationsDeductibles] est fourni par l'appelant, qui seul connaît le
  /// référentiel social de la période et la matrice CCSS applicable au
  /// composant. Cette classe ne recalcule pas de taux sociaux.
  ResultatNonPeriodique calculer({
    required double brut,
    required double cotisationsDeductibles,
    required int classe,
    required double semiNetAnnuelOrdinaire,
    required int annee,
  }) {
    final double semiNet = _maths.myRound(brut - cotisationsDeductibles, 2);
    final double base = _maths.planchierCinqEuros(semiNet);

    final bareme = ReferentielBaremesNonPeriodiques.pourAnnee(annee);
    if (bareme == null) {
      return ResultatNonPeriodique(
        brut: brut,
        cotisationsDeductibles: cotisationsDeductibles,
        semiNet: semiNet,
        baseArrondie: base,
        motifIndisponible:
            'Aucun tarif de rémunérations non périodiques en '
            'vigueur pour $annee.',
      );
    }

    final t = bareme.taux(
      classe: classe,
      semiNetAnnuelOrdinaire: semiNetAnnuelOrdinaire,
      semiNetNonPeriodique: base,
    );

    if (t == null) {
      return ResultatNonPeriodique(
        brut: brut,
        cotisationsDeductibles: cotisationsDeductibles,
        semiNet: semiNet,
        baseArrondie: base,
        motifIndisponible:
            'Case non transcrite du tarif en vigueur en $annee : classe '
            '$classe, échelon '
            'annuel ${semiNetAnnuelOrdinaire.toStringAsFixed(2)} €, '
            'rémunération non périodique ${base.toStringAsFixed(2)} €. '
            'Source à saisir : ${bareme.source}',
      );
    }

    final double impotBrut = base * t;
    return ResultatNonPeriodique(
      brut: brut,
      cotisationsDeductibles: cotisationsDeductibles,
      semiNet: semiNet,
      baseArrondie: base,
      taux: t,
      impot: _maths.planchierDixCentimes(impotBrut),
    );
  }
}
