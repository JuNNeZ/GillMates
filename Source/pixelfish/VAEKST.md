# Vækst: grundlag for former og farver

Bygget ind i 1.6.0. Tallene står i `grow.py`: `CHILD` er unger, `GIANT` er trofæer, `FORM` er nye kropsformer, og `COUNT` er antal striber og pletter.

Før 1.6.0 var de fire størrelser den samme tegning ved 55, 69, 83 og 100 %, og trofæerne var den voksne strakt 1,13-1,61 gange.

## Regler
M = målt, B = beskrevet, V = vores valg. "Uddrag" = kilden er kun set som søgeuddrag.

| Hvad | Regel | Grundlag |
|---|---|---|
| Øje | Forholdsvis størst hos unger, mindst hos kæmper | M for én flyvefisk (hældning 0,80, uddrag). Generelt: ofte hos ældre stadier, ikke alle arter. Vi overdriver |
| Hoved | Lidt større hos unger | M for samme flyvefisk (0,90, uddrag) |
| Krop | Slank unge, dybere kæmpe | V. Passer til nogle arter, men er ingen lov |
| Snapper | Pukkel i panden hos store fisk, kraftigst hos hanner | B, Moran m.fl. 1999, Australian Museum |
| Laks | Kroget kæbe og pukkel kun som gydende han | B |
| Tun | Lange segl-finner hos nogle store gulfinnede tun, op til ca. 20 % af længden | B, ICCAT og FishBase. Intet fundet om albacore |
| Mahi-mahi | Lodret pande hos store hanner | B, NOAA |
| Hummer | Kløer fra under 5 % til over 50 % af vægten | B (uddrag) |
| Sejlfisk | Næbbet vokser hurtigt hos unger | M op til ca. 16 cm |
| Malle, ål | Bredere hoved hos store. Fra siden vist som kraftigere hoved | M (uddrag), visningen er V |
| Pukler og særpræg | Kun hos nogle kæmper, så ikke alle bliver ens | V |

| Mønster | Unge | Voksen | Kæmpe | Grundlag |
|---|---|---|---|---|
| Tiger, Zebra | Få striber | Flere | Flest, smallere | M hos kejserfisk (3 striber under 2 cm, nye ved ca. 4 og 8-9 cm) og nogle cichlider. Ikke alle arter |
| Leopard | Få pletter | Flere | Mange, forholdsvis mindre | B hos nogle havabborrer |
| Koi | Få pletter | Flere | Flest | Placering fra koi-udstillinger: plet på hovedet, hvid halerod, fri bug. Antal er V |
| Klovnebånd | Fast antal | Fast | Fast | B: hoved, krop, halerod |

Mønstre måles langs kroppen (hale til snude) og på tværs (ryg til bug), får kroppens lys og skygge og holder ansigtet fri. Hvordan striber buer og smalner ind, er V: ingen kilde fundet.

## Valg i 1.6.0
- Fiskens længde er uændret. Delene tager plads fra hinanden.
- Det tungeste trofæ af hver art og hvert andet under det har særpræg.
- Et trofæ ligner de første dage en voksen af sin art.
- Høje, korte fisk får færre striber og flere rækker pletter end lange, slanke.
- De mindste unger er omkring 20 pixels, så få ændringer kan ses.

## Kilder
- https://moodle.uni-saarland.de/pluginfile.php/784115/mod_page/content/48/KON95.pdf (og indvendinger: https://people.maths.ox.ac.uk/maini/PKM%20publications/321.pdf)
- https://link.springer.com/article/10.1186/s13227-019-0132-7
- https://link.springer.com/article/10.1186/s12915-018-0559-7
- http://www.fao.org/4/t0540e/t0540e03.pdf
- https://en.wikipedia.org/wiki/K%C5%8Dhaku_(fish)
- https://kochi.repo.nii.ac.jp/record/1531/files/fs68171.pdf
- https://connectsci.au/mf/article-pdf/50/1/27/365072/mf98031.pdf
- https://www.iccat.int/Documents/SCRS/Manual/CH2/2_1_1_YFT_ENG.pdf
- https://fishbase.org/summary/143
- https://storage.googleapis.com/nmfs_odp_swfsc/Publications/Files/CR/1986/86128.pdf
- https://spo.nmfs.noaa.gov/sites/default/files/pdf-content/1970/682/gehringer.pdf
- https://www.derekyu.com/makegames/pixelart.html

## Valg i 1.11.0
- Oppustede fisk (`puff` i `FORM`) presses ud til en rund bug og ryg med små finner. Bloated Whitescale Salmon tegnes ud fra Whitescale Salmon (`SOURCE`), så man kan se, at det er samme dyr.
- Greater Sagefish tegnes ud fra Sagefish: større, højere, drejet i farven og med lang rygfinne.
- `SPOTTED` giver pletter til de arter, hvis navn lover det. De tælles for hver størrelse, så de også kan ses på unger.
- `GILLED` giver Redgill sin gælle som et mærke for sig, så skins kan beholde den.
