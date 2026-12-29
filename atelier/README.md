# L'atelier

L'outil qui prépare les morceaux : il lit une partition, donne un `id` à chaque note et dessine les passages avec Verovio. Ce n'est pas un serveur : l'app le lance, puis lit le dossier produit.

```bash
pip install -r requirements-dev.txt
python -m atelier importer ../morceaux/ode-a-la-joie/source.musicxml --vers /tmp/ode
python -m atelier redessiner /tmp/ode
python -m pytest
```

Il parle en JSON, une ligne par étape. Le format du dossier est dans `docs/architecture.md` et `atelier/morceau.schema.json`.
