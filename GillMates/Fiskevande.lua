-- Fishing references for WoW Forever 1.60.1. See FOREVER-FISHING-WATERS.md for sources and coverage.
-- Named waters have their own reference catches. A blank name indicates a regional table.
-- Access coordinates do not imply a catch table where one has not been documented.
local _, ns = ...
local catalogue = {
    ["Alcaz Prison"] = {
        { name = "", evidence = "lead" },
    },
    ["Alterac Mountains"] = {
        { name = "", evidence = "regional", fish = { 8365, 6308, 21153 } },
        { name = "Lordamere Lake", fish = { 6291, 6289 } },
        { name = "Misty Shore", fish = { 8365, 6291, 6308, 6289 } },
        access = {
            { "Lordamere Lake — Alterac shore", "21.83, 45.63" },
            { "Alterac Mountains", "23.28, 82.99" },
            { "Alterac Mountains", "88.31, 47.41" },
            { "Alterac Mountains", "90.40, 45.71" },
            { "Alterac Mountains", "17.14, 52.69" },
        },
    },
    ["Alterac Valley"] = {
        { name = "", evidence = "observed", fish = { 13757, 13758, 13759, 13889, 13890 } },
    },
    ["Arathi Basin"] = {
        { name = "", evidence = "observed", fish = { 6308, 6310, 6311 } },
    },
    ["Arathi Highlands"] = {
        { name = "Thandol Span", fish = { 8365, 6308 }, coords = "45.90, 84.10" },
        { name = "Faldir's Cove", fish = { 6362, 4603, 6359, 6358 }, coords = "26.60, 81.30" },
        { name = "The Drowned Reef", fish = { 6362, 4603, 6359, 6358 }, coords = "18.10, 85.40" },
        access = {
            { "Arathi Highlands", "23.75, 52.39" },
            { "Arathi Highlands", "25.65, 49.28" },
            { "Arathi Highlands", "24.71, 53.93" },
            { "Arathi Highlands", "29.37, 53.64" },
            { "Arathi Highlands", "43.71, 72.15" },
            { "Arathi Highlands", "43.80, 84.59" },
        },
    },
    ["Ashenvale"] = {
        { name = "", evidence = "regional", fish = { 21071 } },
        { name = "Ashenvale pond", fish = { 6308, 6289 }, coords = "35.90, 60.50" },
        { name = "The Zoram Strand", fish = { 6361, 6358, 6359, 6360 }, coords = "13.00, 21.40" },
        { name = "Falfarren River", fish = { 6308, 6289 }, coords = "67.30, 63.90" },
        { name = "Fallen Sky Lake", fish = { 6308, 6289 }, coords = "67.20, 82.00 · 65.96, 79.79" },
        { name = "Iris Lake", fish = { 6308, 6289 }, coords = "45.90, 46.30 · 45.33, 46.62" },
        { name = "Lake Falathim", fish = { 6289, 6308 }, coords = "20.40, 41.40 · 20.96, 42.55" },
        { name = "Mystral Lake", fish = { 6308, 6289 }, coords = "50.40, 72.80 · 48.91, 68.23" },
        { name = "Southfury River", fish = { 6308, 6289 }, coords = "94.50, 51.80" },
        access = {
            { "Astranaar water", "35.98, 53.25" },
            { "Ashenvale", "36.65, 61.09" },
        },
    },
    ["Azshara"] = {
        { name = "", evidence = "regional", fish = { 13758, 13759, 13760, 6358, 8365, 13756, 13755, 13757 } },
        { name = "Hetaera's Clutch", fish = { 13888, 13756, 13422, 13755, 13893, 4603 } },
        { name = "Bay of Storms", fish = { 13888, 13756, 13422, 13755, 13893, 4603 }, coords = "58.80, 50.80" },
        { name = "Scalebeard's Cave", fish = { 13888, 13756, 13422, 13755, 13893, 4603 } },
        { name = "Temple of Arkkoran", fish = { 4603, 13754, 13756, 13422, 6359, 6362 } },
        { name = "Tower of Eldara", fish = { 4603, 13754, 13756, 13422, 6359, 6362 } },
        { name = "Jagged Reef", fish = { 4603, 13754, 13756, 13422, 6359, 6362 }, coords = "52.60, 11.60" },
        { name = "Southridge Beach", fish = { 4603, 13754, 13756, 13422, 6359, 6362 }, coords = "51.60, 67.90" },
        { name = "The Ruined Reaches", fish = { 4603, 13754, 13756, 13422, 6359, 6362 } },
        { name = "The Shattered Strand", fish = { 4603, 13754, 13756, 13422, 6359, 6362, 13755 }, coords = "46.60, 40.40" },
        { name = "Lake Mennar", fish = { 13758, 13760, 8365, 13759, 13757 }, coords = "41.50, 80.00" },
        { name = "Southfury River", fish = { 13758, 13760, 13759, 8365, 13757, 6308, 6289 }, coords = "11.50, 73.50" },
    },
    ["Badlands"] = {
    },
    ["Blackfathom Deeps"] = {
        { name = "", evidence = "observed", fish = { 6289, 6308 } },
    },
    ["Blackmaw Hold"] = {
        { name = "", evidence = "observed", fish = { 13889 } },
    },
    ["Blasted Lands"] = {
    },
    ["Burning Steppes"] = {
        { name = "", evidence = "regional", fish = { 13889, 13759, 13890, 13760, 13757, 13758 } },
    },
    ["City of Dalaran"] = {
        { name = "The Eventide", evidence = "observed", fish = { 6289, 6308 }, aliases = { "The Eventide Fountain", "Eventide Fountain" }, coords = "14.00, 71.00" },
        { name = "The Violet Hold", evidence = "observed", fish = { 6308, 8365 }, coords = "15.70, 74.00" },
        { name = "The Underbelly", evidence = "observed", fish = { 6308, 8365 }, aliases = { "The Sewers", "Sewers" }, coords = "15.15, 65.00" },
    },
    ["Darkshore"] = {
        { name = "", evidence = "regional", fish = { 6361, 12238, 6303, 6358 } },
        { name = "Ruins of Mathystra", fish = { 6289, 6308, 12238, 6291 }, coords = "58.60, 11.30" },
        { name = "Cliffspring Falls", fish = { 6289, 12238, 6291, 6308 }, coords = "54.80, 33.20" },
        { name = "Grove of the Ancients", fish = { 6289, 12238, 6291, 6308 }, coords = "42.40, 74.40" },
        { name = "Wildbend River", fish = { 6289, 12238, 6291, 6308 }, coords = "41.10, 73.70" },
        { name = "Cliffspring River", fish = { 6289, 12238, 6291, 6308 }, coords = "53.00, 32.30" },
        { name = "Twilight Vale", fish = { 6289, 12238, 6291, 6308 }, coords = "42.10, 74.50" },
        access = {
            { "Auberdine coast", "36.13, 44.61" },
            { "Southern inland water", "40.60, 74.00" },
        },
    },
    ["Darkspear Islands"] = {
        { name = "", evidence = "lead" },
    },
    ["Darnassus"] = {
        { name = "Darnassus", evidence = "regional", fish = { 6289, 6308, 6291 } },
        { name = "The Temple Gardens waters", fish = { 6289, 6308, 6291 }, coords = "39.40, 51.80" },
    },
    ["Deadwind Pass"] = {
        { name = "", evidence = "regional", fish = { 13757 } },
        { name = "Deadwind Ravine waters", fish = { 13889, 13759, 13890, 13757, 13760, 13758 }, coords = "45.80, 47.00" },
        access = {
            { "Deadwind Pass", "41.84, 30.24" },
            { "Deadwind Pass", "42.72, 28.73" },
        },
    },
    ["Desolace"] = {
        { name = "", evidence = "regional", fish = { 8365, 6308 } },
        { name = "Sar'theris Strand", fish = { 6362, 4603, 6359 }, coords = "32.30, 32.30" },
        { name = "The Veiled Sea", fish = { 6362, 4603, 6359, 6358 }, coords = "18.90, 15.60" },
        { name = "Ranazjar Isle", fish = { 6362, 4603, 6359, 6358 } },
        { name = "Shadowprey Village", fish = { 6362, 4603, 6359, 6358 } },
        { name = "Ethel Rethor", fish = { 6362, 8365, 4603, 6359, 6358 }, coords = "35.80, 30.30" },
        access = {
            { "Desolace", "59.07, 82.33" },
            { "Desolace", "58.00, 17.84" },
        },
    },
    ["Dun Morogh"] = {
        { name = "", evidence = "regional", fish = { 6291, 6289 } },
        { name = "Iceflow Lake", fish = { 6291, 6289 }, coords = "35.59, 40.42" },
        { name = "Helm's Bed Lake", fish = { 6291, 6289 }, coords = "75.92, 53.26" },
    },
    ["Durotar"] = {
        { name = "Durotar", evidence = "regional", fish = { 6303 } },
        { name = "Darkspear Strand coast", fish = { 6303 }, coords = "60.20, 75.30" },
        { name = "Sen'jin Village", fish = { 6291, 6289 } },
        { name = "Southfury River", fish = { 6291, 6289 } },
        { name = "Tor'kren Farm", fish = { 6291, 6289 } },
        { name = "Valley pond", fish = { 6291, 6289 }, coords = "45.10, 67.20" },
    },
    ["Duskwood"] = {
        { name = "", evidence = "regional", fish = { 6308, 6289 } },
        { name = "Duskwood's water", fish = { 6308, 6289 }, coords = "5.40, 35.00" },
        access = {
            { "Duskwood", "93.26, 11.03" },
            { "Duskwood", "8.63, 62.28" },
            { "Duskwood", "94.95, 11.13" },
        },
    },
    ["Dustwallow Marsh"] = {
        { name = "", evidence = "regional", fish = { 8365, 6308 } },
        { name = "Theramore Isle", fish = { 6362, 4603, 6359, 6358 } },
        { name = "Dustwallow Bay", fish = { 6362, 4603, 6359, 6358 }, coords = "55.20, 16.20" },
        { name = "Tidefury Cove", fish = { 6362, 4603, 6359, 6358 }, coords = "49.40, 43.20" },
        { name = "Dreadmurk Shore", fish = { 6362, 4603, 6359, 6358 } },
        { name = "Alcaz Island", evidence = "reference", fish = { 6362, 4603, 6359, 6358, 6308, 8365 } },
        { name = "The Dragonmurk", fish = { 8365, 6308 }, coords = "36.70, 60.00" },
        access = {
            { "Theramore shore", "69.40, 53.50" },
            { "Dustwallow Marsh", "39.22, 44.15" },
            { "Dustwallow Marsh", "40.10, 36.51" },
            { "Dustwallow Marsh", "45.75, 25.86" },
            { "Dustwallow Marsh", "59.36, 36.42" },
        },
    },
    ["Eastern Plaguelands"] = {
        { name = "Eastern Plaguelands", evidence = "regional", fish = { 13889, 13759, 13890, 13760, 13757, 13758, 13888, 13422, 13755, 13893 } },
        { name = "Lake Mereldar", fish = { 13889, 13759, 13890, 13760, 13757, 13758 } },
        { name = "Blackwood Lake", fish = { 13889, 13760, 13757, 13890, 13759, 13758 } },
        { name = "Thondroril River", fish = { 13758, 13759, 13889 } },
    },
    ["Elwynn Forest"] = {
        { name = "", evidence = "regional", fish = { 6291, 6289 } },
        { name = "Crystal Lake", fish = { 6291, 6289 }, coords = "49.70, 64.00 · 47.68, 62.53" },
        { name = "Stone Cairn Lake", fish = { 6291, 6289 }, coords = "75.80, 45.80 · 70.75, 58.34" },
        { name = "Mirror Lake", evidence = "observed", coords = "31.08, 61.39" },
        access = {
            { "Elwynn Forest", "76.33, 70.11" },
            { "Elwynn Forest", "73.93, 73.22" },
            { "Elwynn Forest", "74.86, 71.11" },
        },
    },
    ["Excavation Site: Wetlands"] = {
        { name = "", evidence = "observed", fish = { 6289, 6308 } },
    },
    ["Felwood"] = {
        { name = "", evidence = "regional", fish = { 13758, 13759, 13760, 6358, 8365, 13757 } },
        { name = "Bloodvenom Falls", fish = { 13758, 13760, 13759, 8365, 13757 } },
    },
    ["Feralas"] = {
        { name = "", evidence = "regional", fish = { 8365, 6308 } },
        { name = "The Forgotten Coast", fish = { 4603, 13754, 6359, 6362, 13422, 13756, 13755 }, coords = "48.00, 47.10" },
        { name = "Feathermoon Stronghold", fish = { 13756, 13755 } },
        { name = "Sardor Isle", fish = { 13756, 13755 } },
        { name = "Isle of Dread", fish = { 13756, 13755 } },
        { name = "Ruins of Solarsal waters", fish = { 4603, 13754, 6359, 13422, 6362, 13756, 13755 }, coords = "28.60, 57.20" },
        { name = "Verdantis River", fish = { 13758, 13759, 13760, 8365, 13757 }, coords = "63.10, 52.10" },
        { name = "Jademir Lake", fish = { 13889, 13759, 13890, 13760, 13757, 13758 }, coords = "52.30, 7.50" },
        { name = "Wildwind Lake", fish = { 13758, 13760, 13759, 8365, 13757 }, coords = "75.00, 47.80 · 77.53, 43.85" },
        { name = "The Twin Colossals", fish = { 13758, 13760, 13759, 8365, 13757 }, coords = "49.00, 20.80" },
        access = {
            { "Feralas", "74.43, 35.53" },
            { "Feralas", "74.03, 37.02" },
        },
    },
    ["Hillsbrad Foothills"] = {
        { name = "", evidence = "regional", fish = { 21071, 6308, 6289 } },
        { name = "Southshore waters", fish = { 6361, 6358, 6359, 6360 }, coords = "55.10, 60.70" },
        { name = "Eastern Strand", fish = { 6361, 6358, 6359, 6360 }, coords = "62.20, 77.80" },
        { name = "Western Strand", fish = { 6361, 6358, 6359, 6360 }, coords = "26.60, 72.50" },
        access = {
            { "Hillsbrad", "56.92, 47.40" },
            { "Hillsbrad", "60.97, 33.37" },
            { "Hillsbrad", "43.03, 54.48" },
            { "Hillsbrad", "55.98, 50.54" },
            { "Hillsbrad", "62.84, 41.42" },
            { "Hillsbrad", "55.24, 56.59" },
            { "Hillsbrad", "62.37, 43.20" },
            { "Hillsbrad", "65.48, 38.59" },
            { "Hillsbrad", "67.48, 29.98" },
            { "Hillsbrad", "67.94, 35.64" },
            { "Hillsbrad", "68.02, 26.39" },
            { "Hillsbrad", "68.63, 18.08" },
            { "Hillsbrad", "69.05, 13.30" },
            { "Hillsbrad", "62.08, 31.73" },
            { "Hillsbrad", "60.74, 29.79" },
        },
    },
    ["Hyjal Summit"] = {
        { name = "", evidence = "observed", fish = { 13759, 13760, 13889 } },
    },
    ["Ironforge"] = {
        { name = "Forlorn Cavern pool", fish = { 6289, 6308, 6291 }, coords = "47.20, 19.50 · 46.74, 13.96" },
    },
    ["Krol'dok Stronghold"] = {
        { name = "", evidence = "lead" },
    },
    ["Loch Modan"] = {
        { name = "", evidence = "regional", fish = { 6317, 21071 } },
        { name = "The Loch", fish = { 6289, 6317, 6308, 6291 }, coords = "41.43, 38.79" },
        { name = "Stonewrought Dam", evidence = "reference" },
        access = {
            { "Loch Modan", "50.94, 20.04" },
            { "Loch Modan", "59.88, 41.37" },
            { "Loch Modan", "51.90, 67.93" },
        },
    },
    ["Maraudon"] = {
        { name = "", evidence = "observed", fish = { 8365, 13758, 13759, 13760 } },
    },
    ["Moonglade"] = {
        { name = "", evidence = "regional", fish = { 13758, 13759, 13760, 6358, 8365, 13757 } },
        { name = "Lake Elune'ara", fish = { 13758, 13760, 13759, 8365, 13757 }, coords = "47.30, 49.90 · 63.38, 61.07" },
    },
    ["Mount Hyjal"] = {
        { name = "Summit of Eternity", evidence = "observed", fish = { 13889, 13760, 13757, 13890, 13759, 13758 }, coords = "78.70, 47.20" },
        { name = "Cradle of Tranquility", evidence = "observed" },
        { name = "Felblood Scar", evidence = "reference", coords = "44.00, 83.00" },
    },
    ["Mulgore"] = {
        { name = "Thunder Bluff pool", fish = { 6289, 6308, 6291 }, coords = "38.70, 37.20" },
        { name = "Stonebull Lake", fish = { 6291, 6289 }, coords = "49.30, 59.20 · 43.94, 63.82" },
    },
    ["Orgrimmar"] = {
        { name = "Pool by Lumak", fish = { 6289, 6308, 6291 }, coords = "68.30, 30.30" },
        { name = "Valley of Honor", evidence = "reference", fish = { 6289, 6308, 6291 }, aliases = { "Pool by Lumak" } },
    },
    ["Redridge Mountains"] = {
        { name = "", evidence = "regional", fish = { 6308, 6289, 251524 } },
        { name = "Stonewatch Falls", evidence = "observed", fish = { 251524, 6308, 6289 } },
        { name = "Lake Everstill", fish = { 6308, 6289 }, coords = "22.90, 52.96" },
        access = {
            { "Redridge Mountains", "22.98, 58.44" },
            { "Redridge Mountains", "59.55, 65.84" },
            { "Redridge Mountains", "62.74, 72.39" },
        },
    },
    ["Riverglades"] = {
        { name = "Bristle Hills", evidence = "observed", fish = { 13758, 13759, 8365, 6358 }, coords = "33.17, 50.14" },
        { name = "Powderfuse Port", evidence = "observed", fish = { 13759, 13760, 13881 }, aliases = { "Powderfuse Port Pier" } },
        { name = "Farholde Keep", evidence = "observed", fish = { 21153, 13881 } },
        { name = "Pond northwest of Farholde Keep", evidence = "observed", fish = { 13881 } },
        { name = "Waters south of Farholde Keep", evidence = "observed", fish = { 13881 } },
        { name = "Windstead", evidence = "observed", fish = { 21153 }, aliases = { "Windstead Lake" } },
        { name = "Eastwind Shore", evidence = "observed", fish = { 13422, 6359, 6358, 6362 } },
        access = {
            { "Riverglades", "48.94, 54.05" },
            { "Riverglades", "49.24, 78.02" },
            { "Riverglades", "49.94, 93.22" },
            { "Riverglades", "54.47, 91.28" },
            { "Riverglades", "55.62, 80.87" },
            { "Riverglades", "56.54, 85.41" },
            { "Riverglades", "61.03, 78.78" },
            { "Riverglades", "56.66, 42.93" },
            { "Riverglades", "46.93, 68.34" },
            { "Riverglades", "59.74, 30.24" },
        },
    },
    ["Scarlet Monastery"] = {
        { name = "", evidence = "observed", fish = { 6308, 8365 } },
    },
    ["Scholomance"] = {
        { name = "", evidence = "observed", fish = { 13889 } },
    },
    ["Searing Gorge"] = {
    },
    ["Shaper's Terrace"] = {
        { name = "", evidence = "lead" },
    },
    ["Shen'dralas"] = {
        { name = "Outcast Hideaway", evidence = "reference", fish = { 8365, 6308 }, coords = "34.60, 67.00" },
    },
    ["Silithus"] = {
        { name = "Silithus", evidence = "regional", fish = { 13889, 13759, 13890, 13760, 13757, 13758 } },
        { name = "Hive'Regal waters", fish = { 13889, 13759, 13890, 13760, 13757, 13758 }, coords = "59.00, 84.30" },
    },
    ["Silverpine Forest"] = {
        { name = "", evidence = "regional", fish = { 6289, 21071, 6299 } },
        { name = "The Skittering Dark", fish = { 6361, 6303, 6358 } },
        { name = "North Tide's Run", fish = { 6361, 6303, 6358 } },
        { name = "South Tide's Run", fish = { 6361, 6303, 6358 } },
        { name = "The Great Sea", fish = { 6361, 6303, 6358 } },
        { name = "Lordamere Lake", fish = { 6289, 6291, 6308, 6303 } },
        access = {
            { "Lordamere Lake — Silverpine shore", "59.86, 34.26" },
            { "Silverpine", "69.00, 43.61" },
            { "Silverpine", "60.12, 36.93" },
            { "Silverpine", "68.79, 45.27" },
            { "Silverpine", "47.65, 26.58" },
        },
    },
    ["Stonetalon Mountains"] = {
        { name = "", evidence = "regional", fish = { 6308, 6289, 21071, 6458 } },
        { name = "Cragpool Lake", fish = { 6289, 6308, 6291 }, coords = "64.38, 43.68" },
        { name = "Blackwolf River", fish = { 6289, 6308, 6291 } },
        { name = "Mirkfallon Lake", fish = { 6308, 6289 }, coords = "46.75, 41.98" },
    },
    ["Stormwind City"] = {
        { name = "", evidence = "regional", fish = { 6289, 6308, 6291 } },
        { name = "Valley of Heroes waters", fish = { 6289, 6308, 6291 }, coords = "71.00, 85.20 · 76.12, 83.95" },
        { name = "The Canals", evidence = "observed", fish = { 6291, 6289, 6308 }, aliases = { "Trade District" }, coords = "56.05, 70.13" },
        { name = "Stormwind Harbor", evidence = "reference", aliases = { "Stormwind Harbour" }, coords = "26.14, 47.26" },
    },
    ["Stranglethorn Vale"] = {
        { name = "", evidence = "regional", fish = { 8365, 6308, 21153 } },
        { name = "Jaguero Isle waters", fish = { 4603, 6362, 6359, 13754, 13422, 13756, 13755 }, coords = "36.20, 82.00" },
        { name = "The Savage Coast", fish = { 6362, 4603, 6359, 6308, 8365 }, coords = "17.80, 23.10" },
        { name = "Southern Savage Coast", fish = { 6362, 4603, 6359, 6308, 8365 }, coords = "23.00, 57.50" },
        { name = "Booty Bay waters", fish = { 6362, 4603, 6359, 6358 }, coords = "24.40, 72.90" },
        { name = "Wild Shore", fish = { 6362, 4603, 6359, 6358 }, coords = "32.70, 79.50" },
        { name = "The Vile Reef", fish = { 6362, 4603, 6359, 6358 }, coords = "24.30, 27.60" },
        { name = "Grom'gol Base Camp", fish = { 6362, 4603, 6359, 6358 } },
        { name = "Zuuldaia Ruins", fish = { 6362, 4603, 6359, 6358 } },
        { name = "Lake Nazferiti", fish = { 8365, 6308 }, coords = "40.00, 18.60 · 40.87, 14.62" },
        access = {
            { "The Crystal Shore", "42.40, 66.90" },
            { "Stranglethorn", "30.55, 6.35" },
            { "Stranglethorn", "40.64, 13.51" },
            { "Stranglethorn", "39.71, 26.74" },
        },
    },
    ["Stratholme"] = {
        { name = "", evidence = "reference", fish = { 13757, 13759, 13889, 13890 } },
    },
    ["Swamp of Sorrows"] = {
        { name = "", evidence = "regional", fish = { 8365, 6308 } },
        { name = "Misty Reed Strand", fish = { 6362, 4603, 6359 } },
        { name = "Stagalbog", fish = { 6362, 4603, 6359, 6358 } },
        { name = "The Forbidding Sea", fish = { 6362, 4603, 6359, 6358 } },
        { name = "Pool of Tears", fish = { 8365, 6308 } },
    },
    ["Tanaris"] = {
        { name = "Tanaris", evidence = "regional", fish = { 4603, 13754, 13756, 13422, 6359, 6362, 13755 }, coords = "67.30, 18.50" },
        { name = "Land's End Beach", fish = { 4603, 13754, 13756, 13422, 6359, 6362, 13755 } },
        { name = "Lost Rigger Cove", fish = { 4603, 6362, 13754, 13422, 6359, 13756, 13755 } },
        { name = "Wavestrider Beach", fish = { 4603, 13754, 6359, 13422, 6362, 13756, 13755 } },
        { name = "Steamwheedle Port", evidence = "observed", coords = "67.81, 26.97" },
    },
    ["Teldrassil"] = {
        { name = "", evidence = "regional", fish = { 6291, 6289 } },
        { name = "Rut'theran Village", fish = { 6303 }, coords = "54.80, 93.00" },
        { name = "Lake Al'Ameth", fish = { 6291, 6289 }, coords = "53.80, 69.60 · 57.89, 69.53" },
        { name = "Pools of Arlithrien", fish = { 6291, 6289 }, coords = "39.90, 63.10" },
        { name = "Wellspring Lake", fish = { 6291, 6289 }, coords = "43.20, 31.70 · 42.86, 41.37" },
    },
    ["Temple of Atal'Hakkar"] = {
        { name = "", evidence = "lead" },
    },
    ["The Barrens"] = {
        { name = "", evidence = "regional", fish = { 6458 } },
        { name = "Ratchet coast", fish = { 6361, 6303, 6358 } },
        { name = "The Merchant Coast", fish = { 6361, 6303, 6358 } },
        { name = "The Sludge Fen", fish = { 6289, 6308, 6291 } },
        { name = "The Forgotten Pools", fish = { 6289, 6522, 6308, 6291 } },
        { name = "Lushwater Oasis", fish = { 6289, 6522, 6308, 6291 }, coords = "46.10, 36.84" },
        { name = "The Stagnant Oasis", fish = { 6289, 6522, 6308, 6291 }, coords = "55.62, 41.89" },
        { name = "Dreadmist Peak", fish = { 6289, 6308, 6291 } },
        { name = "Southfury River", fish = { 6289, 6308, 6291 } },
        { name = "Southern Barrens", fish = { 6289, 6308, 6291 } },
        { name = "Blackthorn Ridge", fish = { 6289, 6308, 6291 } },
    },
    ["The Barrow Deeps"] = {
        { name = "", evidence = "observed", fish = { 13889 } },
    },
    ["The Deadmines"] = {
        { name = "Ironclad Cove", evidence = "observed", fish = { 6289, 6308 } },
        { name = "", evidence = "observed", fish = { 6291, 6308 } },
    },
    ["The Drowned City"] = {
        { name = "", evidence = "observed", fish = { 4603, 6308, 6309, 6358, 6359, 6362 } },
    },
    ["The Hall of Thanes"] = {
        { name = "", evidence = "observed", fish = { 6308 } },
    },
    ["The Hinterlands"] = {
        { name = "", evidence = "regional", fish = { 13758, 13759, 13760, 6358, 8365, 13757 } },
        { name = "The Overlook Cliffs waters", fish = { 4603, 6359, 13754, 6362, 13422, 13756, 13755 }, coords = "81.00, 59.60" },
        { name = "Revantusk Village waters", fish = { 13758, 4603, 13759, 13760, 6358, 8365, 13756, 13755, 13757 }, coords = "81.70, 81.90" },
        { name = "Valorwind Lake", fish = { 13758, 13760, 13759, 8365, 13757 }, coords = "40.10, 58.80" },
    },
    ["The Ruins of Lordaeron"] = {
        { name = "", evidence = "lead" },
    },
    ["Thousand Needles"] = {
        { name = "Thousand Needles", evidence = "regional", fish = { 8365, 6308 } },
        { name = "The Shimmering Flats", fish = { 8365, 6308 }, coords = "79.00, 63.20" },
        { name = "Darkcloud Pinnacle", fish = { 8365, 6308 }, coords = "34.90, 35.10" },
    },
    ["Thunder Bluff"] = {
        { name = "Thunder Bluff pool", fish = { 6289, 6308, 6291 }, coords = "40.30, 58.80" },
        access = {
            { "Thunder Bluff", "41.66, 57.87" },
        },
    },
    ["Tirisfal Glades"] = {
        { name = "", evidence = "regional", fish = { 6289, 6299 } },
        { name = "The North Coast", fish = { 6303 } },
        { name = "Whispering Shore", fish = { 6303 } },
        { name = "Brightwater Lake", fish = { 6291, 6289 }, coords = "68.80, 37.70 · 68.59, 53.07" },
        { name = "Stillwater Pond", fish = { 6291, 6289 }, coords = "48.70, 51.70 · 50.24, 52.70" },
    },
    ["Un'Goro Crater"] = {
        { name = "", evidence = "regional", fish = { 13758, 13759, 13760, 6358, 8365, 13757 } },
        { name = "Golakka Hot Springs", fish = { 13758, 13759, 13760, 8365, 13757 }, coords = "30.20, 48.30" },
    },
    ["Undercity"] = {
        { name = "", evidence = "regional", fish = { 6289, 6308, 6299, 6291 } },
        { name = "Magic Quarter", evidence = "reference" },
    },
    ["Wailing Caverns"] = {
        { name = "", evidence = "reference", fish = { 6289, 6311, 6308, 6522 } },
    },
    ["Warsong Gulch"] = {
        { name = "", evidence = "lead" },
    },
    ["Western Plaguelands"] = {
        { name = "", evidence = "regional", fish = { 13758, 13759, 13760, 6358, 8365, 13757 } },
        { name = "Darrowmere Lake", fish = { 13758, 13760, 13759, 8365, 13757 }, coords = "60.00, 68.30 · 60.14, 84.20" },
        { name = "Thondroril River", fish = { 13758, 13759, 13760, 8365, 13757 }, coords = "65.70, 28.00" },
    },
    ["Westfall"] = {
        { name = "", evidence = "regional", fish = { 6289, 6308, 6291 } },
        { name = "Longshore", fish = { 6361, 6303, 6358 }, coords = "36.20, 90.20" },
        { name = "Westfall Lighthouse", fish = { 6361, 6303, 6358 }, coords = "30.30, 84.70" },
        { name = "Stendel's Pond", fish = { 6289, 6308, 6291 }, coords = "46.70, 58.70 · 45.98, 57.77" },
        access = {
            { "Westfall", "67.83, 61.88" },
        },
    },
    ["Wetlands"] = {
        { name = "", evidence = "regional", fish = { 6308, 6289 } },
        { name = "Menethil Harbor waters", fish = { 6361, 6358, 6359, 6360 } },
        { name = "Baradin Bay", fish = { 6361, 6358, 6359, 6360 } },
        { name = "Menethil Bay", fish = { 6361, 6358, 6359, 6360 } },
        { name = "Deepwater Tavern", fish = { 6361, 6358, 6359, 6360 } },
        { name = "The Lost Fleet", fish = { 6361, 6308, 6358, 6359, 6360 } },
        { name = "Black Channel Marsh" },
        access = {
            { "Wetlands", "11.55, 51.45" },
            { "Wetlands", "15.44, 46.00" },
            { "Wetlands", "30.18, 41.58" },
            { "Wetlands", "34.10, 37.99" },
            { "Wetlands", "54.37, 45.83" },
            { "Wetlands", "60.50, 70.36" },
            { "Wetlands", "61.48, 67.80" },
        },
    },
    ["Winterspring"] = {
        { name = "", evidence = "regional", fish = { 13889, 13759, 13890, 13760, 13757, 13758 } },
        { name = "Frostfire Hot Springs", fish = { 13889, 13760, 13890, 13759, 13757, 13758 } },
    },
    ["Zephras Isle"] = {
        { name = "Windsong Lake", evidence = "observed", fish = { 6291, 6289 }, coords = "51.40, 50.50" },
        { name = "Gustberry Lowlands", evidence = "observed", fish = { 6291, 6289 }, coords = "54.40, 77.30" },
        { name = "Valanaar", evidence = "observed", fish = { 6291, 6289 }, coords = "63.20, 75.70" },
    },
    ["Zul'Farrak"] = {
        { name = "", evidence = "observed", fish = { 8365, 13758, 13759 } },
    },
    ["Zul'Gurub"] = {
        { name = "Muddy Churning Waters", evidence = "reference", fish = { 19975 }, aliases = { "Pagle's Point" } },
        { name = "", evidence = "reference", fish = { 8365 } },
    },
}
ns.fishingWaters = catalogue

local function Key(name)
    return name:lower():gsub("’", "'"):gsub("^the ", ""):gsub(" waters?$", "")
end

local zones = { dalaran = "City of Dalaran", ["dalaran in alterac"] = "City of Dalaran" }
local lookup = {}
for name, sites in pairs(catalogue) do
    zones[Key(name)] = name
    local names = {}
    for _, site in ipairs(sites) do
        names[Key(site.name)] = site
        for _, alias in ipairs(site.aliases or {}) do
            names[Key(alias)] = site
        end
    end
    lookup[name] = names
end

function catalogue.Zone(name)
    return zones[Key(name)] or name
end

function catalogue.Site(zone, name)
    local sites = lookup[zone]
    return sites and sites[Key(name)]
end

function catalogue.Record(state, zone, label, name, fish, count)
    zone = catalogue.Zone(zone)
    local site = catalogue.Site(zone, name) or catalogue.Site(zone, label)
    local key = site and site.name or Key(name)
    local ledger = state.waterCatches or {}
    local places = ledger[zone] or {}
    local entry = places[key] or { name = label, fish = {}, total = 0 }
    entry.fish[fish] = (entry.fish[fish] or 0) + count
    entry.total = entry.total + count
    places[key], ledger[zone], state.waterCatches = entry, places, ledger
end
