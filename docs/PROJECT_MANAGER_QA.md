# Questions fréquentes — chef de projet

**13 août 2026**

## Le choix technique

**1. Pourquoi Flutter ?**
Une base de code unique pour plusieurs plateformes, et un moteur de calcul
isolable et testable sans interface. Ce second point compte autant que le
premier : c'est lui qui a permis de trouver les anomalies.

**2. Pourquoi quitter Swift ?**
Swift n'est pas en cause. La limite était la cible unique : iOS seulement, et
donc une équipe unique capable d'intervenir.

**3. Est-ce vraiment cross-platform ?**
Flutter cible six plateformes. Le projet en a **compilé deux** : Android et
Web. Les quatre autres sont configurées, non compilées. La différence est
importante et le tableau des plateformes la maintient.

**4. Combien de code Swift reste-t-il ?**
Aucun. Le projet Swift subsiste comme référence de lecture, pas comme
dépendance.

**5. Le projet Swift peut-il être supprimé ?**
Pas encore. Tant que l'application iOS est en service, elle reste la version
publiée. Une fois la nouvelle version en production sur iOS, le projet Swift
n'a plus qu'une valeur d'archive.

## Les résultats

**6. Pourquoi certains résultats ont-ils changé ?**
Parce que certains étaient faux. Trois postes changent sur un cas ordinaire :
la mutualité, l'assurance accident, la santé au travail. Chacun a sa cause
documentée.

**7. Est-ce qu'Apsal était faux ?**
Sur ces points précis, oui. Ce n'est pas un jugement d'ensemble : l'essentiel
du calcul était correct, et la nouvelle version le reproduit exactement.

**8. Quelle source fait foi ?**
Dans l'ordre : la loi, la publication officielle ACD ou CCSS, l'exemple
chiffré officiel, le comportement d'Apsal, le code Swift. Un désaccord se
tranche toujours vers le haut de cette liste.

**9. Comment savez-vous que la nouvelle version a raison ?**
Les résultats sont confrontés à 1 327 points du calculateur officiel de
l'ACD, à la table du CCSS, et aux exemples des circulaires fiscales. Zéro
écart.

**10. Le Net → Brut est-il fiable ?**
Il n'a pas de barème propre : il appelle le calcul Brut → Net en boucle et
converge au centime, puis revérifie son résultat. Un désaccord entre les deux
sens est impossible par construction.

**11. Pourquoi autant de tests ?**
Parce que les erreurs trouvées étaient toutes silencieuses. Un taux périmé ne
plante pas, il calcule faux. Seule une comparaison à une source externe le
révèle.

## Réglementation

**12. Comment maintient-on 2027 ?**
En ajoutant une période au référentiel et la ligne correspondante dans la
transcription de test. La procédure est dans le README, elle prend une
demi-journée par millésime.

**13. Comment ajouter un nouveau crédit d'impôt ?**
En déclarant d'abord ses dates de validité, ensuite sa formule. C'est
l'inverse de ce qui avait été fait pour le crédit conjoncturel, et c'est
précisément ce qui avait causé l'erreur.

**14. Pourquoi le CIC 2026 est-il particulier ?**
Il repose sur un projet de loi non promulgué. L'application le calcule pour
rester cohérente avec la version existante, mais l'affiche comme provisoire.
Un mode strict permet de l'écarter.

**15. Quels risques juridiques ?**
Le principal était de verser un crédit fondé sur un texte non voté sans le
signaler. C'est désormais explicite à l'écran et sur le PDF.

**16. Que se passe-t-il si le projet 8775 n'est pas voté ?**
Une ligne à changer dans le référentiel des crédits : la fenêtre disparaît,
le crédit cesse d'être versé. Aucune autre modification.

## Données et exploitation

**17. Quelles données sont stockées ?**
Les simulations, **localement sur l'appareil**. Aucune identité, aucun
employeur, aucun numéro de sécurité sociale n'est demandé.

**18. L'application fonctionne-t-elle hors ligne ?**
Entièrement. Elle ne fait aucun appel réseau.

**19. Quid des performances ?**
Un calcul est instantané. Le Net → Brut fait quelques dizaines d'itérations,
imperceptibles.

**20. Quid des PDF ?**
Génération locale, partage par les moyens du système. Neuf langues sur dix
sont lisibles.

**21. Quid des langues ?**
Dix. Quatre relues, six non relues par un locuteur natif.

**22. Pourquoi le chinois est-il différent ?**
Les idéogrammes exigent une police d'environ 16 Mo, contre 1,7 Mo pour les
neuf autres langues réunies. C'est un arbitrage de taille d'application.

## Livraison

**23. Peut-on publier aujourd'hui ?**
Non, et pour des raisons administratives. Il manque l'identifiant définitif et
la clé de signature.

**24. Que manque-t-il côté Android ?**
Un identifiant qui ne commence pas par `com.example`, et un keystore de
production. La compilation, elle, fonctionne.

**25. Que manque-t-il côté iOS ?**
Un Xcode complet, CocoaPods, un compte Apple Developer, et un Bundle
Identifier enregistré.

**26. Quelle maintenance future ?**
Une mise à jour par millésime réglementaire, plus les échéances d'indexation
en cours d'année. Le référentiel daté rend l'opération additive : on ajoute
une période, on ne modifie pas les anciennes.

**27. Que faut-il pour la production ?**
Les six décisions listées au dossier de transmission. Aucune ne relève du
développement.
