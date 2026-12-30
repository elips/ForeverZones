-- Finer.lua
-- Works out Forever's finer kinds (Kinds.lua) for a creature: ns.KindsOf().

local _, ns = ...
local K = ns.K

local KIND, ORDER = {}, {}
for index, entry in ipairs(ns.KINDS) do
    KIND[entry.key] = entry
    ORDER[entry.key] = index
end
ns.KIND = KIND

local bodies, people = {}, {}   -- model number -> { kinds }
for key, list in pairs(ns.KIND_MODELS) do
    for _, id in ipairs(list) do
        bodies[id] = bodies[id] or {}
        bodies[id][#bodies[id] + 1] = key
    end
end
for _, id in ipairs(ns.PEOPLE_MODELS) do
    people[id] = true
end
ns.KIND_MODELS, ns.PEOPLE_MODELS = nil, nil

------------------------------------------------------------------------------
-- By name
------------------------------------------------------------------------------

-- " firegut ogre mage ": lower case, one space around every word.
local function Pad(text)
    return " " .. text:lower():gsub("[%-,%.\":%(%)]", " "):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "") .. " "
end

local rules = {}
local function Needle(word)
    if word:sub(-1) == "*" then
        return " " .. word:sub(1, -2):lower()
    end
    return Pad(word)
end
for key, rule in pairs(ns.KIND_WORDS) do
    local made = { key = key, words = {}, off = {}, types = nil }
    for _, word in ipairs(rule) do
        made.words[#made.words + 1] = Needle(word)
    end
    for _, word in ipairs(rule["not"] or {}) do
        made.off[#made.off + 1] = Needle(word)
    end
    if rule.types ~= "" then
        made.types = {}
        for kind in rule.types:gmatch("%S+") do
            made.types[kind] = true
        end
    end
    rules[ORDER[key]] = made
end

local function Any(name, words)
    for _, word in ipairs(words) do
        if name:find(word, 1, true) then
            return true
        end
    end
    return false
end

local function ByName(name, kind, into, noRace)
    name = Pad(name)
    local raced = noRace
    for _, rule in ipairs(rules) do
        local race = KIND[rule.key].race
        if not (race and raced) and (not rule.types or (kind and rule.types[kind]))
            and Any(name, rule.words) and not Any(name, rule.off) then
            into[rule.key] = into[rule.key] or "name"
            raced = raced or race
        end
    end
end

------------------------------------------------------------------------------
-- All together
------------------------------------------------------------------------------

-- name, creature type, pet family and model number (any may be missing) ->
-- the kinds in order, and what each was found by.
function ns.KindsOf(name, kind, family, model, told)
    local by = {}
    local body = model and bodies[model]
    local raceKnown = model and people[model] or false
    for _, key in ipairs(body or {}) do
        by[key] = "body"
        raceKnown = raceKnown or KIND[key].race or false
    end
    for _, key in ipairs(family and ns.KIND_FAMILY[family] or {}) do
        by[key] = by[key] or "family"
    end
    if name then
        ByName(name, kind, by, raceKnown)
    end
    for key, also in pairs(ns.KIND_ALSO) do
        if by[key] and not by[also] then
            by[also] = by[key]
        end
    end
    for key, yes in pairs(told or {}) do
        if KIND[key] then
            by[key] = yes and "you" or nil
        end
    end
    local list = {}
    for _, entry in ipairs(ns.KINDS) do
        if by[entry.key] then
            list[#list + 1] = entry
        end
    end
    return list, by
end

------------------------------------------------------------------------------
-- The target's body: a tiny unseen model of it, asked for its number. The
-- model loads a moment after the target changes, so the answer comes later.
------------------------------------------------------------------------------
local viewer
local turn, loaded = 0, 0
local bodyNow            -- the current target's model number, once known
local bodyOf = {}        -- creature name -> model number, this session

local function ReadModel()
    if not viewer or type(viewer.GetModelFileID) ~= "function" then
        return nil
    end
    local ok, id = pcall(viewer.GetModelFileID, viewer)
    id = ok and K.Num(id) or nil
    return (id and id > 0) and id or nil
end

function ns.Body(name)
    return bodyNow or (name and bodyOf[name]) or nil
end

-- Looks at the new target (creature: is it one?); calls back when its body is
-- known. Its name may be missing: in a dungeon the game hides that.
function ns.LookAtBody(creature, name, found)
    turn = turn + 1
    bodyNow = nil
    local mine = turn
    if not viewer then
        local ok, made = pcall(CreateFrame, "PlayerModel", nil, UIParent)
        if not ok or not made then
            return
        end
        viewer = made
        viewer:SetSize(1, 1)
        viewer:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 0, 0)
        viewer:SetAlpha(0)
        viewer:EnableMouse(false)
        viewer:SetScript("OnModelLoaded", function() loaded = turn end)
    end
    pcall(viewer.ClearModel, viewer)
    if not creature then
        return
    end
    -- (What it says before the new one is loaded may still be the last one:
    -- the same number again only counts once a model has loaded.)
    local before = ReadModel()
    loaded = 0
    if not pcall(viewer.SetUnit, viewer, "target") then
        return
    end
    local function Look()
        if mine ~= turn or bodyNow then
            return
        end
        local id = ReadModel()
        if id and (id ~= before or loaded == mine) then
            bodyNow = id
            if name then
                bodyOf[name] = id
            end
            found()
        end
    end
    for _, wait in ipairs({ 0.05, 0.2, 0.5, 1, 2 }) do
        C_Timer.After(wait, Look)
    end
end

------------------------------------------------------------------------------
-- Setting it right: what you say about a creature is kept, by its name
------------------------------------------------------------------------------

function ns.Tell(name, key, yes)
    local db = ns.db
    db.told = db.told or {}
    local told = db.told[name] or {}
    told[key] = yes
    db.told[name] = told
    ns.PaintTarget()
end

function ns.Forget(name)
    if ns.db.told then
        ns.db.told[name] = nil
    end
    ns.PaintTarget()
end

function ns.KindMenu(owner, name, has)
    local menu = rawget(_G, "MenuUtil")
    if type(menu) ~= "table" or type(menu.CreateContextMenu) ~= "function" then
        K.Print("type /fz kind and the kind (/fz kind plant) to add it to your target or take it off.")
        return
    end
    menu.CreateContextMenu(owner, function(_, root)
        root:CreateTitle(name .. " is...")
        for _, entry in ipairs(ns.KINDS) do
            root:CreateCheckbox(entry.label, function() return has(entry.key) end,
                function() ns.Tell(name, entry.key, not has(entry.key)) end)
        end
        root:CreateDivider()
        root:CreateButton("Forget what I said", function() ns.Forget(name) end)
    end)
end

-- "plant", "plants", "titan-forged", "earth elemental" -> its entry
function ns.KindCalled(text)
    text = (text or ""):lower():gsub("[%s%-]", "")
    for _, entry in ipairs(ns.KINDS) do
        if text == entry.key:lower() or text == entry.many:lower():gsub("[%s%-]", "") then
            return entry
        end
    end
end
