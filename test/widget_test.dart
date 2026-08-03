// Fichier genere par `flutter create`, laisse vide par la migration.
//
// Un fichier de test vide fait echouer le compilateur Dart avec
// « Undefined name 'main' », ce qui met en echec la suite entiere et non
// ce seul fichier. Il est donc conserve mais rendu valide.
//
// Les tests reels sont repartis dans :
//   * `conformite_legale_test.dart` — moteur de paie et baremes fiscaux
//   * `widgets_test.dart`           — interface et robustesse
//   * `pdf_test.dart`               — generation du document
//   * `langue_test.dart`            — localisation et choix de langue

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('espace reserve — les tests reels sont dans les autres fichiers', () {
    expect(true, isTrue);
  });
}
