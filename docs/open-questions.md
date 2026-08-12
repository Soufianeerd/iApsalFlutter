# Questions ouvertes

Uniquement les points **réellement non résolus**. Ce qui a été tranché sur
source officielle est parti dans `regulatory-sources.md`.

---

## Q1 · Troncature des cotisations au millième — RÉSOLUE EN PORTÉE

| | |
|---|---|
| **Question** | Le CCSS prescrit-il une troncature des cotisations à 0,001 € ? |
| **Statut** | `APSAL_LEGACY_COMPAT` sur l'origine · **effet prouvé nul** |
| **Recherche menée** | CCSS — paramètres sociaux, assiettes de cotisation, rémunération du secteur privé ; Legilux ; Guichet. Occurrences « millième », « arrondi » |
| **Sources consultées** | ccss.public.lu/fr/assiettes-cotisation.html, ccss.public.lu/fr/parametres-sociaux.html |
| **Impact** | **Nul.** 4 500 000 combinaisons vérifiées, zéro écart avec un arrondi commercial direct. Démonstration : l'arrondi au centime ne dépend que du chiffre des millièmes, que la troncature conserve |
| **Action** | **Aucune.** Ne pas introduire de mode « légal » distinct : il ne changerait aucun montant. Conserver le statut `APSAL_LEGACY_COMPAT` et le groupe de tests AC |

---

## Q2 · Mécanique exacte du plancher de 33 % sans fiche de retenue

| | |
|---|---|
| **Question** | « Le taux ne peut être inférieur à 33 % » : plancher sur le taux effectif, ou taux fixe de 33 % ? |
| **Statut** | Principe `OFFICIAL_ADMINISTRATIVE_RULE`, mécanique `INFERENCE` |
| **Recherche menée** | Guichet.lu, page « Retenue d'impôt sur les salaires » (modifiée le 09/01/2025) |
| **Ce qui est confirmé** | Classe 1, et un taux qui ne peut descendre sous 33 % |
| **Ce qui ne l'est pas** | Si l'impôt vaut `max(barème classe 1 ; 33 % × base)` ou simplement `33 % × base` |
| **Impact** | Bloque l'implémentation de `TaxCardMode.noValidTaxCard` (étape 9) |
| **Action** | Consulter la circulaire ACD relative à l'art. 136 L.I.R. avant codage |

---

## Q3 · Statut du CIC période par période

| | |
|---|---|
| **Question** | Le CIC de 2023 était-il promulgué, et sous quelle forme ? |
| **Statut** | `UNCONFIRMED` |
| **Ce qui est fait** | Statut `projet` appliqué uniformément — la valeur la plus prudente |
| **Impact** | Aucun sur 2026. Les périodes antérieures portent peut-être un statut trop prudent |
| **Action** | Legilux, recherche du texte instituant le CIC 2023 |

---

## Q4 · Matrice composant × branche de cotisation

| | |
|---|---|
| **Question** | Quels éléments de rémunération entrent dans quelle branche ? |
| **Statut** | `UNCONFIRMED` — **la page CCSS attendue n'a pas répondu** |
| **Recherche menée** | ccss.public.lu/fr/employeurs/secteur-prive/remuneration.html — **la récupération n'a rien renvoyé** le 11/08/2026 |
| **Impact** | **Bloque l'étape 6.** Sans cette matrice, décomposer le brut serait cosmétique : tous les composants iraient dans les mêmes assiettes, ce qui est précisément l'erreur à éviter |
| **Action** | Récupérer la page par un autre moyen, ou l'avis officiel aux employeurs du CCSS. Ne rien coder tant que la matrice n'est pas lue |

Une matrice a été transmise en seconde main. Elle est plausible et cohérente
avec ce que dit le CCSS sur la dépendance, mais **elle n'a pas été vérifiée à
la source** et n'est donc pas encodée.

---

## Q5 · Barème des rémunérations non périodiques

| | |
|---|---|
| **Question** | Formules officielles du régime non périodique |
| **Statut** | Existence `OFFICIAL_ADMINISTRATIVE_RULE`, contenu `UNCONFIRMED` |
| **Ce qui est confirmé** | L'ACD publie un barème distinct pour les rémunérations non périodiques |
| **Ce qui ne l'est pas** | Les formules elles-mêmes, non consultées |
| **Impact** | Bloque le traitement séparé périodique / non périodique |
| **Action** | impotsdirects.public.lu/baremes — télécharger et transcrire |

---

## Q6 · Régularisation annuelle CIS / CI-CO2

| | |
|---|---|
| **Question** | Procédure exacte de la rémunération annuelle présumée et de la régularisation |
| **Statut** | Existence `OFFICIAL_ADMINISTRATIVE_RULE`, contenu `UNCONFIRMED` |
| **Ce qui est confirmé** | Une circulaire ACD relative à l'art. 154quater L.I.R. traite le sujet et contient des exemples chiffrés |
| **Ce qui ne l'est pas** | Le détail de la procédure, non consulté |
| **Impact** | Bloque l'étape 10. Suppose par ailleurs un modèle multi-périodes — **changement d'échelle du produit** |
| **Action** | Lire la circulaire, en extraire les exemples comme oracles |

---

## Q7 · Police CJK du PDF

| | |
|---|---|
| **Question** | Embarquer le chinois ? |
| **Statut** | Décision produit, pas réglementaire |
| **Contrainte technique** | Noto Sans CJK SC Regular ≈ 15,7 Mo. Le dépôt `notofonts/noto-cjk` ne le publie qu'en **OTF/CFF** ; `pw.Font.ttf()` attend du TrueType. **La compatibilité n'est pas acquise et doit être testée avant de télécharger 16 Mo** |
| **Impact** | Le PDF en chinois reste illisible. Aucun effet sur les calculs |
| **Action** | Vérifier d'abord que le paquet `pdf` accepte un OTF CFF, ou trouver une variante TTF |

---

## Q8 · Conformité juridique de l'exclusion du CIE du net

| | |
|---|---|
| **Question** | Le CIE doit-il être ajouté au net ? |
| **Statut** | `UNCONFIRMED` — inchangé depuis le début de l'audit |
| **Ce qui est fait** | Parité avec le Swift : calculé, non ajouté |
| **Action** | Source officielle requise avant toute modification |
