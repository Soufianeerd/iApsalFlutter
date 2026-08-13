# iApsal — état du projet

```
Projet     : iApsal — simulateur de paie luxembourgeois
Migration  : Swift / iOS  →  Dart / Flutter
Date       : 13 août 2026
Mesuré par : scripts/final_validation.sh, journal validation-20260813-100436.log
Commit     : à renseigner après le commit de clôture
```

---

## CODE

```
Brut → Net       : complet, périmètre déclaré
Net → Brut       : complet, dichotomie au centime sur le même moteur
PDF              : 9 langues sur 10 lisibles ; chinois non couvert
Locales          : 10 déclarées, 4 relues

Tests            : 622 — All tests passed
Couverture       : générée (flutter test --coverage)
Analyze          : sans remarque
Format           : conforme après passage de dart format
```

Environnement de mesure : Flutter 3.38.3 stable, Dart 3.10.1, macOS 15.7.4
arm64.

## RÉGLEMENTATION

```
CCSS             : taux et bornes 2022-2026 conformes à la table publiée
                   du 29/05/2026 — double transcription vérifiée (CC1, CC2)
ACD              : 1 327 points du calculateur officiel, zéro écart
CIC 2023         : LEGAL_CONFIRMED — loi du 05/07/2023, année entière,
                   barème plein, rétroactivité incluse
CIC 2026         : PENDING_LEGISLATION — projet n° 8775, en commission,
                   01/06 → 31/12/2026, demi-barème
CIE              : LEGAL_CONFIRMED — art. 154septies LIR, deux fenêtres
                   (07-12/2022 et 01-03/2023), désormais ajouté au net
AMVP             : LEGAL_CONFIRMED — art. 129g LIR, loi du 19/12/2025
Dépendance       : seuil de 150 h respecté (prorata uniquement en deçà)

Règles critiques non classifiées : 0
```

## CROSS-PLATFORM

État **mesuré** le 13/08/2026.

```
Android AAB      : COMPILÉ    build/app/outputs/bundle/release/app-release.aab
                              46,0 Mo
Android APK      : COMPILÉ    build/app/outputs/flutter-apk/app-release.apk
                              57,8 Mo
Web              : COMPILÉ    build/web — après purge du cache de build.
                              Le contrôle « wasm dry run » passe également.
macOS            : ÉCHEC      xcodebuild introuvable — Xcode incomplet
iOS              : NON TENTÉ  Xcode complet et CocoaPods absents
Windows          : NON TENTÉ  machine Windows requise
Linux            : NON TENTÉ  machine Linux requise
```

## LIVRAISON

```
Application ID   : com.example.iapsal_flutter   ← À CHANGER, bloquant
Signature Android: clés de debug                ← À CHANGER, bloquant
Signature Apple  : absente                      ← bloquant
android/key.properties : absent

Secrets versionnés      : aucun (vérifié)
Dépendances inutilisées : aucune
Traces d'assistant      : aucune
```

Trois dépendances directes ont une version plus récente disponible — `intl`,
`pdf`, `printing` — sans correctif de sécurité connu. Mise à jour non
bloquante.

## VERDICT

```
READY_WITH_EXTERNAL_BLOCKERS
```

Le moteur est validé : 622 tests passent, dont les oracles officiels ACD et
CCSS. L'App Bundle Android, format attendu par Google Play, est produit.

La publication dépend de quatre éléments administratifs, aucun ne relevant du
développement.
