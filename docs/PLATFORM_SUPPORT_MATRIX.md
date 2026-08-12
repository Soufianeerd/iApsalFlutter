# Matrice des plateformes

**11 août 2026**

> **Distinction essentielle.** Flutter *sait* cibler Android, iOS, Web,
> macOS, Windows et Linux. Cela ne veut pas dire qu'iApsal a été *validé* sur
> ces six plateformes. Ce document ne dit que ce qui a été réellement fait.

## Légende

| Statut | Signification |
|---|---|
| `SUPPORTED_BY_FLUTTER` | Flutter cible cette plateforme |
| `PROJECT_CONFIGURED` | le dossier de plateforme existe dans le dépôt |
| `BUILT` | un artefact a été produit |
| `TESTED` | l'application a été exécutée et éprouvée |
| `BLOCKED` | bloqué, avec la cause |

---

## État réel

| Plateforme | Flutter | Projet | Compilé | Testé | PDF | Statut |
|---|---|---|---|---|---|---|
| **Android** | ✅ | ✅ | ✅ APK 54 Mo | partiel | ✅ | `BUILT` — signature de production manquante |
| **Web** | ✅ | ✅ | ✅ `build/web` | partiel | ✅ | `BUILT` |
| **iOS** | ✅ | ✅ | ❌ | ❌ | — | `BLOCKED` |
| **macOS** | ✅ | ✅ | non tenté | ❌ | — | `PROJECT_CONFIGURED` |
| **Windows** | ✅ | ✅ | non tenté | ❌ | — | `PROJECT_CONFIGURED` |
| **Linux** | ✅ | ✅ | non tenté | ❌ | — | `PROJECT_CONFIGURED` |

Les **311 tests** sont indépendants de la plateforme : ils s'exécutent sur la
machine de développement et couvrent le moteur, les écrans et le PDF.

---

## Blocages, cause par cause

### iOS — `BLOCKED`

`flutter doctor` signale une installation Xcode incomplète et l'absence de
CocoaPods. Un compte Apple Developer et un Bundle Identifier enregistré dans
App Store Connect sont par ailleurs nécessaires.

**Pour débloquer :** compléter Xcode, installer CocoaPods, fournir le compte
Apple et l'identifiant définitif.

### Android — publication `BLOCKED`, compilation `BUILT`

L'APK se construit. Deux obstacles à la publication :

- `applicationId` vaut `com.example.iapsal_flutter` — Google Play refuse tout
  `com.example.*` ;
- la configuration release utilise `signingConfigs.getByName("debug")`, avec
  le commentaire par défaut de Flutter : *« Signing with the debug keys for
  now »*. Google Play refuse un paquet signé en debug.

Google Play attend par ailleurs un `.aab`, pas un `.apk`.

**Pour débloquer :** identifiant définitif, keystore de production hors dépôt,
`android/key.properties` non versionné.

### macOS, Windows, Linux — `PROJECT_CONFIGURED`

Les dossiers existent. Aucune compilation n'a été tentée, et **je n'affirmerai
pas qu'elles fonctionnent sans les avoir produites**. Deux réserves connues :

- les plugins doivent être vérifiés un à un — `printing`, `image_picker`,
  `url_launcher` et `youtube_player_flutter` n'ont pas la même couverture
  desktop ;
- Windows et Linux exigent une machine correspondante ; le développement se
  fait sur macOS.

**Pour débloquer :** exécuter `flutter build macos --release` localement, et
prévoir une intégration continue sur trois systèmes pour Windows et Linux.

---

## Identité de l'application

| Élément | Valeur actuelle | État |
|---|---|---|
| `applicationId` Android | `com.example.iapsal_flutter` | ❌ à changer |
| Bundle ID iOS | `com.example.iapsalFlutter` | ❌ à changer |
| Bundle ID macOS | `com.example.iapsalFlutter` | ❌ à changer |
| Nom affiché | `iapsal_flutter` | ⚠️ nom technique |
| Version | `1.0.0+1` | correcte pour une première soumission |
| Signature Android | clés de debug | ❌ à changer |

Neuf occurrences de `com.example` dans les projets iOS et macOS, une dans le
Gradle Android.

---

## Vérifications à exécuter localement

Ces commandes demandent la machine de développement — elles ne peuvent pas
être lancées depuis l'environnement d'analyse.

```bash
flutter --version
flutter doctor -v
flutter analyze
flutter test

flutter build appbundle --release --analyze-size
flutter build apk --release --analyze-size
flutter build web --release
flutter build macos --release
flutter build ipa --release   # nécessite Xcode complet + compte Apple
```
