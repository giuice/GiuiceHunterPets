-- Hunter pet family data, keyed by creature family ID (the first value of each Data.lua record's family field).
-- Copied from scrapper/families_data.lua: { exotic = 0|1, diet = "English, comma, list", pet_type (legacy, not shown),
-- abilities = { { name = "slug", spell_id = N }, ... } }. Read by the world-map pin tooltip.
local addonName, addonTable = ...

if UnitClass and select(3, UnitClass("player")) ~= 3 then
    return
end

local GHP = addonTable or _G.GHP or {}
_G.GHP = GHP

GHP.FAMILY_DATA = {
    [46] = {
        exotic = 1,
        diet = "Meat, Fish",
        pet_type = "Tenacity",
        abilities = {
            { name = "claw", spell_id = 16827 },
            { name = "spirit-mend", spell_id = 90361 },
            { name = "spirit-pulse", spell_id = 344351 },
            { name = "spirit-walk", spell_id = 90328 },
        },
    },
    [43] = {
        exotic = 1,
        diet = "Cheese, Bread, Fungus, Fruit",
        pet_type = "Ferocity",
        abilities = {
            { name = "smack", spell_id = 49966 },
            { name = "blood-of-the-rhino", spell_id = 280069 },
            { name = "thick-hide", spell_id = 160057 },
        },
    },
    [45] = {
        exotic = 1,
        diet = "Meat",
        pet_type = "Ferocity",
        abilities = {
            { name = "bite", spell_id = 17253 },
            { name = "molten-hide", spell_id = 159788 },
            { name = "obsidian-skin", spell_id = 263867 },
        },
    },
    [128] = {
        exotic = 1,
        diet = "Meat, Fish, Raw Meat, Raw Fish",
        pet_type = "Tenacity",
        abilities = {
            { name = "bite", spell_id = 17253 },
            { name = "eternal-guardian", spell_id = 267922 },
            { name = "stone-armor", spell_id = 160049 },
        },
    },
    [39] = {
        exotic = 1,
        diet = "Meat",
        pet_type = "Ferocity",
        abilities = {
            { name = "bite", spell_id = 17253 },
            { name = "feast", spell_id = 159953 },
            { name = "monstrous-bite", spell_id = 54680 },
        },
    },
    [1] = {
        exotic = 0,
        diet = "Meat",
        pet_type = "Ferocity",
        abilities = {
            { name = "bite", spell_id = 17253 },
            { name = "furious-bite", spell_id = 263840 },
        },
    },
    [41] = {
        exotic = 1,
        diet = "Meat, Fungus",
        pet_type = "Cunning",
        abilities = {
            { name = "claw", spell_id = 16827 },
            { name = "dune-strider", spell_id = 280151 },
            { name = "tendon-rip", spell_id = 160065 },
        },
    },
    [11] = {
        exotic = 0,
        diet = "Meat",
        pet_type = "Cunning",
        abilities = {
            { name = "claw", spell_id = 16827 },
            { name = "savage-rend", spell_id = 263854 },
        },
    },
    [303] = {
        exotic = 0,
        diet = "Meat, Fish, Raw Meat, Raw Fish",
        pet_type = "Ferocity",
        abilities = {
            { name = "claw", spell_id = 16827 },
            { name = "shimmering-scales", spell_id = 392622 },
        },
    },
    [2] = {
        exotic = 0,
        diet = "Meat, Fish",
        pet_type = "Ferocity",
        abilities = {
            { name = "claw", spell_id = 16827 },
            { name = "catlike-reflexes", spell_id = 263892 },
            { name = "prowl", spell_id = 24450 },
        },
    },
    [4] = {
        exotic = 0,
        diet = "Meat, Fish, Cheese, Bread, Fungus, Fruit",
        pet_type = "Tenacity",
        abilities = {
            { name = "claw", spell_id = 16827 },
            { name = "rest", spell_id = 94019 },
            { name = "thick-fur", spell_id = 263934 },
        },
    },
    [156] = {
        exotic = 0,
        diet = "Cheese, Bread, Fungus, Fruit",
        pet_type = "Ferocity",
        abilities = {
            { name = "smack", spell_id = 49966 },
            { name = "scale-shield", spell_id = 263865 },
        },
    },
    [31] = {
        exotic = 0,
        diet = "Meat",
        pet_type = "Ferocity",
        abilities = {
            { name = "bite", spell_id = 17253 },
            { name = "ravage", spell_id = 263857 },
        },
    },
    [160] = {
        exotic = 0,
        diet = "Meat, Fish, Cheese, Bread, Fungus, Fruit, Raw Meat, Raw Fish",
        pet_type = "Tenacity",
        abilities = {
            { name = "bite", spell_id = 17253 },
            { name = "updraft", spell_id = 160007 },
            { name = "feather-flurry", spell_id = 263916 },
        },
    },
    [38] = {
        exotic = 1,
        diet = "Meat",
        pet_type = "Ferocity",
        abilities = {
            { name = "bite", spell_id = 17253 },
            { name = "frost-breath", spell_id = 54644 },
            { name = "froststorm-breath", spell_id = 92380 },
        },
    },
    [296] = {
        exotic = 0,
        diet = "Meat, Fish, Raw Meat, Raw Fish",
        pet_type = "Tenacity",
        abilities = {
            { name = "bite", spell_id = 17253 },
            { name = "blood-bolt", spell_id = 288962 },
        },
    },
    [138] = {
        exotic = 0,
        diet = "Fungus, Fruit",
        pet_type = "Tenacity",
        abilities = {
            { name = "bite", spell_id = 17253 },
            { name = "gore", spell_id = 263861 },
        },
    },
    [68] = {
        exotic = 0,
        diet = "Meat, Fish, Raw Meat, Raw Fish",
        pet_type = "Tenacity",
        abilities = {
            { name = "bite", spell_id = 17253 },
            { name = "acid-bite", spell_id = 263863 },
        },
    },
    [292] = {
        exotic = 1,
        diet = "Meat, Raw Meat",
        pet_type = "Tenacity",
        abilities = {
            { name = "bite", spell_id = 17253 },
            { name = "bulwark", spell_id = 279410 },
            { name = "calcified-carapace", spell_id = 279254 },
        },
    },
    [127] = {
        exotic = 0,
        diet = "Fungus",
        pet_type = "Cunning",
        abilities = {
            { name = "claw", spell_id = 16827 },
            { name = "gnaw", spell_id = 263856 },
            { name = "rest", spell_id = 126364 },
        },
    },
    [150] = {
        exotic = 0,
        diet = "Bread, Fungus, Fruit",
        pet_type = "Tenacity",
        abilities = {
            { name = "bite", spell_id = 17253 },
            { name = "gruesome-bite", spell_id = 160018 },
        },
    },
    [7] = {
        exotic = 0,
        diet = "Meat, Fish",
        pet_type = "Ferocity",
        abilities = {
            { name = "bite", spell_id = 17253 },
            { name = "bloody-screech", spell_id = 24423 },
        },
    },
    [154] = {
        exotic = 0,
        diet = "",
        pet_type = "Cunning",
        abilities = {
            { name = "bite", spell_id = 17253 },
            { name = "defense-matrix", spell_id = 263868 },
        },
    },
    [26] = {
        exotic = 0,
        diet = "Meat, Fish",
        pet_type = "Cunning",
        abilities = {
            { name = "claw", spell_id = 16827 },
            { name = "talon-rend", spell_id = 263852 },
            { name = "trick", spell_id = 94022 },
        },
    },
    [44] = {
        exotic = 0,
        diet = "Cheese, Bread, Fungus, Fruit",
        pet_type = "Ferocity",
        abilities = {
            { name = "smack", spell_id = 49966 },
            { name = "toxic-sting", spell_id = 263858 },
        },
    },
    [25] = {
        exotic = 0,
        diet = "Meat",
        pet_type = "Cunning",
        abilities = {
            { name = "bite", spell_id = 17253 },
            { name = "infected-bite", spell_id = 263853 },
        },
    },
    [288] = {
        exotic = 0,
        diet = "Meat, Fish, Fungus, Fruit, Raw Meat, Raw Fish",
        pet_type = "Tenacity",
        abilities = {
            { name = "bite", spell_id = 17253 },
            { name = "grievous-bite", spell_id = 279362 },
        },
    },
    [9] = {
        exotic = 0,
        diet = "Bread, Fungus, Fruit",
        pet_type = "Ferocity",
        abilities = {
            { name = "smack", spell_id = 49966 },
            { name = "silverback", spell_id = 263939 },
        },
    },
    [126] = {
        exotic = 1,
        diet = "Fungus, Fruit",
        pet_type = "Cunning",
        abilities = {
            { name = "bite", spell_id = 17253 },
            { name = "soothing-waters", spell_id = 344346 },
            { name = "surface-trot", spell_id = 126311 },
        },
    },
    [27] = {
        exotic = 0,
        diet = "Fish, Cheese, Bread",
        pet_type = "Ferocity",
        abilities = {
            { name = "bite", spell_id = 17253 },
            { name = "winged-agility", spell_id = 264360 },
        },
    },
    [52] = {
        exotic = 0,
        diet = "Meat, Fish, Cheese, Bread, Fungus, Fruit",
        pet_type = "Cunning",
        abilities = {
            { name = "bite", spell_id = 17253 },
            { name = "lock-jaw", spell_id = 263423 },
        },
    },
    [3] = {
        exotic = 0,
        diet = "Meat",
        pet_type = "Ferocity",
        abilities = {
            { name = "bite", spell_id = 17253 },
            { name = "web-spray", spell_id = 160067 },
        },
    },
    [42] = {
        exotic = 1,
        diet = "Cheese, Bread, Fungus",
        pet_type = "Tenacity",
        abilities = {
            { name = "bite", spell_id = 17253 },
            { name = "acid-spit", spell_id = 263446 },
            { name = "burrow-attack", spell_id = 93433 },
        },
    },
    [21] = {
        exotic = 0,
        diet = "Fish, Bread, Fungus, Fruit",
        pet_type = "Tenacity",
        abilities = {
            { name = "bite", spell_id = 17253 },
            { name = "shell-shield", spell_id = 26064 },
        },
    },
    [55] = {
        exotic = 1,
        diet = "Meat, Fish, Raw Meat, Raw Fish",
        pet_type = "Cunning",
        abilities = {
            { name = "bite", spell_id = 17253 },
            { name = "shimmering-shale", spell_id = 279259 },
            { name = "solid-shell", spell_id = 160063 },
        },
    },
    [35] = {
        exotic = 0,
        diet = "Meat",
        pet_type = "Cunning",
        abilities = {
            { name = "bite", spell_id = 17253 },
            { name = "serpents-swiftness", spell_id = 263904 },
        },
    },
    [30] = {
        exotic = 0,
        diet = "Meat, Fish, Fruit",
        pet_type = "Tenacity",
        abilities = {
            { name = "bite", spell_id = 17253 },
            { name = "dragons-guile", spell_id = 263887 },
        },
    },
    [32] = {
        exotic = 0,
        diet = "Fish, Fruit",
        pet_type = "Cunning",
        abilities = {
            { name = "bite", spell_id = 17253 },
            { name = "warp-time", spell_id = 35346 },
        },
    },
    [299] = {
        exotic = 0,
        diet = "Fungus, Fruit",
        pet_type = "Ferocity",
        abilities = {
            { name = "smack", spell_id = 49966 },
            { name = "fleethoof", spell_id = 341117 },
        },
    },
    [50] = {
        exotic = 0,
        diet = "Meat, Fish, Fruit",
        pet_type = "Cunning",
        abilities = {
            { name = "bite", spell_id = 17253 },
            { name = "agile-reflexes", spell_id = 160011 },
            { name = "play", spell_id = 90347 },
        },
    },
    [8] = {
        exotic = 0,
        diet = "Fish, Bread, Fungus, Fruit",
        pet_type = "Tenacity",
        abilities = {
            { name = "claw", spell_id = 16827 },
            { name = "pin", spell_id = 50245 },
        },
    },
    [291] = {
        exotic = 0,
        diet = "Meat, Fish, Fungus, Fruit, Raw Meat, Raw Fish",
        pet_type = "Tenacity",
        abilities = {
            { name = "smack", spell_id = 49966 },
            { name = "swarm-of-flies", spell_id = 279336 },
        },
    },
    [20] = {
        exotic = 0,
        diet = "Meat",
        pet_type = "Ferocity",
        abilities = {
            { name = "claw", spell_id = 16827 },
            { name = "deadly-sting", spell_id = 160060 },
        },
    },
    [290] = {
        exotic = 1,
        diet = "Meat, Fish, Fruit, Raw Meat, Raw Fish",
        pet_type = "Cunning",
        abilities = {
            { name = "bite", spell_id = 17253 },
            { name = "updraft", spell_id = 160007 },
            { name = "ancient-hide", spell_id = 279399 },
        },
    },
    [300] = {
        exotic = 0,
        diet = "Cheese, Bread, Fungus, Fruit",
        pet_type = "Tenacity",
        abilities = {
            { name = "smack", spell_id = 49966 },
            { name = "trample", spell_id = 341118 },
        },
    },
    [125] = {
        exotic = 0,
        diet = "Fish, Bread, Raw Fish",
        pet_type = "Tenacity",
        abilities = {
            { name = "smack", spell_id = 49966 },
            { name = "oiled-feathers", spell_id = 344350 },
            { name = "trick", spell_id = 126259 },
        },
    },
    [51] = {
        exotic = 0,
        diet = "Fungus, Fruit",
        pet_type = "Cunning",
        abilities = {
            { name = "smack", spell_id = 49966 },
            { name = "primal-agility", spell_id = 160044 },
        },
    },
    [5] = {
        exotic = 0,
        diet = "Meat, Fish, Cheese, Bread, Fungus, Fruit",
        pet_type = "Cunning",
        abilities = {
            { name = "bite", spell_id = 17253 },
            { name = "bristle", spell_id = 263869 },
        },
    },
    [151] = {
        exotic = 0,
        diet = "Cheese, Bread, Fungus, Fruit",
        pet_type = "Tenacity",
        abilities = {
            { name = "smack", spell_id = 49966 },
            { name = "natures-grace", spell_id = 344352 },
        },
    },
    [24] = {
        exotic = 0,
        diet = "Meat, Fungus, Fruit",
        pet_type = "Ferocity",
        abilities = {
            { name = "bite", spell_id = 17253 },
            { name = "sonic-screech", spell_id = 344348 },
        },
    },
    [33] = {
        exotic = 0,
        diet = "Cheese, Bread, Fungus, Fruit",
        pet_type = "Cunning",
        abilities = {
            { name = "smack", spell_id = 49966 },
            { name = "spore-cloud", spell_id = 344347 },
        },
    },
    [34] = {
        exotic = 0,
        diet = "Meat, Fungus",
        pet_type = "Ferocity",
        abilities = {
            { name = "bite", spell_id = 17253 },
            { name = "nether-energy", spell_id = 344349 },
        },
    },
    [157] = {
        exotic = 0,
        diet = "Cheese, Bread, Fungus, Fruit",
        pet_type = "Tenacity",
        abilities = {
            { name = "smack", spell_id = 49966 },
            { name = "niuzaos-fortitude", spell_id = 264023 },
        },
    },
    [130] = {
        exotic = 0,
        diet = "Meat, Fish",
        pet_type = "Cunning",
        abilities = {
            { name = "bite", spell_id = 17253 },
            { name = "petrifying-gaze", spell_id = 263841 },
        },
    },
    [6] = {
        exotic = 0,
        diet = "Meat, Fish",
        pet_type = "Ferocity",
        abilities = {
            { name = "ankle-crack", spell_id = 50433 },
            { name = "bite", spell_id = 17253 },
        },
    },
    [129] = {
        exotic = 0,
        diet = "Meat, Fish, Cheese, Bread, Fungus, Fruit, Raw Meat, Raw Fish",
        pet_type = "Cunning",
        abilities = {
            { name = "smack", spell_id = 49966 },
            { name = "gruff", spell_id = 263921 },
        },
    },
    [53] = {
        exotic = 0,
        diet = "Fungus, Fruit",
        pet_type = "Tenacity",
        abilities = {
            { name = "bite", spell_id = 17253 },
            { name = "harden-carapace", spell_id = 90339 },
        },
    },
    [37] = {
        exotic = 0,
        diet = "Cheese, Bread, Fungus, Fruit",
        pet_type = "Cunning",
        abilities = {
            { name = "smack", spell_id = 49966 },
            { name = "serenity-dust", spell_id = 344353 },
        },
    },
    [12] = {
        exotic = 0,
        diet = "Cheese, Bread, Fungus, Fruit",
        pet_type = "Ferocity",
        abilities = {
            { name = "claw", spell_id = 16827 },
            { name = "dust-cloud", spell_id = 50285 },
        },
    },
    [298] = {
        exotic = 0,
        diet = "Bread, Fungus, Fruit",
        pet_type = "Cunning",
        abilities = {
            { name = "smack", spell_id = 49966 },
            { name = "hardy", spell_id = 341115 },
        },
    },
    [315] = {
        exotic = 1,
        diet = "Meat, Fish, Raw Meat, Raw Fish",
        pet_type = "Ferocity",
        abilities = {
            { name = "claw", spell_id = 16827 },
            { name = "serrated-strike", spell_id = 1247058 },
            { name = "shadow-jump", spell_id = 1247078 },
            { name = "prowl", spell_id = 24450 },
        },
    },
}
