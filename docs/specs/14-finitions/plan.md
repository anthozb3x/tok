# Plan : finitions

- `test/bout_en_bout_test.dart` : l'app avec les vrais dépôts et le vrai atelier. Seuls le temps, le clavier et le son sont faux.
- `test/soutien/tous_les_ecrans.dart` : 40 écrans et états. Chacun est ouvert à trois tailles, puis avec un texte à 130 %. On mesure les chevauchements, les textes coupés et les mots cassés.
- La tabulation doit atteindre tout ce qui se clique, sur chaque écran.
- Réseau : un seul fichier a le droit d'ouvrir une connexion, et aucun écran n'en ouvre.
- Démarrage et mémoire : mesurés par la CI sur l'app installée.

Risque : un contrôle automatique qui ne voit pas un défaut. Les pires cas ont été regardés à l'œil, et chaque défaut trouvé a donné une règle de plus.
