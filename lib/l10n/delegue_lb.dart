import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

/// Flutter ne fournit pas `MaterialLocalizations` ni `CupertinoLocalizations`
/// pour le **luxembourgeois** : la locale `lb` est absente des paquets
/// `GlobalMaterialLocalizations` et `GlobalCupertinoLocalizations`.
///
/// Sans ces délégués, l'application émet un avertissement et les libellés
/// internes de Material (boutons de dialogue, sémantique d'accessibilité,
/// formats de date) restent vides ou en anglais.
///
/// Ces deux délégués fournissent, pour `lb` uniquement, les localisations
/// **françaises** de Material et Cupertino — la langue administrative la plus
/// proche au Luxembourg. Les libellés métier de l'application restent, eux,
/// en luxembourgeois via `LibellesResultat`.
class DelegueMaterialLb
    extends LocalizationsDelegate<MaterialLocalizations> {
  const DelegueMaterialLb();

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'lb';

  @override
  Future<MaterialLocalizations> load(Locale locale) =>
      GlobalMaterialLocalizations.delegate.load(const Locale('fr'));

  @override
  bool shouldReload(covariant LocalizationsDelegate old) => false;
}

class DelegueCupertinoLb
    extends LocalizationsDelegate<CupertinoLocalizations> {
  const DelegueCupertinoLb();

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'lb';

  @override
  Future<CupertinoLocalizations> load(Locale locale) =>
      GlobalCupertinoLocalizations.delegate.load(const Locale('fr'));

  @override
  bool shouldReload(covariant LocalizationsDelegate old) => false;
}
