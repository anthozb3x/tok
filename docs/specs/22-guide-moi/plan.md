# Plan : guide-moi

Seuil choisi par le propriétaire : 80 %, comme pour graver.

- Domaine : `Disc` garde une liste de prises, la meilleure par passage et par choix de mains. `grooves` et `take` en déduisent la prise montrée, comme avant. `Guide` calcule les étapes et la prochaine à faire à partir du morceau et du disque : rien de plus n'est enregistré.
- Infra : version 3 de `progression/`. Un passage a une liste de prises. Les versions 1 et 2 sont converties.
- App : `GuideViewModel` enchaîne les étapes, avec les méthodes de `PieceViewModel`. Il est appelé à chaque image par la vue, comme le jeu : pas de minuterie, donc rien ne démarre quand on est sur un autre écran.
- Écrans : les écrans 05, 09 et 10, avec « Continuer », « Rester ici » et « Passer quand même ». « Guide-moi » est sur la touche 81 du livre.

Pendant le guide, « Tout est gravé » attend la dernière étape : sinon il couperait l'enchaînement dès que chaque passage a une prise.

Reste pour finir la spec : GUI-12 a besoin de la prise d'une traite (spec 21, lot 2).
