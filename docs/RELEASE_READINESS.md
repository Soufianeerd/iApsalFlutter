# Préparation à la mise en production

**13 août 2026**

## Verdict

**`READY_WITH_EXTERNAL_BLOCKERS`**

Le code est prêt. Les bloquants restants sont administratifs.

## Bloquants

| # | Élément | Qui | Effet |
|---|---|---|---|
| 1 | Identifiant d'application définitif | direction produit | Apple et Google refusent `com.example.*` |
| 2 | Keystore Android de production | entreprise | Google Play refuse un paquet signé en debug |
| 3 | Compte Apple Developer | entreprise | aucune compilation iOS possible |
| 4 | Compte Google Play | entreprise | aucune publication |

Aucun ne dépend du développement.

## Non bloquants

| Élément | État |
|---|---|
| Xcode complet et CocoaPods | à installer sur la machine de compilation |
| PDF chinois | limitation assumée |
| Six traductions non relues | relecture souhaitable, non bloquante |
| macOS, Windows, Linux | non compilés, non promis |

## Avant chaque livraison

```bash
./scripts/final_validation.sh
```

Puis reporter dans `FINAL_PROJECT_STATUS.md` : le nombre de tests mesuré, les
compilations réellement produites, la date et le commit.

**Aucun document ne doit annoncer un chiffre non mesuré.**

## Séquence de publication

1. Arrêter l'identifiant, par exemple `lu.<organisation>.apsal`.
2. Le remplacer dans `android/app/build.gradle`, les projets iOS et macOS.
3. Créer le keystore, le conserver hors du dépôt.
4. Créer `android/key.properties`, vérifier qu'il est ignoré par Git.
5. Adapter `signingConfigs` pour la configuration release.
6. `flutter build appbundle --release`.
7. Compléter Xcode, puis `flutter build ipa --release`.
8. Relire `KNOWN_LIMITATIONS.md` avant la fiche de store : ne pas annoncer un
   périmètre plus large que le périmètre réel.
