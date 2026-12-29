# Plan : installation Windows

- `outils/livrer.py` : PyInstaller 6.22.3 en mode dossier, essai immédiat de l'atelier livré sans Python, copie des licences.
- `installation/tok.iss` : Inno Setup, pour l'utilisateur seul, sans droits d'administrateur. Les données sont dans `%APPDATA%\fr.tok\Tok`, hors du dossier de l'app.
- `installation/essayer.ps1` : la CI installe, ouvre, met à jour et désinstalle pour de vrai.
- Les bibliothèques de Visual C++ sont copiées à côté de l'app.

Risques : l'alerte de Windows (pas de signature) et les antivirus, à voir avec un humain.
