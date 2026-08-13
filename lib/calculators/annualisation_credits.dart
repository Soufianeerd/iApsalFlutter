/// Annualisation et régularisation du CIS et du CI-CO2.
///
/// SOURCE : ACD, circulaire du directeur des contributions L.I.R.
/// n° 154quater/1 du 12 mars 2025 — crédit d'impôt salarié (CIS) et
/// CI-CO2 salarié, volet employeur.
/// Statut : `OFFICIAL_ADMINISTRATIVE_RULE`.
///
/// ## Le problème que ce fichier résout
///
/// Le moteur calculait `formule(brut mensuel × 12) ÷ 12`. Exact pour un
/// salaire strictement fixe, faux dès qu'une gratification tombe : le crédit
/// annuel dépend du brut **annuel**, et une prime versée en juillet réduit
/// rétroactivement le droit des six premiers mois.
///
/// La circulaire impose donc une **rémunération annuelle présumée**,
/// recalculée à chaque allocation, et une **régularisation à la dernière
/// allocation de l'année** — qui peut être négative, c'est-à-dire une reprise
/// sur le net.
///
/// ## Séparation mécanique / paramètres
///
/// La mécanique — projection, arrondis, réconciliation — est celle de la
/// circulaire 2025 et ne dépend pas de l'année. Les **barèmes**, eux, en
/// dépendent : le CI-CO2 passe de 192 €/an en 2025 à 216 €/an en 2026.
/// [ParametresCredits] porte cette différence ; [MoteurAnnualisationCredits]
/// ne la connaît pas.
library;

import 'cls_maths.dart';

/// Barèmes annuels du CIS et du CI-CO2 pour une année d'imposition.
class ParametresCredits {
  final int annee;
  final String source;

  /// Plafond du CIS et bornes de sa dégressivité.
  final double cisMaximum;
  final double cisTauxDegressif;

  /// Plafond du CI-CO2 et bornes de sa dégressivité.
  final double ciCo2Maximum;
  final double ciCo2TauxDegressif;

  const ParametresCredits({
    required this.annee,
    required this.source,
    required this.cisMaximum,
    required this.cisTauxDegressif,
    required this.ciCo2Maximum,
    required this.ciCo2TauxDegressif,
  });

  /// Seuils communs aux deux crédits.
  static const double seuilEntree = 936.0;
  static const double seuilPlafond = 40000.0;
  static const double seuilSortie = 80000.0;
  static const double seuilProgressifCis = 11266.0;

  /// Droit annuel au CIS pour un brut annuel donné.
  double cisAnnuel(double brutAnnuel) {
    if (brutAnnuel < seuilEntree) return 0.0;
    if (brutAnnuel < seuilProgressifCis) {
      return 300 + (brutAnnuel - seuilEntree) * 0.029;
    }
    if (brutAnnuel < seuilPlafond) return cisMaximum;
    if (brutAnnuel < seuilSortie) {
      return cisMaximum - (brutAnnuel - seuilPlafond) * cisTauxDegressif;
    }
    return 0.0;
  }

  /// Droit annuel au CI-CO2 pour un brut annuel donné.
  double ciCo2Annuel(double brutAnnuel) {
    if (brutAnnuel < seuilEntree) return 0.0;
    if (brutAnnuel < seuilPlafond) return ciCo2Maximum;
    if (brutAnnuel < seuilSortie) {
      return ciCo2Maximum - (brutAnnuel - seuilPlafond) * ciCo2TauxDegressif;
    }
    return 0.0;
  }

  /// Année d'imposition 2025 — celle des exemples de la circulaire.
  static const ParametresCredits an2025 = ParametresCredits(
    annee: 2025,
    source:
        'Circulaire L.I.R. n° 154quater/1 du 12/03/2025 et barèmes ACD '
        'de l\'année d\'imposition 2025.',
    cisMaximum: 600.0,
    cisTauxDegressif: 0.015,
    ciCo2Maximum: 192.0,
    ciCo2TauxDegressif: 0.0048,
  );

  /// Année d'imposition 2026.
  ///
  /// **Le CI-CO2 change, le CIS non.** 216 €/an au lieu de 192, dégressivité
  /// de 0,54 % au lieu de 0,48 %. Les exemples de la circulaire restent des
  /// oracles **2025** : les rejouer avec ces paramètres donnerait d'autres
  /// chiffres, ce qui est normal et ne prouve rien.
  static const ParametresCredits an2026 = ParametresCredits(
    annee: 2026,
    source:
        'ACD, « CIS et CI-CO2 salarié à partir de l\'année d\'imposition '
        '2026 ».',
    cisMaximum: 600.0,
    cisTauxDegressif: 0.015,
    ciCo2Maximum: 216.0,
    ciCo2TauxDegressif: 0.0054,
  );

  static ParametresCredits? pourAnnee(int annee) {
    switch (annee) {
      case 2025:
        return an2025;
      case 2026:
        return an2026;
      default:
        return null;
    }
  }
}

/// Cumuls de l'année, tenus par l'employeur d'une allocation à l'autre.
class PayrollYearState {
  final int annee;

  /// Rémunérations **ordinaires** déjà versées, hors allocation en cours.
  double ordinaryGrossYtd;

  /// Rémunérations **non périodiques** déjà versées, hors allocation en cours.
  double nonPeriodicGrossYtd;

  /// Crédits déjà bonifiés depuis le début de l'année.
  double cisGrantedYtd;
  double ciCo2GrantedYtd;

  /// Nombre d'allocations déjà payées, hors allocation en cours.
  int monthsPaid;

  PayrollYearState({
    required this.annee,
    this.ordinaryGrossYtd = 0,
    this.nonPeriodicGrossYtd = 0,
    this.cisGrantedYtd = 0,
    this.ciCo2GrantedYtd = 0,
    this.monthsPaid = 0,
  });

  /// Enregistre une allocation qui vient d'être payée.
  void enregistrer({
    required double ordinaire,
    required double nonPeriodique,
    required double cis,
    required double ciCo2,
  }) {
    ordinaryGrossYtd += ordinaire;
    nonPeriodicGrossYtd += nonPeriodique;
    cisGrantedYtd += cis;
    ciCo2GrantedYtd += ciCo2;
    monthsPaid += 1;
  }
}

/// Issue du calcul des crédits pour une allocation.
class ResultatCreditsMensuels {
  /// Rémunération annuelle présumée, arrondie à l'euro inférieur.
  final double presumedAnnualGross;

  /// Droits annuels calculés sur cette rémunération présumée.
  final double annualCisEntitlement;
  final double annualCiCo2Entitlement;

  /// Montants bonifiés au titre de l'allocation en cours.
  ///
  /// **Peuvent être négatifs** à la dernière allocation de l'année : c'est
  /// une reprise sur le net, prévue par la circulaire.
  final double currentCis;
  final double currentCiCo2;

  /// Part de régularisation contenue dans les montants ci-dessus.
  ///
  /// Nulle hors dernière allocation.
  final double cisRegularization;
  final double ciCo2Regularization;

  const ResultatCreditsMensuels({
    required this.presumedAnnualGross,
    required this.annualCisEntitlement,
    required this.annualCiCo2Entitlement,
    required this.currentCis,
    required this.currentCiCo2,
    required this.cisRegularization,
    required this.ciCo2Regularization,
  });

  bool get comporteReprise => currentCis < 0 || currentCiCo2 < 0;
}

/// Mécanique d'annualisation, indépendante des barèmes.
class MoteurAnnualisationCredits {
  final ClsMaths _maths = ClsMaths();

  /// Nombre d'allocations mensuelles dans une année.
  static const int allocationsMensuelles = 12;

  /// Nombre d'allocations journalières dans une année.
  static const int allocationsJournalieres = 300;

  /// Rémunération annuelle présumée, **arrondie à l'euro inférieur**.
  ///
  /// Hors dernière allocation, la circulaire projette les rémunérations
  /// ordinaires connues sur douze mois et y ajoute les rémunérations non
  /// périodiques déjà versées :
  ///
  /// ```
  /// présumée = ordinaires cumulées × 12 / allocations écoulées
  ///          + non périodiques cumulées
  /// ```
  ///
  /// À la dernière allocation, il n'y a plus rien à présumer : la
  /// rémunération annuelle est celle réellement versée.
  double remunerationAnnuellePresumee({
    required double ordinairesCumulees,
    required double nonPeriodiquesCumulees,
    required int allocationsEcoulees,
    required bool derniereAllocation,
  }) {
    if (allocationsEcoulees <= 0) return 0.0;
    final double brut = derniereAllocation
        ? ordinairesCumulees + nonPeriodiquesCumulees
        : ordinairesCumulees * allocationsMensuelles / allocationsEcoulees +
              nonPeriodiquesCumulees;
    return _maths.planchierEuro(brut);
  }

  /// Calcule les crédits d'une allocation et met à jour l'état si demandé.
  ///
  /// [etat] porte les cumuls **avant** cette allocation. [ordinaire] et
  /// [nonPeriodique] sont les montants de l'allocation en cours.
  ResultatCreditsMensuels calculer({
    required PayrollYearState etat,
    required ParametresCredits parametres,
    required double ordinaire,
    required double nonPeriodique,
    required bool derniereAllocation,
    int allocationsAnnuelles = allocationsMensuelles,
  }) {
    final double ordCumul = etat.ordinaryGrossYtd + ordinaire;
    final double npCumul = etat.nonPeriodicGrossYtd + nonPeriodique;
    final int ecoulees = etat.monthsPaid + 1;

    final double annuel = remunerationAnnuellePresumee(
      ordinairesCumulees: ordCumul,
      nonPeriodiquesCumulees: npCumul,
      allocationsEcoulees: ecoulees,
      derniereAllocation: derniereAllocation,
    );

    final double droitCis = parametres.cisAnnuel(annuel);
    final double droitCo2 = parametres.ciCo2Annuel(annuel);

    double cis, co2, regulCis, regulCo2;
    if (derniereAllocation) {
      // Réconciliation : le total bonifié sur l'année doit égaler le droit
      // définitif. Ce qui reste peut être négatif.
      cis = _maths.myRound(droitCis - etat.cisGrantedYtd, 2);
      co2 = _maths.myRound(droitCo2 - etat.ciCo2GrantedYtd, 2);
      // La part « normale » de la dernière allocation, pour lecture.
      final double partCis = _maths.plafondCent(
        droitCis / allocationsAnnuelles,
      );
      final double partCo2 = _maths.plafondCent(
        droitCo2 / allocationsAnnuelles,
      );
      regulCis = _maths.myRound(cis - partCis, 2);
      regulCo2 = _maths.myRound(co2 - partCo2, 2);
    } else {
      // Crédit courant : droit annuel divisé par le nombre d'allocations,
      // **arrondi au cent supérieur**.
      cis = _maths.plafondCent(droitCis / allocationsAnnuelles);
      co2 = _maths.plafondCent(droitCo2 / allocationsAnnuelles);
      regulCis = 0.0;
      regulCo2 = 0.0;
    }

    return ResultatCreditsMensuels(
      presumedAnnualGross: annuel,
      annualCisEntitlement: droitCis,
      annualCiCo2Entitlement: droitCo2,
      currentCis: cis,
      currentCiCo2: co2,
      cisRegularization: regulCis,
      ciCo2Regularization: regulCo2,
    );
  }
}
