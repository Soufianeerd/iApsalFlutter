import '../models/salaire.dart';
import 'impots.dart';
import 'cls_maths.dart';
import 'composants_remuneration.dart';
import 'parametres_paie.dart';
import 'validation_entrees.dart';

/// Résultat d'une recherche Net → Brut.
class ResultatNetBrut {
  final bool reussi;
  final double brut;
  final double netObtenu;
  final double netCible;
  final int iterations;
  final String? message;

  const ResultatNetBrut({
    required this.reussi,
    required this.brut,
    required this.netObtenu,
    required this.netCible,
    required this.iterations,
    this.message,
  });

  /// Écart absolu entre le net obtenu et le net demandé.
  double get ecart => (netObtenu - netCible).abs();
}

class CalculSalaire {
  final ClsMaths _maths = ClsMaths();

  /// Nombre maximal d'itérations de la recherche Net → Brut.
  static const int maxIterations = 200;

  /// Brut mensuel maximal exploré (garde-fou).
  static const double brutMaximal = 1000000.0;

  /// Seuil d'heures à partir duquel l'abattement dépendance est complet.
  static const double seuilHeuresAbattementComplet = 150.0;

  /// Heures de référence pour la proratisation de l'abattement.
  static const double heuresReference = 173.0;

  // ═══════════════════════════════════════════════════════════════════
  //  BRUT → NET
  // ═══════════════════════════════════════════════════════════════════

  bool calculBrutNet(Salaire voSalaire) => _calculSalaire(voSalaire);

  // ═══════════════════════════════════════════════════════════════════
  //  NET → BRUT
  // ═══════════════════════════════════════════════════════════════════

  /// Recherche le brut produisant le net demandé.
  ///
  /// Algorithme : encadrement par doublement puis dichotomie au centime.
  /// Garanties :
  ///  * terminaison systématique (dichotomie bornée + garde d'itérations) ;
  ///  * utilise exactement le même moteur que Brut → Net ;
  ///  * retourne le brut dont le net est le PLUS PROCHE de la cible ;
  ///  * à écart égal, retourne le plus petit brut ;
  ///  * le résultat est revérifié par un calcul Brut → Net final.
  ResultatNetBrut rechercherBrutPourNet(Salaire voSalaire) {
    final double cible = voSalaire.dNet;
    int iterations = 0;

    double netPour(double brut) {
      voSalaire.dBrut = brut;
      _calculSalaire(voSalaire);
      iterations++;
      return voSalaire.dNet;
    }

    if (cible.isNaN || cible.isInfinite) {
      return ResultatNetBrut(
        reussi: false,
        brut: 0,
        netObtenu: 0,
        netCible: cible,
        iterations: 0,
        message: 'Le net demandé n\'est pas un nombre valide.',
      );
    }

    // Une cible nulle ou négative est REFUSÉE : aucun brut ramené à zéro
    // silencieusement.
    if (cible <= 0) {
      final msg = 'Le net recherché doit être strictement positif '
          '(valeur demandée : ${cible.toStringAsFixed(2)} €).';
      voSalaire.avertissements.add(msg);
      return ResultatNetBrut(
        reussi: false,
        brut: 0,
        netObtenu: 0,
        netCible: cible,
        iterations: 0,
        message: msg,
      );
    }

    // Validation stricte des autres entrées avant toute itération.
    final vr = ValidationEntrees.valider(voSalaire, pourNetBrut: true);
    if (!vr.valide) {
      voSalaire.avertissements
        ..clear()
        ..addAll(vr.messages);
      return ResultatNetBrut(
        reussi: false,
        brut: 0,
        netObtenu: 0,
        netCible: cible,
        iterations: 0,
        message: vr.messages.join(' '),
      );
    }

    // 1) Encadrement : on double la borne haute jusqu'à dépasser la cible.
    double borneHaute = cible > 0 ? cible : 1000.0;
    double netHaut = netPour(borneHaute);
    while (netHaut < cible && borneHaute < brutMaximal && iterations < maxIterations) {
      borneHaute *= 2;
      netHaut = netPour(borneHaute);
    }

    if (netHaut < cible) {
      // Cible hors du domaine atteignable.
      return ResultatNetBrut(
        reussi: false,
        brut: borneHaute,
        netObtenu: netHaut,
        netCible: cible,
        iterations: iterations,
        message:
            'Net demandé hors limites : même un brut de '
            '${borneHaute.toStringAsFixed(0)} € ne permet pas de l\'atteindre.',
      );
    }

    // 2) Dichotomie au centime : plus petit brut dont le net atteint la cible.
    int lo = 0;
    int hi = (borneHaute * 100).round();
    while (lo < hi && iterations < maxIterations) {
      final int mid = lo + (hi - lo) ~/ 2;
      if (netPour(mid / 100.0) >= cible) {
        hi = mid;
      } else {
        lo = mid + 1;
      }
    }

    // 3) Choix du brut dont le net est le plus proche de la cible.
    //    À écart égal, le plus petit brut l'emporte.
    int meilleurCents = hi;
    double meilleurNet = netPour(hi / 100.0);
    double meilleurEcart = (meilleurNet - cible).abs();

    if (hi > 0) {
      final double netInf = netPour((hi - 1) / 100.0);
      final double ecartInf = (netInf - cible).abs();
      if (ecartInf < meilleurEcart) {
        meilleurCents = hi - 1;
        meilleurNet = netInf;
        meilleurEcart = ecartInf;
      }
    }

    // 4) Vérification finale : on recalcule le brut retenu en Brut → Net.
    final double brutFinal = meilleurCents / 100.0;
    voSalaire.dBrut = brutFinal;
    _calculSalaire(voSalaire);
    final double netVerifie = voSalaire.dNet;

    final bool coherent = (netVerifie - meilleurNet).abs() < 0.005;
    voSalaire.dNet = netVerifie;

    return ResultatNetBrut(
      reussi: true,
      brut: brutFinal,
      netObtenu: netVerifie,
      netCible: cible,
      iterations: iterations,
      message: coherent
          ? null
          : 'Incohérence détectée lors de la revérification Brut → Net.',
    );
  }

  /// Conservé pour compatibilité : renseigne `dBrut` et `dNet` dans l'objet.
  bool calculNetBrut(Salaire voSalaire) {
    final r = rechercherBrutPourNet(voSalaire);
    if (!r.reussi && r.message != null) {
      voSalaire.avertissements.add(r.message!);
    }
    return r.reussi;
  }

  // ═══════════════════════════════════════════════════════════════════
  //  MOTEUR
  // ═══════════════════════════════════════════════════════════════════

  bool _calculSalaire(Salaire voSalaire, {bool pourNetBrut = false}) {
    // ── Validation stricte, sans correction silencieuse ─────────────
    final ResultatValidation v =
        ValidationEntrees.valider(voSalaire, pourNetBrut: pourNetBrut);
    if (!v.valide) {
      voSalaire.avertissements
        ..clear()
        ..addAll(v.messages);
      _reinitialiserResultats(voSalaire);
      voSalaire.dNet = 0;
      return false;
    }

    final ParametresPaie p =
        ReferentielParametres.pourDate(voSalaire.datePaieEffective)!;

    _reinitialiserResultats(voSalaire);
    voSalaire.libellePeriode = p.libellePeriode;

    // ── Heures ──────────────────────────────────────────────────────
    // Les décimales sont CONSERVÉES : aucune source officielle n'impose un
    // arrondi à l'heure entière, et un temps partiel produit couramment des
    // fractions (0,25 / 0,50 / 0,75 h).
    if (voSalaire.dHMC <= 0) voSalaire.dHMC = heuresReference;
    final double heures = voSalaire.dHMC;

    // ── Assiettes ───────────────────────────────────────────────────
    //
    // Les sept assiettes sont **construites depuis la matrice officielle du
    // CCSS**, chaque branche recevant les seuls composants que le tableau
    // « Overview of elements to declare and contribution bases » lui
    // rattache. Voir `composants_remuneration.dart`.
    //
    // Le mode simple actuel ne connaît que deux champs ; il passe donc par
    // l'adaptateur historique — `dBrut` devient la rémunération de base,
    // `dAvNat` rejoint la ligne des avantages. **Il emprunte pourtant le
    // même moteur d'assiettes que le futur mode avancé** : il n'y a qu'une
    // seule projection, pas deux implémentations à faire diverger.
    final composants = ComposantsRemuneration.depuisModeleHistorique(
      brut: voSalaire.dBrut,
      avantageNature: voSalaire.dAvNat,
    );

    // Minimum cotisable : l'assiette ne peut pas descendre sous le SSM,
    // proratisé aux heures pour un temps partiel.
    final double planchier = _minimumCotisable(voSalaire, p, heures);
    voSalaire.minimumCotisableApplique = planchier;

    /// Applique le plancher puis le plafond à une assiette brute.
    double borner(double assiette) {
      if (assiette < planchier) assiette = planchier;
      if (assiette > p.plafondCotisable) assiette = p.plafondCotisable;
      return assiette;
    }

    /// Assiette d'une branche, matrice puis bornes.
    ///
    /// **Chaque branche reste distincte, même quand deux d'entre elles
    /// coïncident aujourd'hui.** « Mutualité » et « maladie espèces » portent
    /// actuellement la même ligne dans la matrice CCSS, donc la même
    /// assiette — mais ce sont deux branches réglementaires séparées, qu'un
    /// texte futur peut faire diverger. Aucune équivalence structurelle n'est
    /// créée entre elles.
    double assietteDe(BrancheCotisation b) =>
        borner(_maths.myRound(composants.assietteBrute(b), 2));

    final double assietteSoins = assietteDe(BrancheCotisation.maladieSoins);
    final double assietteEspeces = assietteDe(BrancheCotisation.maladieEspeces);
    final double assiettePension = assietteDe(BrancheCotisation.pension);
    final double assietteAccident = assietteDe(BrancheCotisation.accident);
    final double assietteMutualite = assietteDe(BrancheCotisation.mutualite);
    final double assietteSanteTravail =
        assietteDe(BrancheCotisation.santeTravail);

    // La dépendance a sa propre assiette : **ni relevée au minimum, ni
    // réduite au plafond** (CCSS, « Assiettes de cotisation »). Elle ne passe
    // donc pas par `borner`.
    final double assietteDependanceBrute =
        _maths.myRound(composants.assietteBrute(BrancheCotisation.dependance), 2);

    voSalaire.dTxCMP = p.tauxPensionSalarie * 100;

    // ── Cotisations salariales ──────────────────────────────────────
    voSalaire.dCotisCMS =
        _cotisation(assietteSoins, p.tauxMaladieSoinsSalarie);
    voSalaire.dCotisCME = _cotisation(assietteEspeces, p.tauxEspecesSalarie);
    voSalaire.dCotisCMP = _cotisation(assiettePension, p.tauxPensionSalarie);

    // ── Contribution dépendance ─────────────────────────────────────
    // Assiette non bornée, diminuée de l'abattement publié, proratisé sous
    // 150 h. La base ne peut jamais être négative.
    final double abattement = _abattementDependance(p, heures);
    final double baseDependance =
        (assietteDependanceBrute - abattement) > 0
            ? (assietteDependanceBrute - abattement)
            : 0.0;
    voSalaire.dCotisDep = _cotisation(baseDependance, p.tauxDependance);

    // ── Cotisations patronales ──────────────────────────────────────
    voSalaire.dCotisSoinsPatr =
        _cotisation(assietteSoins, p.tauxMaladieSoinsEmployeur);
    voSalaire.dCotisEspecesPatr =
        _cotisation(assietteEspeces, p.tauxEspecesEmployeur);
    voSalaire.dCotisPensionPatr =
        _cotisation(assiettePension, p.tauxPensionEmployeur);

    // Le facteur a déjà été validé : il figure exactement au barème légal.
    final double tauxAccident = p.tauxAccident(voSalaire.facteurBonusMalus);
    voSalaire.tauxAccidentApplique = tauxAccident;
    voSalaire.dCotisASACPatr = _cotisation(assietteAccident, tauxAccident);

    // Classe validée en amont, ou classe 2 explicitement demandée.
    final double tauxMutu = voSalaire.nouvelAffilieMutualite
        ? p.tauxMutualiteNouvelAffilie
        : p.tauxMutualite(voSalaire.iMutualite)!;
    voSalaire.tauxMutualiteApplique = tauxMutu;

    // Assiette de la mutualité : **le numéraire mensuel seul**.
    //
    // SOURCE : CCSS, « Declare wages », tableau « Overview of elements to
    // declare and contribution bases » — consulté le 11/08/2026. La ligne
    // « Gratuities, financial participation, benefits in cash or in kind »
    // porte **No** en mutualité.
    //
    // Le moteur les y incluait, via `assiettePlafonnee` qui comprend
    // l'avantage en nature. Sur un avantage de 500 EUR en classe 1, cela
    // surfacturait 1,15 EUR par mois a l'employeur.
    //
    // La ligne « mutualite » de la matrice est **identique** a celle de
    // « maladie especes » : memes composants inclus, memes exclus. Les deux
    // partagent donc la meme assiette, ce que le code exprime directement.
    voSalaire.dCotisMutuPatr = _cotisation(assietteMutualite, tauxMutu);

    final double tauxSante =
        voSalaire.santeAuTravailApplicable ? p.tauxSanteTravail : 0.0;
    voSalaire.tauxSanteTravailApplique = tauxSante;
    voSalaire.dCotisSATPatr = _cotisation(assietteSanteTravail, tauxSante);

    // Compatibilité : ancien agrégat patronal « sécurité sociale ».
    voSalaire.dCotisSecuPatr = 0;

    // ── Impôt ───────────────────────────────────────────────────────
    // Seules les cotisations maladie et pension sont déductibles ;
    // la contribution dépendance ne réduit pas la base imposable.
    final Impots impot = Impots();
    impot.classe = voSalaire.iclasse;
    impot.imposable =
        composants.totalVerse - voSalaire.partsTrav() - voSalaire.dDeduc;
    impot.iAnnee = voSalaire.datePaieEffective.year;
    impot.baremeFiscal = p.baremeFiscal;
    voSalaire.dimposable = impot.imposable;

    if (!voSalaire.swTxImpots) {
      if (impot.calculImpot()) voSalaire.dImpot = impot.impot;
    } else {
      final double dTemp = _maths.myRound(
        (voSalaire.dimposable * voSalaire.dTxImpot).truncateToDouble() / 100,
        2,
      );
      // Même règle d'arrondi que le barème : la retenue tombe sur un
      // multiple de 0,10 €, qu'elle vienne d'un taux manuel ou d'une table.
      voSalaire.dImpot = _maths.planchierDixCentimes(dTemp);
    }

    // ── Crédits d'impôt ─────────────────────────────────────────────
    voSalaire.dCISSM = _calculCISSM(
      composants.totalVerse,
      heures,
      voSalaire.datePaieEffective,
      p.cissmMontantMax,
    );

    if (voSalaire.bCalculCI) {
      voSalaire.dCI = _calculCI(composants.totalVerse, p.millesimeCredits);
      if (p.millesimeCredits >= 2024) {
        voSalaire.dCICO2 =
            _calculCICO2(composants.totalVerse, p.millesimeCredits);
      }
      // CIC — reproduction du comportement de l'application iOS publiee.
      //
      // Le fichier `CalculSalaire.swift` fourni limite le CIC a 2023
      // (`if iAnnee < 2024 { if iAnnee == 2023 && iMois >= 6 { ... } }`),
      // mais le binaire reellement distribue l'applique **sans condition
      // d'annee** et **divise le resultat par deux**.
      //
      // Regle etablie par confrontation a l'application publiee, periode
      // 6/2026, classe 1 — quatre points, exacts au centime :
      //
      //   brut 1 200 -> CalculCIC = 2,40  -> affiche 1,20
      //   brut 1 300 -> CalculCIC = 4,18  -> affiche 2,09
      //   brut 2 000 -> CalculCIC = 6,65  -> affiche 3,33
      //   brut 5 000 -> CalculCIC = 44,00 -> affiche 22,00
      //
      // BASE LEGALE — correction d'une note anterieure erronee.
      //
      // Un commentaire precedent affirmait qu'aucun texte ne justifiait la
      // division par deux. C'est FAUX : le **projet de loi n° 8775**
      // (Resilienzpak 2026) porte des formules de CIC salarie qui comportent
      // explicitement le `/ 2`, avec application prevue du 01/06/2026 au
      // 31/12/2026 :
      //
      //   < 1 125          -> 0
      //   1 125 -> 1 250   -> ((brut - 1125) * 4/125) / 2
      //   1 250 -> 2 100   -> ((brut - 1250) * 3/850 + 4) / 2
      //   2 100 -> 4 600   -> ((brut - 2100) * 37/2500 + 7) / 2
      //   4 600 -> 9 500   -> 22
      //   ...              -> arrondi au cent superieur
      //
      // Notre implementation reproduit ces formules. Sept points releves sur
      // l'application iOS concordent au centime : 1 200 -> 1,20 ;
      // 1 300 -> 2,09 ; 2 000 -> 3,33 ; 3 000 -> 10,16 ; 4 000 -> 17,57 ;
      // 4 527,77 -> 21,47 ; 5 000 -> 22,00.
      //
      // RESERVE IMPORTANTE. Au 3 aout 2026 le dossier 8775 est toujours
      // « en commission » a la Chambre des Deputes : le texte n'est PAS
      // promulgue. Un credit verse sur une base non definitive est un risque.
      //
      // Ce risque n'est plus tacite : le CIC est desormais conditionne au
      // statut juridique de la periode et au mode d'execution du moteur.
      voSalaire.dCIC =
          _creditConjoncturel(voSalaire, p, composants.totalVerse);
    }

    if (p.millesimeCredits == 2023 && voSalaire.datePaieEffective.month < 4) {
      voSalaire.dCIE = _calculCIE(composants.totalVerse);
    }

    // ── Net ─────────────────────────────────────────────────────────
    final double net = voSalaire.dBrut -
        voSalaire.partsTrav() -
        voSalaire.dCotisDep -
        voSalaire.dImpot +
        voSalaire.dCI +
        voSalaire.dCICO2 +
        voSalaire.dCIC +
        voSalaire.dCISSM;

    voSalaire.dNet = _maths.myRound((net * 1000).truncateToDouble() / 1000, 2);
    voSalaire.dCoutTotPatr = voSalaire.coutEmployeur();

    _construireLignes(voSalaire, p, assietteSoins, assietteEspeces,
        assiettePension, assietteAccident, assietteMutualite,
        assietteSanteTravail,
        baseDependance, tauxAccident, tauxMutu, tauxSante);

    return true;
  }

  void _reinitialiserResultats(Salaire s) {
    s.dCotisCMS = 0;
    s.dCotisCME = 0;
    s.dCotisCMP = 0;
    s.dCotisDep = 0;
    s.dCotisSoinsPatr = 0;
    s.dCotisEspecesPatr = 0;
    s.dCotisPensionPatr = 0;
    s.dCotisSecuPatr = 0;
    s.dCotisMutuPatr = 0;
    s.dCotisASACPatr = 0;
    s.dCotisSATPatr = 0;
    s.dImpot = 0;
    s.dCI = 0;
    s.dCICO2 = 0;
    s.dCIC = 0;
    s.dCIE = 0;
    s.dCISSM = 0;
    s.dimposable = 0;
    s.lignes = [];

    // Le calcul recommence : ses propres avertissements aussi.
    //
    // Sans ce nettoyage, `rechercherBrutPourNet` — qui rappelle ce calcul des
    // centaines de fois — empilerait des centaines de copies du même message.
    // Les avertissements venant d'ailleurs, comme celui de la migration d'une
    // sauvegarde v1, sont conservés : ils ne sont pas produits ici.
    s.dispositionNonPromulgueeAppliquee = false;
    s.avertissements.removeWhere(messagesMoteur.contains);
  }

  /// Détail ligne à ligne, **chaque branche avec sa propre assiette**.
  ///
  /// Deux branches peuvent porter la même valeur — mutualité et maladie
  /// espèces aujourd'hui — sans partager de paramètre : elles restent
  /// séparées et versionnables indépendamment.
  void _construireLignes(
    Salaire s,
    ParametresPaie p,
    double assietteSoins,
    double assietteEspeces,
    double assiettePension,
    double assietteAccident,
    double assietteMutualite,
    double assietteSanteTravail,
    double baseDependance,
    double tauxAccident,
    double tauxMutu,
    double tauxSante,
  ) {
    final per = p.libellePeriode;
    s.lignes = [
      LigneCotisation(
        libelle: 'Maladie — soins de santé',
        assiette: assietteSoins,
        taux: p.tauxMaladieSoinsSalarie,
        montant: s.dCotisCMS,
        nature: NatureCotisation.salariale,
        periode: per,
      ),
      LigneCotisation(
        libelle: 'Maladie — prestations en espèces',
        assiette: assietteEspeces,
        taux: p.tauxEspecesSalarie,
        montant: s.dCotisCME,
        nature: NatureCotisation.salariale,
        periode: per,
      ),
      LigneCotisation(
        libelle: 'Pension',
        assiette: assiettePension,
        taux: p.tauxPensionSalarie,
        montant: s.dCotisCMP,
        nature: NatureCotisation.salariale,
        periode: per,
      ),
      LigneCotisation(
        libelle: 'Contribution dépendance',
        assiette: baseDependance,
        taux: p.tauxDependance,
        montant: s.dCotisDep,
        nature: NatureCotisation.salariale,
        periode: per,
      ),
      LigneCotisation(
        libelle: 'Maladie — soins de santé (employeur)',
        assiette: assietteSoins,
        taux: p.tauxMaladieSoinsEmployeur,
        montant: s.dCotisSoinsPatr,
        nature: NatureCotisation.patronale,
        periode: per,
      ),
      LigneCotisation(
        libelle: 'Maladie — espèces (employeur)',
        assiette: assietteEspeces,
        taux: p.tauxEspecesEmployeur,
        montant: s.dCotisEspecesPatr,
        nature: NatureCotisation.patronale,
        periode: per,
      ),
      LigneCotisation(
        libelle: 'Pension (employeur)',
        assiette: assiettePension,
        taux: p.tauxPensionEmployeur,
        montant: s.dCotisPensionPatr,
        nature: NatureCotisation.patronale,
        periode: per,
      ),
      LigneCotisation(
        libelle: 'Assurance accident',
        assiette: assietteAccident,
        taux: tauxAccident,
        montant: s.dCotisASACPatr,
        nature: NatureCotisation.patronale,
        periode: per,
      ),
      LigneCotisation(
        libelle: 'Mutualité des employeurs (classe ${s.iMutualite})',
        assiette: assietteMutualite,
        taux: tauxMutu,
        montant: s.dCotisMutuPatr,
        nature: NatureCotisation.patronale,
        periode: per,
      ),
      LigneCotisation(
        libelle: 'Santé au travail',
        assiette: assietteSanteTravail,
        taux: tauxSante,
        montant: s.dCotisSATPatr,
        nature: NatureCotisation.patronale,
        periode: per,
      ),
    ];
  }

  /// Minimum cotisable applicable aux assiettes maladie et pension.
  ///
  /// Règle retenue :
  ///  * temps plein sur un mois complet → minimum cotisable intégral ;
  ///  * temps partiel sur un mois complet → minimum proratisé selon les heures
  ///    déclarées, rapportées à 173 heures ;
  ///  * profil pour lequel le minimum ne s'applique pas → 0.
  ///
  /// Les mois incomplets sont refusés en amont par la validation : leur
  /// proratisation n'est pas implémentée.
  /// L'assurance dépendance n'est soumise **ni** au minimum **ni** au plafond.
  double _minimumCotisable(Salaire s, ParametresPaie p, double heures) {
    if (!s.minimumCotisableApplicable) return 0.0;
    if (s.typeTempsTravail == TypeTempsTravail.tempsPlein) {
      return p.minimumCotisable;
    }
    final double ratio = heures / heuresReference;
    final double proratise = p.minimumCotisable * (ratio > 1 ? 1 : ratio);
    return _maths.myRound(proratise, 2);
  }

  /// Abattement mensuel de l'assurance dépendance.
  ///
  /// Complet à partir de 150 heures déclarées ; en dessous, proratisé par
  /// rapport à 173 heures.
  ///
  /// La valeur complète vient du référentiel — publiée par le CCSS quand elle
  /// est connue, reconstituée depuis le quart du SSM sinon — et arrive déjà
  /// arrondie au centime. Elle n'est donc plus ré-arrondie ici : le faire
  /// serait au mieux inutile, au pire une seconde occasion de dériver.
  double _abattementDependance(ParametresPaie p, double heures) {
    final double complet = p.abattementDependanceComplet;
    if (heures >= seuilHeuresAbattementComplet) return complet;
    return _maths.myRound(complet * heures / heuresReference, 2);
  }

  /// Message affiché lorsqu'une disposition non promulguée est appliquée.
  ///
  /// Volontairement placé ici, sur une constante publique, pour que l'écran,
  /// le PDF et les tests parlent tous du même texte.
  static const String avertissementCicProjet =
      'Le crédit d\'impôt conjoncturel (CIC) appliqué repose sur le projet de '
      'loi n° 8775, qui n\'est pas promulgué à ce jour. Ce montant est '
      'indicatif : il peut changer ou disparaître si le texte est amendé ou '
      'abandonné.';

  /// Message affiché lorsque le mode `legal` écarte le CIC.
  static const String avertissementCicEcarte =
      'Mode « légal » : le crédit d\'impôt conjoncturel (CIC) n\'est pas '
      'appliqué, le projet de loi n° 8775 n\'étant pas promulgué. '
      'L\'application Apsal, elle, l\'applique.';

  /// Messages produits par le moteur lui-même.
  ///
  /// Ils sont retirés au début de chaque calcul, contrairement à ceux venant
  /// d'ailleurs — la migration d'une sauvegarde v1, par exemple, qui doit
  /// survivre à un recalcul.
  static const List<String> messagesMoteur = [
    avertissementCicProjet,
    avertissementCicEcarte,
  ];

  /// Crédit d'impôt conjoncturel, sous condition de force juridique.
  ///
  /// | Statut de la période | Mode `legal` | Mode `apsal` |
  /// |---|---|---|
  /// | `promulgue` | appliqué | appliqué |
  /// | `projet` | **nul** | appliqué **+ avertissement** |
  /// | `absent` | nul | nul |
  ///
  /// La formule elle-même est inchangée : `roundUP(CalculCIC(brut) / 2, 2)`.
  /// Seule sa mise en œuvre est désormais subordonnée au statut du texte.
  double _creditConjoncturel(
    Salaire voSalaire,
    ParametresPaie p,
    double brutSocial,
  ) {
    switch (p.cicStatut) {
      case StatutDisposition.absent:
        return 0.0;

      case StatutDisposition.projet:
        if (voSalaire.modeMoteur == ModeMoteur.legal) {
          // Rien n'est versé, mais le silence serait trompeur : l'utilisateur
          // qui compare avec Apsal doit comprendre l'écart.
          voSalaire.avertissements.add(avertissementCicEcarte);
          return 0.0;
        }
        voSalaire.dispositionNonPromulgueeAppliquee = true;
        voSalaire.avertissements.add(avertissementCicProjet);
        return _maths.roundUP(_calculCIC(brutSocial) / 2, 2);

      case StatutDisposition.promulgue:
        return _maths.roundUP(_calculCIC(brutSocial) / 2, 2);
    }
  }

  /// Montant d'une cotisation.
  ///
  /// La règle — troncature au millième puis arrondi commercial au centime —
  /// est inchangée. Seule son exécution l'est : elle passe par
  /// `ClsMaths.montantCotisation`, qui reste en arithmétique entière et ne
  /// laisse plus le bruit binaire décider du dernier centime.
  ///
  /// L'écriture précédente, `myRound(trunc(assiette × taux × 1000) / 1000, 2)`,
  /// se trompait d'un centime sur environ une ligne sur 167. Voir le
  /// commentaire de `ClsMaths.montantCotisation` pour la mesure complète.
  double _cotisation(double assiette, double taux) {
    return _maths.montantCotisation(assiette, taux);
  }

  // ── CISSM ─────────────────────────────────────────────────────────
  /// Crédit d'impôt salaire social minimum (art. 139quater L.I.R.).
  ///
  /// **Source de vérité : la loi**, et non l'application iOS en service.
  ///
  /// Article 139quater L.I.R., texte coordonné en vigueur au 1er janvier 2026.
  /// Sur le salaire mensuel brut, ou le brut mensuel **fictif** équivalent
  /// temps plein pour un temps partiel ou un mois incomplet :
  ///
  /// | Brut mensuel fictif | CISSM |
  /// |---|---|
  /// | < 1 800 € | 0 € |
  /// | 1 800 → 3 000 € | **81 €** (70 € jusqu'à l'année d'imposition 2024) |
  /// | > 3 000 → 3 600 € | `max / 600 × (3 600 − fictif)` |
  /// | ≥ 3 600 € | 0 € |
  ///
  /// Arrondi au **cent supérieur**. Le crédit obtenu sur le fictif est ensuite
  /// **proratisé** sur les heures effectivement rémunérées.
  ///
  /// Les exemples officiels de l'ACD sont reproduits au centime — voir le
  /// groupe F de `test/conformite_legale_test.dart` :
  ///
  /// | Exemple ACD | Attendu | Obtenu |
  /// |---|---|---|
  /// | 2 637,79 € temps plein | 81,00 | 81,00 |
  /// | 3 165,35 € temps plein | 58,68 | 58,68 |
  /// | 1 318,90 € mi-temps (86,5 h) | 40,50 | 40,50 |
  ///
  /// **Trois écarts de l'application iOS, volontairement NON reproduits** —
  /// aucun ne trouve de fondement dans l'article 139quater :
  ///
  ///  1. plafond de **70 €** au lieu de 81 € : montant de l'année
  ///     d'imposition 2024, périmé depuis ;
  ///  2. référence au **calendrier du mois** (jours ouvrés × 8, soit 176 h en
  ///     juin 2026) au lieu de la mensualisation à 173 h ;
  ///  3. **troncature du fictif à l'euro** (`Int()` en Swift), qui décale
  ///     l'exemple ACD n°2 de 5 centimes.
  ///
  /// Conséquence assumée : sur la plage 1 800-3 600 €, l'écran Flutter
  /// n'affiche pas les mêmes montants que l'application iOS. C'est la loi qui
  /// est suivie. L'écart est mesuré dans le groupe U.
  double _calculCISSM(
    double brutSocial,
    double heures,
    DateTime datePaie,
    double montantMax,
  ) {
    if (heures <= 0 || brutSocial <= 0) return 0.0;

    // Salaire mensuel fictif équivalent temps plein.
    //
    // La référence légale est la mensualisation à **173 h**, pas le calendrier
    // du mois. Pour un temps plein à 173 h, le fictif vaut donc exactement le
    // brut : on évite la division-multiplication, qui introduirait une erreur
    // de représentation binaire (3 456 / 173 × 173 ≠ 3 456 en `double`, d'où
    // 19,45 au lieu de 19,44).
    final double brutFictif = heures == heuresReference
        ? brutSocial
        : brutSocial / heures * heuresReference;

    double credit;
    if (brutFictif >= 1800.0 && brutFictif < 3000.0) {
      credit = montantMax;
    } else if (brutFictif >= 3000.0 && brutFictif <= 3600.0) {
      credit = _maths.roundUP((montantMax / 600) * (3600 - brutFictif), 2);
      if (credit > montantMax) credit = montantMax;
    } else {
      return 0.0;
    }

    // Proratisation légale : le crédit obtenu sur le fictif est ramené aux
    // heures effectivement rémunérées, arrondi au cent supérieur.
    if (heures < heuresReference) {
      credit = _maths.roundUP(credit * heures / heuresReference, 2);
    }

    return credit;
  }

  // ── Crédit d'impôt CO2 salarié ────────────────────────────────────
  double _calculCICO2(double brutSocial, int millesime) {
    final double annuel = brutSocial * 12;
    double m;
    if (millesime >= 2026) {
      if (annuel < 936) {
        m = 0;
      } else if (annuel < 40000) {
        m = 18;
      } else if (annuel < 80000) {
        m = (216 - (annuel - 40000) * 0.0054) / 12;
      } else {
        m = 0;
      }
    } else if (millesime == 2025) {
      if (annuel < 936) {
        m = 0;
      } else if (annuel < 40000) {
        m = 16;
      } else if (annuel < 80000) {
        m = (192 - (annuel - 40000) * 0.0048) / 12;
      } else {
        m = 0;
      }
    } else if (millesime == 2024) {
      if (annuel < 936) {
        m = 0;
      } else if (annuel < 40000) {
        m = 14;
      } else if (annuel < 80000) {
        m = (168 - (annuel - 40000) * 0.0042) / 12;
      } else {
        m = 0;
      }
    } else {
      m = 0; // Le CI-CO2 salarié n'existe pas avant l'année d'imposition 2024.
    }
    return _maths.roundUP(m, 2);
  }

  // ── Crédit d'impôt salarié ────────────────────────────────────────
  double _calculCI(double brutSocial, int millesime) {
    final double annuel = brutSocial * 12;
    double m;
    if (millesime >= 2024) {
      // CIS : 300 + (brut − 936) × 0,029 ; 600 €/an ; 600 − (brut − 40 000) × 0,015
      if (annuel < 936) {
        m = 0;
      } else if (annuel < 11266) {
        m = (300 + (annuel - 936) * 0.029) / 12;
      } else if (annuel < 40000) {
        m = 50;
      } else if (annuel < 80000) {
        m = (600 - (annuel - 40000) * 0.015) / 12;
      } else {
        m = 0;
      }
    } else {
      if (annuel < 936) {
        m = 0;
      } else if (annuel < 11266) {
        m = (396 + (annuel - 936) * 0.029) / 12;
      } else if (annuel < 40000) {
        m = 58;
      } else if (annuel < 80000) {
        m = (696 - (annuel - 40000) * 0.0174) / 12;
      } else {
        m = 0;
      }
    }
    return _maths.roundUP(m, 2);
  }

  // ── Crédit d'impôt conjoncturel (2023 uniquement) ─────────────────
  double _calculCIC(double brut) {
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

  // ── Crédit d'impôt énergie (janvier à mars 2023) ───────────────────
  double _calculCIE(double brut) {
    double m;
    if (brut < 79 || brut > 8333) {
      m = 0;
    } else if (brut < 3667) {
      m = 84;
    } else if (brut < 5667) {
      m = 84 - ((brut - 3667) * (8 / 2000));
    } else if (brut < 8334) {
      m = 76 - ((brut - 5667) * (76 / 2667));
    } else {
      m = 0;
    }
    return _maths.roundUP(m, 2);
  }
}
