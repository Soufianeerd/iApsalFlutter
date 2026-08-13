import 'package:flutter/services.dart' show rootBundle;

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../calculators/calcul_salaire.dart';
import '../l10n/libelles_resultat.dart';
import '../models/salaire.dart';

/// Construction du document PDF de simulation.
///
/// Extrait de `ResultatPage._genererEtPartagerPDF` afin que l'ecran et les
/// tests appellent exactement le meme code. La fonction ne fait que batir et
/// serialiser le document : le partage (`Printing.sharePdf`, qui exige un
/// canal de plateforme) reste a la charge de l'appelant.
class PdfSimulationService {
  const PdfSimulationService();

  /// Remplace les caracteres typographiques que la police Helvetica du paquet
  /// `pdf` ne sait pas dessiner.
  ///
  /// Sans cela, le document affichait des losanges noirs a la place du tiret
  /// cadratin : « Maladie <?> soins de sante ». Helvetica ne couvre que
  /// Latin-1 ; U+2014 et les apostrophes courbes en sortent.
  ///
  /// Cet assainissement ne concerne que la **ponctuation**. La couverture des
  /// alphabets, elle, passe desormais par les polices Noto embarquees : voir
  /// [themePourLangue].
  static String assainir(String texte) {
    const remplacements = <String, String>{
      '—': '-', // — tiret cadratin
      '–': '-', // – tiret demi-cadratin
      '−': '-', // − signe moins
      '’': "'", // ’ apostrophe courbe
      '‘': "'", // ‘
      '“': '"', // “
      '”': '"', // ”
      '…': '...', // … points de suspension
      ' ': ' ', // espace insecable
      ' ': ' ', // espace fine insecable
      '­': '', // trait d'union conditionnel
    };
    var r = texte;
    remplacements.forEach((de, vers) => r = r.replaceAll(de, vers));
    return r;
  }

  /// Langues dont l'alphabet exige une police embarquee.
  ///
  /// Helvetica, la police par defaut du paquet `pdf`, ne couvre que Latin-1.
  /// Sans police adaptee, un document en russe ou en arabe ne contient que
  /// des losanges noirs — il est produit sans erreur, et illisible.
  ///
  /// **La premiere famille est la police principale, les suivantes sont des
  /// secours.** Ce n'est pas un raffinement : une fiche de paie en arabe
  /// contient beaucoup de latin — « Simulation Salariale - iApsal », CISSM,
  /// CIC, les chiffres, le signe %. Or Noto Sans Arabic ne contient aucun
  /// glyphe latin. Une premiere version, sans secours, produisait un document
  /// ou l'arabe s'affichait et **tout le latin disparaissait** ; le journal
  /// des tests le disait — « Unable to find a font to draw "S" » — mais aucun
  /// test ne le voyait.
  ///
  /// Noto Sans couvre latin, grec et cyrillique : le russe se suffit donc a
  /// lui-meme.
  ///
  /// Le chinois **n'y figure pas** : voir la limite en tete de
  /// [themePourLangue].
  static const Map<String, List<String>> famillesPourLangue =
      <String, List<String>>{
        'ru': ['NotoSans'], // latin + cyrillique dans un seul fichier
        'ar': ['NotoSansArabic', 'NotoSans'], // arabe, puis latin en secours
      };

  /// Cache des polices deja chargees.
  ///
  /// Un fichier Noto pese de 230 a 630 Ko ; le relire a chaque generation
  /// serait couteux, et les tests en produisent des dizaines.
  static final Map<String, pw.Font> _cache = <String, pw.Font>{};

  /// Charge une police depuis les assets.
  static Future<pw.Font> _police(String nomFichier) async {
    final dejaLa = _cache[nomFichier];
    if (dejaLa != null) return dejaLa;
    final donnees = await rootBundle.load('assets/fonts/$nomFichier.ttf');
    final f = pw.Font.ttf(donnees);
    _cache[nomFichier] = f;
    return f;
  }

  /// Theme typographique adapte a la langue, ou `null` si Helvetica suffit.
  ///
  /// Les sept langues a alphabet latin — fr, en, de, lb, es, it, pt — passent
  /// par Helvetica comme avant : aucune regression de mise en page, aucun
  /// poids ajoute au rendu.
  ///
  /// > **LIMITE ASSUMEE — le chinois.** Aucune police ne couvre les
  /// > ideogrammes en moins de 8 Mo ; les fichiers Noto Sans SC pesent une
  /// > dizaine de megaoctets, contre 1,7 Mo pour les deux familles
  /// > embarquees ici. Le PDF en chinois reste donc illisible. Le corriger
  /// > demande une decision de produit sur la taille de l'application, pas
  /// > une ligne de code : il suffirait de deposer `NotoSansSC-Regular.ttf`
  /// > et `NotoSansSC-Bold.ttf` dans `assets/fonts/` et d'ajouter
  /// > `'zh': ['NotoSansSC', 'NotoSans']` a [famillesPourLangue].
  static Future<pw.ThemeData?> themePourLangue(String codeLangue) async {
    final familles = famillesPourLangue[codeLangue];
    if (familles == null || familles.isEmpty) return null;

    final principale = familles.first;
    final secours = <pw.Font>[];
    for (final f in familles.skip(1)) {
      secours
        ..add(await _police('$f-Regular'))
        ..add(await _police('$f-Bold'));
    }

    return pw.ThemeData.withFont(
      base: await _police('$principale-Regular'),
      bold: await _police('$principale-Bold'),
      fontFallback: secours,
    );
  }

  /// Construit le document sans le serialiser.
  ///
  /// [theme] provient de [themePourLangue]. Il est passe en parametre plutot
  /// que resolu ici pour que cette methode reste **synchrone** : les tests
  /// existants l'appellent ainsi, et le chargement d'un asset ne l'est pas.
  pw.Document construireDocument({
    required Salaire salaire,
    required LibellesResultat lib,
    required String libellePartsPatronales,
    pw.ThemeData? theme,
  }) {
    final pdf = pw.Document(theme: theme);
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        theme: theme,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Text(
                "Simulation Salariale - iApsal",
                style: pw.TextStyle(
                  fontSize: 24,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.purple800,
                ),
              ),
              pw.SizedBox(height: 30),

              _ligne("${lib.brut} :", salaire.dBrut),
              _ligne("${lib.avantageNature} :", salaire.dAvNat),
              _ligne(
                "${lib.totalBrut} :",
                salaire.totalBrut(),
                isBold: true,
                color: PdfColors.purple800,
              ),

              pw.Divider(),
              pw.Text(
                assainir("${lib.cotisations} :"),
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.purple800,
                ),
              ),
              _ligne("${lib.soins} :", salaire.dCotisCMS, indent: true),
              _ligne("${lib.especes} :", salaire.dCotisCME, indent: true),
              _ligne(
                "${lib.pension} (${salaire.dTxCMP.toStringAsFixed(2)} %) :",
                salaire.dCotisCMP,
                indent: true,
              ),
              _ligne(
                "${lib.totalCotisationsSalariales} :",
                salaire.partsTrav(),
                isBold: true,
                color: PdfColors.purple800,
              ),

              pw.Divider(),
              pw.Text(
                assainir("${lib.contributions} :"),
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.purple800,
                ),
              ),
              _ligne("${lib.abattements} :", salaire.dDeduc, indent: true),
              _ligne("${lib.imposable} :", salaire.dimposable, indent: true),
              _ligne(
                "${lib.impots} :",
                salaire.dImpot,
                isBold: true,
                color: PdfColors.purple800,
              ),
              _ligne("CISSM :", salaire.dCISSM, indent: true),
              _ligne("${lib.creditImpot} :", salaire.dCI, indent: true),
              if (salaire.dCIE > 0) _ligne("CIE :", salaire.dCIE, indent: true),
              if (salaire.dCIM > 0) _ligne("CIM :", salaire.dCIM, indent: true),
              // CI-CO2 et CIC etaient exclusifs : a partir de 2024 seul le
              // CI-CO2 s'affichait, et le CIC — bien qu'ajoute au net —
              // restait invisible. Le total du document ne se verifiait donc
              // pas ligne par ligne. Les deux sont desormais affiches des
              // qu'ils sont non nuls.
              if (salaire.dCICO2 > 0)
                _ligne("CI-CO2 :", salaire.dCICO2, indent: true),
              if (salaire.dCIC > 0) _ligne("CIC :", salaire.dCIC, indent: true),

              pw.Divider(),
              _ligne(
                "${lib.avantageNature} :",
                salaire.dAvNat,
                color: PdfColors.purple800,
              ),
              _ligne(
                "${lib.dependance} :",
                salaire.dCotisDep,
                color: PdfColors.purple800,
              ),

              pw.Divider(thickness: 2),
              _ligne(
                "${lib.salaireNet} :",
                salaire.dNet,
                isBold: true,
                color: PdfColors.purple800,
              ),

              pw.SizedBox(height: 20),
              pw.Text(
                assainir(libellePartsPatronales),
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.purple800,
                ),
              ),
              for (final ligne in salaire.lignes.where(
                (l) => l.nature == NatureCotisation.patronale,
              ))
                _ligne(
                  "${ligne.libelle} (${ligne.tauxLibelle} %) :",
                  ligne.montant,
                  indent: true,
                ),
              _ligne(
                "${lib.cotisationsPatronales} :",
                salaire.cotisationsPatronales(),
                color: PdfColors.grey700,
              ),
              _ligne(
                "${lib.coutEmployeur} :",
                salaire.coutEmployeur(),
                isBold: true,
                color: PdfColors.grey700,
              ),

              // Avertissement de force juridique.
              //
              // Un document imprimé circule et sert d'appui à des décisions.
              // S'il contient un crédit fondé sur un texte non promulgué, il
              // doit le dire — sur le papier, pas seulement à l'écran.
              if (salaire.dispositionNonPromulgueeAppliquee) ...[
                pw.SizedBox(height: 12),
                pw.Container(
                  width: double.infinity,
                  padding: const pw.EdgeInsets.all(8),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.orange700),
                  ),
                  child: pw.Text(
                    assainir(CalculSalaire.avertissementCicProjet),
                    style: const pw.TextStyle(
                      color: PdfColors.orange900,
                      fontSize: 9,
                    ),
                  ),
                ),
              ],

              pw.Spacer(),
              pw.Text(
                assainir(
                  "(c) Proximus NXT Apsal - ${lib.periodeReglementaire} : "
                  "${salaire.libellePeriode}",
                ),
                textAlign: pw.TextAlign.center,
                style: const pw.TextStyle(color: PdfColors.red, fontSize: 10),
              ),
            ],
          );
        },
      ),
    );

    return pdf;
  }

  /// Construit le document et renvoie ses octets.
  /// Construit le document et renvoie ses octets.
  ///
  /// [codeLangue] determine la police embarquee. Omis, le document est produit
  /// en Helvetica — correct pour les sept langues a alphabet latin, illisible
  /// pour le russe et l'arabe.
  Future<List<int>> genererOctets({
    required Salaire salaire,
    required LibellesResultat lib,
    required String libellePartsPatronales,
    String? codeLangue,
  }) async {
    final pdf = construireDocument(
      salaire: salaire,
      lib: lib,
      libellePartsPatronales: libellePartsPatronales,
      theme: codeLangue == null ? null : await themePourLangue(codeLangue),
    );
    return pdf.save();
  }

  pw.Widget _ligne(
    String label,
    double valeur, {
    bool isBold = false,
    PdfColor? color,
    bool indent = false,
  }) {
    return pw.Padding(
      padding: pw.EdgeInsets.only(top: 4, bottom: 4, left: indent ? 20.0 : 0.0),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            PdfSimulationService.assainir(label),
            style: pw.TextStyle(
              fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: color,
              fontSize: 12,
            ),
          ),
          pw.Text(
            valeur.toStringAsFixed(2),
            style: pw.TextStyle(
              fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: color,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
