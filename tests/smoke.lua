-- Copyright (c) 2026 Manuel Hilgert <hilman2@gmail.com>

-- Smoke-Test: lädt das Addon gegen eine nachgebaute Spiel-API und prüft die
-- Tooltipzeilen für den Hauptpfad. Aufruf aus dem Projektroot:
--   lua5.1 tests/smoke.lua

-- Itemdaten der Testwelt, nach Link. loaded = false stellt ein Item dar,
-- dessen Daten der Client noch nicht geladen hat.
local ITEMS = {
    ["[Neuer Helm]"] = { id = 1, loc = "INVTYPE_HEAD", stats = { STA = 20, AGI = 5 } },
    ["[Alter Helm]"] = { id = 2, loc = "INVTYPE_HEAD", stats = { STA = 10, STR = 4 } },
    ["[Bankhelm]"] = { id = 3, loc = "INVTYPE_HEAD", stats = { STA = 20, AGI = 5, ARMOR = 7 } },
    ["[Fremder Helm]"] = { id = 4, loc = "INVTYPE_HEAD", stats = { STA = 1 }, loaded = false },
    ["[Neuer Ring]"] = { id = 10, loc = "INVTYPE_FINGER", stats = { STA = 5 } },
    ["[Ring A]"] = { id = 11, loc = "INVTYPE_FINGER", stats = { STA = 3 } },
    ["[Ring B]"] = { id = 12, loc = "INVTYPE_FINGER", stats = { AGI = 2 } },
    ["[Zweihänder]"] = { id = 20, loc = "INVTYPE_2HWEAPON", stats = { STR = 30, DPS = 50.5 } },
    ["[Schwert]"] = { id = 21, loc = "INVTYPE_WEAPON", stats = { STR = 10, DPS = 30.2 } },
    ["[Schild]"] = { id = 22, loc = "INVTYPE_SHIELD", stats = { STA = 8, ARMOR = 100 } },
    ["[Dolch]"] = { id = 23, loc = "INVTYPE_WEAPON", stats = { AGI = 6, DPS = 20.1 } },
    ["[Trank]"] = { id = 30, loc = "INVTYPE_NON_EQUIP_IGNORE", stats = {} },
}

local function ByID(itemID)
    for link, item in pairs(ITEMS) do
        if item.id == itemID then
            return link, item
        end
    end
end

-- Die Positionen der Testwelt. Der echte Client packt Ort und Platz in eine
-- Zahl, die EquipmentManager_GetLocationData wieder zerlegt. Hier ist die
-- Zahl nur ein Schlüssel in diese Tabelle.
local PLACES = {
    [100] = { isPlayer = true, slot = 1, link = "[Alter Helm]" },
    [101] = { isBags = true, bag = 0, slot = 3, link = "[Neuer Helm]" },
    [102] = { isBank = true, isBags = true, bag = 6, slot = 1 },
    [110] = { isPlayer = true, slot = 11, link = "[Ring A]" },
    [111] = { isPlayer = true, slot = 12, link = "[Ring B]" },
    [120] = { isPlayer = true, slot = 16, link = "[Schwert]" },
    [121] = { isPlayer = true, slot = 17, link = "[Schild]" },
    [122] = { isBags = true, bag = 1, slot = 1, link = "[Dolch]" },
}

-- Die Sets der Testwelt: Name, Positionen und Item-IDs je Ausrüstungsplatz.
-- -1 heißt fehlendes Item, 0 geleerter Platz, 1 ignorierter Platz.
local SETS = {
    { name = "Tank", locations = { [1] = 100, [11] = 110, [12] = 111, [16] = 120, [17] = 121 } },
    { name = "PvP", locations = { [1] = 100, [11] = 110, [12] = 1, [16] = 120, [17] = 122 } },
    { name = "Heal", locations = { [1] = 101, [11] = 1, [12] = 1, [16] = 1, [17] = 1 } },
    { name = "Farm", locations = { [1] = 1 } },
    { name = "Angeln", locations = { [1] = 0 } },
    { name = "Bank", locations = { [1] = 102 }, itemIDs = { [1] = 3 } },
    { name = "Alt", locations = { [1] = -1 }, itemIDs = { [1] = 4 } },
}

INVSLOT_HEAD, INVSLOT_NECK, INVSLOT_SHOULDER, INVSLOT_CHEST = 1, 2, 3, 5
INVSLOT_WAIST, INVSLOT_LEGS, INVSLOT_FEET, INVSLOT_WRIST, INVSLOT_HAND = 6, 7, 8, 9, 10
INVSLOT_FINGER1, INVSLOT_FINGER2, INVSLOT_TRINKET1, INVSLOT_TRINKET2 = 11, 12, 13, 14
INVSLOT_BACK, INVSLOT_MAINHAND, INVSLOT_OFFHAND, INVSLOT_RANGED = 15, 16, 17, 18
EQUIPMENT_SET_EMPTY_SLOT, EQUIPMENT_SET_IGNORED_SLOT, EQUIPMENT_SET_ITEM_MISSING = 0, 1, -1

STA, AGI, STR, ARMOR, DPS = "Ausdauer", "Beweglichkeit", "Stärke", "Rüstung", "Schaden pro Sekunde"

function GetLocale()
    return "deDE"
end

C_Item = {
    GetItemInfoInstant = function(link)
        local item = ITEMS[link]
        if item then
            return item.id, nil, nil, item.loc
        end
    end,
    GetItemStats = function(link)
        local item = ITEMS[link]
        if item and item.loaded ~= false then
            return item.stats
        end
    end,
    GetItemInfo = function(itemID)
        local link, item = ByID(itemID)
        if item and item.loaded ~= false then
            return link, link
        end
    end,
    RequestLoadItemDataByID = function() end,
}

C_EquipmentSet = {
    GetEquipmentSetIDs = function()
        local ids = {}
        for i in ipairs(SETS) do
            ids[i] = i
        end
        return ids
    end,
    GetEquipmentSetInfo = function(setID)
        return SETS[setID].name
    end,
    GetItemLocations = function(setID)
        return SETS[setID].locations
    end,
    GetItemIDs = function(setID)
        return SETS[setID].itemIDs or {}
    end,
}

function EquipmentManager_GetLocationData(location)
    return PLACES[location]
end

C_Container = {
    GetContainerItemLink = function(bag, slot)
        for _, place in pairs(PLACES) do
            if place.isBags and place.bag == bag and place.slot == slot then
                return place.link
            end
        end
    end,
}

function GetInventoryItemLink(_, slot)
    for _, place in pairs(PLACES) do
        if not place.isBags and place.slot == slot then
            return place.link
        end
    end
end

local postCall
Enum = { TooltipDataType = { Item = 0 } }
TooltipDataProcessor = {
    AddTooltipPostCall = function(_, callback)
        postCall = callback
    end,
}
TooltipUtil = {
    GetDisplayedItem = function(tooltip)
        return nil, tooltip.link
    end,
}

local function NewTooltip()
    return {
        lines = {},
        AddLine = function(self, text)
            -- Die Farbcodes sind für den Vergleich nur Ballast. Was grün und
            -- was rot ist, sagt schon das Vorzeichen.
            text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
            self.lines[#self.lines + 1] = text
        end,
    }
end
GameTooltip = NewTooltip()
ItemRefTooltip = NewTooltip()

local ns = {}
for _, file in ipairs({ "Locales.lua", "Compare.lua", "Tooltip.lua" }) do
    assert(loadfile("ForeverCompareStats/" .. file))("ForeverCompareStats", ns)
end

local failures = 0
local function Expect(what, tooltip, link, expected)
    tooltip.lines = {}
    tooltip.link = link
    postCall(tooltip)
    local got = table.concat(tooltip.lines, "\n")
    local want = table.concat(expected, "\n")
    if got ~= want then
        failures = failures + 1
        print("FEHLER: " .. what .. "\n--- erwartet\n" .. want .. "\n--- erhalten\n" .. got .. "\n")
    end
end

Expect("Helm gegen alle Sets", GameTooltip, "[Neuer Helm]", {
    " ",
    "Ausrüstungssets",
    "Tank, PvP: [Alter Helm]",
    "  +10 Ausdauer  +5 Beweglichkeit  -4 Stärke",
    "Heal: bereits im Set",
    "Angeln: leerer Platz",
    "  +20 Ausdauer  +5 Beweglichkeit",
    "Bank: [Bankhelm] (nicht im Inventar, Grundwerte)",
    "  -7 Rüstung",
    "Alt: Itemdaten werden geladen, erneut zeigen",
})

Expect("Ring gegen beide Ringplätze", GameTooltip, "[Neuer Ring]", {
    " ",
    "Ausrüstungssets",
    "Tank, PvP: [Ring A]",
    "  +2 Ausdauer",
    "Tank: [Ring B]",
    "  +5 Ausdauer  -2 Beweglichkeit",
})

Expect("Zweihänder gegen Waffenhand und Schildhand zusammen", GameTooltip, "[Zweihänder]", {
    " ",
    "Ausrüstungssets",
    "Tank: [Schwert] + [Schild]",
    "  +20.3 Schaden pro Sekunde  +20 Stärke  -8 Ausdauer  -100 Rüstung",
    "PvP: [Schwert] + [Dolch]",
    "  +0.2 Schaden pro Sekunde  +20 Stärke  -6 Beweglichkeit",
})

Expect("Einhandwaffe: Schildhand nur gegen eine Waffe", ItemRefTooltip, "[Schwert]", {
    " ",
    "Ausrüstungssets",
    "Tank, PvP: bereits im Set",
})

Expect("Einhandwaffe gegen Waffenhand und beidhändig geführten Dolch", GameTooltip, "[Dolch]", {
    " ",
    "Ausrüstungssets",
    "Tank: [Schwert]",
    "  +6 Beweglichkeit  -10.1 Schaden pro Sekunde  -10 Stärke",
    "PvP: bereits im Set",
})

Expect("Nicht anlegbares Item", GameTooltip, "[Trank]", {})
Expect("Vergleichstooltip des Spiels bleibt unberührt", NewTooltip(), "[Neuer Helm]", {})

if failures > 0 then
    os.exit(1)
end
print("smoke: ok")
