# Limitations connues

**13 août 2026**

Uniquement de vraies limites. Un cas non couvert est **refusé explicitement**
par la validation, jamais calculé approximativement : un résultat faux
présenté comme juste vaut moins que pas de résultat.

## Périmètre de la simulation

Le produit simule une **rémunération mensuelle ordinaire**, pour un salarié
affilié au CCSS luxembourgeois, employé par une entreprise privée
luxembourgeoise.

## Cas refusés par la validation

| Cas | Pourquoi | Comportement |
|---|---|---|
| Entrée ou sortie en cours de mois | La proratisation des assiettes et du minimum cotisable n'est pas implémentée. | Message explicite, aucun calcul |
| Rémunération non périodique dans le flux principal | Prime, gratification, treizième mois relèvent d'un barème distinct. Le barème existe et est testé, mais n'est pas branché sur l'écran principal. | Message explicite |
| Heures supplémentaires | La majoration de 40 % et son régime d'exonération ne sont pas modélisés. | Hors périmètre |

## Cas hors périmètre

Frontalier avec ventilation fiscale, télétravail international, régime
impatrié, fiche de retenue additionnelle, secteur public, employeurs
multiples, salariés sous convention collective à régime propre.

## Fonctionnalités non implémentées

| Élément | État |
|---|---|
| Crédit d'impôt monoparental (art. 154*ter*) | Dispositif réel, formule non transcrite. L'interrupteur qui l'annonçait a été retiré — il ne faisait rien, ni ici ni dans l'application iOS. |
| Vidéos d'aide | Présentes dans l'application iOS, sans équivalent. Seule fonctionnalité Swift non migrée. |

## PDF

| Langue | État |
|---|---|
| fr, en, de, es, it, pt, lb, ru, ar | lisible |
| **zh** | **non lisible** |

Une police couvrant les idéogrammes pèse environ 16 Mo. C'est un arbitrage
entre couverture linguistique et taille de l'application, pas un obstacle
technique. Le paquet `pdf` attend par ailleurs du TrueType, et la
distribution officielle Noto CJK est en OTF/CFF : la compatibilité doit être
vérifiée avant de télécharger 16 Mo.

## Traductions

Quatre langues ont été relues. Six ne l'ont pas été par un locuteur natif :
allemand, espagnol, italien, portugais, russe, arabe. Les termes techniques de
paie luxembourgeois n'ont pas toujours d'équivalent direct.

## Plateformes

Android et Web sont compilés. iOS, macOS, Windows et Linux sont configurés
mais **non compilés** — voir [`PLATFORM_SUPPORT_MATRIX.md`](PLATFORM_SUPPORT_MATRIX.md).

Trois greffons demandent une vérification par plateforme avant toute
compilation desktop : `printing`, `url_launcher` et `shared_preferences`
n'ont pas la même maturité sur les six cibles.

## Points réglementaires non tranchés

Voir [`open-questions.md`](open-questions.md).
