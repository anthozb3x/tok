# Tok, règles de travail

Tok est une app de bureau pour apprendre le piano. Flutter pour l'app, Python en local pour préparer les morceaux.
Tu travailles souvent seul, sans personne pour répondre. **La mémoire du projet est dans ce dépôt, pas dans la conversation.**

## Au début de chaque session

1. Lis `docs/ETAT.md` : c'est lui qui dit quoi faire.
2. Lis la spec en cours dans `docs/specs/`, avec son `plan.md` et son `taches.md` s'ils existent.
3. Lis `docs/architecture.md` et la fin de `docs/JOURNAL.md`.
4. Regarde `git status` et `git log -5`. S'il reste du travail non commité, termine-le ou annule-le proprement avant d'avancer.

## Méthode : la spec d'abord

Pour chaque spec, dans cet ordre :

1. **Spec** : `spec.md` dit quoi faire. Ne change jamais une exigence pour qu'elle passe.
2. **Plan** : écris `plan.md` (choix techniques, fichiers, risques).
3. **Tâches** : écris `taches.md`, en petites tâches cochables.
4. **Test** : écris le test avant le code. Son nom commence par l'identifiant de l'exigence, par exemple `JEU-04 ...`.
5. **Code** : le minimum pour que le test passe, puis nettoie.
6. **Preuve** : `python tools/verify.py --spec NN` doit réussir.
7. **Trace** : coche `taches.md`, mets à jour `docs/ETAT.md`, ajoute quelques lignes à `docs/JOURNAL.md`, commit, push.

Une spec est « fait » seulement si le vérificateur réussit. Un test vide, ignoré ou qui ne vérifie rien compte comme un mensonge.

## Architecture : MVVM et DDD

Le détail est dans `docs/architecture.md`. L'essentiel :

- `tok_domain` est en Dart pur. Aucun import de Flutter, de `dart:io` ou d'un paquet technique.
- Une Vue ne connaît que son ViewModel. Un ViewModel ne connaît que les cas d'usage et le domaine.
- Les interfaces des dépôts sont dans le domaine, leurs implémentations dans `tok_infra`.
- Rien de ce qui se passe entre une touche et le son ou l'écran ne passe par Python.
- Le code, les commentaires et les tests sont en anglais, avec les mots du glossaire. Les textes de l'app, la documentation et les commits sont en français.
- Les clés des fichiers déjà enregistrés ne changent jamais, même quand le code est renommé.

## Code propre : rien en double

- **Cherche avant d'écrire.** Avant de créer un widget, une fonction ou une constante, cherche s'il existe déjà (`docs/design/README.md` pour les widgets, le glossaire pour le domaine). S'il est presque bon, ajoute-lui un paramètre.
- **Une règle vit à un seul endroit.** Une règle de jeu est dans le domaine, un ton ou une mesure dans `tok_design`, un texte partagé dans un seul fichier.
- **Un écran assemble, il ne dessine pas.** Dans `app/lib/features`, pas de `TextStyle`, `BoxDecoration`, `CustomPaint`, bouton Material ou couleur : passe par `tok_design`.
- **Tous les écrans passent par `TokScreen`**, qui pose l'entête, le clavier, le piano et les étiquettes.
- **Compose, n'hérite pas.** Pas de classe de base fourre-tout, pas de fichier `utils` ou `helpers`.
- **Fais simple.** Un widget ou une classe fait une seule chose. Un fichier reste sous 300 lignes. Pas d'abstraction pour un besoin qui n'existe pas encore.
- **Supprime le code mort** au lieu de le commenter.
- À la fin de chaque spec, relis le code ajouté et regroupe ce qui se ressemble avant de passer à « fait ».

`tools/verify.py` refuse les blocs copiés, même quand les textes et les nombres changent.

## Design

- Référence : `docs/design/README.md`. Pars du HTML de l'écran, assemble les widgets de `tok_design`, puis compare ton rendu à son image dans `ecrans/` avant de dire qu'il est fini.
- Papier et encre seulement. Aucune autre couleur, aucun dégradé, aucune ombre.
- L'app parle français et anglais. Écris le texte anglais dans le code avec `tr('…')`, et sa traduction dans `app/assets/translations/fr.json`. En français : tutoiement, phrases courtes, comme dans les écrans.

## Quand tu es bloqué

- Ne pose pas de question : personne ne répondra. Prends le choix le plus simple et réversible, puis note-le dans `docs/DECISIONS.md`.
- Trois essais différents sans résultat : note le problème dans `docs/BLOCAGES.md`, passe la spec à « bloqué » et continue avec la suivante si elle n'en dépend pas.
- Ce qui demande un humain ou un vrai clavier va dans `docs/A_TESTER.md`. Ne prétends jamais l'avoir testé.

## Git

- Travaille sur la branche `develop`, jamais sur `main`. `main` ne reçoit que des fusions de `develop`. Pas de push forcé, pas de réécriture de l'historique.
- Petits commits, en français, avec l'identifiant de la spec : `06 moteur : JEU-04 la prise au tempo`.
- Push après chaque tâche terminée. Vérifie la CI quand elle existe.

## Interdits

- Ajouter une partition protégée par le droit d'auteur, un secret ou des données perso. Le dépôt est public.
- Ajouter un compte, un serveur, une télémétrie ou un appel réseau non prévu par une spec.
- Ajouter une dépendance dont la licence n'est pas compatible avec l'AGPL-3.0.
- Modifier `LICENSE`, `MARQUE.md`, une `spec.md` ou `tools/verify.py` pour contourner un échec. Un vrai bug du vérificateur se corrige, avec une note dans `docs/DECISIONS.md`.
- Publier une release, changer les réglages du dépôt ou dépenser de l'argent.
