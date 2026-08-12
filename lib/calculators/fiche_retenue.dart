/// Fiche de retenue d'impôt — modes, abattements, et absence de fiche.
///
/// SOURCES :
///  * ACD, « Pourquoi avoir besoin d'une fiche de retenue d'impôt »,
///    https://impotsdirects.public.lu/fr/salpens/fiche/pq_fiche.html
///    page mise à jour le 13/11/2025, consultée le 11/08/2026 ;
///  * RGD du 9 janvier 1974 relatif à la détermination de la retenue d'impôt
///    sur les salaires et les pensions — arrondis du barème mensuel.
library;

import 'cls_maths.dart';
import 'impots.dart';

/// Régime d'imposition applicable à une rémunération.
enum ModeFicheRetenue {
  /// Fiche principale : barème de la classe inscrite, déductions appliquées.
  principale,

  /// Fiche additionnelle.
  additionnelle,

  /// Taux fixe inscrit sur la fiche.
  tauxFixe,

  /// **Aucune fiche valide.** Voir [RetenueSansFiche].
  sansFiche,
}

/// Abattement de maintien dans la vie professionnelle — article 129g L.I.R.
///
/// SOURCES :
///  * Loi du 19 décembre 2025, **Mémorial A n° 623 du 22/12/2025**, document
///    parlementaire n° 8640 — nouvel article 129g L.I.R. ;
///  * ACD, newsletter du **25/02/2026** : « un nouvel abattement de revenu
///    imposable dit abattement de maintien dans la vie professionnelle
///    (« AMVP ») d'un maximum de **9 000 euros par an** et de **750 euros par
///    mois** », applicable **à partir de l'année d'imposition 2026** ;
///  * RGD du 13/02/2026, Mémorial A n° 70 — adapte la fiche de retenue
///    « afin de permettre à l'employeur de prendre en compte l'AMVP lors du
///    calcul de la retenue d'impôt sur les traitements et salaires » ;
///  * RGD du 13/02/2026, Mémorial A n° 69 — adapte le RGD du 09/01/1974 ;
///  * RGD du 13/02/2026, Mémorial A n° 71 — régularisation possible par
///    décompte annuel si l'employeur ne l'a pas accordé.
///
/// Statut : `LEGAL_CONFIRMED` sur l'existence, la date et les plafonds.
///
/// ## Ce que le moteur fait, et ne fait pas
///
/// **Il ne juge pas l'éligibilité.** Les conditions — être éligible à une
/// pension personnelle tout en poursuivant une activité — relèvent de l'ACD,
/// qui les traduit en une instruction portée par la fiche. Le RGD n° 70 est
/// explicite : la fiche est adaptée *pour permettre à l'employeur de prendre
/// en compte* l'abattement. L'employeur exécute, il n'arbitre pas.
///
/// Le moteur se borne donc à **lire l'instruction et à vérifier qu'elle
/// respecte les plafonds publiés**.
class AbattementMaintienVieProfessionnelle {
  /// Première année d'imposition concernée.
  static const int premiereAnnee = 2026;

  /// Plafonds publiés par l'ACD.
  static const double maximumAnnuel = 9000.00;
  static const double maximumMensuel = 750.00;

  /// Montants portés par la fiche, terminologie du format FPE.
  final double montantJournalier;
  final double montantMensuel;
  final double montantAnnuel;

  const AbattementMaintienVieProfessionnelle({
    this.montantJournalier = 0,
    this.montantMensuel = 0,
    this.montantAnnuel = 0,
  });

  /// Aucune instruction d'AMVP sur la fiche.
  static const AbattementMaintienVieProfessionnelle absent =
      AbattementMaintienVieProfessionnelle();

  bool get estRenseigne =>
      montantJournalier > 0 || montantMensuel > 0 || montantAnnuel > 0;

  /// L'instruction respecte-t-elle les plafonds publiés ?
  ///
  /// Une fiche dépassant le plafond n'est pas corrigée en silence : elle est
  /// signalée. Le moteur ne rabote pas une instruction de l'administration,
  /// il refuse de l'appliquer telle quelle.
  bool get respectePlafonds =>
      montantMensuel >= 0 &&
      montantMensuel <= maximumMensuel &&
      montantAnnuel >= 0 &&
      montantAnnuel <= maximumAnnuel &&
      montantJournalier >= 0;

  /// Abattement applicable à une allocation mensuelle d'une année donnée.
  ///
  /// Retourne 0 avant 2026 : l'abattement n'existait pas.
  double abattementMensuelPour(int annee) {
    if (annee < premiereAnnee) return 0.0;
    if (!respectePlafonds) return 0.0;
    return montantMensuel;
  }

  @override
  String toString() => 'AMVP(journalier: $montantJournalier, '
      'mensuel: $montantMensuel, annuel: $montantAnnuel)';
}

/// Abattements fiscaux applicables, chacun identifié séparément.
///
/// Le but de cette classe est qu'aucun montant ne soit soustrait « en
/// passant » au milieu du moteur. Chaque composante est nommée, sourcée, et
/// visible dans le résultat.
class AbattementsFiscaux {
  /// Déductions inscrites sur la fiche : frais de déplacement, dépenses
  /// spéciales, etc.
  final double deductionsFiche;

  /// Exemptions.
  final double exemptions;

  /// Autres abattements portés par la fiche.
  final double autresAbattementsFiche;

  /// **Abattement de maintien dans la vie professionnelle (AMVP).**
  ///
  /// Montant mensuel porté par la fiche de retenue, élément XML
  /// `AbattementMaintienVieProfessionnelle` / `MontantMensuel`.
  ///
  /// Voir [AbattementMaintienVieProfessionnelle] pour la source et les
  /// plafonds.
  final double amvpMensuel;

  const AbattementsFiscaux({
    this.deductionsFiche = 0,
    this.exemptions = 0,
    this.autresAbattementsFiche = 0,
    this.amvpMensuel = 0,
  });

  /// Construit les abattements depuis une fiche de retenue.
  ///
  /// L'AMVP n'est retenu que si l'année le permet et si l'instruction
  /// respecte les plafonds publiés.
  factory AbattementsFiscaux.depuisFiche({
    required int annee,
    double deductionsFiche = 0,
    double exemptions = 0,
    double autresAbattementsFiche = 0,
    AbattementMaintienVieProfessionnelle amvp =
        AbattementMaintienVieProfessionnelle.absent,
  }) =>
      AbattementsFiscaux(
        deductionsFiche: deductionsFiche,
        exemptions: exemptions,
        autresAbattementsFiche: autresAbattementsFiche,
        amvpMensuel: amvp.abattementMensuelPour(annee),
      );

  /// Total des abattements, sans qu'aucun ne se cache dans un autre.
  double get total =>
      deductionsFiche + exemptions + autresAbattementsFiche + amvpMensuel;

  /// Détail, pour affichage ou vérification.
  Map<String, double> get detail => {
        'déductions de la fiche': deductionsFiche,
        'exemptions': exemptions,
        'autres abattements': autresAbattementsFiche,
        'AMVP': amvpMensuel,
      };

  /// Applique les abattements à une rémunération semi-nette.
  ///
  /// **Point d'entrée unique de la chaîne fiscale.** Aucun montant n'est
  /// soustrait ailleurs dans le moteur : c'est la seule fonction qui réduit
  /// le revenu imposable, et son résultat est traçable composante par
  /// composante via [detail].
  ///
  /// L'AMVP est un **abattement de revenu imposable**. Il n'a aucun effet sur
  /// les assiettes CCSS ni sur les cotisations sociales — ce que les tests
  /// AMVP04 et AMVP05 vérifient.
  double appliquerA(double baseAvantAbattements) {
    final double r = baseAvantAbattements - total;
    return r > 0 ? r : 0.0;
  }
}

/// Résultat détaillé d'une retenue calculée en l'absence de fiche.
class ResultatSansFiche {
  /// Rémunération semi-nette **avant tout arrondi**.
  final double semiNetBrut;

  /// Base du barème : semi-net ramené au multiple inférieur de 5 €.
  final double baseBareme;

  /// Retenue du barème ordinaire de la classe 1.
  final double retenueBareme;

  /// Plancher : 33 % de la rémunération semi-nette **non arrondie**.
  final double minimum33;

  /// Retenue finale, ramenée au multiple inférieur de 0,10 €.
  final double retenue;

  /// Vrai lorsque le plancher de 33 % l'emporte sur le barème.
  final bool plancherApplique;

  const ResultatSansFiche({
    required this.semiNetBrut,
    required this.baseBareme,
    required this.retenueBareme,
    required this.minimum33,
    required this.retenue,
    required this.plancherApplique,
  });
}

/// Retenue en l'absence de fiche de retenue valide.
///
/// Texte de l'ACD, verbatim : « A défaut d'une fiche de retenue d'impôt,
/// l'employeur est obligé de déterminer la retenue d'impôt d'après les
/// dispositions tarifaires les plus onéreuses, c'est-à-dire la retenue
/// d'impôt correspondant au **barème de la retenue applicable à un salaire
/// ordinaire de la classe d'impôt 1** sans que cette retenue d'impôt puisse
/// être **inférieure à 33 % de la rémunération semi-nette**. »
class RetenueSansFiche {
  final ClsMaths _maths = ClsMaths();

  /// Taux plancher.
  static const double tauxPlancher = 0.33;

  /// Classe appliquée à défaut de fiche.
  static const int classeParDefaut = 100;

  /// Calcule la retenue.
  ///
  /// ## Où les arrondis interviennent, et pourquoi
  ///
  /// Le RGD du 9 janvier 1974 rattache le multiple inférieur de **5 €** à la
  /// détermination de la base du **barème**, et le multiple inférieur de
  /// **0,10 €** à la retenue mensuelle. L'ACD, elle, définit le plancher
  /// comme « 33 % de la rémunération semi-nette » — sans mention d'arrondi
  /// préalable.
  ///
  /// Le plancher porte donc sur le semi-net **brut**, pas sur la base
  /// arrondie du barème. Sur un semi-net de 3 004,99 €, l'écart entre les
  /// deux lectures atteint 1,65 €.
  ///
  /// ## L'ordre du plancher à 0,10 € n'a aucune importance
  ///
  /// La question restait ouverte : faut-il arrondir avant ou après le `max` ?
  /// Elle se dissout. `floorToTenCents` est **monotone croissante**, et pour
  /// toute fonction monotone `f` on a `f(max(a, b)) = max(f(a), f(b))` — le
  /// maximum vaut `a` ou `b`, et son image est la plus grande des deux
  /// images. Les deux ordres donnent le même résultat, toujours.
  ///
  /// Aucun mode alternatif n'est donc nécessaire. Le test NF07 fige cette
  /// équivalence.
  ResultatSansFiche calculer({
    required double semiNet,
    required String baremeFiscal,
  }) {
    final double base = _maths.planchierCinqEuros(semiNet);

    final impot = Impots()
      ..classe = classeParDefaut
      ..imposable = base
      ..baremeFiscal = baremeFiscal;
    impot.calculImpot();
    final double retenueBareme = impot.impot;

    final double minimum = semiNet > 0 ? semiNet * tauxPlancher : 0.0;
    final double retenu =
        retenueBareme >= minimum ? retenueBareme : minimum;

    return ResultatSansFiche(
      semiNetBrut: semiNet,
      baseBareme: base,
      retenueBareme: retenueBareme,
      minimum33: minimum,
      retenue: _maths.planchierDixCentimes(retenu),
      plancherApplique: minimum > retenueBareme,
    );
  }
}
