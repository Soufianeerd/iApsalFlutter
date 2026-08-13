/// Source de temps injectable.
///
/// Les ecrans lisaient `DateTime.now()` directement, ce qui rendait la date
/// par defaut intestable : le comportement dependait du jour d'execution.
/// L'horloge est donc une dependance explicite, remplacable en test.
typedef Horloge = DateTime Function();

/// Horloge de production.
DateTime horlogeSysteme() => DateTime.now();

/// Horloge figee, pour les tests.
Horloge horlogeFigee(DateTime instant) =>
    () => instant;
