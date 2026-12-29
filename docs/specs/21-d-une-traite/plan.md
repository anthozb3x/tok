# Plan : d'une traite

Deux lots. Le premier, Écouter, est décrit ici. Apprendre et Prise viendront ensuite.

- Domaine : `SessionRequest.straight` étend la séance du passage demandé à la fin du morceau. C'est le même moteur : une seule horloge et un seul agenda, donc rien ne coupe une note tenue. `Piece.passageAt` donne le passage d'une position.
- ViewModel : le numéro du passage suit la musique. `Playing.from` retient d'où l'écoute est partie. « Réécouter mes prises » passe par là, et son enchaînement séance par séance disparaît.
- Design : `Drawing.row` met les rubans bout à bout, alignés sur leurs portées. Seuls les rubans visibles sont peints.
- App : les rubans sont lus un par un, avec toujours un passage d'avance. Lire tout un long morceau d'un coup figerait l'écran au départ.
- En attendant les autres modes, le livre a un bouton « Écouter d'une traite » dans le coin. Le choix « Ce passage » ou « D'une traite » (TRA-01) arrive avec le lot 2.

Risque : la hauteur des rubans varie d'un passage à l'autre. La rangée garde la plus grande, l'échelle peut donc changer un peu quand un ruban plus haut arrive.
