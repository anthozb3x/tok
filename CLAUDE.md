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
6. **Preuve** : `python outils/verifier.py --spec NN` doit réussir.
7. **Trace** : coche `taches.md`, mets à jour `docs/ETAT.md`, ajoute quelques lignes à `docs/JOURNAL.md`, commit, push.

Une spec est « fait » seulement si le vérificateur réussit. Un test vide, ignoré ou qui ne vérifie rien compte comme un mensonge.

## Architecture : MVVM et DDD

Le détail est dans `docs/architecture.md`. L'essentiel :

- `tok_domaine` est en Dart pur. Aucun import de Flutter, de `dart:io` ou d'un paquet technique.
- Une Vue ne connaît que son ViewModel. Un ViewModel ne connaît que les cas d'usage et le domaine.
- Les interfaces des dépôts sont dans le domaine, leurs implémentations dans `tok_infra`.
- Rien de ce qui se passe entre une touche et le son ou l'écran ne passe par Python.
- Le code du domaine parle français, avec les mots du glossaire. Pas d'accents dans les identifiants.

## Design

- Référence : `docs/design/` (tons, formes, 26 écrans). Compare ton rendu à l'image de l'écran avant de dire qu'il est fini.
- Papier et encre seulement. Aucune autre couleur, aucun dégradé, aucune ombre.
- Les textes de l'app sont en français, tutoiement, phrases courtes. Reprends ceux des écrans.

## Quand tu es bloqué

- Ne pose pas de question : personne ne répondra. Prends le choix le plus simple et réversible, puis note-le dans `docs/DECISIONS.md`.
- Trois essais différents sans résultat : note le problème dans `docs/BLOCAGES.md`, passe la spec à « bloqué » et continue avec la suivante si elle n'en dépend pas.
- Ce qui demande un humain ou un vrai clavier va dans `docs/A_TESTER.md`. Ne prétends jamais l'avoir testé.

## Git

- Travaille sur la branche `construction`, jamais sur `main`. Pas de push forcé, pas de réécriture de l'historique.
- Petits commits, en français, avec l'identifiant de la spec : `06 moteur : JEU-04 la prise au tempo`.
- Push après chaque tâche terminée. Vérifie la CI quand elle existe.

## Interdits

- Ajouter une partition protégée par le droit d'auteur, un secret ou des données perso. Le dépôt est public.
- Ajouter un compte, un serveur, une télémétrie ou un appel réseau non prévu par une spec.
- Ajouter une dépendance dont la licence n'est pas compatible avec l'AGPL-3.0.
- Modifier `LICENSE`, `MARQUE.md`, une `spec.md` ou `outils/verifier.py` pour contourner un échec. Un vrai bug du vérificateur se corrige, avec une note dans `docs/DECISIONS.md`.
- Publier une release, changer les réglages du dépôt ou dépenser de l'argent.
