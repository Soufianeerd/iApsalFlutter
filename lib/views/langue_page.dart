import 'package:flutter/material.dart';

import '../services/preferences_langue.dart';

/// Selection de la langue de l'application.
///
/// Deux modes : « Automatique » (la langue suit le systeme) et un choix
/// explicite parmi les langues reellement traduites. Les deux sont des
/// etats distincts : choisir explicitement le francais n'est pas la meme
/// chose que laisser l'automatique alors que le systeme est en francais.
class LanguePage extends StatelessWidget {
  const LanguePage({super.key, required this.preferences});

  final PreferencesLangue preferences;

  /// Libelle de l'option automatique, dans la langue actuellement affichee.
  static String libelleAutomatique(String code) {
    const t = {
      'fr': 'Automatique (langue de l’appareil)',
      'de': 'Automatisch (Sprache des Geräts)',
      'lb': 'Automatesch (Sprooch vum Apparat)',
      'en': 'Automatic (device language)',
      'pt': 'Automático (idioma do dispositivo)',
      'it': 'Automatico (lingua del dispositivo)',
      'es': 'Automático (idioma del dispositivo)',
      'ru': 'Автоматически (язык устройства)',
      'zh': '自动（跟随设备语言）',
      'ar': 'تلقائي (لغة الجهاز)',
    };
    return t[code] ?? t['fr']!;
  }

  /// Titre de l'ecran, dans la langue actuellement affichee.
  static String titre(String code) {
    const t = {
      'fr': 'Langue',
      'de': 'Sprache',
      'lb': 'Sprooch',
      'en': 'Language',
      'pt': 'Idioma',
      'it': 'Lingua',
      'es': 'Idioma',
      'ru': 'Язык',
      'zh': '语言',
      'ar': 'اللغة',
    };
    return t[code] ?? t['fr']!;
  }

  @override
  Widget build(BuildContext context) {
    final codeAffiche = Localizations.localeOf(context).languageCode;

    return Scaffold(
      appBar: AppBar(title: Text(titre(codeAffiche))),
      body: AnimatedBuilder(
        animation: preferences,
        builder: (context, _) => RadioGroup<String?>(
          groupValue: preferences.choix?.languageCode,
          onChanged: (code) =>
              preferences.definir(code == null ? null : Locale(code)),
          child: ListView(
            key: const Key('listeLangues'),
            children: [
              RadioListTile<String?>(
                key: const Key('langueAutomatique'),
                value: null,
                title: Text(libelleAutomatique(codeAffiche)),
              ),
              const Divider(height: 1),
              for (final langue in languesDisponibles)
                RadioListTile<String?>(
                  key: Key('langue_${langue.code}'),
                  value: langue.code,
                  // Le nom est ecrit dans sa propre langue : c'est ainsi
                  // qu'un utilisateur retrouve la sienne meme si l'interface
                  // s'affiche actuellement dans une langue qu'il ne lit pas.
                  title: Text(
                    langue.nomNatif,
                    textDirection: languesDroiteAGauche.contains(langue.code)
                        ? TextDirection.rtl
                        : TextDirection.ltr,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
