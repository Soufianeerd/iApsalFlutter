/// Paramètres sociaux luxembourgeois datés.
///
/// SOURCES OFFICIELLES :
///  * CCSS, « Paramètres sociaux » — https://ccss.public.lu/fr/parametres-sociaux.html
///    consulté le 01/08/2026 (page mise à jour le 29/05/2026)
///  * AAA, « Système bonus-malus version 2026 »
///  * ACD, CIS / CI-CO2 2026 et exemples de calcul du CISSM
library;

/// Force juridique d'une disposition à une date donnée.
///
/// Une application de paie ne peut pas traiter de la même façon un texte
/// promulgué et un texte encore en discussion. Verser un crédit d'impôt sur
/// une base non définitive engage celui qui s'en sert.
enum StatutDisposition {
  /// Texte publié au Mémorial et en vigueur.
  promulgue,

  /// Projet ou proposition de loi. **Non applicable en mode `legal`.**
  projet,

  /// Aucune disposition pour la période.
  absent,
}

/// Mode d'exécution du moteur.
enum ModeMoteur {
  /// N'applique que les dispositions promulguées. À utiliser dès qu'un
  /// résultat doit pouvoir être opposé.
  legal,

  /// Reproduit le comportement de l'application Apsal publiée, y compris les
  /// dispositions encore à l'état de projet. Chaque simulation concernée
  /// porte alors un avertissement explicite.
  apsal,
}

/// Facteurs bonus-malus de l'assurance accident (AAA, RGD du 08/02/2016).
class FacteurBonusMalus {
  static const List<double> valeurs = [0.85, 1.00, 1.10, 1.30, 1.50];

  static String libelle(double f) {
    if (f < 0.925) return '0,85 — bonus';
    if (f < 1.05) return '1,00 — neutre';
    if (f < 1.20) return '1,10 — malus';
    if (f < 1.40) return '1,30 — malus';
    return '1,50 — malus';
  }

  /// Un facteur n'est valide que s'il figure EXACTEMENT au barème légal.
  /// Aucune correction silencieuse.
  static bool estValide(double valeur) {
    if (valeur.isNaN || valeur.isInfinite) return false;
    for (final v in valeurs) {
      if ((v - valeur).abs() < 1e-9) return true;
    }
    return false;
  }

  /// Conversion PRÉSUMÉE de l'ancien index « Bonus » des sauvegardes v1.
  /// Sans valeur juridique : l'ancien menu n'agissait pas sur le calcul.
  static double? migrerIndexBonusV1(int index) {
    switch (index) {
      case 1:
        return 0.85;
      case 2:
        return 1.00;
      case 3:
        return 1.10;
      case 4:
        return 1.50;
      default:
        return null;
    }
  }
}

/// Jeu de paramètres applicable sur un intervalle de dates.
class ParametresPaie {
  final DateTime dateDebut;
  final DateTime? dateFin;
  final String libellePeriode;
  final double indice;
  final double salaireSocialMinimum;
  final double minimumCotisable;
  final double plafondCotisable;
  final double tauxMaladieSoinsSalarie;
  final double tauxMaladieSoinsEmployeur;
  final double tauxEspecesSalarie;
  final double tauxEspecesEmployeur;
  final double tauxPensionSalarie;
  final double tauxPensionEmployeur;
  final double tauxDependance;
  final double tauxAccidentBase;
  final double tauxMutualite1;
  final double tauxMutualite2;
  final double tauxMutualite3;
  final double tauxMutualite4;
  final double tauxSanteTravail;
  final String baremeFiscal;
  final double cissmMontantMax;
  final int millesimeCredits;

  /// Force juridique du crédit d'impôt conjoncturel (CIC) pour la période.
  ///
  /// **Volontairement uniforme, et volontairement `projet`.**
  ///
  /// Le moteur applique aujourd'hui le CIC à *toutes* les périodes, sans
  /// condition d'année : c'est le comportement du binaire iOS distribué, que
  /// la migration reproduit. Le fichier `CalculSalaire.swift` fourni, lui, le
  /// limitait à 2023.
  ///
  /// Les formules appliquées sont celles du **projet de loi n° 8775**
  /// (Resilienzpak 2026), dont l'application prévue court du 01/06/2026 au
  /// 31/12/2026. Au 11 août 2026 le dossier est toujours « en commission » à
  /// la Chambre des Députés : **le texte n'est pas promulgué.**
  ///
  /// Établir le statut réel période par période — le CIC de 2023 était-il
  /// promulgué ? sous quelle forme ? — demande une source que je n'ai pas
  /// consultée. Plutôt que de l'inventer, on retient `projet` partout : c'est
  /// la valeur la plus prudente, et elle laisse le comportement actuel
  /// inchangé en mode `apsal`. Voir le point Z7 de
  /// `SPEC_MOTEUR_PAIE_LUXEMBOURG.md`.
  final StatutDisposition cicStatut;

  const ParametresPaie({
    required this.dateDebut,
    required this.dateFin,
    required this.libellePeriode,
    required this.indice,
    required this.salaireSocialMinimum,
    required this.minimumCotisable,
    required this.plafondCotisable,
    required this.tauxMaladieSoinsSalarie,
    required this.tauxMaladieSoinsEmployeur,
    required this.tauxEspecesSalarie,
    required this.tauxEspecesEmployeur,
    required this.tauxPensionSalarie,
    required this.tauxPensionEmployeur,
    required this.tauxDependance,
    required this.tauxAccidentBase,
    required this.tauxMutualite1,
    required this.tauxMutualite2,
    required this.tauxMutualite3,
    required this.tauxMutualite4,
    required this.tauxSanteTravail,
    required this.baremeFiscal,
    required this.cissmMontantMax,
    required this.millesimeCredits,
    this.cicStatut = StatutDisposition.projet,
    this.abattementDependancePublie,
  });

  /// Abattement mensuel complet de l'assurance dépendance.
  ///
  /// Si le CCSS publie la valeur pour la période, **c'est elle qui fait foi**
  /// ([abattementDependancePublie]). À défaut, on retient le quart du salaire
  /// social minimum, arrondi au centime en arithmétique entière.
  ///
  /// La distinction n'est pas cosmétique. Le code se contentait de
  /// `salaireSocialMinimum / 4.0`, ce qui donne 692,8325 € pour juin 2026 et
  /// tombe sur les 692,83 € publiés une fois arrondi — **par coïncidence
  /// arithmétique, pas par construction**. Le jour où le CCSS publierait une
  /// valeur qui n'est pas exactement le quart arrondi, le moteur aurait
  /// divergé en silence.
  double get abattementDependanceComplet {
    final double? publie = abattementDependancePublie;
    if (publie != null) return publie;

    // SSM / 4 arrondi au centime, sans virgule flottante :
    // ssmCents / 4 = ssmCents × 25 / 100, arrondi commercial.
    final int ssmCents = (salaireSocialMinimum * 100).round();
    return ((ssmCents * 25 + 50) ~/ 100) / 100;
  }

  /// Abattement dépendance publié par le CCSS pour la période, si connu.
  ///
  /// `null` signifie « valeur non consultée », **pas** « valeur absente ».
  /// Le repli sur le quart du SSM est alors une reconstitution, pas une
  /// citation. Voir le point Z8 de `SPEC_MOTEUR_PAIE_LUXEMBOURG.md`.
  final double? abattementDependancePublie;

  /// Vrai si la valeur publiée coïncide avec le quart du SSM arrondi.
  ///
  /// Sert de garde-fou : une divergence signale soit une erreur de saisie,
  /// soit un changement de méthode du CCSS. Dans les deux cas il faut le
  /// savoir, et le savoir par un test plutôt que par une réclamation.
  bool get abattementConcordeAvecQuartSSM {
    final int ssmCents = (salaireSocialMinimum * 100).round();
    final int quart = (ssmCents * 25 + 50) ~/ 100;
    final int retenu = (abattementDependanceComplet * 100).round();
    return quart == retenu;
  }

  /// Retourne `null` si la classe n'existe pas : aucun repli silencieux.
  double? tauxMutualite(int classe) {
    switch (classe) {
      case 1:
        return tauxMutualite1;
      case 2:
        return tauxMutualite2;
      case 3:
        return tauxMutualite3;
      case 4:
        return tauxMutualite4;
      default:
        return null;
    }
  }

  /// Art. 6 des statuts : tout nouvel affilié cotise en classe 2.
  double get tauxMutualiteNouvelAffilie => tauxMutualite2;

  double tauxAccident(double facteurBonusMalus) =>
      tauxAccidentBase * facteurBonusMalus;

  bool contient(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    if (d.isBefore(dateDebut)) return false;
    if (dateFin != null && d.isAfter(dateFin!)) return false;
    return true;
  }
}

/// Référentiel des paramètres, du plus récent au plus ancien.
class ReferentielParametres {
  static const double _soinsSal = 0.028;
  static const double _soinsPat = 0.028;
  static const double _especesSal = 0.0025;
  static const double _especesPat = 0.0025;
  static const double _dependance = 0.014;

  static final List<ParametresPaie> _table = [
    ParametresPaie(
      dateDebut: DateTime(2026,6,1),
      dateFin: null,
      libellePeriode: 'À partir du 01/06/2026',
      indice: 992.24,
      salaireSocialMinimum: 2771.33,
      minimumCotisable: 2771.33,
      plafondCotisable: 13856.63,
      tauxMaladieSoinsSalarie: _soinsSal,
      tauxMaladieSoinsEmployeur: _soinsPat,
      tauxEspecesSalarie: _especesSal,
      tauxEspecesEmployeur: _especesPat,
      tauxPensionSalarie: 0.085,
      tauxPensionEmployeur: 0.085,
      tauxDependance: _dependance,
      tauxAccidentBase: 0.0065,
      tauxMutualite1: 0.0023,
      tauxMutualite2: 0.0095,
      tauxMutualite3: 0.0156,
      tauxMutualite4: 0.0266,
      tauxSanteTravail: 0.0014,
      baremeFiscal: 'bareme2025',
      // 81 EUR : art. 139quater LIR, texte coordonne en vigueur au
      // 01/01/2026. L'application iOS applique encore 70 (montant de
      // l'annee d'imposition 2024) — ecart volontairement non reproduit.
      cissmMontantMax: 81.0,
      millesimeCredits: 2026,
      // Valeur publiee par le CCSS pour la periode, « Assiettes de
      // cotisation ». Le quart du SSM arrondi donne la meme chose
      // (2 771,33 / 4 = 692,8325 -> 692,83) : la concordance est verifiee
      // par le test AB2, elle n'est plus supposee.
      abattementDependancePublie: 692.83,
    ),
    ParametresPaie(
      dateDebut: DateTime(2026,1,1),
      dateFin: DateTime(2026, 5, 31),
      libellePeriode: 'Du 01/01/2026 au 31/05/2026',
      indice: 968.04,
      salaireSocialMinimum: 2703.74,
      minimumCotisable: 2703.74,
      plafondCotisable: 13518.68,
      tauxMaladieSoinsSalarie: _soinsSal,
      tauxMaladieSoinsEmployeur: _soinsPat,
      tauxEspecesSalarie: _especesSal,
      tauxEspecesEmployeur: _especesPat,
      tauxPensionSalarie: 0.085,
      tauxPensionEmployeur: 0.085,
      tauxDependance: _dependance,
      tauxAccidentBase: 0.0065,
      tauxMutualite1: 0.0023,
      tauxMutualite2: 0.0095,
      tauxMutualite3: 0.0156,
      tauxMutualite4: 0.0266,
      tauxSanteTravail: 0.0014,
      baremeFiscal: 'bareme2025',
      // 81 EUR : art. 139quater LIR, texte coordonne en vigueur au
      // 01/01/2026. L'application iOS applique encore 70 (montant de
      // l'annee d'imposition 2024) — ecart volontairement non reproduit.
      cissmMontantMax: 81.0,
      millesimeCredits: 2026,
    ),
    ParametresPaie(
      dateDebut: DateTime(2025,5,1),
      dateFin: DateTime(2025, 12, 31),
      libellePeriode: 'Du 01/05/2025 au 31/12/2025',
      indice: 968.04,
      salaireSocialMinimum: 2703.74,
      minimumCotisable: 2703.74,
      plafondCotisable: 13518.68,
      tauxMaladieSoinsSalarie: _soinsSal,
      tauxMaladieSoinsEmployeur: _soinsPat,
      tauxEspecesSalarie: _especesSal,
      tauxEspecesEmployeur: _especesPat,
      tauxPensionSalarie: 0.08,
      tauxPensionEmployeur: 0.08,
      tauxDependance: _dependance,
      tauxAccidentBase: 0.007,
      tauxMutualite1: 0.0007,
      tauxMutualite2: 0.0099,
      tauxMutualite3: 0.0148,
      tauxMutualite4: 0.0264,
      tauxSanteTravail: 0.0014,
      baremeFiscal: 'bareme2025',
      // 81 EUR : art. 139quater LIR, texte coordonne en vigueur au
      // 01/01/2026. L'application iOS applique encore 70 (montant de
      // l'annee d'imposition 2024) — ecart volontairement non reproduit.
      cissmMontantMax: 81.0,
      millesimeCredits: 2025,
    ),
    ParametresPaie(
      dateDebut: DateTime(2025,1,1),
      dateFin: DateTime(2025, 4, 30),
      libellePeriode: 'Du 01/01/2025 au 30/04/2025',
      indice: 944.43,
      salaireSocialMinimum: 2637.79,
      minimumCotisable: 2637.79,
      plafondCotisable: 13188.96,
      tauxMaladieSoinsSalarie: _soinsSal,
      tauxMaladieSoinsEmployeur: _soinsPat,
      tauxEspecesSalarie: _especesSal,
      tauxEspecesEmployeur: _especesPat,
      tauxPensionSalarie: 0.08,
      tauxPensionEmployeur: 0.08,
      tauxDependance: _dependance,
      tauxAccidentBase: 0.007,
      tauxMutualite1: 0.0007,
      tauxMutualite2: 0.0099,
      tauxMutualite3: 0.0148,
      tauxMutualite4: 0.0264,
      tauxSanteTravail: 0.0014,
      baremeFiscal: 'bareme2025',
      // 81 EUR : art. 139quater LIR, texte coordonne en vigueur au
      // 01/01/2026. L'application iOS applique encore 70 (montant de
      // l'annee d'imposition 2024) — ecart volontairement non reproduit.
      cissmMontantMax: 81.0,
      millesimeCredits: 2025,
    ),
    ParametresPaie(
      dateDebut: DateTime(2024,1,1),
      dateFin: DateTime(2024, 12, 31),
      libellePeriode: 'Année 2024',
      indice: 944.43,
      salaireSocialMinimum: 2570.93,
      minimumCotisable: 2570.93,
      plafondCotisable: 12854.64,
      tauxMaladieSoinsSalarie: _soinsSal,
      tauxMaladieSoinsEmployeur: _soinsPat,
      tauxEspecesSalarie: _especesSal,
      tauxEspecesEmployeur: _especesPat,
      tauxPensionSalarie: 0.08,
      tauxPensionEmployeur: 0.08,
      tauxDependance: _dependance,
      tauxAccidentBase: 0.007,
      tauxMutualite1: 0.0001,
      tauxMutualite2: 0.0001,
      tauxMutualite3: 0.0042,
      tauxMutualite4: 0.0136,
      tauxSanteTravail: 0.0014,
      baremeFiscal: 'bareme2024',
      cissmMontantMax: 70.0,
      millesimeCredits: 2024,
    ),
    ParametresPaie(
      dateDebut: DateTime(2023,9,1),
      dateFin: DateTime(2023, 12, 31),
      libellePeriode: 'Du 01/09/2023 au 31/12/2023',
      indice: 944.43,
      salaireSocialMinimum: 2570.93,
      minimumCotisable: 2570.93,
      plafondCotisable: 12854.64,
      tauxMaladieSoinsSalarie: _soinsSal,
      tauxMaladieSoinsEmployeur: _soinsPat,
      tauxEspecesSalarie: _especesSal,
      tauxEspecesEmployeur: _especesPat,
      tauxPensionSalarie: 0.08,
      tauxPensionEmployeur: 0.08,
      tauxDependance: _dependance,
      tauxAccidentBase: 0.0075,
      tauxMutualite1: 0.0072,
      tauxMutualite2: 0.0122,
      tauxMutualite3: 0.0176,
      tauxMutualite4: 0.0284,
      tauxSanteTravail: 0.0014,
      baremeFiscal: 'bareme2017',
      cissmMontantMax: 70.0,
      millesimeCredits: 2023,
    ),
    ParametresPaie(
      dateDebut: DateTime(2023,4,1),
      dateFin: DateTime(2023, 8, 31),
      libellePeriode: 'Du 01/04/2023 au 31/08/2023',
      indice: 921.4,
      salaireSocialMinimum: 2508.24,
      minimumCotisable: 2508.24,
      plafondCotisable: 12541.18,
      tauxMaladieSoinsSalarie: _soinsSal,
      tauxMaladieSoinsEmployeur: _soinsPat,
      tauxEspecesSalarie: _especesSal,
      tauxEspecesEmployeur: _especesPat,
      tauxPensionSalarie: 0.08,
      tauxPensionEmployeur: 0.08,
      tauxDependance: _dependance,
      tauxAccidentBase: 0.0075,
      tauxMutualite1: 0.0072,
      tauxMutualite2: 0.0122,
      tauxMutualite3: 0.0176,
      tauxMutualite4: 0.0284,
      tauxSanteTravail: 0.0014,
      baremeFiscal: 'bareme2017',
      cissmMontantMax: 70.0,
      millesimeCredits: 2023,
    ),
    ParametresPaie(
      dateDebut: DateTime(2023,2,1),
      dateFin: DateTime(2023, 3, 31),
      libellePeriode: 'Du 01/02/2023 au 31/03/2023',
      indice: 898.93,
      salaireSocialMinimum: 2447.07,
      minimumCotisable: 2447.07,
      plafondCotisable: 12235.34,
      tauxMaladieSoinsSalarie: _soinsSal,
      tauxMaladieSoinsEmployeur: _soinsPat,
      tauxEspecesSalarie: _especesSal,
      tauxEspecesEmployeur: _especesPat,
      tauxPensionSalarie: 0.08,
      tauxPensionEmployeur: 0.08,
      tauxDependance: _dependance,
      tauxAccidentBase: 0.0075,
      tauxMutualite1: 0.0072,
      tauxMutualite2: 0.0122,
      tauxMutualite3: 0.0176,
      tauxMutualite4: 0.0284,
      tauxSanteTravail: 0.0014,
      baremeFiscal: 'bareme2017',
      cissmMontantMax: 70.0,
      millesimeCredits: 2023,
    ),
    ParametresPaie(
      dateDebut: DateTime(2023,1,1),
      dateFin: DateTime(2023, 1, 31),
      libellePeriode: 'Du 01/01/2023 au 31/01/2023',
      indice: 877.01,
      salaireSocialMinimum: 2387.4,
      minimumCotisable: 2387.4,
      plafondCotisable: 11936.98,
      tauxMaladieSoinsSalarie: _soinsSal,
      tauxMaladieSoinsEmployeur: _soinsPat,
      tauxEspecesSalarie: _especesSal,
      tauxEspecesEmployeur: _especesPat,
      tauxPensionSalarie: 0.08,
      tauxPensionEmployeur: 0.08,
      tauxDependance: _dependance,
      tauxAccidentBase: 0.0075,
      tauxMutualite1: 0.0072,
      tauxMutualite2: 0.0122,
      tauxMutualite3: 0.0176,
      tauxMutualite4: 0.0284,
      tauxSanteTravail: 0.0014,
      baremeFiscal: 'bareme2017',
      cissmMontantMax: 70.0,
      millesimeCredits: 2023,
    ),
    ParametresPaie(
      dateDebut: DateTime(2022,4,1),
      dateFin: DateTime(2022, 12, 31),
      libellePeriode: 'Du 01/04/2022 au 31/12/2022',
      indice: 877.01,
      salaireSocialMinimum: 2313.38,
      minimumCotisable: 2313.38,
      plafondCotisable: 11566.88,
      tauxMaladieSoinsSalarie: _soinsSal,
      tauxMaladieSoinsEmployeur: _soinsPat,
      tauxEspecesSalarie: _especesSal,
      tauxEspecesEmployeur: _especesPat,
      tauxPensionSalarie: 0.08,
      tauxPensionEmployeur: 0.08,
      tauxDependance: _dependance,
      tauxAccidentBase: 0.0075,
      tauxMutualite1: 0.006,
      tauxMutualite2: 0.0113,
      tauxMutualite3: 0.0166,
      tauxMutualite4: 0.0298,
      tauxSanteTravail: 0.0014,
      baremeFiscal: 'bareme2017',
      cissmMontantMax: 70.0,
      millesimeCredits: 2022,
    ),
    ParametresPaie(
      dateDebut: DateTime(2022,1,1),
      dateFin: DateTime(2022, 3, 31),
      libellePeriode: 'Du 01/01/2022 au 31/03/2022',
      indice: 855.62,
      salaireSocialMinimum: 2256.95,
      minimumCotisable: 2256.95,
      plafondCotisable: 11284.77,
      tauxMaladieSoinsSalarie: _soinsSal,
      tauxMaladieSoinsEmployeur: _soinsPat,
      tauxEspecesSalarie: _especesSal,
      tauxEspecesEmployeur: _especesPat,
      tauxPensionSalarie: 0.08,
      tauxPensionEmployeur: 0.08,
      tauxDependance: _dependance,
      tauxAccidentBase: 0.0075,
      tauxMutualite1: 0.006,
      tauxMutualite2: 0.0113,
      tauxMutualite3: 0.0166,
      tauxMutualite4: 0.0298,
      tauxSanteTravail: 0.0014,
      baremeFiscal: 'bareme2017',
      cissmMontantMax: 70.0,
      millesimeCredits: 2022,
    ),
  ];

  static final DateTime dateMinimale = DateTime(2022, 1, 1);

  static List<ParametresPaie> get toutes => List.unmodifiable(_table);

  static ParametresPaie? pourDate(DateTime datePaie) {
    for (final p in _table) {
      if (p.contient(datePaie)) return p;
    }
    return null;
  }

  static ParametresPaie? pourAnneeMois(int annee, int mois) {
    final m = (mois >= 1 && mois <= 12) ? mois : 1;
    return pourDate(DateTime(annee, m, 1));
  }

  static bool estCouverte(DateTime datePaie) => pourDate(datePaie) != null;
}
