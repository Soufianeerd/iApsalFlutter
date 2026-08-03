import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../models/salaire.dart';
import '../services/horloge.dart';
import '../calculators/calcul_salaire.dart';
import '../calculators/parametres_paie.dart';
import '../calculators/validation_entrees.dart';
import 'resultat_page.dart';

class NetBrutPage extends StatefulWidget {
  /// Horloge injectable : la date par defaut depend d'elle, et non plus
  /// d'un appel direct a `DateTime.now()` non testable.
  final Horloge horloge;

  const NetBrutPage({super.key, this.horloge = horlogeSysteme});

  /// Valeur sentinelle du selecteur de classe pour l'entree « Assimile ».
  ///
  /// Reprise du parcours de l'application Swift : « Assimile » n'est PAS une
  /// classe d'impot. Le menu Swift (`Brut_Net.swift:setPopupbtnClasseImpot`)
  /// traite cette entree dans son `default:` — il active `swTxImpots` et donne
  /// le focus au champ, sans jamais affecter `iclsImpots`. La classe reellement
  /// transmise au moteur reste donc la derniere classe valide choisie.
  static const int classeAssimile = 999;

  /// Libelle de l'entree « Assimile », dans la langue affichee.
  static String libelleAssimile(String code) {
    const t = {
      'fr': 'Assimilé',       'de': 'Gleichgestellt',
      'lb': 'Gläichgestallt', 'en': 'Assimilated',
      'pt': 'Equiparado',     'it': 'Assimilato',
      'es': 'Asimilado',      'ru': 'Приравненный',
      'zh': '同化身份',        'ar': 'مُماثَل',
    };
    return t[code] ?? t['fr']!;
  }

  /// Message affiche quand le taux manuel est actif mais vide ou illisible.
  static String messageTauxManuelRequis(String code) {
    const t = {
      'fr': 'Renseignez un taux d\'impôt manuel valide avant de calculer.',
      'de': 'Bitte geben Sie einen gültigen manuellen Steuersatz ein.',
      'lb': 'Gitt w.e.g. e gëltege manuelle Steiersaz un.',
      'en': 'Enter a valid manual tax rate before calculating.',
      'pt': 'Indique uma taxa de imposto manual válida antes de calcular.',
      'it': 'Inserisci un\'aliquota manuale valida prima di calcolare.',
      'es': 'Introduzca un tipo impositivo manual válido antes de calcular.',
      'ru': 'Введите корректную налоговую ставку перед расчётом.',
      'zh': '请先输入有效的手动税率再进行计算。',
      'ar': 'أدخل نسبة ضريبة يدوية صالحة قبل الحساب.',
    };
    return t[code] ?? t['fr']!;
  }


  @override
  State<NetBrutPage> createState() => _NetBrutPageState();
}

class _NetBrutPageState extends State<NetBrutPage> {
  // Date par défaut : mois COURANT, et non une valeur figée. Une valeur
  // figée faisait appliquer les paramètres de janvier à un calcul d'août.
  late int _iAnnee;
  late int _iMoisCalcul;
  int _iclsImpots = 100;
  int _iclsMutu = 1;
  double _facteurBonusMalus = 1.00;
  bool _santeAuTravail = true;
  TypeTempsTravail _typeTemps = TypeTempsTravail.tempsPlein;
  bool _moisComplet = true;
  bool _nouvelAffilieMutu = false;
  bool _revenuNonPeriodique = false;
  // Faux par defaut : un salarie cotise sur sa remuneration reelle.
  bool _minimumCotisable = false;
  final TextEditingController _heuresContractuellesController =
      TextEditingController(text: '173');

  bool _swTxImpots = false;


  /// Valeur affichee par le selecteur : 100, 200, 300 ou [classeAssimile].
  int _choixClasseAffiche = 100;

  /// Focus du champ de taux manuel, pour reproduire le `becomeFirstResponder()`
  /// du Swift.
  final FocusNode _focusTxImpot = FocusNode();
  bool _bCalculCI = true;
  bool _bCalculCIM = true;
  bool _bCalculCIE = false;
  bool _showCIE = false;

  final TextEditingController _netController = TextEditingController();
  final TextEditingController _hmcController = TextEditingController(
    text: "173.00",
  );
  final TextEditingController _avNatController = TextEditingController();
  final TextEditingController _deducController = TextEditingController();
  final TextEditingController _txImpotController = TextEditingController();
  final TextEditingController _txAAController = TextEditingController(
    text: "0.65",
  );

  @override
  void initState() {
    super.initState();
    final maintenant = widget.horloge();
    _iAnnee = maintenant.year;
    _iMoisCalcul = maintenant.month;
    _updateAnnee(_iAnnee, conserverMois: true);
  }

  /// [conserverMois] : à l'initialisation, le mois courant ne doit pas être
  /// écrasé par une valeur figée. Il ne l'est que lors d'un changement d'année,
  /// et uniquement si le mois retenu n'appartient pas à l'année visée.
  void _updateAnnee(int annee, {bool conserverMois = false}) {
    setState(() {
      _iAnnee = annee;
      if (!conserverMois) {
        final maintenant = widget.horloge();
        _iMoisCalcul = (annee == maintenant.year) ? maintenant.month : 1;
      }
      _showCIE = annee <= 2023;
      if (!_showCIE) _bCalculCIE = false;
      _rafraichirTauxAccident();
    });
  }

  /// Renseigne le taux d'assurance accident légal de la période retenue.
  void _rafraichirTauxAccident() {
    final p = ReferentielParametres.pourDate(
      DateTime(_iAnnee, _iMoisCalcul, 1),
    );
    _txAAController.text = p == null
        ? '—'
        : (p.tauxAccidentBase * 100).toStringAsFixed(2);
  }

  /// Période réglementaire applicable à la date de paie sélectionnée.
  String get _libellePeriode {
    final p = ReferentielParametres.pourDate(
      DateTime(_iAnnee, _iMoisCalcul, 1),
    );
    return p?.libellePeriode ?? 'Période non couverte par le référentiel';
  }

  void _montrerInfo(String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.information),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(AppLocalizations.of(context)!.ok),
          ),
        ],
      ),
    );
  }

  /// Selection dans le menu de classe d'impot.
  ///
  /// « Assimile » ne change pas la classe transmise au moteur : elle active
  /// seulement le taux manuel et place le focus sur le champ. C'est exactement
  /// ce que fait la branche `default:` du menu Swift.
  void _choisirClasse(int? valeur) {
    if (valeur == null) return;
    setState(() {
      _choixClasseAffiche = valeur;
      if (valeur == NetBrutPage.classeAssimile) {
        _swTxImpots = true;
      } else {
        _iclsImpots = valeur;
      }
    });
    if (valeur == NetBrutPage.classeAssimile) {
      // Le focus est demande apres la reconstruction, sinon le champ n'est
      // pas encore active.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focusTxImpot.requestFocus();
      });
    }
  }

  /// Vrai si le taux manuel est actif mais non renseigne de facon exploitable.
  ///
  /// Un champ vide n'est pas un taux de 0 % : il faut le refuser explicitement,
  /// sans le remplacer silencieusement par une valeur par defaut.
  bool _tauxManuelNonRenseigne() {
    if (!_swTxImpots) return false;
    final t = _txImpotController.text.trim();
    if (t.isEmpty) return true;
    return double.tryParse(t.replaceAll(',', '.')) == null;
  }

  @override
  void dispose() {
    _focusTxImpot.dispose();
    super.dispose();
  }

  void _calculer() {
    final l10n = AppLocalizations.of(context)!;
    if (_tauxManuelNonRenseigne()) {
      _montrerInfo(NetBrutPage.messageTauxManuelRequis(
          Localizations.localeOf(context).languageCode));
      return;
    }
    if (_netController.text.isEmpty) {
      _montrerInfo(l10n.infoReqNet);
      return;
    }

    Salaire loSalaire = Salaire();
    loSalaire.iAnnee = _iAnnee;
    loSalaire.iMois = _iMoisCalcul;
    loSalaire.dHMC =
        double.tryParse(_hmcController.text.replaceAll(',', '.')) ?? 173.0;
    loSalaire.dNet =
        double.tryParse(_netController.text.replaceAll(',', '.')) ?? 0;
    loSalaire.dBrut = 0;
    loSalaire.iclasse = _iclsImpots;
    loSalaire.bCalculCI = _bCalculCI;
    loSalaire.bCalculCIM = _bCalculCIM;
    loSalaire.swTxImpots = _swTxImpots;
    loSalaire.dTxImpot =
        double.tryParse(_txImpotController.text.replaceAll(',', '.')) ?? 0;
    loSalaire.dAvNat =
        double.tryParse(_avNatController.text.replaceAll(',', '.')) ?? 0;
    loSalaire.dDeduc =
        double.tryParse(_deducController.text.replaceAll(',', '.')) ?? 0;
    loSalaire.iMutualite = _iclsMutu;
    loSalaire.facteurBonusMalus = _facteurBonusMalus;
    loSalaire.santeAuTravailApplicable = _santeAuTravail;
    loSalaire.datePaie = DateTime(_iAnnee, _iMoisCalcul, 1);
    loSalaire.typeTempsTravail = _typeTemps;
    loSalaire.heuresContractuelles = double.tryParse(
            _heuresContractuellesController.text.replaceAll(',', '.')) ??
        173.0;
    loSalaire.moisComplet = _moisComplet;
    loSalaire.nouvelAffilieMutualite = _nouvelAffilieMutu;
    loSalaire.remunerationNonPeriodiquePresente = _revenuNonPeriodique;
    loSalaire.minimumCotisableApplicable = _minimumCotisable;
    if (!_minimumCotisable) {
      loSalaire.motifNonApplicationMinimum =
          'Désactivé explicitement par l\'utilisateur';
    }

    final v = ValidationEntrees.valider(loSalaire,
        pourNetBrut: true);
    if (!v.valide) {
      _montrerInfo(v.messages.join('\n\n'));
      return;
    }

    bool lResult = CalculSalaire().calculNetBrut(loSalaire);

    if (lResult) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) =>
              ResultatPage(salaire: loSalaire, titre: l10n.titleNetBrut),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.titleNetBrut)),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 650),
            child: ListView(
              padding: const EdgeInsets.all(16.0),
              children: [
                Text(
                  l10n.subtitleNetBrut,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).primaryColor,
                  ),
                ),
                const SizedBox(height: 8),
                Text(l10n.descNetBrut),
                const SizedBox(height: 24),

                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8.0,
                          runSpacing: 8.0,
                          children: [
                            Text(
                              l10n.calcYear,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                DropdownButton<int>(
                                  key: const Key('choixMois'),
                                  value: _iMoisCalcul,
                                  // Les paramètres sociaux étant désormais
                                  // pilotés par la DATE, les douze mois sont
                                  // sélectionnables. L'ancienne liste
                                  // [1, 4, 5, 9] correspondait aux échéances
                                  // codées en dur et faisait planter la liste
                                  // dès que le mois courant n'y figurait pas.
                                  items: List.generate(12, (i) => i + 1)
                                      .map(
                                        (m) => DropdownMenuItem(
                                          value: m,
                                          child: Text("${l10n.month} $m"),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (val) => setState(() {
                                    _iMoisCalcul = val!;
                                    _rafraichirTauxAccident();
                                  }),
                                ),
                                const SizedBox(width: 8),
                                IconButton(
                                  icon: const Icon(Icons.remove_circle_outline),
                                  onPressed: _iAnnee > 2022
                                      ? () => _updateAnnee(_iAnnee - 1)
                                      : null,
                                ),
                                Text(
                                  "$_iAnnee",
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.add_circle_outline),
                                  onPressed: _iAnnee < 2026
                                      ? () => _updateAnnee(_iAnnee + 1)
                                      : null,
                                ),
                              ],
                            ),
                          ],
                        ),
                        const Divider(),
                        Text(
                          _libellePeriode,
                          style: TextStyle(
                            fontSize: 12,
                            fontStyle: FontStyle.italic,
                            color: Theme.of(context).primaryColor,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: TextFormField(
                                key: const Key('champMontant'),
                                controller: _netController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                decoration: InputDecoration(
                                  labelText: l10n.netSalary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              flex: 1,
                              child: TextFormField(
                                key: const Key('champHeures'),
                                controller: _hmcController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                decoration: const InputDecoration(
                                  labelText: "HMC",
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _avNatController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: l10n.benefits,
                            suffixIcon: IconButton(
                              icon: const Icon(Icons.info_outline),
                              onPressed: () => _montrerInfo(l10n.infoBenefits),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _deducController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: l10n.deductions,
                            suffixIcon: IconButton(
                              icon: const Icon(Icons.info_outline),
                              onPressed: () =>
                                  _montrerInfo(l10n.infoDeductions),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.taxation,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<int>(
                          isExpanded: true,
                          decoration: InputDecoration(labelText: l10n.taxClass),
                          key: const Key('choixClasseImpot'),
                          initialValue: _choixClasseAffiche,
                          items: [
                            DropdownMenuItem(
                              value: 100,
                              child: Text(l10n.single),
                            ),
                            DropdownMenuItem(
                              value: 200,
                              child: Text(l10n.married),
                            ),
                            DropdownMenuItem(
                              value: 300,
                              child: Text(l10n.otherClass),
                            ),
                            DropdownMenuItem(
                              value: NetBrutPage.classeAssimile,
                              child: Text(NetBrutPage.libelleAssimile(
                                  Localizations.localeOf(context)
                                      .languageCode)),
                            ),
                          ],
                          onChanged: _choisirClasse,
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: SwitchListTile(
                                title: Text(l10n.manualRate),
                                value: _swTxImpots,
                                onChanged: (val) =>
                                    setState(() => _swTxImpots = val),
                                contentPadding: EdgeInsets.zero,
                              ),
                            ),
                            Expanded(
                              child: TextFormField(
                                key: const Key('champTauxManuel'),
                                controller: _txImpotController,
                                focusNode: _focusTxImpot,
                                enabled: _swTxImpots,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                decoration: InputDecoration(
                                  labelText: l10n.ratePct,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Divider(),
                        SwitchListTile(
                          title: Text(l10n.taxCreditCISP),
                          value: _bCalculCI,
                          onChanged: (val) => setState(() => _bCalculCI = val),
                          contentPadding: EdgeInsets.zero,
                        ),
                        SwitchListTile(
                          title: Text(l10n.taxCreditCIM),
                          value: _bCalculCIM,
                          onChanged: (val) => setState(() => _bCalculCIM = val),
                          contentPadding: EdgeInsets.zero,
                        ),
                        if (_showCIE)
                          SwitchListTile(
                            title: Text(l10n.taxCreditCIE),
                            value: _bCalculCIE,
                            onChanged: (val) =>
                                setState(() => _bCalculCIE = val),
                            contentPadding: EdgeInsets.zero,
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.employerParts,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<int>(
                          isExpanded: true,
                          decoration: InputDecoration(labelText: l10n.mutual),
                          initialValue: _iclsMutu,
                          items: [
                            DropdownMenuItem(
                              value: 1,
                              child: Text(l10n.class1),
                            ),
                            DropdownMenuItem(
                              value: 2,
                              child: Text(l10n.class2),
                            ),
                            DropdownMenuItem(
                              value: 3,
                              child: Text(l10n.class3),
                            ),
                            DropdownMenuItem(
                              value: 4,
                              child: Text(l10n.class4),
                            ),
                          ],
                          onChanged: (val) => setState(() => _iclsMutu = val!),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: TextFormField(
                                controller: _txAAController,
                                readOnly: true,
                                decoration: InputDecoration(
                                  labelText: l10n.accidentIns,
                                  helperText: 'Taux de base légal',
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              flex: 2,
                              child: DropdownButtonFormField<double>(
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Bonus-malus',
                                  helperText: 'Accident',
                                  isDense: true,
                                ),
                                initialValue: _facteurBonusMalus,
                                items: FacteurBonusMalus.valeurs
                                    .map(
                                      (f) => DropdownMenuItem<double>(
                                        value: f,
                                        child: Text(
                                          FacteurBonusMalus.libelle(f),
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (val) => setState(
                                  () => _facteurBonusMalus = val ?? 1.00,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        SwitchListTile(
                          title: Text(l10n.healthWork),
                          subtitle: const Text(
                            'Employeur assujetti au service de santé au travail',
                          ),
                          value: _santeAuTravail,
                          onChanged: (val) =>
                              setState(() => _santeAuTravail = val),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Situation du salarié',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        const SizedBox(height: 12),
                        SegmentedButton<TypeTempsTravail>(
                          key: const Key('choixTempsTravail'),
                          segments: const [
                            ButtonSegment(
                              value: TypeTempsTravail.tempsPlein,
                              label: Text('Temps plein'),
                            ),
                            ButtonSegment(
                              value: TypeTempsTravail.tempsPartiel,
                              label: Text('Temps partiel'),
                            ),
                          ],
                          selected: {_typeTemps},
                          onSelectionChanged: (s) =>
                              setState(() => _typeTemps = s.first),
                        ),
                        if (_typeTemps == TypeTempsTravail.tempsPartiel) ...[
                          const SizedBox(height: 12),
                          TextFormField(
                            key: const Key('champHeuresContractuelles'),
                            controller: _heuresContractuellesController,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'Heures contractuelles mensuelles',
                              helperText:
                                  'Sert à proratiser le minimum cotisable',
                            ),
                          ),
                        ],
                        SwitchListTile(
                          key: const Key('interrupteurMoisComplet'),
                          title: const Text('Mois complet'),
                          subtitle: const Text(
                            'Décochez en cas d\'entrée ou de sortie en cours '
                            'de mois — ce cas n\'est pas encore pris en charge',
                          ),
                          value: _moisComplet,
                          onChanged: (v) => setState(() => _moisComplet = v),
                          contentPadding: EdgeInsets.zero,
                        ),
                        SwitchListTile(
                          key: const Key('interrupteurRevenuNonPeriodique'),
                          title: const Text('Rémunération non périodique'),
                          subtitle: const Text(
                            'Prime, bonus, gratification, treizième mois — '
                            'hors périmètre de cette simulation',
                          ),
                          value: _revenuNonPeriodique,
                          onChanged: (v) =>
                              setState(() => _revenuNonPeriodique = v),
                          contentPadding: EdgeInsets.zero,
                        ),
                        SwitchListTile(
                          key: const Key('interrupteurMinimumCotisable'),
                          title: const Text('Appliquer le minimum cotisable'),
                          subtitle: const Text(
                            'À désactiver uniquement pour un profil légalement '
                            'exclu du minimum',
                          ),
                          value: _minimumCotisable,
                          onChanged: (v) =>
                              setState(() => _minimumCotisable = v),
                          contentPadding: EdgeInsets.zero,
                        ),
                        SwitchListTile(
                          key: const Key('interrupteurNouvelAffilie'),
                          title: const Text('Nouvel affilié à la Mutualité'),
                          subtitle: const Text(
                            'Cotise en classe 2 (art. 6 des statuts)',
                          ),
                          value: _nouvelAffilieMutu,
                          onChanged: (v) =>
                              setState(() => _nouvelAffilieMutu = v),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                FilledButton(
                  key: const Key('boutonCalculer'),
                  onPressed: _calculer,
                  child: Text(
                    l10n.btnCalculate,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
