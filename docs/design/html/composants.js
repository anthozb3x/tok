// Les composants des maquettes. Chacun correspond à un widget de `tok_design` (voir ../README.md).
const NOTES = ["do", "ré", "mi", "fa", "sol", "la", "si"];
const PAGES = { Morceau: "04-le-livre", Répertoire: "13-repertoire", Progrès: "22-progres", Chemin: "38-chemin", Réglages: "23-reglages-clavier" };
const CLAVIER = { connecte: "Clavier connecté", trouve: "Clavier trouvé", aucun: "Aucun clavier" };

/** Déclare un composant : `dessine` reçoit l'élément et une fonction qui lit ses attributs. */
function composant(nom, dessine) {
  customElements.define(
    nom,
    class extends HTMLElement {
      connectedCallback() {
        if (this.dataset.pret) return;
        this.dataset.pret = "oui";
        dessine(this, (attribut, defaut = "") => this.getAttribute(attribut) ?? defaut);
      }
    },
  );
}
const nombres = (texte) => texte.split(" ").filter(Boolean).map(Number);
const svg = (boite, contenu, titre) =>
  `<svg viewBox="${boite}" ${titre ? `role="img" aria-label="${titre}"` : 'aria-hidden="true"'}>${contenu}</svg>`;
const bouton = (texte, page, style = "") => `<a class="bouton ${style}" href="${page}.html">${texte}</a>`;

composant("tok-logo", (el) => {
  const { chemin, boite } = FORMES.mot;
  el.innerHTML = svg(boite.join(" "), `<path fill="var(--trait)" fill-rule="evenodd" d="${chemin}"/>`, "tok");
  el.firstChild.style.cssText = "display: block; width: 100px";
});

/** Une flamme pleine, ou en contour avec « vide » */
const flamme = (vide) =>
  `<svg class="flamme" viewBox="0 0 48 60" aria-hidden="true"><path d="M25 4C29 17 43 23 43 38A19 19 0 0 1 5 38C5 29 11 25 13 17C18 20 20 23 20 27C25 21 27 13 25 4Z" fill="${
    vide ? "none" : "currentColor"
  }" stroke="currentColor" stroke-width="5" stroke-linejoin="round"/></svg>`;

/** onglet, clavier (connecte, trouve, aucun), tempo, sans-nav, chemin (montre l'onglet Chemin), flamme (jours) */
composant("tok-entete", (el, lire) => {
  const onglet = lire("onglet");
  const clavier = lire("clavier", "connecte");
  const nav = !el.hasAttribute("sans-nav");
  const noms = ["Morceau", "Répertoire", ...(el.hasAttribute("chemin") ? ["Chemin"] : []), "Progrès"];
  const onglets = noms.map((t) => bouton(t, PAGES[t], t === onglet ? "plein" : ""));
  const reglages = `<a class="bouton rond ${onglet === "Réglages" ? "plein" : ""}" href="${PAGES.Réglages}.html" aria-label="Réglages">
    <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" aria-hidden="true">
      <path d="M3 7H11M19 7H21M3 17H5M13 17H21"/><circle cx="15" cy="7" r="3.4"/><circle cx="9" cy="17" r="3.4"/>
    </svg></a>`;
  const tempo = lire("tempo") && `<button class="bouton">Tempo ${lire("tempo")} %<span class="molette"></span></button>`;
  const jours = lire("flamme");
  const feu = jours && `<a class="bouton" href="44-missions.html" aria-label="Flamme : ${jours} jours">${flamme()}${jours}</a>`;
  el.innerHTML = `<tok-logo></tok-logo>
    <nav aria-label="Navigation">${nav ? onglets.join("") : ""}</nav>
    <div class="outils">${feu}${tempo}${nav ? reglages : ""}
      <a class="bouton clair" href="02-brancher-le-clavier.html"><span class="voyant ${clavier === "aucun" ? "" : "allume"}"></span>${CLAVIER[clavier]}</a>
    </div>`;
});

/** de (rang de la première touche blanche, 0 = do), touches, a-jouer, fausses, noms (rangs ou « tous »), eteint */
composant("tok-clavier", (el, lire) => {
  const de = Number(lire("de", "0"));
  const nombre = Number(lire("touches", "36"));
  const aJouer = nombres(lire("a-jouer"));
  const fausses = nombres(lire("fausses"));
  const noms = lire("noms");
  el.style.setProperty("--touches", nombre);
  el.setAttribute("aria-hidden", "true");
  const rangs = Array.from({ length: nombre }, (_, i) => de + i);
  const blanches = rangs.map((r) => {
    const etat = aJouer.includes(r) ? "a-jouer" : fausses.includes(r) ? "fausse" : "";
    const nom = noms === "tous" || nombres(noms).includes(r) ? NOTES[r % 7] : "";
    return `<span class="blanche ${etat}">${nom}</span>`;
  });
  const noires = rangs.filter((r) => ![2, 6].includes(r % 7) && r < de + nombre - 1);
  el.innerHTML = blanches.join("") + noires.map((r) => `<span class="noire" style="--rang: ${r - de + 1}"></span>`).join("");
});

/** touche (rang sur 36), vers (page), principale */
composant("tok-etiquette", (el, lire) => {
  el.style.setProperty("--touche", lire("touche"));
  el.innerHTML = bouton(el.textContent, lire("vers"), el.hasAttribute("principale") ? "plein" : "");
});

/** Une note qui descend : touche (rang dans le clavier affiché), touches, bas (px), a-jouer, portee (degré depuis do, dessiné) */
composant("tok-note", (el, lire) => {
  el.style.setProperty("--touche", lire("touche"));
  el.style.setProperty("--touches", lire("touches", "15"));
  el.style.setProperty("--bas", `${lire("bas", "0")}px`);
  if (!lire("portee")) return;
  const y = 52 - ((Number(lire("portee")) - 2) * 9) / 2;
  const lignes = [16, 25, 34, 43, 52].map((l) => `M4 ${l}H112`).join("");
  el.insertAdjacentHTML(
    "afterbegin",
    svg(
      "0 0 116 74",
      `<path d="${lignes}" stroke="var(--portee)" stroke-width="1.4"/><path d="${FORMES.cle}" transform="translate(6 5) scale(0.61)" fill="var(--encre)"/>
       <path d="M83 ${y}V${y - 30}${y > 58 ? `M66 61H88` : ""}" stroke="var(--encre)" stroke-width="2.4"/><ellipse cx="77" cy="${y}" rx="6.6" ry="4.8" transform="rotate(-22 77 ${y})"/>`,
    ),
  );
});

/** pose : attend, marche, court, saut, dodo, rate */
composant("tok-piano", (el, lire) => {
  const pose = lire("pose", "attend");
  const trace = (nom, classe = "") => `<path class="${classe}" d="${FORMES.poses[nom]}"/>`;
  el.innerHTML = svg("-80 -34 400 304", pose === "marche" ? trace("marche", "pas-a") + trace("pas", "pas-b") : trace(pose));
});

/** graves : nombre de sillons gravés sur 4. palis : rangs des sillons à raviver, en pointillé */
composant("tok-disque", (el, lire) => {
  const graves = Number(lire("graves", "0"));
  const palis = nombres(lire("palis"));
  const sillon = (rang) => {
    const points = Array.from({ length: 300 }, (_, i) => {
      const a = (i / 300) * Math.PI * 2 - Math.PI / 2;
      const force = (0.35 + 0.65 * Math.abs(Math.sin(a * (3 + rang) + rang))) * (0.55 + 0.45 * Math.sin(i * 1.7 + rang * 3));
      const r = 95 - rang * 16 + (i % 2 ? 1 : -1) * 5.6 * force;
      return `${(110 + r * Math.cos(a)).toFixed(1)},${(110 + r * Math.sin(a)).toFixed(1)}`;
    });
    const dernier = rang === graves - 1;
    const trait = `stroke="${dernier ? "var(--papier)" : "#8e897b"}" stroke-width="${dernier ? 2.2 : 1.3}"`;
    if (!palis.includes(rang)) return `<polygon points="${points.join(" ")}" ${trait}/>`;
    const bouts = Array.from({ length: 25 }, (_, i) => `M${points.slice(i * 12, i * 12 + 5).join("L")}`);
    return `<path d="${bouts.join("")}" ${trait}/>`;
  };
  const vides = [103, 87, 71, 55, 39].map((r) => `<circle cx="110" cy="110" r="${r}" stroke="#3f3f44"/>`);
  const traces = Array.from({ length: graves }, (_, i) => sillon(i));
  el.innerHTML = svg(
    "0 0 220 220",
    `<circle cx="110" cy="110" r="108" fill="var(--encre)"/><g fill="none">${vides.join("")}${traces.join("")}</g>
     <circle cx="110" cy="110" r="33" fill="var(--papier)"/><ellipse cx="110" cy="110" rx="6" ry="14" transform="rotate(38 110 110)" fill="var(--encre)"/>`,
    `Disque, ${graves} passages gravés sur 4${palis.length ? `, ${palis.length} à raviver` : ""}`,
  );
});

/** forme : soleil, rondes, lune, arpege, oeil, valse */
composant("tok-pochette", (el, lire) => {
  const { chemin, fond, trait } = FORMES.pochettes[lire("forme")];
  el.innerHTML = svg("0 0 190 190", `<rect width="190" height="190" fill="${fond}"/><path fill="${trait}" fill-rule="evenodd" d="${chemin}"/>`);
});

/**
 * Dessin simplifié d'une portée. Dans l'app, la partition vient de Verovio.
 * notes : degrés depuis do, avec la durée après « : » si ce n'est pas une noire. Exemple : « 2 2 3 1:1.5 0:0.5 0:2 ».
 * mesures (par ligne), largeur, jouees et a-venir (nombre de notes), courante, ratees, surligner (mesure),
 * cachees (rangs des notes à trouver de mémoire : leur place reste vide)
 */
composant("tok-partition", (el, lire) => {
  const mesures = Number(lire("mesures", "4"));
  const largeur = Number(lire("largeur", "892"));
  const jouees = Number(lire("jouees", "0"));
  const lues = Number(lire("lues", "999"));
  const courante = Number(lire("courante", "-1"));
  const ratees = nombres(lire("ratees"));
  const cachees = nombres(lire("cachees"));
  const [haut, pas, cle] = [34, 12, 62];
  const mesure = (largeur - cle) / mesures;
  const bas = haut + 4 * pas;
  const fond = (x, l, h) => `<rect x="${x}" y="${haut - (h - 48) / 2}" width="${l}" height="${h}" rx="17" fill="var(--papier-sombre)"/>`;
  let dessous = lire("surligner") && fond(cle + (lire("surligner") - 1) * mesure + 4, mesure - 8, 96);
  let dessus = "";
  let temps = 0;
  lire("notes")
    .split(" ")
    .forEach((texte, i) => {
      const [degre, duree = 1] = texte.split(":").map(Number);
      const x = cle + Math.floor(temps / 4) * mesure + 22 + ((temps % 4) / 4) * (mesure - 22);
      const y = bas - ((degre - 2) * pas) / 2;
      const ratee = ratees.includes(i);
      const encre = i < jouees ? "var(--deja-joue)" : i >= lues ? "var(--papier-sombre)" : "var(--encre)";
      const sens = degre < 6 ? 1 : -1;
      const [qx, qy] = [x + 7 * sens, y - 38 * sens];
      if (i === courante) dessous += fond(x - 17, 34, 88);
      temps += duree;
      if (cachees.includes(i)) return;
      dessus += `<g stroke="${encre}" stroke-width="2" stroke-linecap="round" fill="none">
      <path d="M${qx} ${y}V${qy}${duree === 0.5 ? "q1 8 6 12q3 5 0 11" : ""}${degre <= 0 ? `M${x - 13} ${bas + pas}H${x + 13}` : ""}"/>
      <ellipse cx="${x}" cy="${y}" rx="${ratee ? 9.5 : 7.6}" ry="${ratee ? 6.8 : 5.4}" transform="rotate(-22 ${x} ${y})" fill="${ratee ? "url(#hachures)" : duree >= 2 ? "none" : encre}"/>
      ${duree === 1.5 ? `<circle cx="${x + 14}" cy="${y - 3}" r="1.6" fill="${encre}"/>` : ""}</g>`;
    });
  const lignes = [0, 1, 2, 3, 4].map((i) => `M0 ${haut + i * pas}H${largeur}`).join("");
  const barres = Array.from({ length: mesures + 1 }, (_, i) => `M${i ? cle + i * mesure : 0} ${haut}V${bas}`).join("");
  el.innerHTML = svg(
    `0 0 ${largeur} 112`,
    `<defs><pattern id="hachures" width="7" height="7" patternUnits="userSpaceOnUse" patternTransform="rotate(45)">
      <rect width="7" height="7" fill="var(--papier-clair)"/><rect width="3" height="7" fill="var(--encre)"/></pattern></defs>
     ${dessous}<path d="${lignes}${barres}" stroke="var(--portee)" stroke-width="1.2" fill="none"/>
     <path d="${FORMES.cle}" transform="translate(8 ${haut - 15}) scale(0.82)" fill="var(--encre)"/>${dessus}`,
    lire("titre", "Partition"),
  );
});

/** passage, mesures, resultat, detail, graves, palis, mention (une ligne de plus sous la main), notes (deux lignes séparées par |) */
composant("tok-livre", (el, lire) => {
  const ligne = (notes) => `<tok-partition mesures="2" largeur="440" notes="${notes}"></tok-partition>`;
  const mention = lire("mention") && `<p class="petit fort">${lire("mention")}</p>`;
  el.innerHTML = `<div class="page">
      <h2>Passage ${lire("passage")}</h2><p class="petit doux">Mesures ${lire("mesures")}<br>Main droite</p>${mention}
      <div class="resultat"><p class="chiffre">${lire("resultat")}</p><p class="petit doux">${lire("detail")}</p></div>
      <tok-disque graves="${lire("graves")}" palis="${lire("palis")}"></tok-disque>
    </div>
    <div class="page">${lire("notes", "2 2 3 4 4 3 2 1|0 0 1 2 1:1.5 0:0.5 0:2").split("|").map(ligne).join("")}</div>`;
});

/** jours : « nom:minutes:hauteur », la hauteur de la touche en px */
composant("tok-semaine", (el, lire) => {
  el.innerHTML = lire("jours")
    .split(" ")
    .map((jour) => {
      const [nom, minutes, hauteur] = jour.split(":");
      return `<div><span class="fond"><span class="touche" style="height: ${hauteur}px"></span></span>
        <p class="petit fort">${nom}</p><p class="petit doux">${minutes} min</p></div>`;
    })
    .join("");
});

/** Les taches d'encre d'une note juste : x et y (px), force (0 à 1), graine, reste (taches pâles) */
composant("tok-eclat", (el, lire) => {
  let graine = Number(lire("graine", "1")) * 7919;
  const hasard = () => (graine = (graine * 16807) % 2147483647) / 2147483647;
  const force = Number(lire("force", "0.6"));
  const reste = el.hasAttribute("reste");
  const taches = Array.from({ length: Math.round(12 + 16 * force) }, () => {
    const angle = Math.PI * (1 + hasard());
    const loin = (30 + 190 * hasard()) * force;
    const [x, y] = [Math.cos(angle) * loin * 1.2 + (hasard() - 0.5) * 60, Math.sin(angle) * loin];
    const r = 2.5 + 8 * hasard() * force;
    return `<ellipse cx="${x.toFixed(1)}" cy="${y.toFixed(1)}" rx="${(r * 1.6).toFixed(1)}" ry="${r.toFixed(1)}" transform="rotate(${((angle * 180) / Math.PI).toFixed()} ${x.toFixed(1)} ${y.toFixed(1)})"/>`;
  });
  el.style.cssText = `left: ${lire("x")}px; top: ${lire("y")}px; color: var(${reste ? "--reste" : "--trait"})`;
  el.innerHTML = svg("0 0 1 1", `<g fill="currentColor">${taches.join("")}</g>`);
});

/** Une piste du chemin : nom, niveau (en cours, de 1 à 5), etape */
composant("tok-piste", (el, lire) => {
  const niveau = Number(lire("niveau"));
  const pas = [1, 2, 3, 4, 5].map((n) => `<span class="${n < niveau ? "acquis" : n === niveau ? "en-cours" : ""}">${n}</span>`);
  el.innerHTML = `<h2>${lire("nom")}</h2><div class="pas">${pas.join("")}</div>
    <div><p class="fort">${lire("etape")}</p><p class="petit doux">${lire("detail")}</p></div>`;
});

/** Une grande flamme. vide : le jour ne compte pas encore */
composant("tok-flamme", (el) => {
  el.innerHTML = flamme(el.hasAttribute("vide"));
});

/** titre, aide. Le contrôle est l'enfant. */
composant("tok-reglage", (el, lire) => {
  const aide = lire("aide") && `<p class="petit doux">${lire("aide")}</p>`;
  el.insertAdjacentHTML("afterbegin", `<div><p class="intitule fort">${lire("titre")}</p>${aide}</div>`);
});

/** nom, choix (séparés par |), actif (rang) */
composant("tok-segment", (el, lire) => {
  el.setAttribute("role", "radiogroup");
  el.setAttribute("aria-label", lire("nom"));
  el.innerHTML = lire("choix")
    .split("|")
    .map((c, i) => `<label><input type="radio" name="${lire("nom")}" ${i === Number(lire("actif")) ? "checked" : ""}>${c}</label>`)
    .join("");
});

/** nom, actif */
composant("tok-interrupteur", (el, lire) => {
  el.innerHTML = `<input type="checkbox" role="switch" aria-label="${lire("nom")}" ${el.hasAttribute("actif") ? "checked" : ""}>`;
});

/** Le câble et la prise. verticale, debranche (avec des éclats) */
composant("tok-prise", (el) => {
  const debout = el.hasAttribute("verticale");
  const eclats = el.hasAttribute("debranche")
    ? `<path d="M316 60L336 40M326 92H352M316 124L336 144" stroke="var(--encre)" stroke-width="7" stroke-linecap="round"/>`
    : "";
  el.innerHTML = svg(
    "0 20 560 144",
    `<path d="M${debout ? -400 : 0} 92H150" stroke="var(--encre)" stroke-width="18"/><rect x="140" y="48" width="92" height="88" rx="30" fill="var(--encre)"/>
     <rect x="218" y="61" width="62" height="62" rx="8" fill="var(--encre)"/><circle cx="258" cy="80" r="7" fill="var(--papier)"/><circle cx="258" cy="104" r="7" fill="var(--papier)"/>
     ${eclats}<g transform="translate(${debout ? -80 : 0})"><rect x="392" y="20" width="70" height="144" rx="22" fill="var(--papier-sombre)"/><rect x="392" y="54" width="40" height="76" rx="8" fill="var(--papier)"/>
     ${debout ? "" : `<path d="M462 92H560" stroke="var(--papier-sombre)" stroke-width="18"/>`}</g>`,
  );
  el.style.cssText = `display: block; width: 560px; ${debout ? "transform: rotate(-90deg); margin-top: 170px" : ""}`;
  el.firstChild.style.cssText = "display: block; overflow: visible";
});

/** Une page de partition prise en photo. sombre, graine (change les notes) */
composant("tok-feuille", (el, lire) => {
  let graine = Number(lire("graine", "1")) * 7919;
  const hasard = (n) => (graine = (graine * 16807) % 2147483647) % n;
  let trace = "";
  for (let p = 0; p < 5; p++) {
    const y = 26 + p * 35;
    for (let l = 0; l < 5; l++) trace += `<path d="M14 ${y + l * 4}H136" stroke="var(--portee)" stroke-width="0.9"/>`;
    for (let n = 0; n < 8; n++) {
      const [nx, ny] = [24 + n * 14.5, y + hasard(9) * 2];
      trace += `<ellipse cx="${nx}" cy="${ny}" rx="3.6" ry="2.6"/><path d="M${nx + 3} ${ny}v-13" stroke="var(--encre)" stroke-width="1.2"/>`;
    }
  }
  const ombre = el.hasAttribute("sombre") ? `<path d="M150 60V194a10 10 0 0 1-10 10H20Z" fill="var(--encre)" opacity="0.82"/>` : "";
  el.innerHTML = svg("0 0 150 204", `<rect width="150" height="204" rx="10" fill="var(--papier-clair)"/>${trace}${ombre}`);
  el.style.cssText = "display: block; width: 178px";
  el.firstChild.style.display = "block";
});
