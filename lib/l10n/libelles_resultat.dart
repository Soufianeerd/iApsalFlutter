import 'package:flutter/widgets.dart';

/// Libellés de l'écran de résultat et du PDF.
///
/// Ces libellés étaient codés en dur en français dans la version précédente,
/// alors que l'application déclare dix locales : l'écran de sortie s'affichait
/// donc en français pour neuf langues sur dix. Ils sont regroupés ici plutôt
/// que dans les fichiers ARB afin de ne pas dépendre d'une régénération
/// `flutter gen-l10n` pour être livrés.
class LibellesResultat {
  final String brut;
  final String avantageNature;
  final String totalBrut;
  final String cotisations;
  final String soins;
  final String especes;
  final String pension;
  final String dependance;
  final String totalCotisationsSalariales;
  final String contributions;
  final String abattements;
  final String imposable;
  final String tauxImpot;
  final String impots;
  final String creditImpot;
  final String salaireNet;
  final String cotisationsPatronales;
  final String coutEmployeur;
  final String periodeReglementaire;
  final String assiette;
  final String taux;
  final String deplacerCurseur;
  final String partSalariale;
  final String partPatronale;
  final String avertissement;
  final String mentionPerimetre;
  final String valeurTotale;

  /// Definition affichee sous le cout employeur, pour lever l'ambiguite
  /// avec la valeur totale de la remuneration.
  final String definitionCoutEmployeur;
  final String definitionValeurTotale;

  const LibellesResultat({
    required this.brut,
    required this.avantageNature,
    required this.totalBrut,
    required this.cotisations,
    required this.soins,
    required this.especes,
    required this.pension,
    required this.dependance,
    required this.totalCotisationsSalariales,
    required this.contributions,
    required this.abattements,
    required this.imposable,
    required this.tauxImpot,
    required this.impots,
    required this.creditImpot,
    required this.salaireNet,
    required this.cotisationsPatronales,
    required this.coutEmployeur,
    required this.periodeReglementaire,
    required this.assiette,
    required this.taux,
    required this.deplacerCurseur,
    required this.partSalariale,
    required this.partPatronale,
    required this.avertissement,
    required this.mentionPerimetre,
    required this.valeurTotale,
    required this.definitionCoutEmployeur,
    required this.definitionValeurTotale,
  });

  static const LibellesResultat _fr = LibellesResultat(
    brut: 'Brut',
    avantageNature: 'Avantage en nature',
    totalBrut: 'Total brut',
    cotisations: 'Cotisations salariales',
    soins: 'Maladie — soins de santé',
    especes: 'Maladie — prestations en espèces',
    pension: 'Pension',
    dependance: 'Contribution dépendance',
    totalCotisationsSalariales: 'Total cotisations salariales',
    contributions: 'Fiscalité',
    abattements: 'Abattements',
    imposable: 'Rémunération imposable',
    tauxImpot: 'Taux d\'impôt',
    impots: 'Retenue d\'impôt',
    creditImpot: 'Crédit d\'impôt',
    salaireNet: 'Salaire net',
    cotisationsPatronales: 'Cotisations patronales',
    coutEmployeur: 'Coût employeur',
    periodeReglementaire: 'Période réglementaire',
    assiette: 'Assiette',
    taux: 'Taux',
    deplacerCurseur: 'Modifiez le brut avec le curseur',
    partSalariale: 'salarial',
    partPatronale: 'patronal',
    avertissement: 'Attention',
    mentionPerimetre:
        "Simulation limitée à une rémunération mensuelle ordinaire, pour un salarié affilié au CCSS luxembourgeois employé par une entreprise privée luxembourgeoise. Non couverts : frontalier avec ventilation fiscale, télétravail international, full remote depuis l'étranger, régime impatrié, fiche additionnelle, secteur public, employeurs multiples, revenus non périodiques, heures supplémentaires, treizième mois, absence de fiche de retenue, entrée ou sortie en cours de mois.",
    valeurTotale: 'Valeur totale (avantage en nature compris)',
    definitionCoutEmployeur:
        "= brut + cotisations patronales (décaissement de l'employeur)",
    definitionValeurTotale:
        "= brut + avantages en nature + cotisations patronales",
  );

  static const LibellesResultat _en = LibellesResultat(
    brut: 'Gross',
    avantageNature: 'Benefit in kind',
    totalBrut: 'Total gross',
    cotisations: 'Employee contributions',
    soins: 'Sickness — healthcare',
    especes: 'Sickness — cash benefits',
    pension: 'Pension',
    dependance: 'Long-term care contribution',
    totalCotisationsSalariales: 'Total employee contributions',
    contributions: 'Taxation',
    abattements: 'Allowances',
    imposable: 'Taxable pay',
    tauxImpot: 'Tax rate',
    impots: 'Tax withheld',
    creditImpot: 'Tax credit',
    salaireNet: 'Net salary',
    cotisationsPatronales: 'Employer contributions',
    coutEmployeur: 'Employer cost',
    periodeReglementaire: 'Regulatory period',
    assiette: 'Base',
    taux: 'Rate',
    deplacerCurseur: 'Adjust the gross amount with the slider',
    partSalariale: 'employee',
    partPatronale: 'employer',
    avertissement: 'Warning',
    mentionPerimetre:
        "Simulation limited to ordinary monthly pay, for an employee affiliated to the Luxembourg CCSS and employed by a Luxembourg private company. Not covered: cross-border workers with tax apportionment, international remote work, full remote from abroad, impatriate regime, additional tax card, public sector, multiple employers, non-periodic income, overtime, thirteenth month, missing tax card, mid-month start or end.",
    valeurTotale: 'Total value (benefit in kind included)',
    definitionCoutEmployeur:
        "= gross + employer contributions (employer cash outlay)",
    definitionValeurTotale:
        "= gross + benefits in kind + employer contributions",
  );

  static const LibellesResultat _de = LibellesResultat(
    brut: 'Brutto',
    avantageNature: 'Sachbezug',
    totalBrut: 'Bruttogesamt',
    cotisations: 'Arbeitnehmerbeiträge',
    soins: 'Krankheit — Sachleistungen',
    especes: 'Krankheit — Geldleistungen',
    pension: 'Rente',
    dependance: 'Pflegebeitrag',
    totalCotisationsSalariales: 'Summe Arbeitnehmerbeiträge',
    contributions: 'Besteuerung',
    abattements: 'Freibeträge',
    imposable: 'Steuerpflichtiges Entgelt',
    tauxImpot: 'Steuersatz',
    impots: 'Lohnsteuer',
    creditImpot: 'Steuergutschrift',
    salaireNet: 'Nettolohn',
    cotisationsPatronales: 'Arbeitgeberbeiträge',
    coutEmployeur: 'Arbeitgeberkosten',
    periodeReglementaire: 'Gültigkeitszeitraum',
    assiette: 'Bemessungsgrundlage',
    taux: 'Satz',
    deplacerCurseur: 'Bruttobetrag mit dem Regler anpassen',
    partSalariale: 'Arbeitnehmer',
    partPatronale: 'Arbeitgeber',
    avertissement: 'Achtung',
    mentionPerimetre:
        "Simulation beschränkt auf ein gewöhnliches Monatsentgelt, für einen bei der luxemburgischen CCSS versicherten Arbeitnehmer eines luxemburgischen Privatunternehmens. Nicht abgedeckt: Grenzgänger mit steuerlicher Aufteilung, internationale Telearbeit, Full Remote aus dem Ausland, Impatriate-Regelung, Zusatzsteuerkarte, öffentlicher Dienst, mehrere Arbeitgeber, nicht periodische Bezüge, Überstunden, dreizehnter Monat, fehlende Steuerkarte, Ein- oder Austritt im laufenden Monat.",
    valeurTotale: 'Gesamtwert (Sachbezug inbegriffen)',
    definitionCoutEmployeur:
        "= Brutto + Arbeitgeberbeiträge (Auszahlung des Arbeitgebers)",
    definitionValeurTotale: "= Brutto + Sachbezüge + Arbeitgeberbeiträge",
  );

  static const LibellesResultat _lb = LibellesResultat(
    brut: 'Brutto',
    avantageNature: 'Naturalvirdeel',
    totalBrut: 'Brutto total',
    cotisations: 'Salariécotisatiounen',
    soins: 'Krankheet — Gesondheetsariichtungen',
    especes: 'Krankheet — Suemleeschtungen',
    pension: 'Pensioun',
    dependance: 'Ofhängegkeetsbäitrag',
    totalCotisationsSalariales: 'Total Salariécotisatiounen',
    contributions: 'Steieren',
    abattements: 'Ofsetzungen',
    imposable: 'Steierbaart Akommes',
    tauxImpot: 'Steiersaz',
    impots: 'Steierofzuch',
    creditImpot: 'Steierkreditt',
    salaireNet: 'Nettoloun',
    cotisationsPatronales: 'Patronalcotisatiounen',
    coutEmployeur: 'Käschte fir de Patron',
    periodeReglementaire: 'Reglementaresch Period',
    assiette: 'Basis',
    taux: 'Saz',
    deplacerCurseur: 'De Brutto mam Reegler upassen',
    partSalariale: 'Salarié',
    partPatronale: 'Patron',
    avertissement: 'Opgepasst',
    mentionPerimetre:
        "Simulatioun limitéiert op eng gewéinlech Mounts-Verguutung, fir e Salarié deen bei der lëtzebuerger CCSS ugeschloss ass a bei enger lëtzebuerger Privatfirma schafft. Net ofgedeckt: Frontalier mat steierlecher Opdeelung, internationalen Teletravail, Full Remote aus dem Ausland, Impatriate-Regime, zousätzlech Steierkaart, ëffentleche Secteur, méi Patronen, net periodesch Akommes, Iwwerstonnen, dräizéngte Mount, feelend Steierkaart, Antrëtt oder Austrëtt am Laf vum Mount.",
    valeurTotale: 'Gesamtwäert (Naturalvirdeel abegraff)',
    definitionCoutEmployeur:
        "= brutto + Patronscotisatiounen (Ausgab vum Patron)",
    definitionValeurTotale: "= brutto + Naturvirdeeler + Patronscotisatiounen",
  );

  static const LibellesResultat _es = LibellesResultat(
    brut: "Bruto",
    avantageNature: "Retribución en especie",
    totalBrut: "Bruto total",
    cotisations: "Cotizaciones del trabajador",
    soins: "Enfermedad — asistencia sanitaria",
    especes: "Enfermedad — prestaciones en metálico",
    pension: "Pensión",
    dependance: "Contribución de dependencia",
    totalCotisationsSalariales: "Total cotizaciones del trabajador",
    contributions: "Fiscalidad",
    abattements: "Reducciones",
    imposable: "Retribución imponible",
    tauxImpot: "Tipo impositivo",
    impots: "Retención de impuestos",
    creditImpot: "Crédito fiscal",
    salaireNet: "Salario neto",
    cotisationsPatronales: "Cotizaciones del empleador",
    coutEmployeur: "Coste del empleador",
    periodeReglementaire: "Periodo reglamentario",
    assiette: "Base",
    taux: "Tipo",
    deplacerCurseur: "Modifique el bruto con el control deslizante",
    partSalariale: "trabajador",
    partPatronale: "empleador",
    avertissement: "Atención",
    mentionPerimetre:
        "Simulación limitada a una retribución mensual ordinaria, para un trabajador afiliado al CCSS luxemburgués y empleado por una empresa privada luxemburguesa. No cubiertos: trabajador transfronterizo con reparto fiscal, teletrabajo internacional, trabajo totalmente remoto desde el extranjero, régimen de impatriados, ficha adicional, sector público, varios empleadores, ingresos no periódicos, horas extraordinarias, decimotercera paga, ausencia de ficha de retención, incorporación o baja a mitad de mes.",
    valeurTotale: "Valor total (retribución en especie incluida)",
    definitionCoutEmployeur:
        "= bruto + cotizaciones del empleador (desembolso del empleador)",
    definitionValeurTotale:
        "= bruto + retribución en especie + cotizaciones del empleador",
  );

  static const LibellesResultat _it = LibellesResultat(
    brut: "Lordo",
    avantageNature: "Fringe benefit",
    totalBrut: "Lordo totale",
    cotisations: "Contributi del lavoratore",
    soins: "Malattia — assistenza sanitaria",
    especes: "Malattia — prestazioni in denaro",
    pension: "Pensione",
    dependance: "Contributo dipendenza",
    totalCotisationsSalariales: "Totale contributi del lavoratore",
    contributions: "Fiscalità",
    abattements: "Deduzioni",
    imposable: "Retribuzione imponibile",
    tauxImpot: "Aliquota d'imposta",
    impots: "Ritenuta d'imposta",
    creditImpot: "Credito d'imposta",
    salaireNet: "Salario netto",
    cotisationsPatronales: "Contributi del datore di lavoro",
    coutEmployeur: "Costo del datore di lavoro",
    periodeReglementaire: "Periodo normativo",
    assiette: "Imponibile contributivo",
    taux: "Aliquota",
    deplacerCurseur: "Modifica il lordo con il cursore",
    partSalariale: "lavoratore",
    partPatronale: "datore di lavoro",
    avertissement: "Attenzione",
    mentionPerimetre:
        "Simulazione limitata a una retribuzione mensile ordinaria, per un lavoratore iscritto al CCSS lussemburghese e assunto da un'impresa privata lussemburghese. Non coperti: lavoratore frontaliero con ripartizione fiscale, telelavoro internazionale, lavoro interamente da remoto dall'estero, regime degli impatriati, scheda aggiuntiva, settore pubblico, datori di lavoro multipli, redditi non periodici, straordinari, tredicesima, assenza di scheda di ritenuta, assunzione o cessazione in corso di mese.",
    valeurTotale: "Valore totale (fringe benefit incluso)",
    definitionCoutEmployeur:
        "= lordo + contributi del datore di lavoro (esborso del datore)",
    definitionValeurTotale:
        "= lordo + fringe benefit + contributi del datore di lavoro",
  );

  static const LibellesResultat _pt = LibellesResultat(
    brut: "Bruto",
    avantageNature: "Benefício em espécie",
    totalBrut: "Bruto total",
    cotisations: "Contribuições do trabalhador",
    soins: "Doença — cuidados de saúde",
    especes: "Doença — prestações pecuniárias",
    pension: "Pensão",
    dependance: "Contribuição de dependência",
    totalCotisationsSalariales: "Total das contribuições do trabalhador",
    contributions: "Fiscalidade",
    abattements: "Deduções",
    imposable: "Remuneração tributável",
    tauxImpot: "Taxa de imposto",
    impots: "Retenção de imposto",
    creditImpot: "Crédito de imposto",
    salaireNet: "Salário líquido",
    cotisationsPatronales: "Contribuições da entidade patronal",
    coutEmployeur: "Custo da entidade patronal",
    periodeReglementaire: "Período regulamentar",
    assiette: "Base de incidência",
    taux: "Taxa",
    deplacerCurseur: "Altere o bruto com o cursor",
    partSalariale: "trabalhador",
    partPatronale: "entidade patronal",
    avertissement: "Atenção",
    mentionPerimetre:
        "Simulação limitada a uma remuneração mensal ordinária, para um trabalhador inscrito no CCSS luxemburguês e empregado por uma empresa privada luxemburguesa. Não abrangidos: trabalhador transfronteiriço com repartição fiscal, teletrabalho internacional, trabalho totalmente remoto a partir do estrangeiro, regime de impatriados, ficha adicional, setor público, vários empregadores, rendimentos não periódicos, horas extraordinárias, décimo terceiro mês, ausência de ficha de retenção, entrada ou saída a meio do mês.",
    valeurTotale: "Valor total (benefício em espécie incluído)",
    definitionCoutEmployeur:
        "= bruto + contribuições da entidade patronal (desembolso do empregador)",
    definitionValeurTotale:
        "= bruto + benefícios em espécie + contribuições da entidade patronal",
  );

  static const LibellesResultat _ru = LibellesResultat(
    brut: "Брутто",
    avantageNature: "Натуральное вознаграждение",
    totalBrut: "Итого брутто",
    cotisations: "Взносы работника",
    soins: "Болезнь — медицинская помощь",
    especes: "Болезнь — денежные пособия",
    pension: "Пенсия",
    dependance: "Взнос на уход",
    totalCotisationsSalariales: "Итого взносы работника",
    contributions: "Налогообложение",
    abattements: "Вычеты",
    imposable: "Налогооблагаемое вознаграждение",
    tauxImpot: "Ставка налога",
    impots: "Удержание налога",
    creditImpot: "Налоговый кредит",
    salaireNet: "Чистая заработная плата",
    cotisationsPatronales: "Взносы работодателя",
    coutEmployeur: "Затраты работодателя",
    periodeReglementaire: "Нормативный период",
    assiette: "База начисления",
    taux: "Ставка",
    deplacerCurseur: "Измените брутто с помощью ползунка",
    partSalariale: "работник",
    partPatronale: "работодатель",
    avertissement: "Внимание",
    mentionPerimetre:
        "Расчёт ограничен обычным месячным вознаграждением работника, застрахованного в люксембургском CCSS и нанятого люксембургской частной компанией. Не охвачены: приграничный работник с налоговым распределением, международная удалённая работа, полностью удалённая работа из-за рубежа, режим для прибывающих специалистов, дополнительная карточка, государственный сектор, несколько работодателей, непериодические доходы, сверхурочные, тринадцатая зарплата, отсутствие налоговой карточки, приём или увольнение в середине месяца.",
    valeurTotale: "Общая стоимость (включая натуральное вознаграждение)",
    definitionCoutEmployeur:
        "= брутто + взносы работодателя (расход работодателя)",
    definitionValeurTotale:
        "= брутто + натуральное вознаграждение + взносы работодателя",
  );

  static const LibellesResultat _zh = LibellesResultat(
    brut: "税前工资",
    avantageNature: "实物福利",
    totalBrut: "税前总额",
    cotisations: "雇员社保缴费",
    soins: "疾病保险 — 医疗",
    especes: "疾病保险 — 现金给付",
    pension: "养老金",
    dependance: "护理保险缴费",
    totalCotisationsSalariales: "雇员缴费合计",
    contributions: "税务",
    abattements: "扣除额",
    imposable: "应税报酬",
    tauxImpot: "税率",
    impots: "预扣税",
    creditImpot: "税收抵免",
    salaireNet: "税后净工资",
    cotisationsPatronales: "雇主社保缴费",
    coutEmployeur: "雇主成本",
    periodeReglementaire: "适用法规期间",
    assiette: "计费基数",
    taux: "费率",
    deplacerCurseur: "使用滑块调整税前工资",
    partSalariale: "雇员",
    partPatronale: "雇主",
    avertissement: "注意",
    mentionPerimetre:
        "本模拟仅适用于在卢森堡 CCSS 参保、受雇于卢森堡私营企业的雇员的普通月度报酬。不涵盖：需税务分摊的跨境工作者、跨国远程办公、完全从境外远程办公、外派人员税制、附加税卡、公共部门、多个雇主、非经常性收入、加班、第十三个月工资、无预扣税卡、月中入职或离职。",
    valeurTotale: "总价值（含实物福利）",
    definitionCoutEmployeur: "= 税前工资 + 雇主缴费（雇主实际支出）",
    definitionValeurTotale: "= 税前工资 + 实物福利 + 雇主缴费",
  );

  static const LibellesResultat _ar = LibellesResultat(
    brut: "الأجر الإجمالي",
    avantageNature: "مزايا عينية",
    totalBrut: "إجمالي الأجر",
    cotisations: "اشتراكات الأجير",
    soins: "المرض — الرعاية الصحية",
    especes: "المرض — التعويضات النقدية",
    pension: "التقاعد",
    dependance: "اشتراك الإعالة",
    totalCotisationsSalariales: "مجموع اشتراكات الأجير",
    contributions: "الجباية",
    abattements: "التخفيضات",
    imposable: "الأجر الخاضع للضريبة",
    tauxImpot: "نسبة الضريبة",
    impots: "الاقتطاع الضريبي",
    creditImpot: "الائتمان الضريبي",
    salaireNet: "الأجر الصافي",
    cotisationsPatronales: "اشتراكات رب العمل",
    coutEmployeur: "تكلفة رب العمل",
    periodeReglementaire: "الفترة التنظيمية",
    assiette: "وعاء الاشتراك",
    taux: "النسبة",
    deplacerCurseur: "عدّل الأجر الإجمالي بواسطة المؤشر",
    partSalariale: "الأجير",
    partPatronale: "رب العمل",
    avertissement: "تنبيه",
    mentionPerimetre:
        "محاكاة تقتصر على أجر شهري عادي لأجير منخرط في الضمان الاجتماعي اللوكسمبورغي CCSS ويعمل لدى شركة خاصة لوكسمبورغية. غير مشمول: العامل الحدودي مع توزيع ضريبي، العمل عن بُعد الدولي، العمل عن بُعد كليًا من الخارج، نظام الوافدين، بطاقة إضافية، القطاع العام، تعدد أرباب العمل، الدخل غير الدوري، الساعات الإضافية، الشهر الثالث عشر، غياب بطاقة الاقتطاع، الالتحاق أو المغادرة في منتصف الشهر.",
    valeurTotale: "القيمة الإجمالية (شاملة المزايا العينية)",
    definitionCoutEmployeur:
        "= الأجر الإجمالي + اشتراكات رب العمل (ما يدفعه رب العمل فعليًا)",
    definitionValeurTotale:
        "= الأجر الإجمالي + المزايا العينية + اشتراكات رب العمل",
  );

  static const Map<String, LibellesResultat> _parLangue = {
    'fr': _fr,
    'en': _en,
    'de': _de,
    'lb': _lb,
    'es': _es,
    'it': _it,
    'pt': _pt,
    'ru': _ru,
    'zh': _zh,
    'ar': _ar,
  };

  static LibellesResultat of(BuildContext context) {
    final code = Localizations.localeOf(context).languageCode;
    return _parLangue[code] ?? _fr;
  }

  /// Variante utilisable hors arbre de widgets (génération PDF).
  static LibellesResultat pourLangue(String code) => _parLangue[code] ?? _fr;
}
