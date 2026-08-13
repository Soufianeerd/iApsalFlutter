import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../l10n/libelles_resultat.dart';
import 'package:printing/printing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/salaire.dart';
import '../services/pdf_simulation_service.dart';
import '../calculators/calcul_salaire.dart';

class ResultatPage extends StatefulWidget {
  final Salaire salaire;
  final String titre;

  const ResultatPage({super.key, required this.salaire, required this.titre});

  @override
  State<ResultatPage> createState() => _ResultatPageState();
}

class _ResultatPageState extends State<ResultatPage> {
  late Salaire _sal;
  double _sliderValue = 0;
  late double _brutDeDepart;

  @override
  void initState() {
    super.initState();
    _sal = widget.salaire;
    _brutDeDepart = widget.salaire.dBrut;
  }

  Salaire _copierSalaire(Salaire original) {
    Salaire newSal = Salaire();
    newSal.iAnnee = original.iAnnee;
    newSal.iMois = original.iMois;
    newSal.dHMC = original.dHMC;
    newSal.iclasse = original.iclasse;
    newSal.bCalculCI = original.bCalculCI;
    newSal.bCalculCIM = original.bCalculCIM;
    newSal.swTxImpots = original.swTxImpots;
    newSal.dTxImpot = original.dTxImpot;
    newSal.dAvNat = original.dAvNat;
    newSal.dDeduc = original.dDeduc;
    newSal.iMutualite = original.iMutualite;
    newSal.iBonus = original.iBonus;
    newSal.dBrut = original.dBrut;
    newSal.dNet = original.dNet;
    // Paramètres introduits par la mise en conformité : sans eux, le curseur
    // recalculait avec un facteur bonus-malus et une date de paie par défaut.
    newSal.datePaie = original.datePaie;
    newSal.facteurBonusMalus = original.facteurBonusMalus;
    newSal.santeAuTravailApplicable = original.santeAuTravailApplicable;
    newSal.titreSauvegarde = original.titreSauvegarde;
    newSal.dateSauvegarde = original.dateSauvegarde;
    return newSal;
  }

  void _recalculer() {
    Salaire updatedSal = _copierSalaire(widget.salaire);
    updatedSal.dBrut = _brutDeDepart + _sliderValue;

    CalculSalaire().calculBrutNet(updatedSal);
    setState(() {
      _sal = updatedSal;
    });
  }

  Future<void> _sauvegarderSimulation() async {
    final l10n = AppLocalizations.of(context)!;
    TextEditingController nomController = TextEditingController();

    String? nomSauvegarde = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.saveSim),
        content: TextField(
          controller: nomController,
          decoration: const InputDecoration(
            hintText: "Ex: Offre Google, Promo 2026...",
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, nomController.text),
            child: Text(l10n.record),
          ),
        ],
      ),
    );

    if (nomSauvegarde == null || nomSauvegarde.isEmpty) return;

    _sal.titreSauvegarde = nomSauvegarde;
    _sal.dateSauvegarde =
        "${DateTime.now().day.toString().padLeft(2, '0')}/${DateTime.now().month.toString().padLeft(2, '0')}/${DateTime.now().year}";

    final prefs = await SharedPreferences.getInstance();
    final List<String> jsonList =
        prefs.getStringList('historique_salaires') ?? [];

    jsonList.add(jsonEncode(_sal.toJson()));
    await prefs.setStringList('historique_salaires', jsonList);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Simulation "$nomSauvegarde" sauvegardée !'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  Future<void> _genererEtPartagerPDF() async {
    final lib = LibellesResultat.of(context);
    final l10n = AppLocalizations.of(context)!;
    // La construction du document vit dans PdfSimulationService afin que les
    // tests exercent exactement le meme code que cet ecran.
    // La langue courante détermine la police embarquée : sans elle, un
    // document en russe ou en arabe se génère sans erreur et sort illisible.
    final codeLangue = Localizations.localeOf(context).languageCode;
    final octets = await const PdfSimulationService().genererOctets(
      salaire: _sal,
      lib: lib,
      libellePartsPatronales: l10n.employerParts,
      codeLangue: codeLangue,
    );
    await Printing.sharePdf(
      bytes: Uint8List.fromList(octets),
      filename: 'simulation_iApsal.pdf',
    );
  }

  Widget _buildLigne(
    String label,
    double valeur, {
    bool isBold = false,
    Color? color,
    bool indent = false,
  }) {
    return Padding(
      padding: EdgeInsets.only(
        top: 6.0,
        bottom: 6.0,
        left: indent ? 16.0 : 0.0,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Les libellés patronaux détaillés sont longs : sans Expanded, la
          // Row déborde de la largeur disponible.
          Expanded(
            child: Text(
              label,
              softWrap: true,
              style: TextStyle(
                fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
                color: color,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            valeur.toStringAsFixed(2),
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              color: color,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Color purpleColor = Theme.of(context).primaryColor;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;
    final lib = LibellesResultat.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.titre),
        actions: [
          IconButton(
            icon: const Icon(Icons.save_outlined),
            tooltip: l10n.save,
            onPressed: _sauvegarderSimulation,
          ),
          IconButton(
            icon: const Icon(Icons.ios_share),
            tooltip: "Partager PDF",
            onPressed: _genererEtPartagerPDF,
          ),
        ],
      ),
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 600),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Force juridique — affiché avant les chiffres, pas après.
                //
                // Un avertissement placé en bas d'écran n'est pas lu. Celui-ci
                // conditionne la lecture de tout ce qui suit : le résultat
                // contient un crédit fondé sur un texte non promulgué.
                if (_sal.dispositionNonPromulgueeAppliquee)
                  Container(
                    key: const Key('avertissementCicProjet'),
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      border: Border.all(color: Colors.orange.shade700),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.gavel,
                          size: 18,
                          color: Colors.orange.shade900,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            CalculSalaire.avertissementCicProjet,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.orange.shade900,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                _buildLigne("Brut :", _sal.dBrut),
                _buildLigne("${lib.avantageNature} :", _sal.dAvNat),
                _buildLigne(
                  "${lib.totalBrut} :",
                  _sal.totalBrut(),
                  color: purpleColor,
                  isBold: true,
                ),

                const SizedBox(height: 10),
                Text(
                  "${lib.cotisations} :",
                  style: TextStyle(
                    color: purpleColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                _buildLigne("${lib.soins} :", _sal.dCotisCMS, indent: true),
                _buildLigne("${lib.especes} :", _sal.dCotisCME, indent: true),
                _buildLigne(
                  "${lib.pension} (${_sal.dTxCMP.toStringAsFixed(2)} %) :",
                  _sal.dCotisCMP,
                  indent: true,
                ),
                _buildLigne(
                  "${lib.totalCotisationsSalariales} :",
                  _sal.partsTrav(),
                  color: purpleColor,
                  isBold: true,
                ),

                const SizedBox(height: 10),
                Text(
                  "${lib.contributions} :",
                  style: TextStyle(
                    color: purpleColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                _buildLigne("${lib.abattements} :", _sal.dDeduc, indent: true),
                _buildLigne(
                  "${lib.imposable} :",
                  _sal.dimposable,
                  indent: true,
                ),
                _buildLigne(
                  "${lib.impots} :",
                  _sal.dImpot,
                  color: purpleColor,
                  isBold: true,
                ),
                _buildLigne("CISSM :", _sal.dCISSM, indent: true),
                _buildLigne("${lib.creditImpot} :", _sal.dCI, indent: true),
                if (_sal.dCIE > 0)
                  _buildLigne("CIE :", _sal.dCIE, indent: true),
                if (_sal.dCIM > 0)
                  _buildLigne("CIM :", _sal.dCIM, indent: true),
                // CI-CO2 et CIC étaient exclusifs : à partir de 2024 seul le
                // CI-CO2 apparaissait, et le CIC — pourtant ajouté au net —
                // restait invisible. Le détail ne permettait donc pas de
                // retrouver le net affiché.
                if (_sal.dCICO2 > 0)
                  _buildLigne("CI-CO2 :", _sal.dCICO2, indent: true),
                if (_sal.dCIC > 0)
                  _buildLigne("CIC :", _sal.dCIC, indent: true),

                const SizedBox(height: 10),
                _buildLigne(
                  "${lib.avantageNature} :",
                  _sal.dAvNat,
                  color: purpleColor,
                ),
                _buildLigne(
                  "${lib.dependance} :",
                  _sal.dCotisDep,
                  color: purpleColor,
                ),

                const SizedBox(height: 10),
                _buildLigne(
                  "${lib.salaireNet} :",
                  _sal.dNet,
                  color: purpleColor,
                  isBold: true,
                ),

                const SizedBox(height: 20),
                Text(
                  "${lib.cotisationsPatronales} :",
                  style: TextStyle(
                    color: purpleColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                for (final ligne in _sal.lignes.where(
                  (l) => l.nature == NatureCotisation.patronale,
                ))
                  _buildLigne(
                    "${ligne.libelle} (${ligne.tauxLibelle} %) :",
                    ligne.montant,
                    indent: true,
                  ),
                _buildLigne(
                  "${lib.cotisationsPatronales} :",
                  _sal.cotisationsPatronales(),
                  color: Colors.grey,
                ),
                if (_sal.dAvNat > 0) ...[
                  _buildLigne(
                    "${lib.valeurTotale} :",
                    _sal.valeurTotaleRemuneration(),
                    color: Colors.grey,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 8, bottom: 6),
                    child: Text(
                      lib.definitionValeurTotale,
                      key: const Key('definitionValeurTotale'),
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ),
                ],
                _buildLigne(
                  "${lib.coutEmployeur} :",
                  _sal.coutEmployeur(),
                  color: Colors.grey,
                ),
                // Le cout employeur et la valeur totale de la remuneration
                // sont deux notions distinctes : la definition est affichee
                // pour qu'aucune lecture ne soit ambigue.
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Text(
                    lib.definitionCoutEmployeur,
                    key: const Key('definitionCoutEmployeur'),
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                ),

                const SizedBox(height: 30),
                Text(
                  lib.deplacerCurseur,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDarkMode ? Colors.white70 : Colors.black87,
                  ),
                ),
                Slider(
                  value: _sliderValue,
                  min: -5000,
                  max: 5000,
                  activeColor: purpleColor,
                  inactiveColor: isDarkMode
                      ? const Color(0xFF1C1C1E)
                      : Colors.grey.shade300,
                  onChanged: (val) {
                    setState(() {
                      _sliderValue = val;
                      _recalculer();
                    });
                  },
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    lib.mentionPerimetre,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
                Text(
                  "(c) Proximus NXT Apsal — ${lib.periodeReglementaire} : ${_sal.libellePeriode}",
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red, fontSize: 10),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
