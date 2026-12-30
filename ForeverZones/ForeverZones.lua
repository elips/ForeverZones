-- ForeverZones.lua
-- Two alert lines in the middle of the screen, for choosing what to wear:
--
--   the zone's type   Forest, Desert, Stronghold... Forever's items get
--                     bonuses by the type of place you are in. Shown when
--                     the type of place changes (a new zone, a town, a
--                     dungeon, passing over places on a flight path), and
--                     then for a few seconds every half minute while you're
--                     out of combat.
--   the mob's type    Beast, Undead, Elemental... Shown under it when you
--                     target a creature out of combat, and for as long as
--                     you keep it targeted (or for a few seconds only: a
--                     setting). The zone's type shows above it for a few
--                     seconds, so both are in front of you at once.
--
-- Never in combat. The lists of which places are which type are in Data.lua.
-- /fz opens the settings; /fz where says what this place is.

local _, ns = ...
local K = ns.K

K.title = "ForeverZones"

local DEFAULTS = { zone = true, again = true, mob = true, stay = true, friendly = false, every = 30, seconds = 5, size = 24,
    icons = true, iconSize = 28, targetIcon = true, finer = true }
local ICON_SPOT = { "TOPLEFT", "TOPLEFT", 24, -24 }
local TARGET_SPOT = { "TOPLEFT", "TOPLEFT", 24, -60 }
local SPOT = { "CENTER", "CENTER", 0, 256 }
local FADE_IN, FADE_OUT = 0.2, 0.6

local db
local TYPES, MOBS = ns.TYPES, ns.MOBS
local TYPE = {}
for _, entry in ipairs(TYPES) do
    TYPE[entry.key] = entry
end

-- "The Barrens" and "Barrens" are one place; so are "Deadmines" and "The Deadmines".
local function Norm(name)
    name = name:lower():gsub("^%s+", ""):gsub("%s+$", "")
    name = name:gsub("^the ", "")
    return name
end

local byPlace = {}   -- normalized name -> { type key = true }
for key, list in pairs(ns.PLACES) do
    for _, name in ipairs(list) do
        local norm = Norm(name)
        byPlace[norm] = byPlace[norm] or {}
        byPlace[norm][key] = true
    end
end
for other, name in pairs(ns.ALSO) do
    byPlace[Norm(other)] = byPlace[Norm(name)]
end

local status = { shown = 0, mobs = 0 }

local function Seconds()
    return tonumber(db.seconds) or DEFAULTS.seconds
end

local function Every()
    return tonumber(db.every) or DEFAULTS.every
end

------------------------------------------------------------------------------
-- What type of place this is
------------------------------------------------------------------------------

local function Text(name)
    local fn = rawget(_G, name)
    if not fn then
        return nil
    end
    local ok, text = pcall(fn)
    text = ok and K.Str(text) or nil
    return (text and text ~= "") and text or nil
end

local function TypesOf(name, into, matched)
    if not name then
        return
    end
    local found = byPlace[Norm(name)]
    if not found then
        -- "Scarlet Monastery: Cathedral", "Dire Maul - East"
        local head = name:match("^(.-)%s*[:%-]%s")
        found = head and byPlace[Norm(head)]
    end
    if found then
        for key in pairs(found) do
            into[key] = true
        end
        matched[#matched + 1] = name
    end
end

-- The types of where you are, in order; the names they were found by; and
-- the zone's name.
local function Here()
    local set, matched = {}, {}
    local zone, real = Text("GetZoneText"), Text("GetRealZoneText")
    TypesOf(real, set, matched)
    if zone ~= real then
        TypesOf(zone, set, matched)
    end
    local sub, mini = Text("GetSubZoneText"), Text("GetMinimapZoneText")
    if sub ~= real and sub ~= zone then
        TypesOf(sub, set, matched)
    end
    if mini ~= sub and mini ~= real and mini ~= zone then
        TypesOf(mini, set, matched)
    end
    local info = rawget(_G, "GetInstanceInfo")
    if info then
        local ok, name, kind = pcall(info)
        name, kind = ok and K.Str(name) or nil, ok and K.Str(kind) or nil
        if name and kind and kind ~= "none" and name ~= real and name ~= zone then
            TypesOf(name, set, matched)
        end
    end
    local list = {}
    for _, entry in ipairs(TYPES) do
        if set[entry.key] then
            list[#list + 1] = entry
        end
    end
    return list, matched, real or zone
end

local function Hex(color)
    return string.format("|cff%02x%02x%02x", math.floor(color[1] * 255 + 0.5), math.floor(color[2] * 255 + 0.5),
        math.floor(color[3] * 255 + 0.5))
end

local function ZoneLine(list)
    local parts = {}
    for index, entry in ipairs(list) do
        parts[index] = Hex(entry.color) .. entry.label .. "|r"
    end
    return table.concat(parts, " |cff8a8a8a\194\183|r ")
end

------------------------------------------------------------------------------
-- The two lines
------------------------------------------------------------------------------

local frame, dragBox
local zoneText, zoneKey = "", ""   -- what the zone line says; which place and types it's for
local zoneFrom, zoneUntil = 0, 0
local mobFrom, mobUntil = 0, 0
local nextRepeat = 0
local pendingZone = false

local function Alpha(now, from, till)
    if now >= till then
        return 0
    end
    local alpha = 1
    if now - from < FADE_IN then
        alpha = (now - from) / FADE_IN
    end
    if till - now < FADE_OUT then
        alpha = math.min(alpha, (till - now) / FADE_OUT)
    end
    return alpha
end

local function ApplyFont()
    if not frame then
        return
    end
    local size = tonumber(db.size) or DEFAULTS.size
    for _, line in ipairs({ frame.zone, frame.mob }) do
        local font = line:GetFont()
        line:SetFont(font or "Fonts\\FRIZQT__.TTF", line == frame.zone and size or math.floor(size * 0.86 + 0.5), "OUTLINE")
    end
    frame:SetSize(420, size * 2 + 10)
    frame.mob:ClearAllPoints()
    frame.mob:SetPoint("TOP", frame.zone, "BOTTOM", 0, -4)
end

local function Build()
    frame = CreateFrame("Frame", "ForeverZonesAlert", UIParent)
    frame:SetFrameStrata("HIGH")
    K.Place(frame, db.pos, SPOT)
    frame.zone = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
    frame.zone:SetPoint("TOP", frame, "TOP", 0, 0)
    frame.mob = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
    for _, line in ipairs({ frame.zone, frame.mob }) do
        line:SetShadowColor(0, 0, 0, 1)
        line:SetShadowOffset(1, -1)
        line:SetAlpha(0)
    end
    ApplyFont()
    frame:SetScript("OnUpdate", function(self)
        local now = GetTime()
        self.zone:SetAlpha(Alpha(now, zoneFrom, zoneUntil))
        self.mob:SetAlpha(Alpha(now, mobFrom, mobUntil))
        if now >= zoneUntil and now >= mobUntil and not (dragBox and dragBox:IsShown()) then
            self:Hide()
        end
    end)
    frame:Hide()
end

local function ShowZone(now, seconds)
    if zoneText == "" or db.zone == false then
        return false
    end
    if not frame then
        Build()
    end
    frame.zone:SetText(zoneText)
    -- (Already up: it stays up, without fading in again.)
    if now >= zoneUntil then
        zoneFrom = now
    end
    zoneUntil = math.max(zoneUntil, now + seconds)
    frame:Show()
    status.shown = status.shown + 1
    return true
end

local function HideAll()
    zoneUntil, mobUntil = 0, 0
    if frame and not (dragBox and dragBox:IsShown()) then
        frame.zone:SetAlpha(0)
        frame.mob:SetAlpha(0)
        frame:Hide()
    end
end

------------------------------------------------------------------------------
-- The biome icons: one picture per type of place you're in, always up (a
-- fight too), top left to start with. Mouse over one for its name.
------------------------------------------------------------------------------
local icons, iconBox
local shownTypes, shownName = {}, nil

local function IconTip(button)
    local entry = button.entry
    if not entry then
        return
    end
    GameTooltip:SetOwner(button, "ANCHOR_BOTTOMRIGHT")
    GameTooltip:AddLine(entry.label, entry.color[1], entry.color[2], entry.color[3])
    if shownName then
        GameTooltip:AddLine(shownName, 1, 1, 1)
    end
    GameTooltip:AddLine("Items with " .. entry.label .. " bonuses work here.", 0.7, 0.7, 0.7, true)
    GameTooltip:Show()
end

local function BuildIcons()
    icons = CreateFrame("Frame", "ForeverZonesIcons", UIParent)
    icons:SetFrameStrata("MEDIUM")
    icons:SetSize(28, 28)
    K.Place(icons, db.iconPos, ICON_SPOT)
    icons.buttons = {}
end

local function IconButton(index)
    local button = icons.buttons[index]
    if button then
        return button
    end
    button = CreateFrame("Frame", nil, icons)
    button:EnableMouse(true)
    button.art = button:CreateTexture(nil, "ARTWORK")
    button.art:SetAllPoints()
    button:SetScript("OnEnter", IconTip)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    icons.buttons[index] = button
    return button
end

local function PaintIcons(list, name)
    shownTypes, shownName = list or shownTypes, name or shownName
    if db.icons == false then
        if icons then
            icons:Hide()
        end
        return
    end
    if not icons then
        BuildIcons()
    end
    local size = tonumber(db.iconSize) or DEFAULTS.iconSize
    local moving = iconBox and iconBox:IsShown()
    local list = shownTypes
    if #list == 0 and moving then
        list = { TYPE.forest, TYPE.haunted }   -- (something to see while you place it)
    end
    for index, entry in ipairs(list) do
        local button = IconButton(index)
        button.entry = entry
        button:SetSize(size, size)
        button:ClearAllPoints()
        button:SetPoint("LEFT", icons, "LEFT", (index - 1) * (size + 4), 0)
        button.art:SetTexture("Interface\\AddOns\\ForeverZones\\Media\\Biome_" .. entry.key)
        button:Show()
    end
    for index = #list + 1, #icons.buttons do
        icons.buttons[index]:Hide()
        icons.buttons[index].entry = nil
    end
    icons:SetSize(math.max(1, #list) * (size + 4) - 4, size)
    icons:SetShown(#list > 0 or moving)
end
ns.PaintIcons = PaintIcons

-- Works out where you are. Somewhere of other types than a moment ago (or a
-- new zone): the line shows, and the half-minute count starts from here.
local function Where(force)
    local list, matched, name = Here()
    PaintIcons(list, name)
    local text = ZoneLine(list)
    local key = (name or "") .. "|" .. text
    status.matched = matched
    if key == zoneKey and not force then
        return
    end
    zoneKey, zoneText = key, text
    if ns.Changed then
        ns.Changed()
    end
    if zoneText == "" then
        zoneUntil = 0
    end
    if K.inCombat then
        pendingZone = true
        return
    end
    local now = GetTime()
    ShowZone(now, Seconds())
    nextRepeat = now + Every()
end

local whereSoon = false
local function WhereNow()
    whereSoon = false
    if db then
        Where(false)
    end
end
local function WhereSoon()
    if whereSoon then
        return
    end
    whereSoon = true
    -- (The zone's names settle a moment after the event.)
    C_Timer.After(0.5, WhereNow)
end

-- Once a second: is it time for the half-minute showing?
local function Beat()
    C_Timer.After(1, Beat)
    if K.inCombat or not db or db.zone == false or db.again == false then
        return
    end
    local now = GetTime()
    if now >= nextRepeat then
        nextRepeat = now + Every()
        ShowZone(now, Seconds())
    end
end

------------------------------------------------------------------------------
-- The mob's type
------------------------------------------------------------------------------

-- Inside a dungeon or a raid the game hides every creature's name and type
-- from addons, in or out of a fight: they can be put on screen, but not
-- read. There the type shows as the game hands it over (HiddenType), and the
-- finer kinds go by the creature's body alone, if the game tells that.
local function Inside()
    local fn = rawget(_G, "IsInInstance")
    return fn and K.Bool(fn(), false) or false
end

-- Is the target a creature we speak of?
local function IsCreature()
    if not K.Bool(UnitExists("target"), false) then
        return false
    end
    -- Not a corpse.
    local dead = rawget(_G, "UnitIsDead")
    if dead and K.Bool(dead("target"), false) then
        return false
    end
    -- Not players, and not their pets. (Where the game won't say: in a
    -- dungeon it's taken for a creature, elsewhere it isn't.)
    local inside = Inside()
    if K.Bool(UnitIsPlayer("target"), not inside) or K.Bool(UnitPlayerControlled("target"), not inside) then
        return false
    end
    if db.friendly ~= true and not K.Bool(UnitCanAttack("player", "target"), inside) then
        return false
    end
    return true
end

local function MobType()
    if not IsCreature() then
        return nil
    end
    local get = rawget(_G, "UnitCreatureType")
    if not get then
        return nil
    end
    local ok, kind = pcall(get, "target")
    kind = ok and K.Str(kind) or nil
    if not kind or ns.NOT_A_TYPE[kind] then
        return nil
    end
    return kind
end

-- The type the game won't let us read: its name and number, for putting on
-- screen only (nil when it can be read, or there is none).
local function HiddenType()
    local ok, kind, id = pcall(UnitCreatureType, "target")
    if ok and K.IsSecret(kind) then
        return kind, id
    end
    return nil
end

-- The target's type (nil for one without, like most plants), its finer
-- kinds, what they were found by, and its name; and, for a type that can
-- only be shown (see HiddenType), its number.
local function TargetKinds()
    local kind, name = MobType(), nil
    if not IsCreature() then
        return nil, {}, {}, nil
    end
    local hidden, number = HiddenType()
    if hidden then
        kind = hidden
    end
    name = K.Str(UnitName("target"))
    if db.finer == false then
        return kind, {}, {}, name, number
    end
    if hidden then
        local list, by = ns.KindsOf(name, nil, nil, ns.Body(name), name and db.told and db.told[name])
        return kind, list, by, name, number
    end
    local family = UnitCreatureFamily and K.Str(UnitCreatureFamily("target")) or nil
    local list, by = ns.KindsOf(name, kind, family, ns.Body(name), name and db.told and db.told[name])
    return kind, list, by, name
end

-- "Humanoid . Ogre"
local function MobLine(kind, list)
    local line
    if kind then
        -- (A hidden type can be joined to other text, not looked up.)
        local color = not K.IsSecret(kind) and MOBS[kind] or ns.OTHER_MOB
        line = Hex(color) .. kind .. "|r"
    end
    for _, entry in ipairs(list) do
        local part = Hex(entry.color) .. entry.label .. "|r"
        line = line and (line .. " |cff8a8a8a\194\183|r " .. part) or part
    end
    return line or ""
end

local function Target()
    if K.inCombat or not db or db.mob == false then
        return
    end
    local kind, list = TargetKinds()
    if not kind and #list == 0 then
        mobUntil = 0
        return
    end
    if not frame then
        Build()
    end
    local now, seconds = GetTime(), Seconds()
    frame.mob:SetText(MobLine(kind, list))
    if now >= mobUntil then
        mobFrom = now
    end
    -- It stays while the creature is your target (dropping the target, or
    -- a fight, takes it off); or, with that switched off, a few seconds.
    mobUntil = (db.stay ~= false) and math.huge or (now + seconds)
    frame:Show()
    status.mobs = status.mobs + 1
    -- The zone's type above it, for a few seconds.
    ShowZone(now, seconds)
end

------------------------------------------------------------------------------
-- The target's icon: its creature type as a picture, beside the biome icons,
-- up for as long as it's your target (a fight too, when the game lets the
-- type be read). Mouse over it for the type and the creature's name.
------------------------------------------------------------------------------
local targetIcon, targetBox
local MOB_ART = { Beast = true, Humanoid = true, Undead = true, Elemental = true, Demon = true, Dragonkin = true,
    Giant = true, Mechanical = true, Critter = true, Aberration = true }
local FOUND_BY = { you = "You said so.", body = "Worked out from its body.", family = "Worked out from its family.",
    name = "Worked out from its name." }

local function TargetTip(button)
    local item = button.item
    if not item then
        return
    end
    GameTooltip:SetOwner(button, "ANCHOR_BOTTOMRIGHT")
    GameTooltip:AddLine(item.label, item.color[1], item.color[2], item.color[3])
    if item.hidden and db.finer ~= false and #targetIcon.items == 1 then
        GameTooltip:AddLine("In dungeons and raids the game doesn't tell addons which creature this is, so its finer kind (Orc, Ogre, Plant...) can't be worked out.", 0.7, 0.7, 0.7, true)
    end
    if targetIcon.who then
        GameTooltip:AddLine(targetIcon.who, 1, 1, 1)
    end
    if item.many then
        GameTooltip:AddLine("Items with a bonus against " .. item.many .. " should work on it.", 0.7, 0.7, 0.7, true)
        GameTooltip:AddLine(FOUND_BY[item.by] or "", 0.7, 0.7, 0.7, true)
    end
    if db.finer ~= false and targetIcon.who then
        GameTooltip:AddLine("Right click to set its kinds yourself.", 0.55, 0.55, 0.55, true)
    end
    GameTooltip:Show()
end

local function TargetClick(button, which)
    local name = targetIcon.who
    if which ~= "RightButton" or db.finer == false or not name or (targetBox and targetBox:IsShown()) then
        return
    end
    GameTooltip:Hide()
    ns.KindMenu(button, name, function(key)
        local by
        if targetIcon.who == name then
            by = targetIcon.by[key]
        else
            by = db.told and db.told[name] and db.told[name][key]
        end
        return by and true or false
    end)
end

local function TargetButton(button)
    button:EnableMouse(true)
    button.art = button:CreateTexture(nil, "ARTWORK")
    button.art:SetAllPoints()
    -- (For a type that can only be shown: a line of text whose one
    -- "letter" is the picture with the type's number in its name.)
    button.shown = button:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    button.shown:SetPoint("CENTER")
    button.shown:Hide()
    button:SetScript("OnEnter", TargetTip)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    button:SetScript("OnMouseUp", TargetClick)
    return button
end

-- The first icon is the frame that Move places; the finer kinds hang on it.
local function BuildTarget()
    targetIcon = TargetButton(CreateFrame("Frame", "ForeverZonesTargetIcon", UIParent))
    targetIcon:SetFrameStrata("MEDIUM")
    targetIcon.more, targetIcon.by = {}, {}
    K.Place(targetIcon, db.targetPos, TARGET_SPOT)
    targetIcon:Hide()
end

local MEDIA = "Interface\\AddOns\\ForeverZones\\Media\\"

local function PaintTarget()
    if not db then
        return
    end
    if db.targetIcon == false then
        if targetIcon then
            targetIcon:Hide()
        end
        return
    end
    if not targetIcon then
        BuildTarget()
    end
    local size = tonumber(db.iconSize) or DEFAULTS.iconSize
    targetIcon:SetSize(size, size)
    local kind, list, by, name, number = TargetKinds()
    if not kind and #list == 0 and targetBox and targetBox:IsShown() then
        kind, list = "Humanoid", db.finer ~= false and { ns.KIND.Ogre } or {}   -- (something to see while you place it)
    end
    local items = {}
    if K.IsSecret(kind) then
        -- (Media/Type_1.tga is a Beast, Type_7.tga a Humanoid... by the
        -- game's own numbers; the ones that aren't types are blank.)
        local size = math.floor(size + 0.5)
        items[1] = { label = kind, color = ns.OTHER_MOB, hidden = true,
            text = number and string.format("|T%sType_%s:%d:%d|t", MEDIA, number, size, size)
                or string.format("|T%sMob_Other:%d:%d|t", MEDIA, size, size) }
    elseif kind then
        items[1] = { label = kind, color = MOBS[kind] or ns.OTHER_MOB, art = "Mob_" .. (MOB_ART[kind] and kind or "Other") }
    end
    for _, entry in ipairs(list) do
        items[#items + 1] = { label = entry.label, color = entry.color, many = entry.many, by = by[entry.key],
            art = "Kind_" .. entry.key }
    end
    targetIcon.kind, targetIcon.who, targetIcon.by = kind, name, by
    targetIcon.items = items
    for index = 1, math.max(#items, #targetIcon.more + 1) do
        local button = index == 1 and targetIcon or targetIcon.more[index - 1]
        if not button then
            button = TargetButton(CreateFrame("Frame", nil, targetIcon))
            targetIcon.more[index - 1] = button
        end
        button.item = items[index]
        if index > 1 then
            button:SetSize(size, size)
            button:ClearAllPoints()
            button:SetPoint("LEFT", targetIcon, "LEFT", (index - 1) * (size + 4), 0)
        end
        local item = items[index]
        if item then
            local hidden = item.hidden == true
            button.art:SetShown(not hidden)
            button.shown:SetShown(hidden)
            if hidden then
                button.shown:SetText(item.text)
            else
                button.art:SetTexture(MEDIA .. item.art)
            end
        end
        button:SetShown(items[index] ~= nil)
    end
end
ns.PaintTarget = PaintTarget

-- What was made of the last few hundred creatures you targeted (type, finer
-- kinds, model number, tooltip lines), kept to put the lists right with.
local function Remember()
    if K.inCombat or not db then
        return
    end
    local kind, list, _, name = TargetKinds()
    if not name then
        return
    end
    local tip = rawget(_G, "C_TooltipInfo")
    if type(tip) ~= "table" or type(tip.GetUnit) ~= "function" then
        return
    end
    local ok, data = pcall(tip.GetUnit, "target")
    if not ok or type(data) ~= "table" or type(data.lines) ~= "table" then
        return
    end
    local lines = {}
    for i = 2, math.min(#data.lines, 6) do
        local text = K.Str(data.lines[i].leftText)
        if text and text ~= "" then
            lines[#lines + 1] = text
        end
    end
    db.seen = db.seen or {}
    db.seenOrder = db.seenOrder or {}
    if not db.seen[name] then
        table.insert(db.seenOrder, name)
        if #db.seenOrder > 300 then
            db.seen[table.remove(db.seenOrder, 1)] = nil
        end
    end
    local kinds = {}
    for index, entry in ipairs(list) do
        kinds[index] = entry.key
    end
    db.seen[name] = { kind = kind, kinds = table.concat(kinds, " "), body = ns.Body(name), family = K.Str(UnitCreatureFamily and UnitCreatureFamily("target")),
        race = K.Str(UnitRace and UnitRace("target")), lines = lines }
end

------------------------------------------------------------------------------
-- Test, move, where
------------------------------------------------------------------------------

-- Both lines for a few seconds, wherever you are.
function ns.Test()
    if not frame then
        Build()
    end
    local now = GetTime()
    frame.zone:SetText(zoneText ~= "" and zoneText or ZoneLine({ TYPE.forest, TYPE.haunted }))
    zoneFrom, zoneUntil = now, now + Seconds()
    frame.mob:SetText(Hex(MOBS.Undead) .. "Undead|r")
    mobFrom, mobUntil = now, now + Seconds()
    frame:Show()
    if #shownTypes == 0 then
        PaintIcons({ TYPE.forest, TYPE.haunted }, "Test")
        C_Timer.After(Seconds(), function() PaintIcons({}, nil) Where(true) end)
    end
end

-- A blue box where the lines show: drag it. Again (or a fight) puts it away.
function ns.Move(on)
    if not frame then
        Build()
    end
    if not dragBox then
        dragBox = K.DragBox(frame, "ForeverZones  (drag me; /fz move when done)", function(x, y)
            db.pos = { x, y }
            K.Place(frame, db.pos, SPOT)
        end)
    end
    if on == nil then
        on = not dragBox:IsShown()
    end
    if not icons then
        BuildIcons()
    end
    if not iconBox then
        iconBox = K.DragBox(icons, "", function(x, y)
            db.iconPos = { x, y }
            K.Place(icons, db.iconPos, ICON_SPOT)
        end)
    end
    if not targetIcon then
        BuildTarget()
    end
    if not targetBox then
        targetBox = K.DragBox(targetIcon, "", function(x, y)
            db.targetPos = { x, y }
            K.Place(targetIcon, db.targetPos, TARGET_SPOT)
        end)
    end
    if on then
        frame:Show()
        dragBox:Show()
        iconBox:SetShown(db.icons ~= false)
        targetBox:SetShown(db.targetIcon ~= false)
    else
        dragBox:Hide()
        iconBox:Hide()
        targetBox:Hide()
    end
    PaintIcons()
    PaintTarget()
    return on
end

function ns.Where()
    Where(true)
    local list, matched, name = Here()
    if #list == 0 then
        K.Print(string.format("%s isn't on any of the zone type lists.", tostring(name or "This place")))
    else
        K.Print(string.format("%s: %s (found by: %s).", tostring(name or "Here"), ZoneLine(list), table.concat(matched, ", ")))
    end
end

function ns.Refresh()
    ApplyFont()
    PaintIcons()
    PaintTarget()
    if db.zone == false then
        zoneUntil = 0
    end
    if db.mob == false then
        mobUntil = 0
    elseif db.stay == false then
        if mobUntil == math.huge then
            mobUntil = GetTime() + Seconds()
        end
    else
        Target()
    end
end

function ns.Reset()
    for key in pairs(db) do
        db[key] = nil
    end
    for key, value in pairs(DEFAULTS) do
        db[key] = value
    end
    if frame then
        K.Place(frame, db.pos, SPOT)
    end
    if icons then
        K.Place(icons, db.iconPos, ICON_SPOT)
    end
    if targetIcon then
        K.Place(targetIcon, db.targetPos, TARGET_SPOT)
    end
    ns.Refresh()
end

------------------------------------------------------------------------------
-- Start-up
------------------------------------------------------------------------------

K.On("ADDON_LOADED", function(name)
    if name ~= "ForeverZones" or db then
        return
    end
    local first = rawget(_G, "ForeverZonesDB") == nil
    if first then
        -- Coming from ArchDruid, where this was the zone and mob type alert:
        -- its settings and its place on screen come along.
        local old = rawget(_G, "ArchDruidDB")
        local alert = type(old) == "table" and old.typeAlert
        if type(alert) == "table" then
            local kept = {}
            for key, value in pairs(DEFAULTS) do
                if type(alert[key]) == type(value) then
                    kept[key] = alert[key]
                end
            end
            if type(alert.pos) == "table" and type(alert.pos[1]) == "number" and type(alert.pos[2]) == "number" then
                kept.pos = { alert.pos[1], alert.pos[2] }
            end
            rawset(_G, "ForeverZonesDB", kept)
            ns.cameFromArchDruid = true
        end
    end
    db = K.Settings("ForeverZonesDB", DEFAULTS)
    ns.db = db
    if first then
        K.Print(ns.cameFromArchDruid and "your zone and mob type settings came over from ArchDruid. /fz for settings."
            or "zone and mob types will show in the middle of the screen. /fz for settings.")
    end
    C_Timer.After(1, Beat)
end)

for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS" }) do
    K.On(event, WhereSoon)
end
-- The body is known a moment later: the kinds again, with it.
local function BodyFound()
    PaintTarget()
    ns.Changed()
    if not K.inCombat and db and db.mob ~= false and frame and mobUntil > GetTime() then
        local kind, list = TargetKinds()
        if kind or #list > 0 then
            frame.mob:SetText(MobLine(kind, list))
        end
    elseif mobUntil == 0 then
        Target()   -- (known by its body alone)
    end
    Remember()
end

K.On("PLAYER_TARGET_CHANGED", function()
    if not db then
        return
    end
    if db.finer ~= false then
        ns.LookAtBody(IsCreature(), K.Str(UnitName("target")), BodyFound)
    end
    Target()
    PaintTarget()
    ns.Changed()
    C_Timer.After(0.3, Remember)
end)
K.On("PLAYER_REGEN_DISABLED", function()
    if dragBox then
        dragBox:Hide()
    end
    if iconBox then
        iconBox:Hide()
        PaintIcons()
    end
    if targetBox and targetBox:IsShown() then
        targetBox:Hide()
        PaintTarget()
    end
    HideAll()
end)
K.On("PLAYER_REGEN_ENABLED", function()
    if pendingZone and db then
        -- Somewhere new, walked into mid-fight.
        pendingZone = false
        local now = GetTime()
        ShowZone(now, Seconds())
        nextRepeat = now + Every()
    end
    if db and db.stay ~= false then
        -- The fight is over and a creature is still your target: its type again.
        Target()
    end
end)

------------------------------------------------------------------------------
-- /fz probe: everything the game says about what kind of creature the
-- target is, to find where Forever keeps its finer creature types (Orc,
-- Dwarf, Plant, Swine...) that its items name.
------------------------------------------------------------------------------
local function Show(value)
    if K.IsSecret and K.IsSecret(value) then
        return "(hidden)"
    end
    return tostring(value)
end

local function All(fn, ...)
    if type(fn) ~= "function" then
        return "(no such function)"
    end
    local function Pack(...) return select("#", ...), { ... } end
    local count, result = Pack(pcall(fn, ...))
    if not result[1] then
        return "error: " .. Show(result[2])
    end
    local out = {}
    for i = 2, count do
        out[#out + 1] = Show(result[i])
    end
    return #out > 0 and table.concat(out, ", ") or "(nothing)"
end

function ns.Probe()
    local lines = {}
    local function Add(text) lines[#lines + 1] = text end
    -- 1. The game's functions about creatures (and any "subtype").
    local names = {}
    for key, value in pairs(_G) do
        if type(key) == "string" then
            if type(value) == "function" and (key:find("Creature") or key:find("ub[Tt]ype")) then
                names[#names + 1] = key
            elseif type(value) == "table" and key:find("^C_") then
                for field, inner in pairs(value) do
                    if type(field) == "string" and type(inner) == "function"
                        and (field:find("Creature") or field:find("ub[Tt]ype") or key:find("Creature")) then
                        names[#names + 1] = key .. "." .. field
                    end
                end
            end
        end
    end
    table.sort(names)
    Add("functions: " .. (#names > 0 and table.concat(names, " ") or "none"))
    -- 2. The list of creature types, if the game has one.
    local info = rawget(_G, "C_CreatureInfo")
    if type(info) == "table" and type(info.GetCreatureTypeInfo) == "function" then
        local kinds = {}
        for id = 1, 80 do
            local ok, value = pcall(info.GetCreatureTypeInfo, id)
            if ok and value ~= nil then
                local name = type(value) == "table" and (value.name or value.creatureTypeName) or value
                kinds[#kinds + 1] = id .. "=" .. Show(name)
            end
        end
        Add("creature types: " .. (#kinds > 0 and table.concat(kinds, " ") or "none listed"))
    end
    -- The game's text names for creature types.
    local strings = {}
    for key, value in pairs(_G) do
        if type(key) == "string" and type(value) == "string" and key:find("CREATURE_TYPE") and #value < 30 then
            strings[#strings + 1] = key .. "=" .. value
        end
    end
    table.sort(strings)
    Add("texts: " .. (#strings > 0 and table.concat(strings, " ") or "none"))
    -- 3. The target.
    if not UnitExists("target") then
        Add("no target: target a creature and /fz probe again for its part.")
    else
        Add("target: " .. Show(UnitName("target")))
        local _, list, by, name = TargetKinds()
        local found = {}
        for index, entry in ipairs(list) do
            found[index] = entry.label .. " (" .. tostring(by[entry.key]) .. ")"
        end
        Add("  finer kinds: " .. (#found > 0 and table.concat(found, ", ") or "none found"))
        Add("  body (model number): " .. tostring(ns.Body(name)))
        for _, name in ipairs({ "UnitCreatureType", "UnitCreatureFamily", "UnitClassification", "UnitRace", "UnitClass",
            "UnitClassBase", "UnitCreatureSubType", "UnitCreatureSubtype" }) do
            local fn = rawget(_G, name)
            if fn then
                Add("  " .. name .. ": " .. All(fn, "target"))
            end
        end
        for _, name in ipairs(names) do
            if name:find("^Unit") and not name:find("^UnitCreatureType$") and not name:find("^UnitCreatureFamily$") then
                Add("  " .. name .. ": " .. All(rawget(_G, name), "target"))
            end
        end
        local tip = rawget(_G, "C_TooltipInfo")
        if type(tip) == "table" and type(tip.GetUnit) == "function" then
            local ok, data = pcall(tip.GetUnit, "target")
            if ok and type(data) == "table" and type(data.lines) == "table" then
                for i, line in ipairs(data.lines) do
                    Add(string.format("  tooltip %d: %s%s", i, Show(line.leftText), line.rightText and ("  |  " .. Show(line.rightText)) or ""))
                end
            else
                Add("  tooltip: couldn't read it")
            end
        else
            local tooltip = rawget(_G, "GameTooltip")
            if tooltip and tooltip.SetUnit then
                tooltip:SetOwner(UIParent, "ANCHOR_NONE")
                tooltip:SetUnit("target")
                for i = 1, tooltip:NumLines() do
                    local left = rawget(_G, "GameTooltipTextLeft" .. i)
                    Add(string.format("  tooltip %d: %s", i, Show(left and left:GetText())))
                end
                tooltip:Hide()
            end
        end
    end
    ns.probeLines = lines
    db.probes = db.probes or {}
    table.insert(db.probes, lines)
    while #db.probes > 10 do
        table.remove(db.probes, 1)
    end
    for _, line in ipairs(lines) do
        K.Print(line)
    end
end

SLASH_FOREVERZONES1 = "/fz"
SLASH_FOREVERZONES2 = "/foreverzones"
SlashCmdList["FOREVERZONES"] = function(message)
    local command = (message or ""):lower():match("^%s*(%S*)")
    if not db then
        return
    end
    if command == "test" then
        ns.Test()
    elseif command == "move" then
        if K.inCombat then
            K.Print("not in combat.")
        elseif ns.Move() then
            K.Print("drag the blue box; /fz move again when it's where you want it.")
        else
            K.Print("locked in place.")
        end
    elseif command == "where" or command == "zone" then
        ns.Where()
    elseif command == "probe" then
        ns.Probe()
    elseif command == "kind" then
        local word = (message or ""):match("^%s*%S+%s+(.-)%s*$")
        local entry = ns.KindCalled(word)
        local _, _, by, name = TargetKinds()
        if not name then
            K.Print(Inside() and "in dungeons and raids the game hides which creature is which, so this only works outside." or "target a creature first.")
        elseif word and word:lower() == "forget" then
            ns.Forget(name)
            K.Print(name .. ": back to working it out.")
        elseif not entry then
            local names = {}
            for index, one in ipairs(ns.KINDS) do
                names[index] = one.label
            end
            K.Print("/fz kind and one of: " .. table.concat(names, ", ") .. ". Again to take it off; /fz kind forget to undo.")
        else
            local yes = not by[entry.key]
            ns.Tell(name, entry.key, yes)
            K.Print(name .. (yes and ": now " or ": no longer ") .. entry.label .. ".")
        end
    elseif command == "reset" then
        ns.Reset()
        K.Print("settings and position are back to how they came.")
    elseif command == "help" or command == "?" then
        K.Print("/fz: settings. /fz where: what type of place this is. /fz test: both lines. /fz move: move them. /fz kind plant: says your target is one (again: isn't). /fz probe: what the game says about your target's kind. /fz reset: start over.")
    else
        ns.ToggleOptions()
    end
end

------------------------------------------------------------------------------
-- For other addons (TrinketSwapper's rules): what this place and the target
-- are. ForeverZonesAPI.OnChange(fn) calls fn() when either may have changed.
------------------------------------------------------------------------------
local listeners = {}
function ns.Changed()
    for _, fn in ipairs(listeners) do
        pcall(fn)
    end
end

ForeverZonesAPI = {
    version = 1,
    -- Every type of place and finer kind there is: { key, label }, in order.
    Places = function()
        local list = {}
        for index, entry in ipairs(TYPES) do
            list[index] = { key = entry.key, label = entry.label }
        end
        return list
    end,
    Kinds = function()
        local list = {}
        for index, entry in ipairs(ns.KINDS) do
            list[index] = { key = entry.key, label = entry.label }
        end
        return list
    end,
    -- The keys of the types this place is, in order.
    Here = function()
        local keys = {}
        for index, entry in ipairs((Here())) do
            keys[index] = entry.key
        end
        return keys
    end,
    -- The target's type and the keys of its finer kinds; nil when it isn't a
    -- creature you can fight, or the game hides what it is.
    Target = function()
        if not db then
            return nil
        end
        local kind, list = TargetKinds()
        if K.IsSecret(kind) then
            kind = nil
        end
        local keys = {}
        for index, entry in ipairs(list) do
            keys[index] = entry.key
        end
        if not kind and #keys == 0 then
            return nil
        end
        return kind, keys
    end,
    OnChange = function(fn)
        listeners[#listeners + 1] = fn
    end,
}

ns.internals = {
    Here = Here,
    Frame = function() return frame end,
    Times = function() return zoneUntil, mobUntil, nextRepeat end,
    DragBox = function() return dragBox end,
    status = status,
}
