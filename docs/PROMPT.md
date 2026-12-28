# Consigne de construction

Tu construis Tok. Personne n'est là pour répondre pendant la nuit. Tout ce que tu dois savoir est dans le dépôt.

1. Suis « Au début de chaque session » dans `CLAUDE.md`.
2. Prends **une spec à la fois** : celle qui est `en cours`, sinon la première `à faire` dont les dépendances sont `fait`. Passe-la à `en cours`.
3. Applique la méthode de `CLAUDE.md` : plan, tâches, test, code, preuve, trace.
4. Commit et push après chaque tâche. Si tu es coupé au milieu, une autre session doit pouvoir reprendre sans toi.
5. Quand `python outils/verifier.py --spec NN` réussit, relis chaque exigence et demande-toi si le test la prouve vraiment. Compare les écrans à leur image. Puis passe la spec à `fait`.
6. Écris ton entrée dans `docs/JOURNAL.md`, avec la prochaine action.
7. Relis `docs/ETAT.md` et passe à la spec suivante.

Si une dépendance est `bloqué`, regarde si la spec peut avancer sans elle. Sinon passe à la suivante. Si toutes les specs restantes dépendent d'un blocage, passe-les à `bloqué` avec la raison dans `docs/BLOCAGES.md`.

Si une permission t'est refusée, ne la contourne pas : note-la dans `docs/BLOCAGES.md` et avance sur autre chose.
