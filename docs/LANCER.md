# Lancer la construction

## Avant

1. Installer Flutter, Python 3.10 ou plus, Git et une version récente de Claude Code (2.1.269 ou plus). Sous Windows, il faut aussi Visual Studio avec « Développement Desktop en C++ ».
2. `flutter doctor` ne montre pas d'erreur pour Windows.
3. `git push` marche sans demander de mot de passe.
4. La mise en veille de l'ordinateur est désactivée et il est branché.

## Lancer

```
git clone https://github.com/anthozb3x/tok
cd tok
git switch -c construction
git push -u origin construction
claude
```

Choisir le mode de permission avec Maj+Tab, puis coller :

```
/goal Suis docs/PROMPT.md jusqu'à ce que la commande « python outils/verifier.py --reste » affiche « Reste : rien » et que « python outils/verifier.py » affiche « Tout est bon. ». Les deux sorties doivent être visibles dans la conversation, après le dernier commit. Contraintes : aucune spec.md, ni LICENSE, ni MARQUE.md, ni outils/verifier.py n'est modifié pour contourner un échec, aucun test n'est vide ou ignoré, tout est commité et poussé sur la branche construction, et rien n'est poussé sur main.
```

## Pendant

- Laisser la fenêtre ouverte. Quand une limite d'utilisation est atteinte, Claude Code attend la remise à zéro, puis continue seul.
- Cette reprise s'arrête après trois fois de suite. Il suffit alors d'écrire « continue ».
- Si la limite de la semaine est atteinte, la reprise n'est pas automatique.

## Reprendre plus tard

```
cd tok
claude --continue
```

Le but est gardé. Si la conversation est perdue, relancer `claude` et recoller le `/goal` : l'avancement est dans `docs/ETAT.md` et `docs/JOURNAL.md`.

## Le matin

Lire `docs/ETAT.md`, `docs/BLOCAGES.md`, `docs/DECISIONS.md`, puis faire les essais de `docs/A_TESTER.md`.
