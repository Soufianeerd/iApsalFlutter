# Script de démonstration

**Durée : 6 à 8 minutes.** À dire, pas à lire — adaptez le ton, gardez la
structure et les chiffres.

Préparez avant : l'application ouverte sur l'écran Brut-Net, l'ancienne
application iOS sur un téléphone à côté, et un PDF déjà généré au cas où la
génération serait lente.

---

## Ouverture — 45 secondes

> iApsal existait en Swift, uniquement sur iOS. Nous l'avons porté sur
> Flutter, ce qui donne une base de code unique pour plusieurs plateformes.
>
> Ce que je vais vous montrer, ce n'est pas seulement que ça marche ailleurs.
> C'est que le portage nous a obligés à relire chaque calcul — et que cette
> relecture a trouvé des choses.

---

## 1. Le calcul, sur un cas réel — 90 secondes

*Saisir 3 000 €, juin 2026, célibataire, mutualité classe 1, bonus 0,85.*

> Un salaire de 3 000 € en juin 2026. Voilà le détail : les cotisations
> salariales, la retenue d'impôt, les crédits, le net.
>
> Et en dessous, ce que l'ancienne version ne séparait pas clairement : les
> cotisations patronales, ligne par ligne, et le coût total pour l'employeur.

*Faire défiler jusqu'au coût employeur.*

> Chaque ligne montre son assiette et son taux. Ce n'est pas cosmétique : un
> test vérifie que le montant affiché se recalcule exactement à partir du taux
> affiché. Impossible d'afficher un taux et d'en appliquer un autre.

---

## 2. L'écart avec l'ancienne application — 2 minutes 30

*Montrer le téléphone. L'ancienne app affiche 397,80 € de charges patronales.*

> Même salaire, même mois, mêmes réglages. L'ancienne application dit 397,80.
> La nouvelle dit 374,18. Vingt-trois euros d'écart.
>
> La question évidente, c'est : laquelle a raison ?

*Marquer un temps.*

> Trois causes, et elles sont toutes du même côté.
>
> **Un.** L'écran propose quatre classes de mutualité. Dans le code d'origine,
> chaque classe lisait le taux de la classe suivante. La classe 1 payait le
> tarif de la classe 2. Et — c'est le plus gênant — la classe 4 sortait du
> tableau et ne payait rien du tout.
>
> **Deux.** Le menu bonus-malus de l'assurance accident. L'écran le propose,
> le calcul ne l'a jamais lu.
>
> **Trois.** La santé au travail est passée de 0,11 à 0,14 % en 2020. La
> valeur était écrite en dehors du tableau par année. Elle n'a jamais bougé.
> L'écran affichait pourtant 0,14 — la bonne valeur, que le calcul ignorait.

> Nous ne l'avons pas décidé nous-mêmes. Les taux viennent de la table publiée
> par le CCSS, et elle est transcrite deux fois dans le projet : une fois dans
> le code, une fois dans les tests, indépendamment. Si les deux transcriptions
> divergent, les tests échouent.

---

## 3. Un crédit d'impôt qui n'existait pas — 1 minute

*Passer la date à mars 2025.*

> Autre exemple, et celui-là venait de notre version, pas de l'ancienne.
>
> Le crédit d'impôt conjoncturel a existé en 2023, et il est proposé pour la
> fin 2026. Entre les deux, rien. Notre première version le versait en
> continu, de 2022 à 2026. Jusqu'à 27 € par mois accordés sans fondement.
>
> C'est corrigé, et le crédit porte maintenant ses propres dates de validité,
> pas un simple réglage attaché aux taux.

*Repasser à août 2026, montrer le bandeau d'avertissement.*

> Et quand nous appliquons le crédit de 2026, nous le disons : ce bandeau
> rappelle que le texte est encore un projet de loi. L'ancienne application
> versait le même crédit en silence.

---

## 4. Le PDF et les langues — 1 minute

*Générer le PDF en français, puis basculer en arabe et régénérer.*

> Dix langues. Le document se génère dans chacune.
>
> Petite histoire : en russe et en arabe, le PDF se créait sans erreur — et
> sortait vide. Aucun caractère. La police par défaut ne couvre ni le
> cyrillique ni l'arabe, et rien ne le signalait.
>
> Nos tests d'origine vérifiaient que le fichier existait. Ils ne vérifiaient
> pas qu'on pouvait le lire. Ils le font maintenant.

---

## 5. Où en est le projet — 1 minute

> Android et Web sont compilés. iOS, macOS, Windows et Linux sont configurés
> mais pas encore compilés — pour iOS il faut un compte Apple et un Xcode
> complet.
>
> Le code est prêt. Ce qui reste ne dépend pas de nous : l'identifiant
> d'application, la clé de signature Android, les comptes développeur.

---

## Conclusion — 45 secondes

> Trois choses à retenir.
>
> D'abord, la migration technique est faite : une base de code, plusieurs
> plateformes.
>
> Ensuite, elle a servi à autre chose que déplacer du code. Trente-deux
> anomalies trouvées, dont neuf qui donnaient un montant faux sur une fiche
> ordinaire.
>
> Enfin, quand la nouvelle version affiche un chiffre différent de l'ancienne,
> ce n'est pas une régression. C'est presque toujours une correction, et
> chacune est documentée avec le texte officiel qui la justifie.

---

## Questions à anticiper

**« Comment savez-vous que c'est la nouvelle version qui a raison ? »**
> Parce que nous ne comparons pas les deux applications entre elles. Nous les
> comparons aux exemples chiffrés publiés par l'ACD et le CCSS. Sur 1 327
> points du calculateur officiel, la nouvelle version tombe juste partout.

**« Est-ce qu'on peut publier demain ? »**
> Techniquement, l'application fonctionne. Il manque l'identifiant définitif
> et la clé de signature. Ce sont des décisions d'entreprise, pas du
> développement — quelques jours une fois qu'elles sont prises.

**« Les clients vont voir des montants différents. »**
> Oui, sur trois postes, et nous pouvons expliquer chacun avec le texte à
> l'appui. C'est préférable à continuer de facturer zéro de mutualité aux
> employeurs de classe 4.
