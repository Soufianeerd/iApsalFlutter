import '../models/salaire.dart';
import 'impots.dart';
import 'cls_maths.dart';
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
    // Le brut social comprend les avantages en nature.
    final double brutSocial = voSalaire.dBrut + voSalaire.dAvNat;

    // Minimum cotisable : l'assiette maladie et pension ne peut pas descendre
    // sous le SSM, proratisé aux heures pour un temps partiel.
    final double planchier = _minimumCotisable(voSalaire, p, heures);
    voSalaire.minimumCotisableApplique = planchier;
    final double assietteMinimee =
        brutSocial < planchier ? planchier : brutSocial;

    final double assiettePlafonnee = assietteMinimee > p.plafondCotisable
        ? p.plafondCotisable
        : assietteMinimee;

    // L'assiette « prestations en espèces » retient le brut en numéraire seul.
    double assietteEspeces = _maths.myRound(voSalaire.dBrut, 2);
    if (assietteEspeces < planchier) assietteEspeces = planchier;
    if (assietteEspeces > p.plafondCotisable) {
      assietteEspeces = p.plafondCotisable;
    }

    voSalaire.dTxCMP = p.tauxPensionSalarie * 100;

    // ── Cotisations salariales ──────────────────────────────────────
    voSalaire.dCotisCMS =
        _cotisation(assiettePlafonnee, p.tauxMaladieSoinsSalarie);
    voSalaire.dCotisCME = _cotisation(assietteEspeces, p.tauxEspecesSalarie);
    voSalaire.dCotisCMP =
        _cotisation(assiettePlafonnee, p.tauxPensionSalarie);

    // ── Contribution dépendance ─────────────────────────────────────
    // Assiette NON plafonnée, abattement = SSM / 4, proratisé sous 150 h.
    // La base ne peut jamais être négative.
    final double abattement = _abattementDependance(p, heures);
    final double baseDependance =
        (brutSocial - abattement) > 0 ? (brutSocial - abattement) : 0.0;
    voSalaire.dCotisDep = _cotisation(baseDependance, p.tauxDependance);

    // ── Cotisations patronales ──────────────────────────────────────
    voSalaire.dCotisSoinsPatr =
        _cotisation(assiettePlafonnee, p.tauxMaladieSoinsEmployeur);
    voSalaire.dCotisEspecesPatr =
        _cotisation(assietteEspeces, p.tauxEspecesEmployeur);
    voSalaire.dCotisPensionPatr =
        _cotisation(assiettePlafonnee, p.tauxPensionEmployeur);

    // Le facteur a déjà été validé : il figure exactement au barème légal.
    final double tauxAccident = p.tauxAccident(voSalaire.facteurBonusMalus);
    voSalaire.tauxAccidentApplique = tauxAccident;
    voSalaire.dCotisASACPatr = _cotisation(assiettePlafonnee, tauxAccident);

    // Classe validée en amont, ou classe 2 explicitement demandée.
    final double tauxMutu = voSalaire.nouvelAffilieMutualite
        ? p.tauxMutualiteNouvelAffilie
        : p.tauxMutualite(voSalaire.iMutualite)!;
    voSalaire.tauxMutualiteApplique = tauxMutu;
    voSalaire.dCotisMutuPatr = _cotisation(assiettePlafonnee, tauxMutu);

    final double tauxSante =
        voSalaire.santeAuTravailApplicable ? p.tauxSanteTravail : 0.0;
    voSalaire.tauxSanteTravailApplique = tauxSante;
    voSalaire.dCotisSATPatr = _cotisation(assiettePlafonnee, tauxSante);

    // Compatibilité : ancien agrégat patronal « sécurité sociale ».
    voSalaire.dCotisSecuPatr = 0;

    // ── Impôt ───────────────────────────────────────────────────────
    // Seules les cotisations maladie et pension sont déductibles ;
    // la contribution dépendance ne réduit pas la base imposable.
    final Impots impot = Impots();
    impot.classe = voSalaire.iclasse;
    impot.imposable =
        brutSocial - voSalaire.partsTrav() - voSalaire.dDeduc;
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
      voSalaire.dImpot = ((dTemp * 10) + 0.0001).floorToDouble() / 10;
    }

    // ── Crédits d'impôt ─────────────────────────────────────────────
    voSalaire.dCISSM = _calculCISSM(
      brutSocial,
      heures,
      voSalaire.datePaieEffective,
      p.cissmMontantMax,
    );

    if (voSalaire.bCalculCI) {
      voSalaire.dCI = _calculCI(brutSocial, p.millesimeCredits);
      if (p.millesimeCredits >= 2024) {
        voSalaire.dCICO2 = _calculCICO2(brutSocial, p.millesimeCredits);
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
      // ATTENTION : aucune base legale n'a ete identifiee pour ce
      // comportement. Le CIC etait une mesure conjoncturelle de 2023,
      // abrogee depuis, et la division par deux ne correspond a aucun
      // texte. Il est reproduit sur demande explicite du proprietaire du
      // produit, pour parite avec l'application iOS en service.
      // Voir AUDIT_FINAL_MIGRATION_SWIFT_FLUTTER.md, section 2.2.
      voSalaire.dCIC = _maths.roundUP(_calculCIC(brutSocial) / 2, 2);
    }

    if (p.millesimeCredits == 2023 && voSalaire.datePaieEffective.month < 4) {
      voSalaire.dCIE = _calculCIE(brutSocial);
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

    _construireLignes(voSalaire, p, assiettePlafonnee, assietteEspeces,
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
  }

  void _construireLignes(
    Salaire s,
    ParametresPaie p,
    double assiettePlafonnee,
    double assietteEspeces,
    double baseDependance,
    double tauxAccident,
    double tauxMutu,
    double tauxSante,
  ) {
    final per = p.libellePeriode;
    s.lignes = [
      LigneCotisation(
        libelle: 'Maladie — soins de santé',
        assiette: assiettePlafonnee,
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
        assiette: assiettePlafonnee,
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
        assiette: assiettePlafonnee,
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
        assiette: assiettePlafonnee,
        taux: p.tauxPensionEmployeur,
        montant: s.dCotisPensionPatr,
        nature: NatureCotisation.patronale,
        periode: per,
      ),
      LigneCotisation(
        libelle: 'Assurance accident',
        assiette: assiettePlafonnee,
        taux: tauxAccident,
        montant: s.dCotisASACPatr,
        nature: NatureCotisation.patronale,
        periode: per,
      ),
      LigneCotisation(
        libelle: 'Mutualité des employeurs (classe ${s.iMutualite})',
        assiette: assiettePlafonnee,
        taux: tauxMutu,
        montant: s.dCotisMutuPatr,
        nature: NatureCotisation.patronale,
        periode: per,
      ),
      LigneCotisation(
        libelle: 'Santé au travail',
        assiette: assiettePlafonnee,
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
  /// Complet (SSM / 4) à partir de 150 heures déclarées ; en dessous,
  /// proratisé par rapport à 173 heures.
  double _abattementDependance(ParametresPaie p, double heures) {
    final double complet = p.abattementDependanceComplet;
    if (heures >= seuilHeuresAbattementComplet) {
      return _maths.myRound(complet, 2);
    }
    return _maths.myRound(complet * heures / heuresReference, 2);
  }

  double _cotisation(double assiette, double taux) {
    if (assiette <= 0 || taux <= 0) return 0.0;
    final double brut = assiette * taux * 1000;
    return _maths.myRound(brut.truncateToDouble() / 1000, 2);
  }

  // ── CISSM ─────────────────────────────────────────────────────────
  /// Crédit d'impôt salaire social minimum (art. 139quater L.I.R.).
  ///
  /// Méthode officielle (ACD, « Exemples de calcul du CISSM ») :
  ///  1. reconstituer un salaire mensuel FICTIF à temps plein :
  ///     brut × heures théoriques du mois ÷ heures réellement déclarées ;
  ///  2. appliquer le barème au salaire fictif ;
  ///  3. proratiser le crédit obtenu : × heures réelles ÷ heures théoriques.
  ///
  /// Montant maximal : 70 € jusqu'à l'année d'imposition 2024,
  /// 81 € à partir de l'année d'imposition 2025.
  double _calculCISSM(
    double brutSocial,
    double heures,
    DateTime datePaie,
    double montantMax,
  ) {
    if (heures <= 0 || brutSocial <= 0) return 0.0;

    final int heuresTheoriques = _heuresTheoriquesMois(datePaie);
    if (heuresTheoriques <= 0) return 0.0;

    final double brutFictif = _maths.myRound(
      (brutSocial / heures * heuresTheoriques * 1000).truncateToDouble() / 1000,
      2,
    );

    double theorique;
    if (brutFictif >= 1800.0 && brutFictif < 3000.0) {
      theorique = montantMax;
    } else if (brutFictif >= 3000.0 && brutFictif <= 3600.0) {
      theorique = (montantMax / 600) * (3600 - brutFictif);
      theorique = _maths.roundUP(theorique, 2);
      if (theorique > montantMax) theorique = montantMax;
    } else {
      return 0.0;
    }

    // Proratisation sur les heures réellement déclarées.
    if (heures >= heuresTheoriques) return theorique;
    return _maths.roundUP(theorique * heures / heuresTheoriques, 2);
  }

  /// Heures théoriques d'un mois complet à temps plein selon le calendrier
  /// CCSS : jours ouvrés (lundi à vendredi, jours fériés légaux inclus) × 8.
  int _heuresTheoriquesMois(DateTime date) {
    final int annee = date.year;
    final int mois = date.month;
    final int nbJours = DateTime(annee, mois + 1, 0).day;
    int ouvres = 0;
    for (int j = 1; j <= nbJours; j++) {
      final int js = DateTime(annee, mois, j).weekday;
      if (js >= DateTime.monday && js <= DateTime.friday) ouvres++;
    }
    return ouvres * 8;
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
