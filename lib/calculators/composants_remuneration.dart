/// Décomposition de la rémunération et matrice officielle des assiettes.
///
/// SOURCE : CCSS, « Déclarer les salaires » / « Declare wages »,
/// https://ccss.public.lu/en/employeurs/secteur-prive/remuneration.html
/// consultée le 11/08/2026. Statut : `OFFICIAL_ADMINISTRATIVE_RULE`.
///
/// La version française de la même page n'a rien renvoyé lors d'une
/// récupération automatisée ; la version anglaise, elle, répond. **Il s'agit
/// de la même page officielle du CCSS**, pas d'une source secondaire.
///
/// ## Pourquoi ce fichier existe
///
/// Le moteur traitait la rémunération comme un scalaire : `brut + avantage en
/// nature`, projeté dans toutes les branches. Le CCSS impose autre chose —
/// **les éléments de rémunération n'entrent pas tous dans les mêmes
/// assiettes**. Deux salariés au même brut total peuvent donc devoir des
/// cotisations différentes selon la composition de ce brut.
library;

/// Les six éléments que l'employeur déclare au CCSS.
///
/// Texte : « The monthly wage to be declared comprises different elements:
/// base wage ; supplements/accessories payable monthly in cash ; payment for
/// overtime hours, excluding surcharges on these hours ; gratuities, financial
/// participation, benefits in cash or in kind ; unemployment due to extreme
/// weather/cyclical economic factors ; short-time work. »
///
/// Le chômage partiel est déclaré **dans la même rubrique** que le chômage
/// intempéries et conjoncturel — « short-time work […] must also be declared
/// in the "unemployment due to extreme weather/cyclical economic factors"
/// section ». Les deux partagent donc une seule entrée ici.
enum ComposantRemuneration {
  /// Rémunération de base. Fixe, définie au contrat.
  ///
  /// Comprend les compléments dont le montant reste identique d'un mois à
  /// l'autre, les majorations légales (SSM, indexation) et les majorations
  /// régulières prévues au contrat ou par convention collective.
  salaireBase,

  /// Compléments et accessoires payables mensuellement **en espèces**, dont
  /// le montant peut varier : prime de performance, commission, prime
  /// d'objectif. À ne pas confondre avec les gratifications, occasionnelles.
  complementsMensuelsEspeces,

  /// Heures supplémentaires, rémunération **à 100 %, hors majoration**.
  heuresSupplementaires,

  /// **Majoration de 40 % des heures supplémentaires.**
  ///
  /// Texte : « Surcharges on overtime hours (40%) are not declared. »
  ///
  /// Elle n'est déclarée dans aucune rubrique : elle n'entre donc dans
  /// **aucune** assiette sociale. Elle figure ici pour que le moteur puisse
  /// la recevoir et l'exclure explicitement, plutôt que de l'ignorer par
  /// omission. Son traitement fiscal est un autre sujet.
  majorationHeuresSupplementaires,

  /// Gratifications, participations financières, avantages en espèces et en
  /// nature. « Cash payments that are not payable monthly, as well as all
  /// payments in kind. »
  gratificationsParticipationsAvantages,

  /// Chômage intempéries, chômage conjoncturel et chômage partiel.
  chomage,
}

/// Les sept branches de cotisation de la matrice CCSS.
enum BrancheCotisation {
  maladieEspeces,
  maladieSoins,
  mutualite,
  pension,
  accident,
  dependance,
  santeTravail,
}

/// Matrice officielle « élément déclaré × assiette de cotisation ».
///
/// Transcrite ligne à ligne depuis le tableau « Overview of elements to
/// declare and contribution bases ». **Elle n'est pas déduite du projet
/// Swift** : le CCSS prime.
///
/// | Élément | Espèces | Soins | Mutualité | Pension | Accident | Dépendance | Santé trav. |
/// |---|---|---|---|---|---|---|---|
/// | Rémunération de base | Oui | Oui | Oui | Oui | Oui | Oui | Oui |
/// | Compléments mensuels espèces | Oui | Oui | Oui | Oui | Oui | Oui | Oui |
/// | Heures sup. hors majoration | **Non** | Oui | **Non** | **Non** | **Non** | Oui | **Non** |
/// | Gratifications, participations, avantages | **Non** | Oui | **Non** | Oui | Oui | Oui | Oui |
/// | Chômage intempéries / conjoncturel / partiel | Oui | Oui | Oui | Oui | **Non** | Oui | **Non** |
///
/// La majoration de 40 % des heures supplémentaires n'apparaît pas au tableau
/// parce qu'elle n'est pas déclarée : elle est donc `false` partout.
class MatriceAssiettesCcss {
  const MatriceAssiettesCcss._();

  static const Map<ComposantRemuneration, Set<BrancheCotisation>> _table = {
    ComposantRemuneration.salaireBase: {
      BrancheCotisation.maladieEspeces,
      BrancheCotisation.maladieSoins,
      BrancheCotisation.mutualite,
      BrancheCotisation.pension,
      BrancheCotisation.accident,
      BrancheCotisation.dependance,
      BrancheCotisation.santeTravail,
    },
    ComposantRemuneration.complementsMensuelsEspeces: {
      BrancheCotisation.maladieEspeces,
      BrancheCotisation.maladieSoins,
      BrancheCotisation.mutualite,
      BrancheCotisation.pension,
      BrancheCotisation.accident,
      BrancheCotisation.dependance,
      BrancheCotisation.santeTravail,
    },
    ComposantRemuneration.heuresSupplementaires: {
      BrancheCotisation.maladieSoins,
      BrancheCotisation.dependance,
    },
    ComposantRemuneration.majorationHeuresSupplementaires: {},
    ComposantRemuneration.gratificationsParticipationsAvantages: {
      BrancheCotisation.maladieSoins,
      BrancheCotisation.pension,
      BrancheCotisation.accident,
      BrancheCotisation.dependance,
      BrancheCotisation.santeTravail,
    },
    ComposantRemuneration.chomage: {
      BrancheCotisation.maladieEspeces,
      BrancheCotisation.maladieSoins,
      BrancheCotisation.mutualite,
      BrancheCotisation.pension,
      BrancheCotisation.dependance,
    },
  };

  /// Le composant entre-t-il dans l'assiette de la branche ?
  static bool contribue(ComposantRemuneration c, BrancheCotisation b) =>
      _table[c]!.contains(b);

  /// Branches auxquelles un composant contribue.
  static Set<BrancheCotisation> branchesDe(ComposantRemuneration c) =>
      Set.unmodifiable(_table[c]!);
}

/// Montants par composant de rémunération.
///
/// Immuable et sans logique de calcul : la projection dans les assiettes est
/// la seule opération offerte, et elle passe par la matrice.
class ComposantsRemuneration {
  final double salaireBase;
  final double complementsMensuelsEspeces;
  final double heuresSupplementaires;
  final double majorationHeuresSupplementaires;
  final double gratificationsParticipationsAvantages;
  final double chomage;

  const ComposantsRemuneration({
    this.salaireBase = 0,
    this.complementsMensuelsEspeces = 0,
    this.heuresSupplementaires = 0,
    this.majorationHeuresSupplementaires = 0,
    this.gratificationsParticipationsAvantages = 0,
    this.chomage = 0,
  });

  /// Reconstitution depuis le modèle historique à deux champs.
  ///
  /// `dBrut` est du numéraire mensuel : il devient la rémunération de base.
  /// `dAvNat` est un avantage en nature : il rejoint la ligne
  /// « gratifications, participations, avantages ».
  ///
  /// **Cette correspondance a une conséquence mesurable.** La ligne des
  /// avantages porte « Non » en mutualité, alors que le moteur historique les
  /// y incluait. Voir `docs/legacy-compatibility.md`.
  factory ComposantsRemuneration.depuisModeleHistorique({
    required double brut,
    required double avantageNature,
  }) =>
      ComposantsRemuneration(
        salaireBase: brut,
        gratificationsParticipationsAvantages: avantageNature,
      );

  double montantDe(ComposantRemuneration c) {
    switch (c) {
      case ComposantRemuneration.salaireBase:
        return salaireBase;
      case ComposantRemuneration.complementsMensuelsEspeces:
        return complementsMensuelsEspeces;
      case ComposantRemuneration.heuresSupplementaires:
        return heuresSupplementaires;
      case ComposantRemuneration.majorationHeuresSupplementaires:
        return majorationHeuresSupplementaires;
      case ComposantRemuneration.gratificationsParticipationsAvantages:
        return gratificationsParticipationsAvantages;
      case ComposantRemuneration.chomage:
        return chomage;
    }
  }

  /// Somme de tous les composants, majoration comprise.
  ///
  /// C'est le brut versé au salarié — **pas** une assiette de cotisation.
  double get totalVerse => ComposantRemuneration.values
      .fold(0.0, (s, c) => s + montantDe(c));

  /// Assiette **brute** d'une branche, avant minimum, plafond et abattement.
  ///
  /// Somme les seuls composants que la matrice CCSS rattache à cette branche.
  double assietteBrute(BrancheCotisation b) => ComposantRemuneration.values
      .where((c) => MatriceAssiettesCcss.contribue(c, b))
      .fold(0.0, (s, c) => s + montantDe(c));

  /// Les sept assiettes brutes, pour inspection ou affichage.
  Map<BrancheCotisation, double> get assiettesBrutes => {
        for (final b in BrancheCotisation.values) b: assietteBrute(b),
      };

  ComposantsRemuneration copyWith({
    double? salaireBase,
    double? complementsMensuelsEspeces,
    double? heuresSupplementaires,
    double? majorationHeuresSupplementaires,
    double? gratificationsParticipationsAvantages,
    double? chomage,
  }) =>
      ComposantsRemuneration(
        salaireBase: salaireBase ?? this.salaireBase,
        complementsMensuelsEspeces:
            complementsMensuelsEspeces ?? this.complementsMensuelsEspeces,
        heuresSupplementaires:
            heuresSupplementaires ?? this.heuresSupplementaires,
        majorationHeuresSupplementaires: majorationHeuresSupplementaires ??
            this.majorationHeuresSupplementaires,
        gratificationsParticipationsAvantages:
            gratificationsParticipationsAvantages ??
                this.gratificationsParticipationsAvantages,
        chomage: chomage ?? this.chomage,
      );
}
