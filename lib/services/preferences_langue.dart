import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Langues reellement traduites de bout en bout par l'application.
///
/// Cette liste est la source unique de verite : `supportedLocales`, le
/// selecteur de langue et le repli automatique s'y referent tous. Ajouter
/// une langue ici sans fournir sa traduction ferait retomber l'ecran de
/// resultat sur le francais sous une etiquette etrangere.
class LangueDisponible {
  final String code;

  /// Nom de la langue ecrit DANS cette langue : un utilisateur russe
  /// cherche « Русский », pas « Russe ».
  final String nomNatif;

  /// Nom francais, pour les journaux et les tests.
  final String nomFrancais;

  const LangueDisponible(this.code, this.nomNatif, this.nomFrancais);

  Locale get locale => Locale(code);
}

const List<LangueDisponible> languesDisponibles = [
  LangueDisponible('fr', 'Français', 'Français'),
  LangueDisponible('de', 'Deutsch', 'Allemand'),
  LangueDisponible('lb', 'Lëtzebuergesch', 'Luxembourgeois'),
  LangueDisponible('en', 'English', 'Anglais'),
  LangueDisponible('pt', 'Português', 'Portugais'),
  LangueDisponible('it', 'Italiano', 'Italien'),
  LangueDisponible('es', 'Español', 'Espagnol'),
  LangueDisponible('ru', 'Русский', 'Russe'),
  LangueDisponible('zh', '中文', 'Chinois'),
  LangueDisponible('ar', 'العربية', 'Arabe'),
];

/// Langues dont l'ecriture va de droite a gauche.
const Set<String> languesDroiteAGauche = {'ar'};

/// Preference de langue de l'utilisateur.
///
/// `null` signifie « suivre le systeme » : c'est la valeur par defaut, et
/// c'est un etat distinct d'un choix explicite pour la meme langue. Si
/// l'utilisateur laisse « Automatique » et change la langue de son
/// telephone, l'application suit ; s'il a choisi explicitement, elle ne
/// suit pas.
class PreferencesLangue extends ChangeNotifier {
  static const String _cle = 'langue_choisie';

  Locale? _choix;
  bool _chargee = false;

  /// Choix explicite de l'utilisateur, ou `null` si automatique.
  Locale? get choix => _choix;

  /// Vrai tant que la preference n'a pas ete relue du stockage.
  bool get chargee => _chargee;

  /// Vrai si l'application suit la langue du systeme.
  bool get automatique => _choix == null;

  /// Relit la preference persistee. Une erreur de stockage ne doit jamais
  /// empecher l'application de demarrer : on retombe sur l'automatique.
  Future<void> charger() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final code = prefs.getString(_cle);
      if (code != null && estSupportee(code)) {
        _choix = Locale(code);
      }
    } catch (_) {
      _choix = null;
    } finally {
      _chargee = true;
      notifyListeners();
    }
  }

  /// Enregistre un choix explicite. `null` retablit l'automatique.
  Future<void> definir(Locale? locale) async {
    if (locale != null && !estSupportee(locale.languageCode)) {
      throw ArgumentError('Langue non supportee : ${locale.languageCode}');
    }
    _choix = locale;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      if (locale == null) {
        await prefs.remove(_cle);
      } else {
        await prefs.setString(_cle, locale.languageCode);
      }
    } catch (_) {
      // Le choix reste actif pour la session meme si la persistance echoue.
    }
  }

  static bool estSupportee(String code) =>
      languesDisponibles.any((l) => l.code == code);

  static LangueDisponible? pourCode(String code) {
    for (final l in languesDisponibles) {
      if (l.code == code) return l;
    }
    return null;
  }

  /// Resolution de la locale effective.
  ///
  /// Ordre : choix explicite, puis langue du systeme si elle est traduite,
  /// puis francais. Le code pays est ignore volontairement : `pt_BR` et
  /// `pt_PT` partagent la meme traduction, et refuser `pt_BR` faute de
  /// correspondance exacte serait un repli inutile vers le francais.
  static Locale resoudre(Locale? choix, Locale? systeme) {
    if (choix != null && estSupportee(choix.languageCode)) return choix;
    if (systeme != null && estSupportee(systeme.languageCode)) {
      return Locale(systeme.languageCode);
    }
    return const Locale('fr');
  }
}
