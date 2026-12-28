# Les specs

On écrit ce que l'app doit faire avant de la coder. Chaque dossier contient :

- `spec.md` : le but et les exigences. Il ne change pas pendant la construction.
- `plan.md` : comment on va faire. Écrit au début du travail.
- `taches.md` : les petites étapes, cochées au fur et à mesure.

Chaque exigence a un identifiant, comme `JEU-14`. Il doit apparaître dans le nom d'au moins un test. Si l'exigence demande un humain, elle va dans `docs/A_TESTER.md`.

```
python outils/verifier.py --spec 06
```

L'ordre et l'avancement sont dans [ETAT.md](../ETAT.md).
