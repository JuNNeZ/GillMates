# GillMates three-fish pilot

- `aqua/index.html` scopes the new anatomy to 6308, 13758 and 6362. `roundedProfile()` rounds the jaw and tail root. `finLight()` gives fins and tails fanned rays, a darker root and a narrow rim. `fishVolume()` adds stepped shoulder light, belly shadow and reflected light.
- `sprite()` adds scaleless catfish shading and swept barbels, a distinct red gill and small adipose fin on Redgill, and rounded dorsal fins, a chin barbel and a pale lateral line on Rockscale Cod. Gill covers, lip shapes, nostrils and eye highlights were refined at the original sprite sizes.
- `akv/lav.js` exports the same details into the existing grey masks and face layers. The original sprite measurements still drive swimming and collision. `python proev.py efter` reported `ALL OK`. The fish sheets total 13.1 MB.

Anatomy references: [channel catfish](https://mdc.mo.gov/discover-nature/field-guide/channel-catfish), [sockeye salmon](https://www.fisheries.noaa.gov/species/sockeye-salmon) and [Atlantic cod](https://apps-nefsc.fisheries.noaa.gov/nemis/index.php/docs/apidocs/FY23_MREM_Reviewer_Guidance_V1.pdf#page=40).

## Full roster

- The approved profile, light, gill and fin-ray rendering now covers all 53 ordinary looks, including the bloated and trophy variants. `anatomyDetails` refines the species’ existing outlines and fin placement. Squid arms, lobster eyes and claws, eel undulation and lightning, trailing angelfish fins and the folding sail keep their existing motion.
- Reviewed the WoW item records for all 82 IDs and the 31 icon designs they use. The records largely describe item mechanics, so the icons informed the heads and markings. Existing GillMates palettes, patterns, growth stages, weights and dimensions were verified against the original build.
- The six sheets in `Foer-efter-4x` show all 82 items with their natural colors at 4×. The unmodified `python proev.py efter` reported `ALL OK` and 13.1 MB of fish sheets. The local drawing harness exercised 6,888 item, growth stage, skin and modifier combinations.

### Anatomy references

| GillMates fish | Real-world comparison and what it informed |
| --- | --- |
| Brilliant Smallfish and its bloated variant | Shiner, with a small tapered mouth and forked tail. [Missouri Department of Conservation](https://mdc.mo.gov/discover-nature/field-guide/golden-shiner) |
| Slitherskin Mackerel, Rainbow Fin Albacore, Feralas Ahi and Brownell’s Blue Striped Racer | Mackerel and tuna profiles, swept tails and the existing finlets where present. Brownell’s retains its icon’s banding. [Atlantic mackerel](https://www.fisheries.noaa.gov/species/atlantic-mackerel), [Atlantic albacore](https://www.fisheries.noaa.gov/species/north-atlantic-albacore-tuna) |
| Longjaw Mud Snapper, Sar’theris Striker, Loch Frenzy, Summer Bass, Spotted Sunfish and Zulian Mudskunk | Sunfish and bass for the rounded or heavy cheek and the distinction between spiny and soft dorsal sections. For the fictional fish these are shape references. [Longear sunfish](https://mdc.mo.gov/discover-nature/field-guide/longear-sunfish), [Black sea bass](https://www.fisheries.noaa.gov/species/black-sea-bass) |
| Bristle Whisker Catfish and Sickly Looking Fish | Catfish-style barbels and smooth skin. [Channel catfish](https://mdc.mo.gov/discover-nature/field-guide/channel-catfish) |
| Darkshore Grouper, Rockhide Strongfish, Oil Covered Fish, Oily Blackmouth and the two Mightfish | Grouper or sea bass shapes for blunt jaws and the progression from spiny to soft dorsal lobes. Fantasy head traits follow the icons. [Black grouper](https://www.fisheries.noaa.gov/species/black-grouper) |
| Firefin Snapper and Nightfin Snapper | Snapper dorsal structure and tapered tail root, with the original contrasting jaws. [Red snapper](https://www.fisheries.noaa.gov/species/red-snapper) |
| Rockscale Cod, Steelscale Crushfish and Plated Armorfish | Cod for the segmented dorsal and chin barbel where relevant. The two fictional armored fish retain their plated and comb-like traits. [Atlantic cod](https://apps-nefsc.fisheries.noaa.gov/nemis/index.php/docs/apidocs/FY23_MREM_Reviewer_Guidance_V1.pdf#page=40) |
| Sagefish, Greater Sagefish, Speckled Tastyfish and Deviate Fish | Sunfish and triggerfish as broad comparisons for dorsal fans, body taper or an angular profile. The icons govern the fantasy anatomy. [Sunfish](https://mdc.mo.gov/fishing/species/sunfish), [Gray triggerfish](https://www.floridamuseum.ufl.edu/discover-fish/species-profiles/gray-triggerfish/) |
| Mithril Head Trout, Redgill, Sunscale Salmon and Whitescale Salmon | Trout and salmon for the adipose fin and taper toward the tail. Yellowtail trophy IDs that share Redgill’s shape keep their existing variant and size. [Rainbow trout](https://mdc.mo.gov/discover-nature/field-guide/rainbow-trout), [Sockeye salmon](https://www.fisheries.noaa.gov/species/sockeye-salmon) |
| Spotted Yellowtail | The icon’s long, toothed snout informed a gar-like comparison and rearward fin placement. [Longnose gar](https://mdc.mo.gov/discover-nature/field-guide/longnose-gar) |
| Stonescale Eel and Lightning Eel | Moray-like continuous fins and smooth skin. Existing stone and lightning patterns are retained. [Green moray](https://www.floridamuseum.ufl.edu/discover-fish/species-profiles/green-moray/) |
| Winter Squid and Darkclaw Lobster | Mantle fins and tentacles for squid, jointed claws and abdomen for lobster. [Longfin squid](https://www.fisheries.noaa.gov/species/longfin-squid), [American lobster](https://www.fisheries.noaa.gov/species/american-lobster) |
| Savage Coast Blue Sailfin, Misty Reed Mahi Mahi, Keefer’s Angelfish and Dezian Queenfish | Sailfish sail, dolphinfish’s long dorsal, angelfish’s tall silhouette and Dezian’s icon-inspired anemonefish bands. [Sailfish](https://www.floridamuseum.ufl.edu/discover-fish/species-profiles/sailfish/), [Dolphinfish](https://www.floridamuseum.ufl.edu/discover-fish/species-profiles/dolphinfish/), [French angelfish](https://www.floridamuseum.ufl.edu/discover-fish/species-profiles/french-angelfish/), [Clown anemonefish](https://www.floridamuseum.ufl.edu/discover-fish/species-profiles/clown-anemonefish/) |

The shared WoW records were checked by item ID, such as [Rainbow Fin Albacore](https://www.wowhead.com/classic/item=6361), [Winter Squid](https://www.wowhead.com/classic/item=13755) and [Keefer’s Angelfish](https://www.wowhead.com/classic/item=19805).

## Visuel helhed og fiskebevægelse

- `sprite()` og eksporten har fået gællebevægelser til de ni manglende grundarter og deres varianter. De mindste sprites har fire forskellige blikretninger. De to halebilleder mellem yderstillingerne bøjer hver sin vej.
- `Scene.lua` holder almindelige fisk åbne i øjnene og bruger det halve øjenlåg under JuNNeZ-fiskens blink. Fisk, der typisk bruger brystfinner til at holde position, slår langsommere med halen. Svømmeruter, størrelser, vægte og farver er verificeret mod den foregående version.
- `decSprite()`, `plantPixels()` og `lav.js` samler lys, farvefelter og kanter på pynt, planter, snegle og udstyr. Stenbue, koral, kiste og vrag er tegnet om. Pynten har kontaktskygger, sandet har grovere korn, og lysstrålerne er dæmpet.
- `Vejr.lua` bruger små sprites til regn, overfladeringe, sne og sand. `Ikon.tga` bruger logo-variant 1, duoen side om side.
- `python proev.py efter` gav `ALL OK`. Fiskearkene fylder 13,6 MB. Ekstra checks dækkede gælleposer i alle størrelser, almindelige fisks åbne øjne og den pixelidentiske JuNNeZ-sprite. Før/efter-arket med fem scener ligger i `akvarium-foer-efter.png`.

## Portrætter og magiske skins

- Fiskeportrætter bruger de synlige pixels i den valgte positur frem for den tomme plads i atlaset. `Dele.lua` og `Vindue.lua` giver celler, lister og fangstbeskeder plads til mindst én hel pixel pr. spritepixel og holder position og størrelse i hele pixels.
- Fel, Frost, Arkan, Magma, Azerit, Spøgelse, Guldstøbt og Stjernehimmel har hver deres partikelform og bevægelse. Juvel-modifieren får sin egen partikel, og gulddetaljernes modifier bruger guldglimt. Azerit udsender både blå og gyldne gnister. Effekterne genbruger den eksisterende partikelpulje.
- `python proev.py efter` gav `ALL OK`. En ekstra lokal prøve dækkede 6.888 portrætlayouts, de ni partikelformer og en fangstbesked med en stor fisk. Se `portraetter-og-skins.png`.

## Ti nye funktioner

1. **Fangstkort:** Artskort viser antal og rekord pr. zone, seneste daterede fangst og knap til verdenskortet. Classic-forslag er mærket særskilt fra spillerens log. Gamle fangster uden dato vises uden en anslået dato.
2. **Artsleksikon:** Klik på en art i Album for en levende forhåndsvisning. Vælg væksttrin, et optjent skin eller et optjent artsudseende.
3. **Indretninger:** Gem op til fire indretninger pr. akvarium under Tema. Forhåndsvisningen viser tema, placering og spejling. Ved brug flyttes pynt mellem akvariet og lageret.
4. **Fiskehistorik:** Fiskekortet viser fangststed, registreret dato, vækst, udseender og venskab. Nye vækst-, venskabs- og udseendebegivenheder føjes til tidslinjen.
5. **Venskabsscener:** Gensidige bedste venner kan svømme sammen, finde en fælles hvileplads og vise ét fælles hjerte.
6. **Målfisk:** Vælg den i Album. Det lille fiskevindue viser seneste registrerede fangst, udseendefremgang og ledige pladser i kompatible akvarier.
7. **Foto:** Vælg hele akvariet, kvadratisk udsnit eller nærbillede. Motivet kan fryses, og bobler, effekter og vejr kan skjules. WoWs Screenshot-funktion gemmer den indrammede komposition som et skærmbillede.
8. **Besøg:** Gæster kan åbne fiskekort. Fiskens navn og bedste ven deles efter tilvalg, og værten vælger selv en eventuel indretning, der vises for gæster.
9. **Rolig visning:** Valg-menuen har færre partikler og almindelige fangstbeskeder samt dæmpet lys og lyn som særskilt indstilling.
10. **Samlemål:** Fastgør et tema- eller artsmål, følg dets krav og åbn de relevante sider fra målet. Album gemmer gennemførte fastgjorte mål som daterede milepæle.

`python proev.py efter` gav `ALL OK`. Lokale integrationsprøver dækkede kortknap, tidslinje, levende portræt, samlemål, indretninger og lager, besøg, venskabsscener, målstatus, foto og rolig visning. Eksempler er samlet i `gillmates-ti-funktioner.png`.

## Interaktiv fordybelse

Knappen **Fordybelse** og `/gillmates fordybelse` viser kun det levende akvarium på en mørk skærm. Klik på en fisk for et kort navneskilt og en mulig hjertereaktion. Klik i vandet for at fodre. Escape gendanner det forrige vindue, og tilstanden afsluttes ved kamp. Lokal prøve dækkede skjulte paneler, fiskeklik, fodring og Escape. `python proev.py efter` gav `ALL OK`.

## Markørreaktioner og Megaakvarium

I Fordybelse nærmer op til to vågne, nysgerrige fisk sig markøren og stopper med lidt afstand. Sky fisk trækker sig, når markøren kommer tæt på. Spisende fisk og aktive vennepar beholder deres adfærd.

**Megaakvarium** eller `/gillmates mega` samler alle levende fisk fra fersk- og saltvandsakvariet og dammen. Artsvisningen samler vægt- og trofævarianter under grundarten. **Vis hver fisk** viser individerne over flere sider. Klik på en fisk for fangsttal, levende bestand fordelt på farvand og rekord. Oversigten flytter ingen fisk. Den lokale prøve dækkede begge markørreaktioner, 346 fisk, opslag og sideskift.

## Levende Megaakvarium

Megaakvariet har nu én scene med alle levende fisk og en fælles animationsopdatering. Klik på en fisk for at åbne det samme artsregnskab som før, inklusive grundartens varianter. Visningen bruger mindre væksttrin som miniature ved høj tæthed, mens selve fiskene beholder deres størrelser og bopæl. Den lokale prøve dækkede 346 samtidige fisk, fri bevægelse i begge akser, klik og Escape.

## Naturligere svømning i Megaakvariet

Fisk tilpasser kursen glidende, når en nabo kommer tæt på eller er på vej ind foran dem. Arter med stimeadfærd følger artsfæller i små grupper på op til otte, hvor hver fisk kan vige og finde tilbage til gruppen. Den lokale prøve dækkede 346 fisk, seks stimer, et direkte møde mellem to fisk og klik for fangsttal. `python proev.py efter` gav `ALL OK`.

## Musereaktioner i Megaakvariets stimer

Sky fisk spreder sig omkring markøren og glider tilbage i stime. Nysgerrige fisk nærmer sig med afstand til markøren. Adfærden følger den enkelte fisks personlighed, også i blandede stimer. Lokale prøver dækkede spredning, samling, tilnærmelse, undvigelse og fangsttal. `python proev.py efter` gav `ALL OK`.

## Fodring i Megaakvariet

Klik i frit vand for at slippe synkende foderpiller. Stimer og andre fisk i nærheden svømmer til maden, napper pillerne og fortsætter derefter deres sædvanlige ruter. Klik på en fisk åbner artens fangsttal. Fodringen foregår i visningen og bruger ingen foderbeholdning. De lokale prøver dækkede fodring med op til 346 fisk, og GillMates' almindelige kontrol gav ALL OK.

## Artsfodring og stimer omkring store fisk

Overfladearter tager langsomt synkende foder, bundarter opsøger piller nær bunden, og sky fisk venter inden de nærmer sig. Stimer deler sig, når en større fisk krydser deres kurs, og samles bag den. De lokale prøver dækkede begge fodringsdybder, en sky fisk, passage på begge sider af en stor fisk og den fulde visning med 346 fisk. GillMates' almindelige kontrol gav ALL OK.


## Levesteder, følg en fisk og artssøgning

Arter foretrækker forskellige områder i Megaakvariet. Planter og klipper markerer nogle af områderne. Fra artskortet kan én bestemt fisk følges med en gylden markering. Søg efter en art for kort at fremhæve dens levende fisk, inklusive trofævarianter. De lokale prøver dækkede fem levesteder, 346 fisk, søgning og følgemarkering. GillMates' almindelige kontrol gav ALL OK.


## Mere liv i Megaakvariet

Bagholdsfisk hviler og sætter kort fart på. Bundfisk hvirvler sand op. Gensidige bedste venner mødes og svømmer sammen. Strømmen flytter bobler og foder og bøjer planterne. Lys og nataktivitet følger spillets døgn, og Skumring kan vælges manuelt. Stimer bliver smallere ved planterne, deres bageste fisk følger sving med lidt forsinkelse, og fisk passerer foran og bag dekorationer. De lokale prøver dækkede alle seks ændringer og 346 fisk. GillMates' almindelige kontrol gav ALL OK.


## Tolv oplevelser i Megaakvariet og Album

Nye levende fangster svømmer ind ved næste åbning. Sky og nysgerrige fisk bruger planter, og artsfæller kan vende sig mod hinanden og bruge finnerne. Flyt planter, klipper og vragtræ, beskær planter og puds ruden. Snegle, krabber og spor er en del af visningen. Følg en bestemt fisk og åbn dens nærbillede.

Album har feltguide, fangstpas med zonepynt, udstilling der kan deles ved besøg, rapporter over fisketure og søgbare noter på fisk og steder. En fastgjort zone vises også i det lille fiskevindue. Importerede fangster får ingen opdigtede datoer. Lokale prøver dækkede både de nye funktioner og den store visning, og GillMates' almindelige kontrol gav ALL OK.

## Fangstvisning, naturfarver og nye oplevelser

Megaakvariets Visning og ugeblik har levende fisk eller loggens fangster med 1–100 % og et loft på 1–500 (250 som standard). Historiske fangster kan ses som eksempelfisk uden ændringer i fangstloggen, samlingen eller foder. Kun naturfarver bruger artens farver og gemmer indstillingerne for skins. Lokale ugeblik af op til 350 fisk gemmes på dage, hvor akvariet er åbent. Op til syv visninger kan bladres igennem.

Bundfisk afslører føde, som andre fisk kan snuppe. Lys på sandet, fiskeskygger, overfladeplask og forskellige tempi ved klippebuen giver bevægelse i vandet. Album og Log har en fiskerute med tre stop, sammenligning af fisk, gemte filtre, favoritter og fangstdiagnostik. Favoritter springes over ved samlet frigivelse af dubletter. De lokale prøver dækkede de nye funktioner. GillMates' almindelige kontrol gav ALL OK.


## Tætte fiskebestande og fangstgenveje

Megaakvariet fordeler den forudseende undvigelse mellem to hold ved mere end 250 fisk. Alle fisk flyttes stadig ved hver opdatering. Den fulgte fisk, nye ankomster og fisk omkring maden får stadig beregnet undvigelse ved hvert trin. Bobler og andre partikler flyttes kun på skærmen, når deres afrundede position ændrer sig. Knapper og indstillingspaneler blokerer museinteraktion med vandet bag dem.

Genvejen fra en fisketur bruger stadig fangstvisningen, hvis fisken allerede vises. Ellers åbner den levende fisk midlertidigt. Det gemte valg af fangstvisning kommer tilbage næste gang akvariet åbnes. Lokalt sammenlignet med 500 fisk og kontrolleret med de eksisterende adfærdsprøver.


## Fangstfordeling i Megaakvariet

Pladserne i Alle fangster fordeles nu efter arternes andel af den registrerede fangsthistorik. En art med 1 % af fangsterne får fem pladser, når 500 fisk vises. Grundarten får tildelt pladser først, og trofævarianterne fordeles inden for dens antal. Ved afrunding tildeles de sidste pladser til de største restandele. Artskortet viser både fangstandel og antal viste fisk. De lokale prøver dækkede 1 %-eksemplet, trofævarianter, procent og loft samt den almindelige samling.

