-- Kinds.lua
-- Forever's finer kinds of creature: the groups its items name beyond the
-- plain creature types ("3 times as much damage to Plants", "doubled against
-- Orcs and Ogres"). The game doesn't tell addons which creature is of which
-- kind, so ForeverZones works it out from, in this order:
--
--   what you told it    right click the target icon (or /fz kind)
--   its body            every ogre wears the ogre model (Models.lua)
--   its pet family      Boar, Wolf, Wind Serpent...
--   its name            the word lists below
--
-- This is the file to edit when it gets one wrong for good.

local _, ns = ...

-- In the order they're shown. race = true: a creature is only one of these,
-- and its body settles it over its name (an "Ogre Slaver" may be an orc).
ns.KINDS = {
    { key = "Ogre", label = "Ogre", many = "Ogres", color = { 0.93, 0.70, 0.42 }, race = true },
    { key = "Orc", label = "Orc", many = "Orcs", color = { 0.52, 0.80, 0.34 }, race = true },
    { key = "Troll", label = "Troll", many = "Trolls", color = { 0.36, 0.78, 0.86 }, race = true },
    { key = "Dwarf", label = "Dwarf", many = "Dwarves", color = { 0.95, 0.58, 0.32 }, race = true },
    { key = "Elf", label = "Elf", many = "Elves", color = { 0.78, 0.62, 1.00 }, race = true },
    { key = "Furbolg", label = "Furbolg", many = "Furbolgs", color = { 0.80, 0.60, 0.44 }, race = true },
    { key = "Murloc", label = "Murloc", many = "Murlocs", color = { 0.42, 0.88, 0.66 }, race = true },
    { key = "Naga", label = "Naga", many = "Naga", color = { 0.32, 0.74, 0.80 }, race = true },
    { key = "Satyr", label = "Satyr", many = "Satyrs", color = { 0.80, 0.44, 0.86 }, race = true },
    { key = "Worgen", label = "Worgen", many = "Worgen", color = { 0.66, 0.68, 0.78 }, race = true },
    { key = "Qiraji", label = "Qiraji", many = "Qiraji", color = { 0.92, 0.78, 0.36 } },
    { key = "Silithid", label = "Silithid", many = "Silithid", color = { 0.86, 0.60, 0.72 } },
    { key = "Titanforged", label = "Titan-forged", many = "Titan-forged", color = { 0.96, 0.86, 0.56 } },
    { key = "Golem", label = "Golem", many = "Golems", color = { 0.74, 0.76, 0.82 } },
    { key = "EarthElemental", label = "Earth Elemental", many = "Earth Elementals", color = { 0.80, 0.64, 0.40 } },
    { key = "FireElemental", label = "Fire Elemental", many = "Fire Elementals", color = { 1.00, 0.50, 0.18 } },
    { key = "Plant", label = "Plant", many = "Plants", color = { 0.50, 0.88, 0.36 } },
    { key = "Swine", label = "Swine", many = "Swine", color = { 0.98, 0.66, 0.68 } },
    { key = "Wolf", label = "Wolf", many = "Wolves", color = { 0.74, 0.78, 0.84 } },
    { key = "Dinosaur", label = "Dinosaur", many = "Dinosaurs", color = { 0.70, 0.82, 0.38 } },
    { key = "Serpentine", label = "Serpentine", many = "Serpentine", color = { 0.44, 0.84, 0.54 } },
    { key = "Winged", label = "Winged", many = "Winged", color = { 0.70, 0.86, 1.00 } },
    { key = "Aquatic", label = "Aquatic", many = "Aquatic", color = { 0.34, 0.66, 1.00 } },
}

-- Kinds that come with another.
ns.KIND_ALSO = { Murloc = "Aquatic", Naga = "Aquatic" }

-- Pet families, as the game names them.
ns.KIND_FAMILY = {
    ["Boar"] = { "Swine" }, ["Wolf"] = { "Wolf" }, ["Raptor"] = { "Dinosaur" }, ["Devilsaur"] = { "Dinosaur" },
    ["Direhorn"] = { "Dinosaur" }, ["Pterrordax"] = { "Dinosaur", "Winged" },
    ["Bat"] = { "Winged" }, ["Carrion Bird"] = { "Winged" }, ["Bird of Prey"] = { "Winged" }, ["Owl"] = { "Winged" },
    ["Chimaera"] = { "Winged" }, ["Dragonhawk"] = { "Winged" }, ["Wind Serpent"] = { "Winged", "Serpentine" },
    ["Serpent"] = { "Serpentine" }, ["Snake"] = { "Serpentine" },
    ["Crocolisk"] = { "Aquatic" }, ["Crab"] = { "Aquatic" }, ["Turtle"] = { "Aquatic" }, ["Hydra"] = { "Aquatic" },
    ["Ray"] = { "Aquatic" },
}

-- Words in a creature's name, and the creature types they count for. A
-- phrase of two words must stand together; a word ending in * is the start
-- of one. "not" words call the kind off.
ns.KIND_WORDS = {
    Ogre = { types = "Humanoid Undead", "ogre", "ogres", "ogron", "gordok", "gordunni", "mosh'ogg", "dunemaul", "crushridge",
        "firegut", "dustbelcher", "boulderfist", "bloodmaul", "krol'dok", "mo'grosh", "spirestone", "stonemaul",
        "splinterfist", "splinter fist", "maul'dar", "mudcrush", ["not"] = { "slave", "warden" } },
    Orc = { types = "Humanoid Undead", "orc", "orcish", "blackrock", "bleeding hollow", "dragonmaw", "burning blade", "warsong",
        "frostwolf", "searing blade", "grunt", "peon", "scarshield", "blackhand",
        ["not"] = { "ogre", "troll", "goblin", "kobold" } },
    Troll = { types = "Humanoid Undead", "troll", "trolls", "bloodscalp", "skullsplitter", "gurubashi", "hakkari", "zandalar*",
        "atal'ai", "sandfury", "witherbark", "vilebranch", "darkspear", "mossflayer", "frostmane", "shadowpine", "revantusk",
        "winterax", "amani", "zulian", "hexxer", "sandscalp", "smolderthorn", "firetree", "headhunter", "witch doctor",
        "shadow hunter", ["not"] = { "ogre", "mosh'ogg", "gnoll", "ooze", "hunter of trolls", "troll hunter" } },
    Dwarf = { types = "Humanoid Undead", "dwarf", "dwarves", "dwarven", "dark iron", "wildhammer", "anvilrage", "shadowforge",
        "bronzebeard", "mountaineer", "dun garok", "doomforge", "stormpike", "thaurissan", ["not"] = { "gnome", "ogre", "golem" } },
    Elf = { types = "Humanoid Undead", "elf", "elves", "elven", "highborne", "sentinel", "quel'*", "silverwing", "eldreth",
        "shen'dralar", "silvermoon", "kaldorei", "sin'dorei", "nightfallen", "huntress", "farstrider", "banshee queen",
        ["not"] = { "ogre", "stone", "obsidian", "naga", "satyr", "orc", "arcane", "forsaken", "golem", "scarlet", "horde",
            "anubisath" } },
    Furbolg = { types = "Humanoid Undead", "furbolg", "furbolgs", "thistlefur", "gnarlpine", "foulweald", "blackwood", "deadwood",
        "winterfall", "timbermaw", "blackmaw", "tangleclaw", "stillpine", ["not"] = { "treant" } },
    Murloc = { types = "Humanoid Undead", "murloc", "murlocs", "puddlejumper", "minor oracle", "tidehunter", "coastrunner",
        "saltspittle", "bluegill", "greymist", "murkdeep", "slark", "gobbler", "tidecaller", "mrgl*", "saltscale", "mirefin",
        "vile fin", "torn fin", "blindlight", "murkgill", "marsh flesheater", "marsh murkdweller", "arkkoran oracle",
        "storm bay", ["not"] = { "naga", "slitherblade" } },
    Naga = { types = "Humanoid Undead", "naga", "myrmidon", "siren", "wrathtail", "slitherblade", "spitelash", "hatecrest",
        "daggerspine", "strashaz", "stormscale", "sea witch", "coilskar", ["not"] = { "scarlet" } },
    Satyr = { types = "Demon Humanoid Undead", "satyr", "satyrs", "xavian", "jadefire", "hatefury", "bleakheart", "felmusk",
        "wildspawn", "haldarr", "legashi", "putridus", "fallenroot", ["not"] = { "imp" } },
    Worgen = { types = "Humanoid Undead", "worgen", "nightbane", "moonrage", "shadowfang", "wolfguard", "bloodfang", "terrowulf" },
    Qiraji = { types = "", "qiraji", "anubisath", "vekniss", "vek'nilash", "vek'lor", "c'thun", "obsidian destroyer", "sartura*",
        "huhuran", "viscidus", "ouro", "skeram", "moam", "kurinnaxx", "ayamiss", "buru", "rajaxx", "swarmguard", "yauj" },
    Silithid = { types = "", "silithid", "hive'*", "centipaar", "gorishi", "zukk'ash", "hazzali", "cloud skydancer" },
    Titanforged = { types = "", "earthen", "titan", "titan forged", "stone keeper", "stone watcher", "stone steward",
        "stone sentinel", "archaedas", "ironaya", "obsidian sentinel", "vault warder", "vault warden",
        ["not"] = { "earthen ring", "templar" } },
    Golem = { types = "Elemental Mechanical Giant Humanoid", "golem", "golems", "harvest watcher", "harvest reaper",
        "obsidian sentinel" },
    EarthElemental = { types = "Elemental", "earth", "earthen", "rock", "stone", "rumbler", "rockbiter", "boulder*", "dust",
        "rumbling", "tremor", "landslide", "granite", "avalanchion", "fam'retor", "princess theradras", "myzrael", "shardling",
        "desert rager", "land rager", "ground pounder",
        ["not"] = { "golem", "fire", "molten", "lava", "keeper", "sentinel", "storm", "devil", "water", "watcher" } },
    FireElemental = { types = "Elemental", "fire", "flame*", "molten", "magma", "blazing", "burning", "lava", "living blaze", "ember*",
        "inferno", "infernus", "firesworn", "firewalker", "pyro*", "cinder*", "searing", "scorch*", "smoldering", "smoldar", "scald",
        "ragnaros", "geddon", "garr", "fireguard", "blaze*", "firelord", "incendius", "volcan*", "crimson templar",
        ["not"] = { "golem", "treant", "earthen", "imp" } },
    Plant = { types = "", "treant", "treants", "ancient of", "ancient protector", "corrupted ancient", "withered ancient",
        "blighted ancient", "thistleshrub", "bloodpetal", "bog beast", "tangled horror", "ironbark", "tendris", "bogling",
        "whip lasher", "barbed lasher", "vile lasher", "thorn lasher", "phase lasher", "deviate lasher", "corrupted lasher",
        "shambler", "withered protector", "forest walker", "stranglevine", "sporeling", "spore", "spores", "constrictor vine",
        "vine*", "bramble*", "wood lurker", "timberling", "warpwood", "razorlash", "petal*", "meshlok",
        ["not"] = { "elf", "quilboar", "gnoll", "zombie", "ghoul", "troll", "hound" } },
    Swine = { types = "Beast Humanoid Undead", "boar", "boars", "hog", "pig", "piglet", "swine", "goretusk", "razormane", "razorfen",
        "bristleback", "quilboar", "death's head", "porcine", "battleboar", "agam'ar",
        ["not"] = { "bat", "wolf", "trainer" } },
    Wolf = { types = "Beast Undead", "wolf", "wolves", "worg", "worgs", "coyote", "direwolf", "lupine", "lupos", ["not"] = { "spider" } },
    Dinosaur = { types = "Beast", "raptor", "raptors", "devilsaur", "stegodon", "diemetradon", "pterrordax", "threshadon", "ravasaur",
        "bloodtalon", "bloodfen", "lashtail", "razormaw", "sunscale", "scytheclaw", "murk thresher", "darkshore thresher",
        "lake thresher", "king mosh", "takk" },
    Serpentine = { types = "", "serpent", "serpents", "snake", "viper", "cobra", "asp", "adder", "moccasin", "python", "windserpent",
        "son of hakkar", "serpentine", ["not"] = { "totem", "guard", "messenger", "statue" } },
    Winged = { types = "", "harpy", "harpies", "bat", "vulture", "buzzard", "owl", "strigid", "eagle", "hawk", "gryphon", "griffon",
        "wyvern", "hippogryph", "chimaera", "chimera", "chimaerok", "gargoyle", "condor", "roc", "pterrordax", "wind serpent",
        "windserpent", "cloud serpent", "witchwing", "windfury", "bloodfeather", "bloodfury", "roguefeather", "northspring",
        "screecher", "duskbat", "plaguebat", "razorbeak", "dragonhawk", "parrot", "crow", "raven", "bonepicker", "moth",
        "faerie dragon", "sprite dragon", "sprite darter", "winged",
        ["not"] = { "rider", "handler", "master", "tamer", "trainer", "keeper", "mottled", "sunscale", "bloodfen", "costume" } },
    Aquatic = { types = "", "crocolisk", "crab", "surf crawler", "tide crawler", "reef crawler", "sand crawler", "shore crawler",
        "sea crawler", "silt crawler", "mud crawler", "turtle", "tortoise", "snapjaw", "makrura", "shark", "threshadon", "hydra",
        "frenzy", "sea giant", "deepstrider", "shorestrider", "wavethrasher", "surf glider", "gilgoblin", "murk thresher",
        "darkshore thresher", "lake thresher", "crustacean", "clacker", "lobstrok", "pincer", "sea serpent", "eel", "squid",
        "kraken", "gahz'rilla", "gahz'ranka", "aquatic", ["not"] = { "trainer" } },
}
