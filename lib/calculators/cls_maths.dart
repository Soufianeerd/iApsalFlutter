import 'dart:math';

/// Arrondis monétaires.
///
/// Ces deux fonctions décident du dernier centime de chaque ligne de paie.
/// Elles doivent donc arrondir la valeur **mathématique**, pas l'approximation
/// binaire qui la représente.
///
/// ## Le problème que ce fichier corrige
///
/// La version précédente écrivait `(dbVal * 100).ceilToDouble() / 100`.
/// C'est faux dès que `dbVal` vaut déjà un nombre entier de centimes, parce
/// que la multiplication par 100 peut retomber juste au-dessus de l'entier :
///
/// ```
/// 19.44 * 100  =  1944.0000000000002   ->  ceil = 1945  ->  19,45  ✗
/// 17.56 * 100  =  1755.9999999999998   ->  ceil = 1756  ->  17,56  ✓
/// ```
///
/// Le premier cas fait **sauter un centime entier**. Deux valeurs de
/// production en ont été victimes :
///
///  * CISSM à 3 456 € : 19,45 au lieu de 19,44 — `81 / 600 × 144` ;
///  * CIC à 4 000 € : 17,57 au lieu de 17,56 — `1900 × 37/2500 + 7` vaut
///    `35.120000000000005` et non 35,12.
///
/// L'application iOS d'origine souffre du même défaut ; son 17,57 n'est pas
/// une règle fiscale, c'est un artefact.
///
/// ## La correction
///
/// Avant d'arrondir, on regarde si la valeur mise à l'échelle est à un
/// cheveu d'un entier. Si oui, c'est **cet** entier qu'il faut retenir : la
/// valeur mathématique était exacte, seule sa représentation dérive.
///
/// La tolérance est **relative** à la grandeur, parce que l'écart entre deux
/// `double` voisins croît avec l'amplitude : négligeable sur 19,44 €, il vaut
/// environ 1,8 × 10⁻¹² sur 10 000 €.
///
/// Cette correction ne change rien quand la valeur est franchement entre deux
/// centimes : `17,565` continue de monter à `17,57`, comme le veut la règle
/// « arrondi au cent supérieur ».
class ClsMaths {
  /// Tolérance relative en deçà de laquelle on considère que la valeur mise à
  /// l'échelle *est* l'entier voisin.
  ///
  /// Les deux cas de production dérivaient de `1,2 × 10⁻¹⁶` en relatif,
  /// c'est-à-dire d'un seul « ULP » — le pas entre deux `double` voisins.
  /// `1e-12` laisse donc quatre ordres de grandeur de marge : assez pour
  /// absorber le bruit accumulé sur une chaîne d'une dizaine d'opérations,
  /// assez peu pour ne jamais gommer un montant réel.
  ///
  /// Une valeur plus laxiste serait fausse : à `1e-9`, un montant de
  /// 19,4400000001 € — supérieur à 19,44 € donc devant monter à 19,45 €
  /// selon la règle du cent supérieur — serait ramené à 19,44 €.
  static const double _tolerance = 1e-12;

  /// Ramène [x] à l'entier voisin s'il n'en diffère que par du bruit binaire.
  static double _degommer(double x) {
    if (!x.isFinite) return x;
    final double entier = x.roundToDouble();
    final double marge = _tolerance * max(1.0, x.abs());
    return (x - entier).abs() < marge ? entier : x;
  }

  /// Base imposable ramenée au **multiple inférieur de 5 €**, comme l'exige
  /// l'ACD avant application du barème.
  ///
  /// L'écriture d'origine, reprise du Swift, était :
  ///
  /// ```dart
  /// final m = imposable.floorToDouble();
  /// final t1 = ((m + 5.0001) / 10).floorToDouble();
  /// final t2 = ((m + 0.0001) / 10).floorToDouble();
  /// mntentier = (t1 - t2) > 0 ? (m / 10).floorToDouble() * 10 + 5
  ///                           : (m / 10).floorToDouble() * 10;
  /// ```
  ///
  /// Elle testait, par différence de deux divisions, si le chiffre des unités
  /// atteignait 5. En entiers, la même règle s'écrit `(euros ~/ 5) * 5` — et
  /// les deux epsilons, qui ne servaient qu'à protéger les divisions
  /// flottantes, deviennent sans objet. Équivalence vérifiée au centime de
  /// 0 à 100 000 €.
  double planchierCinqEuros(double montant) {
    if (!montant.isFinite) return montant;
    if (montant <= 0) return 0.0;
    final int euros = _degommer(montant).floorToDouble().toInt();
    return ((euros ~/ 5) * 5).toDouble();
  }

  /// Rémunération annuelle ramenée à l'**euro inférieur**.
  ///
  /// Règle de la circulaire L.I.R. n° 154quater/1 : le brut annuel servant au
  /// calcul du CIS et du CI-CO2 est arrondi au multiple inférieur de 1 €.
  double planchierEuro(double montant) {
    if (!montant.isFinite) return montant;
    if (montant <= 0) return 0.0;
    return _degommer(montant).floorToDouble();
  }

  /// Crédit d'impôt ramené au **cent supérieur**.
  ///
  /// Même règle que [roundUP], nommée d'après la circulaire 154quater qui
  /// l'impose pour les crédits bonifiés par allocation. Elle délègue, plutôt
  /// que de réimplémenter : deux écritures d'un même arrondi finiraient par
  /// diverger.
  double plafondCent(double montant) => roundUP(montant, 2);

  /// Retenue d'impôt ramenée au **multiple inférieur de 0,10 €**, règle ACD.
  ///
  /// > **Extraction à l'identique, epsilon compris.** La tolérance `0,0001`
  /// > est héritée du Swift. Elle joue le même rôle que `_degommer` — empêcher
  /// > qu'une valeur retombée juste sous un dixième ne perde un dixième
  /// > entier — mais elle est **absolue** et bien plus permissive : elle
  /// > remonte tout ce qui est à moins de 10⁻⁵ € sous la borne.
  /// >
  /// > Elle n'est pas resserrée. La conformité de la retenue est établie sur
  /// > 1 327 points du calculateur officiel de l'ACD avec cette tolérance ;
  /// > la modifier sans recampagne reviendrait à troquer une conformité
  /// > mesurée contre une élégance supposée.
  double planchierDixCentimes(double montant) {
    if (!montant.isFinite) return montant;
    return ((montant * 10) + 0.0001).floorToDouble() / 10;
  }

  /// Montant d'une cotisation : **troncature au millième**, puis **arrondi
  /// commercial au centime**, le tout en arithmétique entière.
  ///
  /// ## Le défaut que cette fonction corrige
  ///
  /// Le moteur écrivait `myRound(trunc(assiette × taux × 1000) / 1000, 2)`.
  /// Après la troncature, la valeur est un multiple exact du millième.
  /// Multipliée par 100 dans `myRound`, elle tombe donc sur un **demi-entier**
  /// — et `floor(x + 0,5)` laisse alors le dernier bit décider :
  ///
  /// ```
  /// 0,565 × 100  =  56.49999999999999   ->  floor(56,999…) = 56  ->  0,56 €
  /// valeur exacte : 56,5                ->  arrondi        = 57  ->  0,57 €
  /// ```
  ///
  /// `_degommer` n'y peut rien : il ramène vers l'**entier** voisin, or la
  /// cible est ici un demi-entier. Mesuré sur 14 900 010 combinaisons de dix
  /// taux du barème, entre 100 € et 15 000 € au centime : **89 594 montants
  /// faux d'un centime**, soit une ligne sur 167, dans un sens arbitraire.
  ///
  /// Cas visible sur la simulation à 5 000 € : assurance accident à 0,5525 %,
  /// `0,0065 × 0,85 = 0.0055249999999999995` puis
  /// `5 000 × ce taux × 1000 = 27624.999999999996` → tronqué à 27 624 au lieu
  /// de 27 625, d'où 27,62 € imprimé au lieu de **27,63 €**.
  ///
  /// ## La correction
  ///
  /// On ne quitte jamais les entiers après la mise à l'échelle : les millièmes
  /// sont un `int`, et l'arrondi commercial au centime s'écrit `(m + 5) ~/ 10`.
  /// Zéro divergence sur les 14 900 010 points, contre un calcul mené en
  /// fractions exactes.
  ///
  /// > **Réserve.** La troncature au millième est héritée du projet Swift ;
  /// > aucun texte du CCSS ne la prescrit à ma connaissance. Cette fonction
  /// > rend le comportement existant **déterministe**, elle ne prétend pas
  /// > établir la règle. Voir SPEC_MOTEUR_PAIE_LUXEMBOURG.md, points § 3.2
  /// > et Z1.
  double montantCotisation(double assiette, double taux) {
    if (!assiette.isFinite || !taux.isFinite) return 0.0;
    if (assiette <= 0 || taux <= 0) return 0.0;

    final double echelle = _degommer(assiette * taux * 1000);
    if (!echelle.isFinite) return 0.0;

    final int milliemes = echelle.truncateToDouble().toInt();
    return ((milliemes + 5) ~/ 10) / 100;
  }

  /// Arrondi commercial à [nPlaces] décimales (0,5 monte).
  ///
  /// Transcription de `clsMaths.myRound` du projet Swift, corrigée du bruit
  /// binaire décrit en tête de fichier.
  double myRound(double dbVal, int nPlaces) {
    if (!dbVal.isFinite) return dbVal;
    final double temp = pow(10.0, nPlaces).toDouble();
    final double echelle = _degommer(dbVal * temp);
    return (echelle + 0.5).floorToDouble() / temp;
  }

  /// Arrondi **par excès** à [decPlace] décimales — le « cent supérieur »
  /// qu'exigent l'article 139quater L.I.R. pour le CISSM et les textes
  /// régissant les autres crédits d'impôt.
  ///
  /// La version précédente déclarait [decPlace] mais **l'ignorait**, en
  /// codant 100 en dur. Le paramètre est désormais honoré. L'effet sur le
  /// calcul est nul : les huit appels du moteur passent tous `2`, et
  /// `pow(10, 2)` vaut exactement 100. C'est un piège désamorcé, pas un
  /// changement de comportement.
  double roundUP(double dbVal, int decPlace) {
    if (!dbVal.isFinite) return dbVal;
    final double temp = pow(10.0, decPlace).toDouble();
    return _degommer(dbVal * temp).ceilToDouble() / temp;
  }
}
