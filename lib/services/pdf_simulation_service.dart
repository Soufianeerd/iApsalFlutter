import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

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

  /// Construit le document sans le serialiser.
  pw.Document construireDocument({
    required Salaire salaire,
    required LibellesResultat lib,
    required String libellePartsPatronales,
  }) {
    final pdf = pw.Document();
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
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
                "${lib.cotisations} :",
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
                "${lib.contributions} :",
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
              if (salaire.dCIE > 0)
                _ligne("CIE :", salaire.dCIE, indent: true),
              if (salaire.dCIM > 0)
                _ligne("CIM :", salaire.dCIM, indent: true),
              if (salaire.iAnnee >= 2024)
                _ligne("CI-CO2 :", salaire.dCICO2, indent: true)
              else if (salaire.dCIC > 0)
                _ligne("CIC :", salaire.dCIC, indent: true),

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
                libellePartsPatronales,
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.purple800,
                ),
              ),
              for (final ligne in salaire.lignes
                  .where((l) => l.nature == NatureCotisation.patronale))
                _ligne(
                  "${ligne.libelle} (${ligne.tauxPourcent.toStringAsFixed(2)} %) :",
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

              pw.Spacer(),
              pw.Text(
                "(c) Proximus NXT Apsal — ${lib.periodeReglementaire} : ${salaire.libellePeriode}",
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
  Future<List<int>> genererOctets({
    required Salaire salaire,
    required LibellesResultat lib,
    required String libellePartsPatronales,
  }) async {
    final pdf = construireDocument(
      salaire: salaire,
      lib: lib,
      libellePartsPatronales: libellePartsPatronales,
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
            label,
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
