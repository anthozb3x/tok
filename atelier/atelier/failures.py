"""Les échecs prévus. Les codes sont ceux de `RaisonEchec`, dans tok_domain."""

MESSAGES = {
    "illisible": "Je n’arrive pas à lire ce fichier.",
    "vide": "Ce fichier est vide.",
    "sansNote": "Je n’ai trouvé aucune note dans ce fichier.",
    "formatInconnu": "Je ne connais pas ce format.",
    "existeDeja": "Ce dossier existe déjà.",
    "photoIllisible": "Je ne vois pas de partition sur cette photo.",
    "modulePhotoAbsent": "Le module photo ne démarre pas.",
    "dessin": "Je n’ai pas réussi à dessiner cette partition.",
}


class Failure(Exception):
    def __init__(self, code, detail=""):
        super().__init__(detail)
        self.code = code
        self.message = MESSAGES[code]
        self.detail = detail
