-- The texts of the nature book, one page for every species.
-- home and use are facts from the game: known waters, quests and recipes. kin and odd are facts about real animals. The Latin names are the book's own.
-- marks = { x, y, text }: a place on the engraving, counted from its top left corner, and what to look for there.
local _, ns = ...
local L = ns.L
local B = {}
ns.lore = B

-- cook = { cooking skill, item, name, kind of bonus, how much, minutes, extra ingredients }
-- oil = { alchemy skill, item, name, how many fish }, brews = what the oil or the fish itself goes into
B.facts = {
    [1467] = { latin = "Lepomis guttatus", art = { 1134, 969 } },
    [4603] = { latin = "Belone flavicauda", art = { 2033, 563 }, cook = { 225, 6887, "Spotted Yellowtail", "sp", 22 } },
    [6289] = { latin = "Periophthalmus longirostris", art = { 1980, 548 }, cook = { 50, 4592, "Longjaw Mud Snapper", "ap", 10 } },
    [6291] = { latin = "Alburnus nitidus", art = { 1730, 483 }, cook = { 1, 6290, "Brilliant Smallfish", "ap", 2 } },
    [6299] = { latin = "Piscis aegrotus", art = { 1940, 373 } },
    [6303] = { latin = "Scomber lubricus", art = { 1910, 465 }, cook = { 1, 787, "Slitherskin Mackerel", "ap", 6 } },
    [6308] = { latin = "Silurus setosus", art = { 1955, 518 }, cook = { 100, 4593, "Bristle Whisker Catfish", "fish", 8 } },
    [6317] = { latin = "Serrasalmus lacustris", art = { 1205, 919 }, cook = { 50, 6316, "Loch Frenzy Delight", "fish", 3, { { 2678, "Mild Spices" } } } },
    [6358] = { latin = "Oleostoma nigrum", art = { 1166, 880 }, oil = { 80, 6370, "Blackmouth Oil", 2 }, brews = { { 5634, "Free Action Potion" } } },
    [6359] = { latin = "Lutjanus ignipinnis", art = { 1613, 658 }, oil = { 130, 6371, "Fire Oil", 2 }, brews = { { 6049, "Fire Protection Potion" }, { 21546, "Elixir of Holy Power" } } },
    [6360] = { latin = "Cyprinus chalybeius", art = { 1142, 979 } },
    [6361] = { latin = "Thunnus iridescens", art = { 1699, 608 }, cook = { 50, 5095, "Rainbow Fin Albacore", "sp", 1 } },
    [6362] = { latin = "Gadus petrosus", art = { 1632, 601 }, cook = { 175, 4594, "Rockscale Cod", "fish", 12 } },
    [6458] = { latin = "Pomatomus oleosus", art = { 1540, 663 } },
    [6522] = { latin = "Mutabilis deviatus", art = { 1181, 940 }, cook = { 85, 6657, "Savory Deviate Delight", nil, nil, { { 2678, "Mild Spices" } } }, brews = { { 6662, "Elixir of Giant Growth" } } },
    [8365] = { latin = "Salmo mithrilis", art = { 1530, 718 }, cook = { 175, 8364, "Mithril Head Trout", "ap", 20 } },
    [12238] = { latin = "Epinephelus obscurus", art = { 1383, 816 } },
    [13422] = { latin = "Muraena lapidea", art = { 2009, 273 }, oil = { 250, 13423, "Stonescale Oil", 1 },
        brews = { { 13455, "Greater Stoneshield Potion" }, { 13445, "Elixir of Greater Defense" }, { 13510, "Flask of the Titans" }, { 13506, "Flask of Petrification" } } },
    [13754] = { latin = "Priacanthus smaragdinus", art = { 1304, 862 }, cook = { 225, 13927, "Cooked Glossy Mightfish", "ap", 30, { { 3713, "Soothing Spices" } } } },
    [13755] = { latin = "Loligo hiemalis", art = { 1769, 649 }, cook = { 240, 13928, "Grilled Squid", "crit", 1, { { 3713, "Soothing Spices" } } } },
    [13756] = { latin = "Dicentrarchus aestivus", art = { 1623, 626 } },
    [13757] = { latin = "Electrophorus fulgens", art = { 1974, 554 } },
    [13758] = { latin = "Perca rubribranchia", art = { 1375, 801 }, cook = { 225, 13930, "Filet of Redgill", "fish", 18 } },
    [13759] = { latin = "Lutjanus nocturnus", art = { 1373, 796 }, cook = { 250, 13931, "Nightfin Soup", "sp", 22, { { 159, "Refreshing Spring Water" } } } },
    [13760] = { latin = "Oncorhynchus solaris", art = { 1644, 579 }, cook = { 250, 13932, "Poached Sunscale Salmon", "ap", 40 } },
    [13888] = { latin = "Homarus nigrochelis", art = { 1855, 677 }, cook = { 275, 13933, "Lobster Stew", "sp", 28, { { 159, "Refreshing Spring Water" } } } },
    [13889] = { latin = "Salmo albus", art = { 2005, 548 }, cook = { 275, 13935, "Baked Salmon", "sp", 28, { { 3713, "Soothing Spices" } } } },
    [13890] = { latin = "Ostracion loricatus", art = { 1354, 823 }, cook = { 225, 286152, "Plated Armorfish", "armor", 150, { { 3713, "Soothing Spices" } } } },
    [13893] = { latin = "Epinephelus potens", art = { 1207, 1030 }, cook = { 275, 13934, "Mightfish Steak", "ap", 40, { { 2692, "Hot Spices" }, { 3713, "Soothing Spices" } } } },
    [16967] = { latin = "Thunnus feralas", art = { 1594, 664 } },
    [16968] = { latin = "Morone sartheris", art = { 1929, 647 } },
    [16969] = { latin = "Istiophorus caeruleus", art = { 1425, 828 } },
    [16970] = { latin = "Coryphaena arundinis", art = { 1594, 698 } },
    [19803] = { latin = "Acanthocybium brownelli", art = { 1922, 646 } },
    [19805] = { latin = "Pterophyllum keeferi", art = { 949, 1134 } },
    [19806] = { latin = "Amphiprion regina", art = { 1522, 678 } },
    [19807] = { latin = "Pomacentrus sapidus", art = { 1289, 875 } },
    [19808] = { latin = "Synanceia robusta", art = { 1212, 983 } },
    [19975] = { latin = "Anableps zulianus", art = { 1777, 525 } },
    [21071] = { latin = "Thymallus salvia", art = { 1575, 639 } },
    [21153] = { latin = "Thymallus salvia major", art = { 1485, 762 }, cook = { 175, 21217, "Sagefish Delight", "sp", 7, { { 2692, "Hot Spices" } } } },
    [251524] = { latin = "Carassius ridiculus", art = { 1323, 798 }, cook = { 85, 251525, "Savory Whimsyfin Delight", nil, nil, { { 2678, "Mild Spices" } } } },
}
B.facts[21071].cook = { 80, 21072, "Smoked Sagefish", "sp", 4, { { 2678, "Mild Spices" } } }

-- like = the species it is taken for, and how to tell them apart
local PAGES = {
    [1467] = function() return {
        kin = L("Plettet solaborre, Lepomis punctatus", "Spotted sunfish, Lepomis punctatus"),
        home = L("Ferskvand i Redridge Mountains. Fiskes i Lake Everstill, og søens murlocs har den også på sig.", "Fresh water in the Redridge Mountains. Fished in Lake Everstill, and the murlocs by the lake carry it too."),
        way = L("Står i stime på lavt vand mellem planterne og snapper insekter og små krebsdyr.", "Schools in shallow water among the plants and picks off insects and small crustaceans."),
        use = L("Dockmaster Baren i Lakeshire vil have ti af dem i opgaven Selling Fish.", "Dockmaster Baren in Lakeshire wants ten of them for the quest Selling Fish."),
        odd = L("Solaborrens han fejer en rund rede i gruset med halen og vogter æggene helt alene.", "The male sunfish sweeps a round nest in the gravel with his tail and guards the eggs all alone."),
        like = { 6317, L("Loch Frenzy er lige så rund, men gul med brune pletter og har spidse tænder.", "Loch Frenzy is just as round, but yellow with brown spots and sharp teeth.") },
        marks = { { 0.62, 0.24, L("Mørke, runde prikker over hele kroppen", "Dark round spots over the whole body") }, { 0.93, 0.50, L("Lille mund uden synlige tænder", "Small mouth with no visible teeth") }, { 0.08, 0.40, L("Gylden hale og gyldne finner", "Golden tail and fins") } } } end,
    [4603] = function() return {
        kin = L("Hornfisk, Belone belone", "Garfish, Belone belone"),
        home = L("Saltvand langs kysterne, blandt andet i Azshara, Stranglethorn Vale, Desolace, Dustwallow Marsh og Tanaris.", "Salt water along the coasts, among them Azshara, Stranglethorn Vale, Desolace, Dustwallow Marsh and Tanaris."),
        way = L("Hænger helt stille lige under overfladen og skyder så frem efter småfisk.", "Hangs quite still just below the surface, then shoots forward after small fish."),
        use = L("Indgår også i festmåltidet Specklefin Feast, tolv ad gangen.", "Also goes into the Specklefin Feast, twelve at a time."),
        odd = L("Hornfiskens knogler er grønne. Farven er ufarlig og bliver også, når fisken er stegt.", "The bones of a garfish are green. The colour is harmless and stays when the fish is cooked."),
        like = { 6303, L("Slitherskin Mackerel har bølger på ryggen og ingen lang snude.", "Slitherskin Mackerel has waves on its back and no long snout.") },
        marks = { { 0.92, 0.45, L("Lang, tynd snude", "Long, thin beak") }, { 0.55, 0.40, L("Gule pletter i rækker", "Yellow spots in rows") }, { 0.40, 0.14, L("Rygfinnen sidder langt tilbage", "The dorsal fin sits far back") }, { 0.06, 0.25, L("Dybt kløftet gul hale", "Deeply forked yellow tail") } } } end,
    [6289] = function() return {
        kin = L("Dyndspringer, Periophthalmus", "Mudskipper, Periophthalmus"),
        home = L("Stille ferskvand i mange zoner, blandt andet The Barrens, Ashenvale, Darkshore, Elwynn Forest og Redridge Mountains.", "Quiet fresh water in many zones, among them The Barrens, Ashenvale, Darkshore, Elwynn Forest and the Redridge Mountains."),
        way = L("Holder sig til de andre småfisk og støtter sig på brystfinnerne, når den hviler.", "Keeps with the other small fish and props itself on its pectoral fins when it rests."),
        odd = L("Dyndspringere kan gå på land på deres brystfinner og ånde gennem huden, så længe den er våd.", "Mudskippers can walk on land on their pectoral fins and breathe through their skin as long as it is wet."),
        like = { 19975, L("Zulian Mudskunk har samme øjne, men er brun og stribet af mudder og lever kun i Zul'Gurub.", "Zulian Mudskunk has the same eyes, but is brown and streaked with mud and lives only in Zul'Gurub.") },
        marks = { { 0.89, 0.17, L("Øjnene sidder oven på hovedet", "The eyes sit on top of the head") }, { 0.88, 0.56, L("Meget lang, bred kæbe", "Very long, wide jaw") }, { 0.67, 0.78, L("Kraftig brystfinne til at støtte på", "Sturdy pectoral fin to lean on") }, { 0.15, 0.50, L("Halen løber ud i en spids", "The tail tapers to a point") } } } end,
    [6291] = function() return {
        kin = L("Løje, Alburnus alburnus", "Bleak, Alburnus alburnus"),
        home = L("Ferskvand, hvor nye fiskere begynder: Elwynn Forest, Dun Morogh, Durotar, Teldrassil, The Barrens og Darkshore.", "Fresh water where new anglers begin: Elwynn Forest, Dun Morogh, Durotar, Teldrassil, The Barrens and Darkshore."),
        way = L("Lever i tætte stimer nær overfladen, hvor siderne blinker i lyset.", "Lives in dense schools near the surface, where its sides flash in the light."),
        odd = L("I Frankrig lavede man engang kunstige perler med det skinnende sølv fra løjens skæl.", "In France, imitation pearls were once made with the shining silver from the scales of the bleak."),
        like = { 6303, L("Slitherskin Mackerel er længere, har bølger på ryggen og lever i saltvand.", "Slitherskin Mackerel is longer, has waves on its back and lives in salt water.") },
        marks = { { 0.89, 0.49, L("Meget stort, mørkt øje", "Very large, dark eye") }, { 0.40, 0.55, L("Blanke sølvblå skæl", "Shiny silver-blue scales") }, { 0.61, 0.15, L("Laksefarvede finner", "Salmon-pink fins") } } } end,
    [6299] = function() return {
        kin = L("Kan være en hvilken som helst fisk, der har det skidt", "Could be any fish that is unwell"),
        home = L("Ferskvand i Undercity, Tirisfal Glades og Silverpine Forest. Søuhyret Gahz'ranka i Zul'Gurub kan også have en på sig.", "Fresh water in Undercity, Tirisfal Glades and Silverpine Forest. The lake monster Gahz'ranka in Zul'Gurub can carry one too."),
        way = L("Holder sig ved bunden og roder langsomt efter mad med skægtrådene.", "Keeps to the bottom and searches slowly for food with its barbels."),
        use = L("Kan spises rå, men ingen opskrift vil have den.", "Can be eaten raw, but no recipe wants it."),
        odd = L("Indsunket bug, klemte finner og matte øjne er de tegn, en akvarieejer kigger efter hos en syg fisk.", "A sunken belly, clamped fins and dull eyes are the signs an aquarium keeper looks for in a sick fish."),
        like = { 6308, L("Bristle Whisker Catfish har også skægtråde, men er tyk og sund med lyserød bug.", "Bristle Whisker Catfish has barbels too, but is stout and healthy with a pink belly.") },
        marks = { { 0.885, 0.31, L("Stort, mat øje", "Large, dull eye") }, { 0.40, 0.57, L("Udmagret, tynd krop", "Wasted, thin body") }, { 0.70, 0.16, L("Laset rygfinne", "Ragged dorsal fin") }, { 0.98, 0.72, L("Korte skægtråde ved munden", "Short barbels at the mouth") } } } end,
    [6303] = function() return {
        kin = L("Makrel, Scomber scombrus", "Atlantic mackerel, Scomber scombrus"),
        home = L("Saltvand ved begynderkysterne: Durotar, Teldrassil, Tirisfal Glades, Westfall, Silverpine Forest, The Barrens og Darkshore.", "Salt water off the beginners' coasts: Durotar, Teldrassil, Tirisfal Glades, Westfall, Silverpine Forest, The Barrens and Darkshore."),
        way = L("Svømmer i hurtige stimer, der vender på samme tid.", "Swims in fast schools that turn all at once."),
        odd = L("Makrellen har ingen svømmeblære. Den må svømme hele livet for ikke at synke.", "The mackerel has no swim bladder. It must swim all its life so as not to sink."),
        like = { 6361, L("Rainbow Fin Albacore har samme småfinner foran halen, men finnerne er i alle regnbuens farver.", "Rainbow Fin Albacore has the same finlets before the tail, but its fins hold every colour of the rainbow.") },
        marks = { { 0.52, 0.34, L("Mørke bølger på ryggen", "Dark waves along the back") }, { 0.45, 0.54, L("Lyserød stribe langs siden", "Pink stripe along the side") }, { 0.30, 0.37, L("Små finner på række før halen", "A row of finlets before the tail") } } } end,
    [6308] = function() return {
        kin = L("Europæisk malle, Silurus glanis", "Wels catfish, Silurus glanis"),
        home = L("Den mest udbredte fisk i bogen: ferskvand i over tredive zoner, fra Redridge Mountains og The Barrens til Stranglethorn Vale.", "The most widespread fish in the book: fresh water in over thirty zones, from the Redridge Mountains and The Barrens to Stranglethorn Vale."),
        way = L("Roder i sandet efter orme og snegle og finder dem med skægtrådene.", "Digs in the sand for worms and snails and finds them with its barbels."),
        odd = L("Mallen kan smage med hele kroppen. Tættest sidder smagsløgene på skægtrådene.", "A catfish can taste with its whole body. The taste buds sit thickest on the barbels."),
        like = { 6299, L("Sickly Looking Fish har også skægtråde, men er tynd og mat i farven.", "Sickly Looking Fish has barbels too, but is thin and dull in colour.") },
        marks = { { 0.94, 0.55, L("Lange skægtråde til at føle og smage med", "Long barbels to feel and taste with") }, { 0.77, 0.45, L("Lille øje", "Small eye") }, { 0.45, 0.76, L("Glat, lyserød bug uden skæl", "Smooth pink belly without scales") }, { 0.44, 0.12, L("Høj, savtakket rygfinne", "Tall, serrated dorsal fin") } } } end,
    [6317] = function() return {
        kin = L("Rødbuget piratfisk, Pygocentrus nattereri", "Red-bellied piranha, Pygocentrus nattereri"),
        home = L("Kun kendt fra The Loch og de andre vande i Loch Modan. Søens levende Loch Frenzy har den også på sig.", "Known only from The Loch and the other waters of Loch Modan. The living Loch Frenzy in the lake carry it too."),
        way = L("Svømmer i stime og angriber føden sammen.", "Swims in a school and attacks its food together."),
        odd = L("Piratfiskens stime er mest til beskyttelse. Hver fisk er bange for at være den yderste.", "A piranha school is mostly for protection. Every fish fears being the outermost one."),
        like = { 1467, L("Spotted Sunfish er lige så rund, men blågrøn med sorte prikker og har en lille mund uden synlige tænder.", "Spotted Sunfish is just as round, but teal with black spots and a small mouth with no visible teeth.") },
        marks = { { 0.952, 0.51, L("Små, spidse tænder", "Small, sharp teeth") }, { 0.64, 0.25, L("Brune pletter, størst på ryggen", "Brown spots, largest on the back") }, { 0.775, 0.33, L("Stort øje med lys ring", "Large eye with a pale ring") } } } end,
    [6358] = function() return {
        kin = L("Dybhavstudsefisk, Melanocetus johnsonii", "Humpback anglerfish, Melanocetus johnsonii"),
        home = L("Saltvand langs kyster i omkring tyve zoner. Den er lettest at finde i stimerne ved Dustwallow Marsh, Stranglethorn Vale og Wetlands.", "Salt water along the coasts of some twenty zones. Easiest to find in the schools off Dustwallow Marsh, Stranglethorn Vale and the Wetlands."),
        way = L("Hviler om dagen og jager om natten med munden på klem.", "Rests by day and hunts at night with its mouth ajar."),
        odd = L("Hos dybhavstudsefisken er det kun hunnen, der bærer fiskestang i panden. Hannen bliver kun omkring tre centimeter.", "Among humpback anglerfish only the female wears a fishing rod on her forehead. The male grows to only about three centimetres."),
        like = { 6458, L("Oil Covered Fish har olien uden på kroppen, har røde øjne og mangler krogen i panden.", "Oil Covered Fish has the oil on the outside, has red eyes and lacks the hook on its forehead.") },
        marks = { { 0.85, 0.80, L("Sort, blank mund. Olien sidder her", "Black, glossy mouth. This is where the oil is") }, { 0.83, 0.13, L("Krog i panden", "Hook on the forehead") }, { 0.73, 0.245, L("Stort gult øje, der ser godt i mørke", "Large yellow eye that sees well in the dark") }, { 0.55, 0.08, L("Takkede finner", "Jagged fins") } } } end,
    [6359] = function() return {
        kin = L("Rød snapper, Lutjanus campechanus", "Red snapper, Lutjanus campechanus"),
        home = L("Saltvand i fjorten zoner, oftest i stimer ved Stranglethorn Vale, Azshara, Desolace, Dustwallow Marsh og Tanaris.", "Salt water in fourteen zones, mostly in schools off Stranglethorn Vale, Azshara, Desolace, Dustwallow Marsh and Tanaris."),
        way = L("Nysgerrig og nem at lokke. Den svømmer hen til alt nyt i vandet.", "Curious and easily tempted. It swims up to anything new in the water."),
        odd = L("Rødt lys når ikke langt ned i havet. Tyve meter nede ser en rød snapper grå ud og er svær at få øje på.", "Red light does not reach far down in the sea. Twenty metres down a red snapper looks grey and is hard to spot."),
        like = { 13758, L("Redgill er også rød, men lever i ferskvand og har ingen gul bug.", "Redgill is red too, but lives in fresh water and has no yellow belly.") },
        marks = { { 0.75, 0.10, L("Flammerød rygfinne", "Flame-red dorsal fin") }, { 0.44, 0.52, L("Det røde ender i flammer mod den gule bug", "The red ends in flames against the yellow belly") }, { 0.87, 0.52, L("Øje med bred, blå ring", "Eye with a broad blue ring") }, { 0.96, 0.58, L("Små, spidse tænder", "Small, sharp teeth") } } } end,
    [6360] = function() return {
        kin = L("Karpe, Cyprinus carpio", "Common carp, Cyprinus carpio"),
        home = L("Meget sjælden. Kendt fra kysterne ved Wetlands, Hillsbrad Foothills og Ashenvale.", "Very rare. Known from the coasts of the Wetlands, Hillsbrad Foothills and Ashenvale."),
        way = L("Holder sig tæt ved klipper og huler og flytter sig nødigt.", "Stays close to rocks and caves and moves only reluctantly."),
        use = L("Kan svinges som enhåndskølle fra niveau 20: 22-42 skade og +4 styrke.", "Can be swung as a one-hand mace from level 20: 22-42 damage and +4 Strength."),
        odd = L("Fiskeskæl vokser i ringe som et træ. På en karpe kan man tælle dem og finde dens alder.", "Fish scales grow in rings like a tree. On a carp you can count them and learn its age."),
        like = { 13890, L("Plated Armorfish har plader i stedet for skæl og er grøn og kantet.", "Plated Armorfish has plates instead of scales and is green and angular.") },
        marks = { { 0.45, 0.40, L("Store skæl som tagsten af stål", "Large scales like roof tiles of steel") }, { 0.10, 0.35, L("Orange hale og finner", "Orange tail and fins") }, { 0.97, 0.52, L("Lille, lukket mund", "Small, closed mouth") } } } end,
    [6361] = function() return {
        kin = L("Hvid tun, Thunnus alalunga", "Albacore, Thunnus alalunga"),
        home = L("Saltvand langs nordlige kyster: Wetlands, Silverpine Forest, Hillsbrad Foothills, The Barrens, Westfall, Ashenvale og Darkshore.", "Salt water along northern coasts: Wetlands, Silverpine Forest, Hillsbrad Foothills, The Barrens, Westfall, Ashenvale and Darkshore."),
        way = L("Krydser rastløst frem og tilbage og jager i åbent vand.", "Cruises restlessly back and forth and hunts in open water."),
        odd = L("Tun holder deres muskler varmere end vandet. Derfor kan de jage hurtigt i koldt hav.", "Tuna keep their muscles warmer than the water. That is why they can hunt fast in cold seas."),
        like = { 6303, L("Slitherskin Mackerel har også småfinner før halen, men er grøn med bølger på ryggen.", "Slitherskin Mackerel has finlets before the tail too, but is green with waves on its back.") },
        marks = { { 0.70, 0.55, L("Meget lang brystfinne, albacorens kendetegn", "Very long pectoral fin, the mark of the albacore") }, { 0.09, 0.25, L("Hale og finner i regnbuens farver", "Tail and fins in the colours of the rainbow") }, { 0.92, 0.50, L("Mørke streger bag munden", "Dark bars behind the mouth") } } } end,
    [6362] = function() return {
        kin = L("Torsk, Gadus morhua", "Atlantic cod, Gadus morhua"),
        home = L("Saltvand langs klippekyster i elleve zoner, blandt andet Stranglethorn Vale, Azshara, Desolace, Dustwallow Marsh og Tanaris.", "Salt water along rocky coasts in eleven zones, among them Stranglethorn Vale, Azshara, Desolace, Dustwallow Marsh and Tanaris."),
        way = L("Holder sig tæt ved klipper og huler, hvor skællene falder i ét med stenene.", "Stays close to rocks and caves, where its scales blend in with the stone."),
        use = L("Indgår også i festmåltidet Specklefin Feast.", "Also goes into the Specklefin Feast."),
        odd = L("En stor torsk kan lægge flere millioner æg på én gang. Næsten ingen af dem bliver voksne.", "A large cod can lay several million eggs at once. Almost none of them grow up."),
        like = { 6308, L("Bristle Whisker Catfish har mange skægtråde og kun én høj rygfinne.", "Bristle Whisker Catfish has many barbels and only one tall dorsal fin.") },
        marks = { { 0.54, 0.18, L("Tre rygfinner i træk", "Three dorsal fins in a row") }, { 0.935, 0.75, L("En enkelt skægtråd under hagen", "A single barbel under the chin") }, { 0.55, 0.38, L("Mosgrønne skæl som våde sten", "Moss-green scales like wet stone") }, { 0.40, 0.49, L("Lys linje langs siden", "Pale line along the side") } } } end,
    [6458] = function() return {
        kin = L("Blåbars, Pomatomus saltatrix", "Bluefish, Pomatomus saltatrix"),
        home = L("Fanges, hvor der ligger olie på vandet. Prøv Stonetalon Mountains og The Barrens. Gahz'ranka i Zul'Gurub kan også have en på sig.", "Caught where oil lies on the water. Try the Stonetalon Mountains and The Barrens. Gahz'ranka in Zul'Gurub can carry one too."),
        way = L("Svømmer i stime, men tungere end de andre, fordi olien klistrer.", "Swims in a school, but more heavily than the others because the oil clings."),
        use = L("Kan spises rå. Olien kan ikke bruges i alkymi.", "Can be eaten raw. The oil is no use in alchemy."),
        odd = L("Olie på vandet er farligst for æg og yngel. De voksne fisk kan ofte svømme væk.", "Oil on the water is most dangerous to eggs and fry. The adult fish can often swim away."),
        like = { 6358, L("Oily Blackmouth har sin olie i munden, er lilla og har en krog i panden.", "Oily Blackmouth has its oil in its mouth, is purple and has a hook on its forehead.") },
        marks = { { 0.55, 0.52, L("Sort olie, der løber ned ad siden", "Black oil running down the side") }, { 0.86, 0.36, L("Mørkerødt øje", "Dark red eye") }, { 0.94, 0.58, L("Kraftige, brede tænder", "Strong, broad teeth") }, { 0.62, 0.90, L("Den rene, blågrønne bug viser den rigtige farve", "The clean teal belly shows its true colour") } } } end,
    [6522] = function() return {
        kin = L("Fårehovedhavrude, Archosargus probatocephalus", "Sheepshead, Archosargus probatocephalus"),
        home = L("Kun i oaserne i The Barrens og i Wailing Caverns nedenunder.", "Only in the oases of The Barrens and in the Wailing Caverns below."),
        way = L("Nysgerrig og helt uden frygt. Den svømmer hen til alt, der bevæger sig.", "Curious and entirely without fear. It swims up to anything that moves."),
        use = L("Retten forvandler dig til pirat eller ninja. Rå kan den få dig til at sove eller danse.", "The dish turns you into a pirate or a ninja. Raw, it can put you to sleep or make you dance."),
        odd = L("Druiden Naralex sover i Wailing Caverns. Hans mareridt har ændret alt levende omkring ham, også fiskene.", "The druid Naralex sleeps in the Wailing Caverns. His nightmare has changed every living thing around him, the fish included."),
        like = { 251524, L("Whimsyfin har de samme skøre tænder, men er gylden med lyseblå finner.", "Whimsyfin has the same silly teeth, but is golden with light blue fins.") },
        marks = { { 0.90, 0.68, L("Skæve tænder, som ligner et menneskes", "Crooked teeth that look human") }, { 0.69, 0.4, L("Alt for stort øje med blå ring", "Far too large eye with a blue ring") }, { 0.40, 0.55, L("Røde striber uden orden", "Red bars without order") } } } end,
    [8365] = function() return {
        kin = L("Ørred, Salmo trutta", "Brown trout, Salmo trutta"),
        home = L("Klart ferskvand i over tyve zoner, blandt andet Feralas, Stranglethorn Vale, The Hinterlands, Azshara og Thousand Needles.", "Clear fresh water in over twenty zones, among them Feralas, Stranglethorn Vale, The Hinterlands, Azshara and Thousand Needles."),
        way = L("Står højt i vandet med hovedet mod strømmen og tager det, der falder ned.", "Holds high in the water with its head to the current and takes what falls in."),
        odd = L("En ørred kan skifte farve efter bunden, den lever over. To fra samme å kan se helt forskellige ud.", "A trout can change colour to match the bottom it lives over. Two from the same stream can look quite different."),
        like = { 13889, L("Whitescale Salmon er slankere, har få pletter og intet blankt hoved.", "Whitescale Salmon is slimmer, has few spots and no shining head.") },
        marks = { { 0.90, 0.35, L("Hoved, der skinner som mithril", "Head that shines like mithril") }, { 0.50, 0.38, L("Mørke prikker på blågrøn ryg", "Dark spots on a teal back") }, { 0.33, 0.27, L("Lille fedtfinne før halen, som alle laksefisk har", "Small adipose fin before the tail, as all salmon kin have") }, { 0.10, 0.30, L("Gylden hale", "Golden tail") } } } end,
    [12238] = function() return {
        kin = L("Havaborre, Epinephelus", "Grouper, Epinephelus"),
        home = L("Kun langs kysten i Darkshore.", "Only along the coast of Darkshore."),
        way = L("Vogter sit eget revir og suger byttet ind med ét stort gab.", "Guards its own territory and sucks in its prey with one great gulp."),
        use = L("Gubber Blump i Auberdine vil have seks af dem. Du får familiens fiskestang for det.", "Gubber Blump in Auberdine wants six of them. You get the family fishing pole for it."),
        odd = L("Mange havaborrer begynder livet som hunner. De største bliver til hanner, når de er gamle nok.", "Many groupers begin life as females. The largest become males when they are old enough."),
        like = { 13893, L("Large Mightfish er større, klart blå og har lukket mund med jævne tænder.", "Large Mightfish is larger, bright blue and has a closed mouth with even teeth.") },
        marks = { { 0.92, 0.55, L("Kæmpe mund med spidse tænder", "Enormous mouth with sharp teeth") }, { 0.42, 0.32, L("Mørke skyer på siden", "Dark clouds on the side") }, { 0.09, 0.50, L("Rund hale, bygget til korte ryk", "Rounded tail, built for short bursts") } } } end,
    [13422] = function() return {
        kin = L("Muræne, Muraena helena", "Moray eel, Muraena helena"),
        home = L("Saltvand ved Azshara, Tanaris, Feralas, Stranglethorn Vale og The Hinterlands, både i stimer og alene.", "Salt water off Azshara, Tanaris, Feralas, Stranglethorn Vale and The Hinterlands, both in schools and alone."),
        way = L("Gemmer sig i huler om dagen med kun hovedet ude og jager om natten.", "Hides in holes by day with only its head out and hunts at night."),
        odd = L("Murænen har et ekstra sæt kæber i svælget. De skyder frem og trækker byttet ned.", "The moray has a second set of jaws in its throat. They shoot forward and drag the prey down."),
        like = { 13757, L("Lightning Eel er tykkere, violet og dækket af lysende prikker.", "Lightning Eel is thicker, violet and covered in glowing spots.") },
        marks = { { 0.95, 0.60, L("Altid åben mund. Sådan ånder den", "Mouth always open. That is how it breathes") }, { 0.35, 0.14, L("Én lang finne hele vejen langs ryggen", "One long fin all the way along the back") }, { 0.55, 0.55, L("Hud som sten, brun og stribet", "Skin like stone, brown and streaked") } } } end,
    [13754] = function() return {
        kin = L("Storøje, Priacanthus", "Bigeye, Priacanthus"),
        home = L("Saltvand ved Azshara, Tanaris, Feralas, The Hinterlands og Jaguero Isle i Stranglethorn Vale.", "Salt water off Azshara, Tanaris, Feralas, The Hinterlands and Jaguero Isle in Stranglethorn Vale."),
        way = L("Hviler om dagen og jager om natten med sine store øjne.", "Rests by day and hunts at night with its great eyes."),
        odd = L("Storøjets øje har et spejl bagest, der sender lyset gennem nethinden to gange.", "The eye of the bigeye has a mirror at the back that sends the light through the retina twice."),
        like = { 13893, L("Large Mightfish er blå og turkis og har rød ring om øjet.", "Large Mightfish is blue and turquoise and has a red ring around its eye.") },
        marks = { { 0.765, 0.39, L("Kæmpe øje med blå ring", "Enormous eye with a blue ring") }, { 0.90, 0.64, L("Lige række af ens tænder", "Straight row of even teeth") }, { 0.45, 0.35, L("Blanke, smaragdgrønne skæl", "Glossy, emerald green scales") } } } end,
    [13755] = function() return {
        kin = L("Loligoblæksprutte, Loligo vulgaris", "European squid, Loligo vulgaris"),
        home = L("Saltvand ved Azshara, Feralas, Tanaris, The Hinterlands og Jaguero Isle. Efter spillernes egne tal kun fra slutningen af september til marts.", "Salt water off Azshara, Feralas, Tanaris, The Hinterlands and Jaguero Isle. By the players' own counts only from late September to March."),
        way = L("Bevæger sig i stød ved at sprøjte vand ud, og mest om natten.", "Moves in pulses by jetting out water, and mostly at night."),
        odd = L("En blæksprutte har tre hjerter og blåt blod.", "A squid has three hearts and blue blood."),
        like = { 13888, L("Ingen anden art i bogen har arme. Darkclaw Lobster har ben og klør i stedet.", "No other species in the book has arms. Darkclaw Lobster has legs and claws instead.") },
        marks = { { 0.03, 0.30, L("To lange fangarme med køller i enden", "Two long tentacles with clubs at the end") }, { 0.40, 0.62, L("Stort øje på hver side", "Large eye on each side") }, { 0.85, 0.15, L("Trekantede finner, der styrer", "Triangular fins for steering") } } } end,
    [13756] = function() return {
        kin = L("Havbars, Dicentrarchus labrax", "European bass, Dicentrarchus labrax"),
        home = L("Saltvand ved Azshara, Feralas, Tanaris, The Hinterlands og Jaguero Isle. Efter spillernes egne tal er den der kun i sommerhalvåret.", "Salt water off Azshara, Feralas, Tanaris, The Hinterlands and Jaguero Isle. By the players' own counts it is there only in the warm half of the year."),
        way = L("Vogter et fast sted om dagen og jager væk, hvad der kommer for tæt på.", "Guards a fixed spot by day and chases off whatever comes too close."),
        use = L("Kan spises rå. Der kendes ingen opskrift.", "Can be eaten raw. No recipe is known."),
        odd = L("Havbars trækker mod varmt, lavt vand om sommeren og ud på dybt vand, når det bliver koldt.", "European bass move to warm, shallow water in summer and out to deep water when it turns cold."),
        like = { 13760, L("Sunscale Salmon er også gylden, men har runde finner og kan leve i ferskvand.", "Sunscale Salmon is golden too, but has rounded fins and can live in fresh water.") },
        marks = { { 0.45, 0.42, L("Gylden krop", "Golden body") }, { 0.08, 0.33, L("Olivengrøn, kløftet hale", "Olive, forked tail") }, { 0.95, 0.54, L("Munden står lidt åben", "The mouth hangs slightly open") } } } end,
    [13757] = function() return {
        kin = L("Elektrisk ål, Electrophorus", "Electric eel, Electrophorus"),
        home = L("Søer og floder i femten zoner for erfarne, blandt andet Feralas, Azshara, Felwood, Moonglade og de to Plaguelands.", "Lakes and rivers in fifteen zones for the experienced, among them Feralas, Azshara, Felwood, Moonglade and both Plaguelands."),
        way = L("Gemmer sig om dagen og jager om natten.", "Hides by day and hunts at night."),
        use = L("Argent Dawn bestiller den gennem Craftsman's Writ. Der kendes ingen opskrift.", "The Argent Dawn orders it through a Craftsman's Writ. No recipe is known."),
        odd = L("Den elektriske ål er slet ikke en ål, men en knivfisk. Den stærkeste, man har målt, gav 860 volt.", "The electric eel is not an eel at all, but a knifefish. The strongest ever measured gave 860 volts."),
        like = { 13422, L("Stonescale Eel er tyndere, brun som sten og lyser ikke.", "Stonescale Eel is thinner, brown as stone and does not glow.") },
        marks = { { 0.47, 0.42, L("Lysende, blå prikker", "Glowing blue spots") }, { 0.367, 0.15, L("Krøllede, elektriske tråde langs ryggen", "Curled electric filaments along the back") }, { 0.97, 0.55, L("Spidse tænder", "Sharp teeth") } } } end,
    [13758] = function() return {
        kin = L("Aborre, Perca fluviatilis", "European perch, Perca fluviatilis"),
        home = L("Ferskvand i sytten zoner, blandt andet The Hinterlands, Feralas, Felwood, Un'Goro Crater og de to Plaguelands.", "Fresh water in seventeen zones, among them The Hinterlands, Feralas, Felwood, Un'Goro Crater and both Plaguelands."),
        way = L("Holder sig nær overfladen og snapper efter insekter.", "Stays near the surface and snaps at insects."),
        use = L("Kan også røges ved madlavning 300.", "Can also be smoked at Cooking 300."),
        odd = L("Aborrens hun lægger æggene i et langt, geléagtigt bånd, som hun snor om planterne.", "The female perch lays her eggs in a long ribbon of jelly that she winds around the plants."),
        like = { 6359, L("Firefin Snapper har gul bug og blå ring om øjet og lever i saltvand.", "Firefin Snapper has a yellow belly and a blue ring around its eye and lives in salt water.") },
        marks = { { 0.746, 0.55, L("Knaldrød gællespalte, som har givet den navn", "Bright red gill slit that gave it its name") }, { 0.5, 0.15, L("Rygfinne med spidse stråler", "Dorsal fin with sharp spines") }, { 0.1, 0.35, L("Mørkerød, kløftet hale", "Dark red, forked tail") } } } end,
    [13759] = function() return {
        kin = L("Grå snapper, Lutjanus griseus", "Grey snapper, Lutjanus griseus"),
        home = L("Søer og floder i nitten zoner, blandt andet Feralas, Azshara, Moonglade, Felwood og Eastern Plaguelands.", "Lakes and rivers in nineteen zones, among them Feralas, Azshara, Moonglade, Felwood and the Eastern Plaguelands."),
        way = L("Hviler om dagen og vågner om natten. Den bider bedst efter midnat og næsten aldrig om eftermiddagen.", "Rests by day and wakes at night. It bites best after midnight and hardly ever in the afternoon."),
        odd = L("Den grå snapper er en af de få snappere, der svømmer op i floder og kan leve i ferskvand.", "The grey snapper is one of the few snappers that swim up rivers and can live in fresh water."),
        like = { 21153, L("Greater Sagefish er også blå, men har en høj, spids rygfinne og en grøn stribe.", "Greater Sagefish is blue too, but has a tall, pointed dorsal fin and a green stripe.") },
        marks = { { 0.62, 0.14, L("Høj rygfinne, mørk som natten", "Tall dorsal fin, dark as night") }, { 0.32, 0.656, L("Cremefarvet stribe lavt på siden", "Cream stripe low on the side") }, { 0.88, 0.62, L("Lavendelblåt hoved", "Lavender head") } } } end,
    [13760] = function() return {
        kin = L("Guldørred, Oncorhynchus aguabonita", "Golden trout, Oncorhynchus aguabonita"),
        home = L("Søer og floder i seksten zoner, blandt andet Feralas, Azshara, The Hinterlands, Un'Goro Crater og Western Plaguelands.", "Lakes and rivers in sixteen zones, among them Feralas, Azshara, The Hinterlands, Un'Goro Crater and the Western Plaguelands."),
        way = L("Svæver mellem planterne i dagslys. Den bider bedst om eftermiddagen og næsten aldrig om natten.", "Hovers among the plants in daylight. It bites best in the afternoon and hardly ever at night."),
        odd = L("Guldørreden kommer fra kolde bække højt oppe i Californiens bjerge.", "The golden trout comes from cold streams high in the mountains of California."),
        like = { 13756, L("Summer Bass er også gylden, men har olivengrønne finner og lever i havet.", "Summer Bass is golden too, but has olive fins and lives in the sea.") },
        marks = { { 0.45, 0.45, L("Fine skæl i solens farve", "Fine scales the colour of the sun") }, { 0.62, 0.14, L("Runde, gyldne finner", "Rounded, golden fins") }, { 0.5, 0.76, L("Lys bug", "Pale belly") } } } end,
    [13888] = function() return {
        kin = L("Sort hummer, Homarus gammarus", "European lobster, Homarus gammarus"),
        home = L("Saltvand i Azshara: Hetaera's Clutch, Bay of Storms og Scalebeard's Cave. Meldes også fra kysten i Eastern Plaguelands.", "Salt water in Azshara: Hetaera's Clutch, Bay of Storms and Scalebeard's Cave. Also reported from the coast of the Eastern Plaguelands."),
        way = L("Vandrer på bunden og viser klørne frem for alt, der kommer for tæt på.", "Walks along the bottom and shows its claws to anything that comes too close."),
        use = L("Indgår også i festmåltidet Grand Lobster Banquet, tolv ad gangen.", "Also goes into the Grand Lobster Banquet, twelve at a time."),
        odd = L("En hummer må kravle ud af sin skal for at vokse. Bagefter gemmer den sig, til den nye er hård.", "A lobster must climb out of its shell to grow. Afterwards it hides until the new one is hard."),
        like = { 13755, L("Winter Squid er også uden rygrad, men har bløde arme og ingen skal.", "Winter Squid has no backbone either, but has soft arms and no shell.") },
        marks = { { 0.88, 0.62, L("Næsten sorte klør: den ene knuser, den anden klipper", "Almost black claws: one crushes, the other cuts") }, { 0.40, 0.04, L("Lange følehorn", "Long antennae") }, { 0.25, 0.45, L("Bagkrop i led", "Jointed abdomen") }, { 0.05, 0.50, L("Halevifte til at svømme baglæns med", "Tail fan for swimming backwards") } } } end,
    [13889] = function() return {
        kin = L("Atlantisk laks, Salmo salar", "Atlantic salmon, Salmo salar"),
        home = L("Koldt vand i tretten zoner, blandt andet Winterspring, Eastern Plaguelands, Silithus og Burning Steppes.", "Cold water in thirteen zones, among them Winterspring, the Eastern Plaguelands, Silithus and the Burning Steppes."),
        way = L("Svæver mellem planterne og sparer på kræfterne til turen opstrøms.", "Hovers among the plants and saves its strength for the journey upstream."),
        odd = L("En laks finder hjem fra havet til den å, hvor den blev født, blandt andet ved hjælp af lugten.", "A salmon finds its way home from the sea to the stream where it was born, partly by smell."),
        like = { 8365, L("Mithril Head Trout har blankt hoved, gyldne finner og mange flere prikker.", "Mithril Head Trout has a shining head, golden fins and many more spots.") },
        marks = { { 0.5, 0.68, L("Hvide skæl på bugen", "White scales on the belly") }, { 0.5, 0.38, L("Stålblå ryg med små prikker", "Steel-blue back with small specks") }, { 0.07, 0.33, L("Kraftig, kløftet hale", "Powerful, forked tail") } } } end,
    [13890] = function() return {
        kin = L("Kuffertfisk, Ostracion", "Boxfish, Ostracion"),
        home = L("Kendt fra ni zoner for erfarne, blandt andet Winterspring, Silithus, Eastern Plaguelands, Burning Steppes og Stratholme.", "Known from nine zones for the experienced, among them Winterspring, Silithus, the Eastern Plaguelands, the Burning Steppes and Stratholme."),
        way = L("Holder sig tæt ved klipper og huler og stoler på sit panser.", "Stays close to rocks and caves and trusts its armour."),
        use = L("Argent Dawn bestiller den også rå gennem Craftsman's Writ.", "The Argent Dawn also orders it raw through a Craftsman's Writ."),
        odd = L("Kuffertfiskens skæl er vokset sammen til en stiv kasse. Kun finner, øjne og mund kan bevæge sig.", "The scales of the boxfish have grown together into a stiff box. Only its fins, eyes and mouth can move."),
        like = { 6360, L("Steelscale Crushfish har runde skæl og er grå med orange finner.", "Steelscale Crushfish has round scales and is grey with orange fins.") },
        marks = { { 0.52, 0.42, L("Tykke, grønne benplader", "Thick, green bony plates") }, { 0.97, 0.63, L("Spids snude", "Pointed snout") }, { 0.1, 0.3, L("Orange hale", "Orange tail") } } } end,
    [13893] = function() return {
        kin = L("Kæmpehavaborre, Epinephelus itajara", "Goliath grouper, Epinephelus itajara"),
        home = L("Saltvand i Azshara: Hetaera's Clutch, Bay of Storms og Scalebeard's Cave. Meldes også fra kysten i Eastern Plaguelands.", "Salt water in Azshara: Hetaera's Clutch, Bay of Storms and Scalebeard's Cave. Also reported from the coast of the Eastern Plaguelands."),
        way = L("Hviler om dagen og vågner om natten. Få andre fisk tør komme nær.", "Rests by day and wakes at night. Few other fish dare come near."),
        odd = L("Kæmpehavaborren kan veje over 300 kilo. Den skræmmer fremmede med et dybt drøn fra svømmeblæren.", "The goliath grouper can weigh over 300 kilos. It scares strangers with a deep boom from its swim bladder."),
        like = { 13754, L("Glossy Mightfish er mindre, grøn over det hele og har blå ring om øjet.", "Glossy Mightfish is smaller, green all over and has a blue ring around its eye.") },
        marks = { { 0.465, 0.39, L("Turkise felter på kongeblå krop", "Turquoise patches on a royal blue body") }, { 0.765, 0.32, L("Øje med rød ring", "Eye with a red ring") }, { 0.92, 0.625, L("Bred mund med jævne tænder", "Wide mouth with even teeth") } } } end,
    [16967] = function() return {
        kin = L("Gulfinnet tun, Thunnus albacares", "Yellowfin tuna, Thunnus albacares"),
        home = L("Kun i Verdantis River i Feralas.", "Only in the Verdantis River in Feralas."),
        way = L("Hviler om dagen og jager om natten.", "Rests by day and hunts at night."),
        use = L("Nat Pagle vil have den i opgaven Nat Pagle, Angler Extreme, en af fire sjældne fisk.", "Nat Pagle wants it for the quest Nat Pagle, Angler Extreme, one of four rare fish."),
        odd = L("Ahi er det hawaiianske navn for tun. En tun ligger aldrig helt stille. Den må svømme for at få ilt, også når den hviler.", "Ahi is the Hawaiian name for tuna. A tuna is never quite still. It must swim to get oxygen, even when it rests."),
        like = { 16968, L("Sar'theris Striker er gråblå med sløringsbånd og har but hoved.", "Sar'theris Striker is grey-blue with camouflage bands and has a blunt head.") },
        marks = { { 0.52, 0.36, L("Lyseblå streger på dybblå krop", "Bright cyan streaks on a deep blue body") }, { 0.08, 0.22, L("Tynd, kløftet hale til fart", "Thin, forked tail for speed") }, { 0.5, 0.15, L("Lange, stive finner", "Long, stiff fins") } } } end,
    [16968] = function() return {
        kin = L("Stribet havbars, Morone saxatilis", "Striped bass, Morone saxatilis"),
        home = L("Kun ved Sar'theris Strand i Desolace.", "Only off Sar'theris Strand in Desolace."),
        way = L("Hænger stille i vandet og skyder så afsted efter byttet.", "Hangs still in the water, then darts off after its prey."),
        use = L("Nat Pagle vil have den i opgaven Nat Pagle, Angler Extreme, en af fire sjældne fisk.", "Nat Pagle wants it for the quest Nat Pagle, Angler Extreme, one of four rare fish."),
        odd = L("Amerikanske lystfiskere kalder den stribede havbars for striper. Den lever i havet, men yngler i floder.", "American anglers call the striped bass a striper. It lives in the sea, but breeds in rivers."),
        like = { 16967, L("Feralas Ahi er dybere blå med lysende streger og har en tynd hale.", "Feralas Ahi is a deeper blue with bright streaks and has a thin tail.") },
        marks = { { 0.44, 0.42, L("Mørke sløringsbånd på ryggen", "Dark camouflage bands on the back") }, { 0.97, 0.45, L("But hoved", "Blunt head") }, { 0.5, 0.76, L("Lyseblå bug", "Pale blue belly") } } } end,
    [16969] = function() return {
        kin = L("Sejlfisk, Istiophorus platypterus", "Sailfish, Istiophorus platypterus"),
        home = L("Kun ved The Savage Coast i Stranglethorn Vale.", "Only off the Savage Coast in Stranglethorn Vale."),
        way = L("Krydser rastløst i åbent vand og folder sejlet ned, når den sætter fart på.", "Cruises restlessly in open water and folds down its sail when it speeds up."),
        use = L("Nat Pagle vil have den i opgaven Nat Pagle, Angler Extreme, en af fire sjældne fisk.", "Nat Pagle wants it for the quest Nat Pagle, Angler Extreme, one of four rare fish."),
        odd = L("Sejlfisk jager i flok. De rejser sejlet for at samle småfiskene i en tæt klump.", "Sailfish hunt in groups. They raise their sails to herd the small fish into a tight ball."),
        like = { 16970, L("Misty Reed Mahi Mahi har også en lang rygfinne, men intet spyd.", "Misty Reed Mahi Mahi has a long dorsal fin too, but no bill.") },
        marks = { { 0.55, 0.28, L("Kæmpe, laksefarvet sejl", "Enormous salmon-pink sail") }, { 0.9, 0.65, L("Langt, tyndt spyd", "Long, thin bill") }, { 0.09, 0.8, L("Lyserød, kløftet hale", "Pink, forked tail") } } } end,
    [16970] = function() return {
        kin = L("Guldmakrel, Coryphaena hippurus", "Mahi-mahi, Coryphaena hippurus"),
        home = L("Kun ved Misty Reed Strand i Swamp of Sorrows.", "Only off the Misty Reed Strand in the Swamp of Sorrows."),
        way = L("Krydser rastløst frem og tilbage lige under overfladen.", "Cruises restlessly back and forth just below the surface."),
        use = L("Nat Pagle vil have den i opgaven Nat Pagle, Angler Extreme, en af fire sjældne fisk.", "Nat Pagle wants it for the quest Nat Pagle, Angler Extreme, one of four rare fish."),
        odd = L("Mahi-mahi betyder meget stærk på hawaiiansk. Kun hannen har den høje, stejle pande.", "Mahi-mahi means very strong in Hawaiian. Only the male has the high, steep forehead."),
        like = { 16969, L("Savage Coast Blue Sailfin har et langt spyd og et meget højere sejl.", "Savage Coast Blue Sailfin has a long bill and a much taller sail.") },
        marks = { { 0.965, 0.32, L("Høj, stejl pande", "High, steep forehead") }, { 0.55, 0.22, L("Én rygfinne langs hele ryggen", "One dorsal fin along the whole back") }, { 0.09, 0.26, L("Dybt kløftet hale", "Deeply forked tail") } } } end,
    [19803] = function() return {
        kin = L("Wahoo, Acanthocybium solandri", "Wahoo, Acanthocybium solandri"),
        home = L("Kun ved kysten i Stranglethorn Vale under fiskekonkurrencen om søndagen, i stimer af Speckled Tastyfish.", "Only off the coast of Stranglethorn Vale during the Sunday fishing contest, in schools of Speckled Tastyfish."),
        way = L("Krydser rastløst frem og tilbage og er hurtigst af dem alle.", "Cruises restlessly back and forth and is the fastest of them all."),
        use = L("Kan byttes i Booty Bay til Nat Pagle's Extreme Anglin' Boots. Den holder sig kun i fire timer.", "Can be traded in Booty Bay for Nat Pagle's Extreme Anglin' Boots. It keeps for only four hours."),
        odd = L("Wahooen kan nå over 70 kilometer i timen i korte ryk.", "The wahoo can pass 70 kilometres an hour in short bursts."),
        like = { 19806, L("Dezian Queenfish har også hvide bånd, men er orange og langt mindre strømlinet.", "Dezian Queenfish has white bands too, but is orange and far less streamlined.") },
        marks = { { 0.59, 0.4, L("Brede, lyse bånd med sort kant", "Broad pale bands with black edges") }, { 0.98, 0.49, L("Spids snude", "Pointed snout") }, { 0.08, 0.25, L("Violet, kløftet hale", "Violet, forked tail") } } } end,
    [19805] = function() return {
        kin = L("Skalar, Pterophyllum scalare", "Freshwater angelfish, Pterophyllum scalare"),
        home = L("Kun ved kysten i Stranglethorn Vale under fiskekonkurrencen om søndagen, i stimer af Speckled Tastyfish.", "Only off the coast of Stranglethorn Vale during the Sunday fishing contest, in schools of Speckled Tastyfish."),
        way = L("Glider roligt gennem vandet med de lange finner efter sig.", "Glides calmly through the water, trailing its long fins."),
        use = L("Kan byttes i Booty Bay til Lucky Fishing Hat. Den holder sig kun i fire timer.", "Can be traded in Booty Bay for the Lucky Fishing Hat. It keeps for only four hours."),
        odd = L("Skalarer passer deres æg sammen. Forældrene vifter frisk vand hen over dem med finnerne.", "Angelfish tend their eggs together. The parents fan fresh water over them with their fins."),
        like = { 21071, L("Sagefish har også en høj rygfinne, men er lang og blå, ikke flad som en rude.", "Sagefish has a tall dorsal fin too, but is long and blue, not flat like a diamond.") },
        marks = { { 0.55, 0.42, L("Flad krop, formet som en rude", "Flat body, shaped like a diamond") }, { 0.2, 0.15, L("Lange, laksefarvede finner", "Long, salmon-pink fins") }, { 0.545, 0.91, L("Tynd finne, der hænger som en tråd", "Thin fin that trails like a thread") } } } end,
    [19806] = function() return {
        kin = L("Klovnfisk, Amphiprion", "Clownfish, Amphiprion"),
        home = L("Kun ved kysten i Stranglethorn Vale under fiskekonkurrencen om søndagen, i stimer af Speckled Tastyfish.", "Only off the coast of Stranglethorn Vale during the Sunday fishing contest, in schools of Speckled Tastyfish."),
        way = L("Nysgerrig og modig af sin størrelse. Den svømmer hen for at se efter.", "Curious and bold for its size. It swims over to have a look."),
        use = L("Kan byttes i Booty Bay til High Test Eternium Fishing Line. Den holder sig kun i fire timer.", "Can be traded in Booty Bay for High Test Eternium Fishing Line. It keeps for only four hours."),
        odd = L("Hos klovnfisk bestemmer den største hun. Dør hun, skifter hendes mage køn og bliver den nye dronning.", "Among clownfish the largest female rules. If she dies, her mate changes sex and becomes the new queen."),
        like = { 19803, L("Brownell's Blue Striped Racer har samme slags bånd, men er blå og slank.", "Brownell's Blue Striped Racer has the same kind of bands, but is blue and slim.") },
        marks = { { 0.58, 0.35, L("Brede, hvide bånd med sort kant", "Broad white bands with black edges") }, { 0.08, 0.5, L("Rund, orange hale", "Rounded, orange tail") }, { 0.98, 0.55, L("Spids snude", "Pointed snout") } } } end,
    [19807] = function() return {
        kin = L("Juvelfrøkenfisk, Plectroglyphidodon lacrymatus", "Jewel damselfish, Plectroglyphidodon lacrymatus"),
        home = L("I stimer langs kysten i Stranglethorn Vale, kun under fiskekonkurrencen om søndagen fra klokken 14.", "In schools along the coast of Stranglethorn Vale, only during the Sunday fishing contest from 2 pm."),
        way = L("Svæver mellem planterne og holder sig til de andre fra stimen.", "Hovers among the plants and keeps to the others from its school."),
        use = L("Den første, der afleverer fyrre i Booty Bay, vinder konkurrencen. Den holder sig kun i fire timer.", "The first to hand in forty in Booty Bay wins the contest. It keeps for only four hours."),
        odd = L("Juvelfrøkenfisken dyrker sin egen have af alger og luger de planter væk, den ikke kan lide.", "The jewel damselfish grows its own garden of algae and weeds out the plants it does not like."),
        like = { 21153, L("Greater Sagefish er også violet, men længere og uden de lyse prikker.", "Greater Sagefish is violet too, but longer and without the pale speckles.") },
        marks = { { 0.584, 0.468, L("Små, cremegule prikker", "Tiny, cream-yellow speckles") }, { 0.62, 0.15, L("Høj, rund rygfinne", "Tall, rounded dorsal fin") }, { 0.08, 0.33, L("Kløftet hale", "Forked tail") } } } end,
    [19808] = function() return {
        kin = L("Stenfisk, Synanceia verrucosa", "Stonefish, Synanceia verrucosa"),
        home = L("Meget sjælden. Meldes fanget ved kysten i Stranglethorn Vale.", "Very rare. Reported from the coast of Stranglethorn Vale."),
        way = L("Hviler om dagen, så stille at man tager den for en sten.", "Rests by day, so still that it is taken for a rock."),
        use = L("Kan svinges som enhåndskølle fra niveau 40: 46-87 skade og +8 udholdenhed.", "Can be swung as a one-hand mace from level 40: 46-87 damage and +8 Stamina."),
        odd = L("Stenfisken er verdens giftigste fisk. Giften sidder i finnernes pigge, mest på ryggen, og den ligner en sten på bunden.", "The stonefish is the most venomous fish in the world. The venom sits in its fin spines, mostly on the back, and it looks like a rock on the bottom."),
        like = { 6360, L("Steelscale Crushfish er også en kølle, men rund, grå og med orange finner.", "Steelscale Crushfish is a mace too, but round, grey and with orange fins.") },
        marks = { { 0.45, 0.35, L("Hud, ru som en klippe", "Hide as rough as rock") }, { 0.88, 0.6, L("Vidt åben mund", "Wide open mouth") }, { 0.08, 0.35, L("Magentarøde finner og hale", "Magenta fins and tail") } } } end,
    [19975] = function() return {
        kin = L("Firøjefisk, Anableps anableps", "Four-eyed fish, Anableps anableps"),
        home = L("Kun i Zul'Gurub, i pletter af mudret, boblende vand.", "Only in Zul'Gurub, in patches of muddy, churning water."),
        way = L("Holder sig ved overfladen med øjnene oppe.", "Stays at the surface with its eyes up."),
        use = L("Fem af dem lokker søuhyret Gahz'ranka frem ved Pagle's Point, når de sidder på en Mudskunk Lure.", "Five of them on a Mudskunk Lure draw out the lake monster Gahz'ranka at Pagle's Point."),
        odd = L("Firøjefisken har delte øjne. Den ser over og under vandet på samme tid.", "The four-eyed fish has divided eyes. It sees above and below the water at the same time."),
        like = { 6289, L("Longjaw Mud Snapper har samme øjne, men er blågrå og lever i mange zoner.", "Longjaw Mud Snapper has the same eyes, but is blue-grey and lives in many zones.") },
        marks = { { 0.91, 0.23, L("Øjne på toppen af hovedet", "Eyes on top of the head") }, { 0.5, 0.6, L("Hud med striber af mudder og okker", "Skin streaked with mud and ochre") }, { 0.84, 0.8, L("Kraftig brystfinne", "Sturdy pectoral fin") } } } end,
    [21071] = function() return {
        kin = L("Stalling, Thymallus thymallus", "Grayling, Thymallus thymallus"),
        home = L("I stimer i søer og floder. Meldes fra Loch Modan, Silverpine Forest, Hillsbrad Foothills, Ashenvale og Stonetalon Mountains.", "In schools in lakes and rivers. Reported from Loch Modan, Silverpine Forest, Hillsbrad Foothills, Ashenvale and the Stonetalon Mountains."),
        way = L("Svæver mellem planterne og rejser rygfinnen, når den møder en anden.", "Hovers among the plants and raises its dorsal fin when it meets another."),
        use = L("Den giver mana, også når den spises rå.", "It gives mana, even when eaten raw."),
        odd = L("Stallingens latinske navn kommer af timian. Man sagde, at en frisk stalling dufter af krydderurten.", "The grayling's Latin name comes from thyme. A fresh grayling was said to smell of the herb."),
        like = { 21153, L("Greater Sagefish er større og violet og har spidse stråler i rygfinnen.", "Greater Sagefish is larger and violet and has sharp spines in its dorsal fin.") },
        marks = { { 0.64, 0.15, L("Høj, rund rygfinne som et sejl", "Tall, rounded dorsal fin like a sail") }, { 0.45, 0.65, L("Salviegrøn stribe lavt på siden", "Sage-green stripe low on the side") }, { 0.08, 0.33, L("Kløftet hale", "Forked tail") } } } end,
    [21153] = function() return {
        kin = L("Arktisk stalling, Thymallus arcticus", "Arctic grayling, Thymallus arcticus"),
        home = L("I stimer i søer og floder. Meldes fra Stranglethorn Vale, Alterac Mountains og Riverglades.", "In schools in lakes and rivers. Reported from Stranglethorn Vale, the Alterac Mountains and the Riverglades."),
        way = L("Svæver mellem planterne og holder de mindre sagefish på afstand.", "Hovers among the plants and keeps the smaller sagefish at a distance."),
        use = L("Den giver mana, også når den spises rå.", "It gives mana, even when eaten raw."),
        odd = L("Stallingens han folder den høje rygfinne hen over hunnen, når de gyder.", "The male grayling folds his tall dorsal fin over the female when they spawn."),
        like = { 21071, L("Sagefish er mindre og lyseblå og har en rund rygfinne uden pigge.", "Sagefish is smaller and light blue and has a rounded dorsal fin without spines.") },
        marks = { { 0.66, 0.18, L("Høj rygfinne med spidse stråler", "Tall dorsal fin with sharp spines") }, { 0.45, 0.7, L("Salviegrøn stribe lavt på siden", "Sage-green stripe low on the side") }, { 0.5, 0.49, L("Violetblå krop", "Violet-blue body") } } } end,
    [251524] = function() return {
        kin = L("Guldfisk, Carassius auratus", "Goldfish, Carassius auratus"),
        home = L("Kun i Redridge Mountains, i vandet øst for Lake Everstill og ved Stonewatch Falls.", "Only in the Redridge Mountains, in the waters east of Lake Everstill and at Stonewatch Falls."),
        way = L("Nysgerrig og legesyg. Den følger efter alt, der rører sig.", "Curious and playful. It follows anything that moves."),
        use = L("Retten forvandler dig til pirat eller ninja i en time, denne gang som ork.", "The dish turns you into a pirate or a ninja for an hour, this time as an orc."),
        odd = L("Guldfisken blev avlet frem i Kina for over tusind år siden og kan huske i månedsvis.", "The goldfish was bred in China more than a thousand years ago and can remember for months."),
        like = { 6522, L("Deviate Fish har samme slags tænder, men er rødstribet og kommer fra The Barrens.", "Deviate Fish has the same kind of teeth, but has red bars and comes from The Barrens.") },
        marks = { { 0.95, 0.6, L("Skøre fortænder", "Silly buck teeth") }, { 0.79, 0.4, L("Stort øje med orange ring", "Large eye with an orange ring") }, { 0.08, 0.4, L("Lyseblå hale som en vifte", "Light blue tail like a fan") } } } end,
}

-- The texts use the English names of fish and zones. Another client has names of its own, and those are the ones you see elsewhere.
local names
local function Local(text)
    if ns.ClientLang() == "en" then return text end
    if not names then
        names = {}
        local function Name(name, get) names[#names + 1] = { (name:gsub("%p", "%%%0")), get } end
        for id in pairs(B.facts) do local id = id; if ns.species[id] then Name(B.english[id], function() return ns.species[id].name end) end end
        for _, list in ipairs({ ns.PLACES, ns.NEW_PLACES }) do
            for _, p in ipairs(list) do local name = p[2]; Name(name, function() return ns.ZoneLabel(name) end) end
        end
        table.sort(names, function(a, b) if #a[1] ~= #b[1] then return #a[1] > #b[1] end return a[1] < b[1] end) -- Greater Sagefish before Sagefish
    end
    for i, n in ipairs(names) do text = text:gsub(n[1], "\1" .. i .. "\2") end
    return (text:gsub("\1(%d+)\2", function(i) return names[tonumber(i)][2]() end))
end
B.Local = Local
B.english = {}
for id in pairs(B.facts) do if ns.species[id] then B.english[id] = ns.species[id].name end end

function B.Page(id)
    if not PAGES[id] then return end
    local page = PAGES[id]()
    for _, key in ipairs({ "home", "way", "use", "odd" }) do if page[key] then page[key] = Local(page[key]) end end
    page.like[2] = Local(page.like[2])
    return page
end
