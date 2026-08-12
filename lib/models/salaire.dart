import '../calculators/parametres_paie.dart';

/// Nature d'une ligne de cotisation.
enum NatureCotisation { salariale, patronale }

/// Type de temps de travail, nécessaire à l'application du minimum cotisable.
enum TypeTempsTravail { tempsPlein, tempsPartiel }

/// Ligne détaillée du décompte : assiette, taux, montant, nature, période.
class LigneCotisation {
  final String libelle;
  final double assiette;
  final double taux; // exprimé en fraction (0.028 = 2,80 %)
  final double montant;
  final NatureCotisation nature;
  final String periode;

  const LigneCotisation({
    required this.libelle,
    required this.assiette,
    required this.taux,
    required this.montant,
    required this.nature,
    required this.periode,
  });

  /// Taux affiché en pourcentage.
  double get tauxPourcent => taux * 100;

  /// Taux formaté pour l'affichage, **sans perte de précision**.
  ///
  /// L'écran de résultat et le PDF utilisaient `toStringAsFixed(2)`, qui
  /// écrase le seul taux du barème comportant quatre décimales :
  /// l'assurance accident modulée par le bonus-malus.
  ///
  /// | facteur | taux réel | ancien affichage | montant sur 5 000 € |
  /// |---|---|---|---|
  /// | 0,85 | 0,5525 % | « 0,55 % » | 27,62 € |
  /// | 1,10 | 0,7150 % | « 0,71 % » | 35,75 € |
  /// | 1,30 | 0,8450 % | « 0,84 % » | 42,25 € |
  /// | 1,50 | 0,9750 % | « 0,97 % » | 48,75 € |
  ///
  /// Le calcul, lui, a toujours utilisé le taux exact : c'est bien
  /// l'affichage qui mentait. Un lecteur vérifiant « 0,55 % × 5 000 =
  /// 27,50 » ne retrouvait pas les 27,62 € imprimés et pouvait conclure à
  /// une erreur de calcul.
  ///
  /// On formate donc sur quatre décimales, puis on retire les zéros
  /// superflus en en gardant deux au minimum : 2,80 % reste « 2,80 »,
  /// 0,5525 % devient « 0,5525 », 0,7150 % devient « 0,715 ».
  String get tauxLibelle {
    String s = tauxPourcent.toStringAsFixed(4);
    final int point = s.indexOf('.');
    if (point < 0) return s;
    while (s.length - point - 1 > 2 && s.endsWith('0')) {
      s = s.substring(0, s.length - 1);
    }
    return s;
  }

  Map<String, dynamic> toJson() => {
    'libelle': libelle,
    'assiette': assiette,
    'taux': taux,
    'montant': montant,
    'nature': nature.name,
    'periode': periode,
  };
}

class Salaire {
  // --- Historique ---
  String titreSauvegarde = "";
  String dateSauvegarde = "";

  // --- Période de paie ---
  int iAnnee = -1;
  int iMois = -1;

  /// Date de paie explicite. Si nulle, elle est dérivée de [iAnnee]/[iMois].
  DateTime? datePaie;

  DateTime get datePaieEffective =>
      datePaie ??
      DateTime(iAnnee > 0 ? iAnnee : 2026, (iMois >= 1 && iMois <= 12) ? iMois : 1, 1);

  // --- Saisies ---
  double dHMC = 0;
  int iCotis = -1;
  double dBrut = 0;
  double dNet = 0;
  double dAvNat = 0;
  double dDeduc = 0;
  int iclasse = -1;
  double dimposable = 0;
  int iTxImpot = -1;
  bool swTxImpots = false;
  double dTxImpot = 0;
  bool bCalculCI = false;
  bool bCalculCIM = false;

  /// Classe de mutualité de l'employeur (1 à 4). Correspondance DIRECTE.
  int iMutualite = 1;

  /// Nouvel affilié à la Mutualité : cotise en classe 2 (art. 6 des statuts).
  /// Doit être demandé EXPLICITEMENT ; aucun repli automatique.
  bool nouvelAffilieMutualite = false;

  // ── Temps de travail (nécessaire au minimum cotisable) ──────────
  /// Contrat à temps plein ou à temps partiel.
  TypeTempsTravail typeTempsTravail = TypeTempsTravail.tempsPlein;

  /// Heures contractuelles mensuelles (173 h pour un temps plein).
  double heuresContractuelles = 173.0;

  /// Le salarié a-t-il été occupé le mois entier ?
  /// `false` (entrée ou sortie en cours de mois) est hors périmètre.
  bool moisComplet = true;

  /// Le minimum cotisable doit-il être appliqué à ce profil ?
  /// Applique le plancher d'assiette au salaire social minimum.
  ///
  /// **Faux par defaut.** Un salarie ordinaire cotise sur sa remuneration
  /// reelle, meme si elle est inferieure au SSM : c'est le cas d'un temps
  /// partiel. Le minimum cotisable ne vise que des situations particulieres.
  /// L'application Swift d'origine ne l'applique pas non plus — les lignes
  /// correspondantes y sont commentees (`//Minimum = 2071.10`).
  ///
  /// Mettre cette valeur a `true` par defaut faisait cotiser un brut de
  /// 1 300 EUR sur 2 703,74 EUR : les cotisations doublaient.
  bool minimumCotisableApplicable = false;

  /// Motif documenté de non-application du minimum cotisable.
  String? motifNonApplicationMinimum;

  /// Présence d'une rémunération non périodique (prime, bonus, 13ᵉ mois…).
  /// Hors périmètre : fausse le CISSM et la retenue.
  bool remunerationNonPeriodiquePresente = false;

  /// Facteur bonus-malus de l'assurance accident : 0,85 / 1,00 / 1,10 / 1,30 / 1,50.
  double facteurBonusMalus = 1.00;

  /// L'employeur relève-t-il d'un service de santé au travail assujetti ?
  bool santeAuTravailApplicable = true;

  /// Conservé pour la compatibilité de l'historique ; non utilisé par le moteur.
  double dTxSAT = 0;
  double dTxASAC = 0;
  int iBonus = 1;

  /// Taux de pension effectivement appliqué, en pourcentage (affichage).
  double dTxCMP = 0;

  // --- Résultats : part salariale ---
  double dCotisCMS = 0; // maladie soins de santé
  double dCotisCME = 0; // maladie prestations en espèces
  double dCotisCMP = 0; // pension
  double dCotisSurprime = 0;
  double dCotisDep = 0; // dépendance

  // --- Résultats : part patronale ---
  double dCotisSoinsPatr = 0;
  double dCotisEspecesPatr = 0;
  double dCotisPensionPatr = 0;
  double dCotisSecuPatr = 0; // conservé pour compatibilité JSON
  double dCotisMutuPatr = 0;
  double dCotisASACPatr = 0; // assurance accident
  double dCotisSATPatr = 0; // santé au travail
  double dCoutTotPatr = 0;

  // --- Résultats : fiscalité ---
  double dImpot = 0;
  double dImpotEQBT = 0;
  double dCI = 0;
  double dCIM = 0;
  double dCICO2 = 0;
  double dCIC = 0;
  double dCIE = 0;
  double dCISSM = 0;

  // --- Traçabilité ---
  /// Période réglementaire retenue pour le calcul.
  String libellePeriode = "";

  /// Minimum cotisable effectivement retenu comme plancher d'assiette.
  double minimumCotisableApplique = 0;

  /// Taux réellement appliqués, pour affichage.
  double tauxAccidentApplique = 0;
  double tauxMutualiteApplique = 0;
  double tauxSanteTravailApplique = 0;

  /// Détail ligne à ligne.
  List<LigneCotisation> lignes = [];

  /// Limitations rencontrées (période non couverte, cible impossible…).
  List<String> avertissements = [];

  /// Mode d'exécution du moteur.
  ///
  /// **La valeur par défaut est `apsal`, et c'est un choix, pas une évidence.**
  ///
  /// Basculer par défaut en `legal` annulerait le CIC dans toutes les
  /// simulations — 22 € par mois à 5 000 € de brut — et changerait donc
  /// silencieusement tous les résultats de l'application livrée. On conserve
  /// le comportement existant, mais il n'est plus tacite : toute simulation
  /// appliquant une disposition non promulguée porte désormais un
  /// avertissement, à l'écran comme dans le PDF.
  ///
  /// Pour rendre le moteur strict, il suffit de remplacer cette valeur par
  /// `ModeMoteur.legal`. Un seul endroit.
  ModeMoteur modeMoteur = ModeMoteur.apsal;

  /// Vrai si le calcul a appliqué au moins une disposition non promulguée.
  ///
  /// Renseigné par le moteur, lu par l'écran de résultat et par le PDF.
  bool dispositionNonPromulgueeAppliquee = false;

  Salaire();

  double totalBrut() => dBrut + dAvNat;

  /// Cotisations retenues sur le salaire du salarié, hors dépendance.
  ///
  /// Ce sont les seules cotisations DÉDUCTIBLES fiscalement : la contribution
  /// dépendance ne réduit pas la rémunération imposable.
  double partsTrav() => dCotisCMS + dCotisCME + dCotisCMP;

  /// Total effectivement retenu au salarié, dépendance comprise.
  double cotisationsSalariales() => partsTrav() + dCotisDep;

  /// Cotisations à charge EXCLUSIVE de l'employeur.
  ///
  /// L'application Swift d'origine additionnait ici les retenues salariales,
  /// ce qui gonflait artificiellement la part patronale. Corrigé.
  double cotisationsPatronales() =>
      dCotisSoinsPatr +
      dCotisEspecesPatr +
      dCotisPensionPatr +
      dCotisMutuPatr +
      dCotisASACPatr +
      dCotisSATPatr;

  /// Coût employeur en **numéraire** : brut versé en espèces + cotisations
  /// exclusivement patronales.
  ///
  /// L'avantage en nature est volontairement EXCLU : il entre dans les
  /// assiettes sociales et fiscales, mais il ne constitue pas un décaissement
  /// supplémentaire au titre de la paie — sa valeur est déjà supportée par
  /// l'employeur via un autre poste (leasing, loyer…). L'inclure ici
  /// reviendrait à le compter deux fois.
  ///
  /// ⚠️ Ce choix n'est tranché par AUCUNE source officielle consultée. Il est
  /// documenté comme convention de présentation dans le rapport 20.
  /// Voir [valeurTotaleRemuneration] pour la vision incluant l'avantage.
  double coutEmployeur() => dBrut + cotisationsPatronales();

  /// Valeur totale de la rémunération supportée par l'employeur, **avantage
  /// en nature compris**.
  double valeurTotaleRemuneration() =>
      dBrut + dAvNat + cotisationsPatronales();

  /// Montant effectivement viré au salarié, hors avantage en nature.
  double netEnEspeces() => dNet;

  // --- Compatibilité avec l'ancienne API (vues et historique) ---
  @Deprecated('Utiliser cotisationsPatronales() : ne mélange plus salarial et patronal')
  double partsPtronales() => cotisationsPatronales();

  @Deprecated('Utiliser coutEmployeur()')
  double coutPtronales() => coutEmployeur();

  /// Paramètres sociaux applicables, ou `null` si la période n'est pas couverte.
  ParametresPaie? get parametres =>
      ReferentielParametres.pourDate(datePaieEffective);

  Map<String, dynamic> toJson() => {
    'schemaVersion': 2,
    'titreSauvegarde': titreSauvegarde,
    'dateSauvegarde': dateSauvegarde,
    'iAnnee': iAnnee,
    'iMois': iMois,
    'datePaie': datePaie?.toIso8601String(),
    'dHMC': dHMC,
    'dBrut': dBrut,
    'dNet': dNet,
    'dAvNat': dAvNat,
    'dDeduc': dDeduc,
    'iclasse': iclasse,
    'swTxImpots': swTxImpots,
    'dTxImpot': dTxImpot,
    'bCalculCI': bCalculCI,
    'bCalculCIM': bCalculCIM,
    'iMutualite': iMutualite,
    'nouvelAffilieMutualite': nouvelAffilieMutualite,
    'facteurBonusMalus': facteurBonusMalus,
    'santeAuTravailApplicable': santeAuTravailApplicable,
    'typeTempsTravail': typeTempsTravail.name,
    'modeMoteur': modeMoteur.name,
    'heuresContractuelles': heuresContractuelles,
    'moisComplet': moisComplet,
    'minimumCotisableApplicable': minimumCotisableApplicable,
    'remunerationNonPeriodiquePresente': remunerationNonPeriodiquePresente,
    // champs historiques conservés pour relire les sauvegardes v1
    'iBonus': iBonus,
    'dTxSAT': dTxSAT,
    'dTxASAC': dTxASAC,
  };

  factory Salaire.fromJson(Map<String, dynamic> json) {
    final s = Salaire();
    final int version = (json['schemaVersion'] as num?)?.toInt() ?? 1;

    // Lecture DÉFENSIVE : un type inattendu ne doit jamais faire échouer le
    // chargement d'une simulation sauvegardée.
    double lireDouble(String cle, double defaut) {
      final v = json[cle];
      if (v is num) return v.toDouble();
      if (v is String) return double.tryParse(v) ?? defaut;
      return defaut;
    }

    int lireInt(String cle, int defaut) {
      final v = json[cle];
      if (v is num) return v.toInt();
      if (v is String) return int.tryParse(v) ?? defaut;
      return defaut;
    }

    bool lireBool(String cle, bool defaut) {
      final v = json[cle];
      if (v is bool) return v;
      return defaut;
    }

    s.titreSauvegarde = json['titreSauvegarde']?.toString() ?? "";
    s.dateSauvegarde = json['dateSauvegarde']?.toString() ?? "";
    s.iAnnee = lireInt('iAnnee', 2026);
    s.iMois = lireInt('iMois', 1);

    final dp = json['datePaie'];
    s.datePaie = dp is String ? DateTime.tryParse(dp) : null;

    s.dHMC = lireDouble('dHMC', 173.0);
    s.dBrut = lireDouble('dBrut', 0.0);
    s.dNet = lireDouble('dNet', 0.0);
    s.dAvNat = lireDouble('dAvNat', 0.0);
    s.dDeduc = lireDouble('dDeduc', 0.0);
    s.iclasse = lireInt('iclasse', 100);
    s.swTxImpots = lireBool('swTxImpots', false);
    s.dTxImpot = lireDouble('dTxImpot', 0.0);
    s.bCalculCI = lireBool('bCalculCI', true);
    s.bCalculCIM = lireBool('bCalculCIM', true);
    s.iMutualite = lireInt('iMutualite', 1);
    s.iBonus = lireInt('iBonus', 1);
    s.dTxSAT = lireDouble('dTxSAT', 0.14);
    s.dTxASAC = lireDouble('dTxASAC', 0.75);

    if (version >= 2) {
      s.facteurBonusMalus = lireDouble('facteurBonusMalus', 1.00);
      s.santeAuTravailApplicable =
          lireBool('santeAuTravailApplicable', true);
      s.nouvelAffilieMutualite =
          lireBool('nouvelAffilieMutualite', false);
      s.typeTempsTravail = json['typeTempsTravail']?.toString() == 'tempsPartiel'
          ? TypeTempsTravail.tempsPartiel
          : TypeTempsTravail.tempsPlein;
      s.heuresContractuelles = lireDouble('heuresContractuelles', 173.0);
      s.moisComplet = lireBool('moisComplet', true);
      s.minimumCotisableApplicable =
          lireBool('minimumCotisableApplicable', false);
      s.remunerationNonPeriodiquePresente =
          lireBool('remunerationNonPeriodiquePresente', false);
      // Une sauvegarde antérieure à l'introduction des modes a été produite
      // par un moteur qui appliquait le CIC : elle se relit donc en `apsal`.
      s.modeMoteur = json['modeMoteur']?.toString() == 'legal'
          ? ModeMoteur.legal
          : ModeMoteur.apsal;
    } else {
      // Migration v1 → v2. La correspondance de l'ancien index « Bonus » est
      // PRÉSUMÉE : ce menu n'avait aucun effet sur le calcul d'origine.
      // À défaut de correspondance connue, on retient le facteur neutre et on
      // trace explicitement l'incertitude.
      final migre = FacteurBonusMalus.migrerIndexBonusV1(s.iBonus);
      s.facteurBonusMalus = migre ?? 1.00;
      s.avertissements.add(
        'Simulation rechargée depuis une sauvegarde antérieure : le facteur '
        'bonus-malus (${s.facteurBonusMalus}) a été déduit de l\'ancien menu '
        '« Bonus », sans valeur juridique. Vérifiez-le avant usage.',
      );
      s.santeAuTravailApplicable = true;
      s.typeTempsTravail = TypeTempsTravail.tempsPlein;
      s.heuresContractuelles = 173.0;
      s.moisComplet = true;
      s.minimumCotisableApplicable = false;
    }
    return s;
  }
}
