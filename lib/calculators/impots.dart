import 'bareme_impot.dart';
import 'cls_maths.dart';

class Impots {
  /// Arrondis réglementaires.
  ///
  /// Les deux règles de l'ACD — base au multiple inférieur de 5 €, retenue au
  /// multiple inférieur de 0,10 € — étaient écrites en clair, six et trois
  /// fois, au milieu du calcul du barème. Elles sont désormais nommées et
  /// portées par `ClsMaths`, qui rassemble tous les arrondis du moteur.
  final ClsMaths _maths = ClsMaths();

  int iAnnee = -1;
  double imposable = 0;
  int classe = -1;
  int joursimpot = -1;
  double impot = 0;

  /// Montant en deçà duquel la retenue n'est pas prélevée.
  ///
  /// Source : calculateur officiel ACD (https://saturn.etat.lu/cobar).
  /// Vérifié sur les trois classes : un impôt calculé inférieur à 1,00 EUR
  /// est ramené à zéro (classe 1 à 1 195 EUR, classe 2 à 2 300 EUR,
  /// classe 1a à 2 295 EUR).
  static const double seuilNonPerception = 1.0;

  /// Barème mensuel RTS à appliquer, fourni par les paramètres datés.
  /// Valeurs : 'bareme2025' | 'bareme2024' | 'bareme2017'.
  /// Si vide, le barème est déduit de [iAnnee] (compatibilité).
  String baremeFiscal = '';

  bool calculImpot() {
    final String bareme = baremeFiscal.isNotEmpty
        ? baremeFiscal
        : (iAnnee >= 2025
              ? 'bareme2025'
              : (iAnnee == 2024 ? 'bareme2024' : 'bareme2017'));

    switch (bareme) {
      case 'bareme2025':
        impot = calculImpot2025(imposable, classe);
        break;
      case 'bareme2024':
        impot = calculImpot2024(imposable, classe);
        break;
      default:
        impot = calculImpot2017(imposable, classe);
        break;
    }
    return true;
  }

  double calculImpot2025(double parimposable, int parclasse) {
    double dImpot = 0;
    double txSolid = 1.04;
    double deducSolid = 0;

    // Regle ACD : la base est ramenee au multiple inferieur de 5 EUR avant
    // application du bareme. L'ecriture d'origine testait le chiffre des
    // unites par difference de deux divisions ; elle est desormais nommee et
    // menee en entiers. Equivalence verifiee au centime de 0 a 100 000 EUR.
    final double mntentier = _maths.planchierCinqEuros(parimposable);

    BaremeImpot monBareme = BaremeImpot();
    monBareme.classe = parclasse;
    monBareme.mntimposable = mntentier;

    if (monBareme.bareme2025()) {
      dImpot =
          ((mntentier * monBareme.pourcentage) / 100) - monBareme.mntdeductible;
      dImpot = _maths.planchierDixCentimes(dImpot);

      // Seuil de non-perception : en deca de 1,00 EUR la retenue n'est pas
      // prelevee. Regle etablie par confrontation au calculateur officiel
      // de l'ACD (saturn.etat.lu/cobar), campagne du 01/08/2026.
      if (dImpot < seuilNonPerception) return 0;

      txSolid = 1.07;
      deducSolid = 0;

      switch (parclasse) {
        case 100:
          if (mntentier > 12585) {
            txSolid = 1.09;
            deducSolid = 77.65;
          }
          break;
        case 200:
          if (mntentier > 25085) {
            txSolid = 1.09;
            deducSolid = 155.30;
          }
          break;
        case 300:
          if (mntentier > 12585) {
            txSolid = 1.09;
            deducSolid = 73.78;
          }
          break;
        default:
          txSolid = 1.07;
          deducSolid = 0;
      }

      double iTemp = (dImpot * txSolid) * 1000;
      dImpot = (iTemp / 1000) - deducSolid;
      dImpot = _maths.planchierDixCentimes(dImpot);
    }
    return dImpot;
  }

  double calculImpot2024(double parimposable, int parclasse) {
    double dImpot = 0;
    double txSolid = 1.04;
    double deducSolid = 0;

    // Regle ACD : la base est ramenee au multiple inferieur de 5 EUR avant
    // application du bareme. L'ecriture d'origine testait le chiffre des
    // unites par difference de deux divisions ; elle est desormais nommee et
    // menee en entiers. Equivalence verifiee au centime de 0 a 100 000 EUR.
    final double mntentier = _maths.planchierCinqEuros(parimposable);

    BaremeImpot monBareme = BaremeImpot();
    monBareme.classe = parclasse;
    monBareme.mntimposable = mntentier;

    if (monBareme.bareme2024()) {
      dImpot =
          ((mntentier * monBareme.pourcentage) / 100) - monBareme.mntdeductible;
      dImpot = _maths.planchierDixCentimes(dImpot);

      // Seuil de non-perception : en deca de 1,00 EUR la retenue n'est pas
      // prelevee. Regle etablie par confrontation au calculateur officiel
      // de l'ACD (saturn.etat.lu/cobar), campagne du 01/08/2026.
      if (dImpot < seuilNonPerception) return 0;

      txSolid = 1.07;
      deducSolid = 0;

      switch (parclasse) {
        case 100:
          if (mntentier > 12585) {
            txSolid = 1.09;
            deducSolid = 79.014;
          }
          break;
        case 200:
          if (mntentier > 25085) {
            txSolid = 1.09;
            deducSolid = 158.028;
          }
          break;
        case 300:
          if (mntentier > 12585) {
            txSolid = 1.09;
            deducSolid = 77.724;
          }
          break;
        default:
          txSolid = 1.07;
          deducSolid = 0;
      }

      double iTemp = (dImpot * txSolid) * 1000;
      dImpot = (iTemp / 1000) - deducSolid;
      dImpot = _maths.planchierDixCentimes(dImpot);
    }
    return dImpot;
  }

  double calculImpot2017(double parimposable, int parclasse) {
    double dImpot = 0;
    double txSolid = 1.04;
    double deducSolid = 0;

    // Regle ACD : la base est ramenee au multiple inferieur de 5 EUR avant
    // application du bareme. L'ecriture d'origine testait le chiffre des
    // unites par difference de deux divisions ; elle est desormais nommee et
    // menee en entiers. Equivalence verifiee au centime de 0 a 100 000 EUR.
    final double mntentier = _maths.planchierCinqEuros(parimposable);

    BaremeImpot monBareme = BaremeImpot();
    monBareme.classe = parclasse;
    monBareme.mntimposable = mntentier;

    if (monBareme.bareme2017()) {
      dImpot =
          ((mntentier * monBareme.pourcentage) / 100) - monBareme.mntdeductible;
      dImpot = _maths.planchierDixCentimes(dImpot);

      // Seuil de non-perception : en deca de 1,00 EUR la retenue n'est pas
      // prelevee. Regle etablie par confrontation au calculateur officiel
      // de l'ACD (saturn.etat.lu/cobar), campagne du 01/08/2026.
      if (dImpot < seuilNonPerception) return 0;

      txSolid = 1.07;
      deducSolid = 0;

      switch (parclasse) {
        case 100:
          if (mntentier > 12585) {
            txSolid = 1.09;
            deducSolid = 81.010;
          }
          break;
        case 200:
          if (mntentier > 25085) {
            txSolid = 1.09;
            deducSolid = 162.022;
          }
          break;
        case 300:
          if (mntentier > 12585) {
            txSolid = 1.09;
            deducSolid = 79.832;
          }
          break;
        default:
          txSolid = 1.07;
          deducSolid = 0;
      }

      double iTemp = (dImpot * txSolid) * 1000;
      dImpot = (iTemp / 1000) - deducSolid;
      dImpot = _maths.planchierDixCentimes(dImpot);
    }
    return dImpot;
  }
}
