# Plan : peinture

- `lireDessinVerovio` lit le SVG une fois : chaque forme est placée dans le repère de l'image, avec son rôle (portée, tête, encre) et l'`id` de sa note.
- `Dessin` garde la place des notes et des mesures, pour la surbrillance.
- `PartitionDessinee` anime la surbrillance ; `PeintreDePartition` choisit l'encre selon l'état.
- Une note absorbée par une liaison prend l'état de la première. La courbe suit aussi, grâce à `data-startid`, demandé à Verovio.
- La police Leipzig (OFL) est livrée : Verovio écrit la noire du tempo avec elle.
- Référence comparée au rendu de CairoSVG avant d'être gardée.

Risque : un SVG avec un élément nouveau. Il est signalé par `FlutterError`, et le reste se dessine.
