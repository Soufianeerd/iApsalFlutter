# Matrice des plateformes

**13 août 2026** — état **mesuré**, journal `validation-20260813-100436.log`.

> **Distinction essentielle.** Flutter *sait* cibler Android, iOS, Web, macOS,
> Windows et Linux. Cela ne veut pas dire qu'iApsal a été *validé* sur ces six
> plateformes. Ce document ne dit que ce qui a été réellement produit.

## Légende

| Statut | Signification |
|---|---|
| `BUILT` | un artefact a été produit, et sa taille est connue |
| `BUILD_FAILED` | la compilation a été tentée et a échoué |
| `NOT_ATTEMPTED` | non tenté, faute d'environnement |
| `PROJECT_CONFIGURED` | le dossier de plateforme existe |

---

## État réel

| Plateforme | Projet | Compilé | Artefact | Statut |
|---|---|---|---|---|
| **Android — AAB** | ✅ | ✅ | 46,0 Mo | `BUILT` — signature de production manquante |
| **Android — APK** | ✅ | ✅ | 57,8 Mo | `BUILT` |
| **Web** | ✅ | ✅ | `build/web` | `BUILT` |
| **macOS** | ✅ | ❌ | — | `BUILD_FAILED` — Xcode incomplet |
| **iOS** | ✅ | — | — | `NOT_ATTEMPTED` — Xcode et CocoaPods absents |
| **Windows** | ✅ | — | — | `NOT_ATTEMPTED` |
| **Linux** | ✅ | — | — | `NOT_ATTEMPTED` |

Les **622 tests** sont indépendants de la plateforme : ils s'exécutent sur la
machine de développement et couvrent le moteur, les écrans et le PDF.

---

## Blocages, cause par cause

### Web — `BUILT`

Compilé le 13/08/2026, après purge du cache de build.

Un premier essai avait échoué : le registrant de greffons web, fichier
**généré** dans `.dart_tool/flutter_build/<hash>/web_plugin_registrant.dart`,
importait encore `image_picker_for_web` et `flutter_inappwebview_web`. Ces
paquets provenaient de `image_picker` et `youtube_player_flutter`, retirés du
`pubspec.yaml` parce qu'aucun fichier du projet ne les importait ; le
registrant mis en cache était antérieur à ce retrait.

La leçon vaut pour toute suppression de dépendance : `flutter clean` avant de
conclure à une régression.

```bash
flutter clean && flutter pub get && flutter build web --release
```

Le contrôle « wasm dry run » de Flutter passe également, ce qui laisse la
porte ouverte à une compilation WebAssembly.

### macOS — `BUILD_FAILED`

```
xcrun: error: unable to find utility "xcodebuild"
```

`flutter doctor` confirme : « Xcode installation is incomplete » et
« CocoaPods not installed ».

**Déblocage :** installer Xcode complet, puis

```bash
sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer
sudo xcodebuild -runFirstLaunch
sudo gem install cocoapods
```

### iOS — `NOT_ATTEMPTED`

Mêmes prérequis que macOS, plus un compte Apple Developer et un Bundle
Identifier enregistré dans App Store Connect. Le script ne tente pas la
compilation tant que la chaîne est absente : l'erreur produite ne dirait rien
sur le projet.

### Android — publication bloquée, compilation réussie

L'App Bundle et l'APK se construisent. Deux obstacles à la publication :

- `applicationId` vaut `com.example.iapsal_flutter` — Google Play refuse tout
  `com.example.*` ;
- la configuration release utilise `signingConfigs.getByName("debug")`.

Google Play attend l'`.aab`, qui est produit.

### Windows et Linux — `NOT_ATTEMPTED`

Les dossiers existent. Aucune compilation n'a été tentée, et **elles ne sont
pas annoncées comme fonctionnelles sans avoir été produites**. Trois greffons
demandent vérification par plateforme : `printing`, `url_launcher`,
`shared_preferences`.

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

---

## Environnement de compilation mesuré

```
Flutter 3.38.3, canal stable
Dart 3.10.1
macOS 15.7.4 (24G517) arm64
Android SDK 36.1.0, build-tools 36.1.0, licences acceptées
OpenJDK 17.0.18
Xcode : installation incomplète
CocoaPods : absent
```
