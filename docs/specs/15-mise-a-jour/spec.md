# 15. Mise à jour

## But

Tok se met à jour tout seul, quand l'utilisateur le veut bien. Demandé par le propriétaire le 2026-12-29.

## Exigences

- **MAJ-01** Au lancement, Tok demande à GitHub la dernière version publiée. Sans connexion, ou si la réponse est inattendue, il ne dit rien et marche comme avant.
- **MAJ-02** Une version plus récente est signalée au répertoire, sans interrompre. Une version égale ou plus ancienne ne l'est jamais.
- **MAJ-03** Dans « À propos », un bouton télécharge et installe la nouvelle version, avec un avancement et une annulation. Rien ne se télécharge avant.
- **MAJ-04** L'installeur vient des releases du dépôt, et son empreinte est vérifiée avant de le lancer. Un fichier abîmé est effacé.
- **MAJ-05** Tok se ferme, s'installe et se rouvre seul. Les morceaux, la progression et les réglages restent.
- **MAJ-06** Un réglage coupe la vérification. Éteint, aucun appel réseau n'a lieu au lancement.
- **MAJ-07** La CI publie une version sur demande d'un humain seulement, à partir de `main`, après tous les tests.

## Hors sujet

Signature du code, mise à jour sans accord, retour à une version d'avant, Linux et macOS.
