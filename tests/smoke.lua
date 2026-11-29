-- Copyright (c) 2026 Manuel Hilgert <hilman2@gmail.com>

-- Smoke-Test: lädt das Addon gegen eine nachgebaute Spiel-API und prüft für
-- den Hauptpfad, welche Tooltips erscheinen, was in ihnen steht und woran sie
-- hängen. Aufruf aus dem Projektroot:
--   lua5.1 tests/smoke.lua

-- Itemdaten der Testwelt, nach Link. loaded = false stellt ein Item dar,
-- dessen Daten der Client noch nicht geladen hat. width ist die Breite des
-- Tooltips, der das Item zeigt.
local ITEMS = {
    ["[Neuer Helm]"] = { id = 1, loc = "INVTYPE_HEAD" },
    ["[Alter Helm]"] = { id = 2, loc = "INVTYPE_HEAD" },
    ["[Bankhelm]"] = { id = 3, loc = "INVTYPE_HEAD" },
    ["[Fremder Helm]"] = { id = 4, loc = "INVTYPE_HEAD", loaded = false },
    ["[Neuer Ring]"] = { id = 10, loc = "INVTYPE_FINGER" },
    ["[Ring A]"] = { id = 11, loc = "INVTYPE_FINGER" },
    ["[Ring B]"] = { id = 12, loc = "INVTYPE_FINGER" },
    ["[Zweihänder]"] = { id = 20, loc = "INVTYPE_2HWEAPON" },
    ["[Schwert]"] = { id = 21, loc = "INVTYPE_WEAPON" },
    ["[Schild]"] = { id = 22, loc = "INVTYPE_SHIELD", width = 260 },
    ["[Dolch]"] = { id = 23, loc = "INVTYPE_WEAPON" },
    ["[Trank]"] = { id = 30, loc = "INVTYPE_NON_EQUIP_IGNORE" },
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

-- Die Sets, aus denen die Szenen unten ihre Auswahl treffen: Positionen und
-- Item-IDs je Ausrüstungsplatz. -1 heißt fehlendes Item, 0 geleerter Platz,
-- 1 ignorierter Platz.
local ALL_SETS = {
    Tank = { locations = { [1] = 100, [11] = 110, [12] = 111, [16] = 120, [17] = 121 } },
    PvP = { locations = { [1] = 100, [11] = 110, [12] = 1, [16] = 120, [17] = 122 } },
    Heal = { locations = { [1] = 101, [11] = 1, [12] = 1, [16] = 1, [17] = 1 } },
    Farm = { locations = { [1] = 1, [11] = 1, [12] = 1 } },
    Angeln = { locations = { [1] = 0 } },
    Bank = { locations = { [1] = 102 }, itemIDs = { [1] = 3 } },
    Alt = { locations = { [1] = -1 }, itemIDs = { [1] = 4 } },
}

-- Die Namen der Sets, die der Charakter in der laufenden Szene hat, in der
-- Reihenfolge des Ausrüstungsmanagers.
local sets = {}

INVSLOT_HEAD, INVSLOT_NECK, INVSLOT_SHOULDER, INVSLOT_CHEST = 1, 2, 3, 5
INVSLOT_WAIST, INVSLOT_LEGS, INVSLOT_FEET, INVSLOT_WRIST, INVSLOT_HAND = 6, 7, 8, 9, 10
INVSLOT_FINGER1, INVSLOT_FINGER2, INVSLOT_TRINKET1, INVSLOT_TRINKET2 = 11, 12, 13, 14
INVSLOT_BACK, INVSLOT_MAINHAND, INVSLOT_OFFHAND, INVSLOT_RANGED = 15, 16, 17, 18
EQUIPMENT_SET_EMPTY_SLOT, EQUIPMENT_SET_IGNORED_SLOT, EQUIPMENT_SET_ITEM_MISSING = 0, 1, -1
ITEM_DELTA_DESCRIPTION = "Bei Ersatz:"
ITEM_DELTA_MULTIPLE_COMPARISON_DESCRIPTION = "Bei Ersatz beider:"

function GetLocale()
    return "deDE"
end

function GetScreenWidth()
    return 1920
end

C_Item = {
    GetItemInfoInstant = function(link)
        local item = ITEMS[link]
        if item then
            return item.id, nil, nil, item.loc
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
        for i in ipairs(sets) do
            ids[i] = i
        end
        return ids
    end,
    GetEquipmentSetInfo = function(setID)
        return sets[setID], 1000 + setID
    end,
    GetItemLocations = function(setID)
        return ALL_SETS[sets[setID]].locations
    end,
    GetItemIDs = function(setID)
        return ALL_SETS[sets[setID]].itemIDs or {}
    end,
}

function SortEquipmentSetIDs(ids)
    return ids
end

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

-- Die Tooltipdaten der Testwelt sind nur der Link und die Quelle, aus der
-- sie gelesen wurden. So zeigt die Ausgabe, welchen Weg das Addon nahm.
C_TooltipInfo = {
    GetHyperlink = function(link)
        return { link = link, text = link }
    end,
    GetBagItem = function(bag, slot)
        local link = C_Container.GetContainerItemLink(bag, slot)
        return { link = link, text = link .. " (Tasche)" }
    end,
    GetInventoryItem = function(unit, slot)
        local link = GetInventoryItemLink(unit, slot)
        return { link = link, text = link .. " (angelegt)" }
    end,
}

C_TooltipComparison = {
    GetItemComparisonDelta = function(new, old, paired, addPaired)
        local text = new.hyperlink .. " statt " .. old.hyperlink
        if paired then
            text = text .. (addPaired and " mit " or " und ") .. paired.hyperlink
        end
        return { text }
    end,
}

local processed = 0
local function NewFrame(name, left, right)
    local frame = { name = name, lines = {}, points = {}, shown = false }
    frame.CompareHeader = {
        Show = function() end,
        SetWidth = function() end,
        Label = {
            SetText = function(_, text)
                frame.header = text
            end,
            GetWidth = function()
                return 50
            end,
        },
    }
    function frame.SetOwner() end
    function frame.SetFrameStrata() end
    function frame.SetClampedToScreen() end
    function frame:ClearAllPoints()
        self.points = {}
    end
    function frame:ClearLines()
        self.lines = {}
        self.width = 200
    end
    function frame:AddLine(text)
        self.lines[#self.lines + 1] = text
    end
    function frame:ProcessInfo(info)
        processed = processed + 1
        self.lines[#self.lines + 1] = info.tooltipData.text
        self.width = ITEMS[info.tooltipData.link].width or 200
    end
    function frame:SetPoint(point, relative, relativePoint, x, y)
        self.points[#self.points + 1] =
            ("%s an %s %s %+d %+d"):format(point, relative.name, relativePoint, x, y)
    end
    function frame:Show()
        self.shown = true
    end
    function frame:Hide()
        self.shown = false
    end
    function frame:IsShown()
        return self.shown
    end
    function frame:GetWidth()
        return self.width
    end
    function frame.GetLeft()
        return left
    end
    function frame.GetRight()
        return right
    end
    return frame
end

-- Ein Rahmen der Einstellungsseite: merkt sich Text, Haken, Sichtbarkeit und
-- Skripte und nimmt alles andere stillschweigend hin.
local function NewWidget()
    local widget = { shown = true, scripts = {} }
    local function ignore() end
    widget.SetPoint, widget.SetJustifyH = ignore, ignore
    widget.SetFontObject, widget.RegisterEvent = ignore, ignore
    function widget:SetText(text)
        self.text = text
    end
    function widget:SetShown(shown)
        self.shown = shown
    end
    function widget:Show()
        self.shown = true
    end
    function widget:Hide()
        self.shown = false
    end
    function widget:IsShown()
        return self.shown
    end
    function widget:SetChecked(checked)
        self.checked = checked
    end
    function widget:GetChecked()
        return self.checked
    end
    function widget:SetScript(name, script)
        self.scripts[name] = script
    end
    function widget.CreateFontString()
        return NewWidget()
    end
    return widget
end

-- created sind die Tooltips des Addons, checks die Checkboxen seiner
-- Einstellungsseite, jeweils in der Reihenfolge, in der es sie anlegt.
local created, checks = {}, {}
function CreateFrame(frameType, name)
    if frameType == "GameTooltip" then
        created[#created + 1] = NewFrame(name)
        return created[#created]
    end
    local widget = NewWidget()
    if frameType == "CheckButton" then
        widget.Text = NewWidget()
        checks[#checks + 1] = widget
    end
    return widget
end
UIParent = {}

C_AddOns = {
    GetAddOnMetadata = function()
        return "Set Compare"
    end,
}
function CreateSimpleTextureMarkup(file)
    return "<" .. file .. ">"
end

local settingsPanel, openedCategory
Settings = {
    RegisterCanvasLayoutCategory = function(frame, name)
        settingsPanel = frame
        return {
            GetID = function()
                return name
            end,
        }
    end,
    RegisterAddOnCategory = function() end,
    OpenToCategory = function(id)
        openedCategory = id
    end,
}
SlashCmdList = {}

local function AddLine(tip, text)
    tip:AddLine(text)
end
GameTooltip_AddNormalLine = AddLine
GameTooltip_AddHighlightLine = AddLine
GameTooltip_AddDisabledLine = AddLine
function GameTooltip_AddBlankLineToTooltip(tip)
    tip:AddLine("")
end

-- Der Tooltip des Spiels steht in der Bildschirmmitte, sein erster
-- Vergleichstooltip rechts daneben.
GameTooltip = NewFrame("GameTooltip", 800, 1000)
GameTooltip.shoppingTooltips = {
    NewFrame("ShoppingTooltip1", 1000, 1200),
    NewFrame("ShoppingTooltip2", 1200, 1400),
}
-- Der Tooltip für Chatlinks steht am rechten Bildschirmrand.
ItemRefTooltip = NewFrame("ItemRefTooltip", 1700, 1900)
ItemRefTooltip.shoppingTooltips = { NewFrame("ItemRefShoppingTooltip1"), NewFrame("ItemRefShoppingTooltip2") }

TooltipUtil = {
    GetDisplayedItem = function(tooltip)
        return nil, tooltip.link
    end,
}
TooltipComparisonManager = {
    CompareItem = function() end,
    Clear = function() end,
}
function hooksecurefunc(tbl, name, hook)
    local original = tbl[name]
    tbl[name] = function(...)
        original(...)
        hook(...)
    end
end

local ns = {}
for _, file in ipairs({ "Locales.lua", "Compare.lua", "Tooltip.lua", "Settings.lua" }) do
    assert(loadfile("SetCompare/" .. file))("SetCompare", ns)
end

local failures = 0
local function Check(what, got, want)
    if got ~= want then
        failures = failures + 1
        print("FEHLER: " .. what .. "\n--- erwartet\n" .. want .. "\n--- erhalten\n" .. got .. "\n")
    end
end

-- Beschreibt alle sichtbaren Tooltips des Addons, einen je Zeile:
-- Beschriftung, Inhalt und Verankerung.
local function Visible()
    local out = {}
    for _, tip in ipairs(created) do
        if tip.shown then
            out[#out + 1] = ("%s: %s @ %s"):format(
                tip.header, table.concat(tip.lines, " | "), table.concat(tip.points, "; "))
        end
    end
    return table.concat(out, "\n")
end

-- Stellt die Lage her, in der das Spiel zu link vergleicht, und prüft, was
-- das Addon daraufhin zeigt.
local function Expect(what, tooltip, link, setNames, expected)
    TooltipComparisonManager:Clear()
    sets = setNames
    tooltip.link = link
    TooltipComparisonManager:CompareItem({ hyperlink = link }, tooltip)
    Check(what, Visible(), table.concat(expected, "\n"))
end

GameTooltip.shoppingTooltips[1].shown = true

Expect("Helm: nur die ersten drei Sets, gleiche Items in einer Spalte",
    GameTooltip, "[Neuer Helm]", { "Tank", "PvP", "Bank", "Angeln" }, {
        "Tank, PvP: [Alter Helm] (angelegt) |  | Bei Ersatz: | [Neuer Helm] statt [Alter Helm]"
            .. " @ TOPLEFT an ShoppingTooltip1 TOPRIGHT +0 +0",
        "Bank: [Bankhelm] |  | Bei Ersatz: | [Neuer Helm] statt [Bankhelm]"
            .. " |  | Nicht im Inventar. Das sind die Grundwerte des Items."
            .. " @ TOPLEFT an SetCompareTooltip1 TOPRIGHT +0 +0",
    })

Expect("Helm: enthaltenes Item, leerer Platz, ungeladenes Item",
    GameTooltip, "[Neuer Helm]", { "Heal", "Angeln", "Alt" }, {
        "Angeln: Leerer Platz @ TOPLEFT an ShoppingTooltip1 TOPRIGHT +0 +0",
        "Alt: Itemdaten werden geladen. Erneut auf das Item zeigen."
            .. " @ TOPLEFT an SetCompareTooltip1 TOPRIGHT +0 +0",
    })

Expect("Zweihänder: Waffenhand und Schildhand untereinander, Werte am oberen",
    GameTooltip, "[Zweihänder]", { "Tank", "PvP" }, {
        "Tank: [Schwert] (angelegt) |  | Bei Ersatz beider: | [Zweihänder] statt [Schwert] und [Schild]"
            .. " @ TOPLEFT an ShoppingTooltip1 TOPRIGHT +0 +0",
        "Tank: [Schild] (angelegt) @ TOPLEFT an SetCompareTooltip1 BOTTOMLEFT +0 -24",
        "PvP: [Schwert] (angelegt) |  | Bei Ersatz beider: | [Zweihänder] statt [Schwert] und [Dolch]"
            .. " @ TOPLEFT an SetCompareTooltip1 TOPRIGHT +60 +0",
        "PvP: [Dolch] (Tasche) @ TOPLEFT an SetCompareTooltip3 BOTTOMLEFT +0 -24",
    })

Expect("Einhandwaffe: Schildhand nur gegen eine Waffe, enthaltenes Item ohne Spalte",
    GameTooltip, "[Dolch]", { "Tank", "PvP" }, {
        "Tank: [Schwert] (angelegt) |  | Bei Ersatz: | [Dolch] statt [Schwert]"
            .. " @ TOPLEFT an ShoppingTooltip1 TOPRIGHT +0 +0",
    })

Expect("Ring am rechten Rand: je Ringplatz ein Tooltip, Spalten nach links",
    ItemRefTooltip, "[Neuer Ring]", { "Tank", "PvP", "Farm" }, {
        "Tank: [Ring A] (angelegt) |  | Bei Ersatz: | [Neuer Ring] statt [Ring A]"
            .. " @ TOPRIGHT an ItemRefTooltip TOPLEFT +0 +0",
        "Tank: [Ring B] (angelegt) |  | Bei Ersatz: | [Neuer Ring] statt [Ring B]"
            .. " @ TOPRIGHT an SetCompareTooltip1 BOTTOMRIGHT +0 -24",
        "PvP: [Ring A] (angelegt) |  | Bei Ersatz: | [Neuer Ring] statt [Ring A]"
            .. " @ TOPRIGHT an SetCompareTooltip1 TOPLEFT +0 +0",
    })

Expect("Nicht anlegbares Item", GameTooltip, "[Trank]", { "Tank", "PvP" }, {})

local other = NewFrame("AndererTooltip", 0, 200)
other.shoppingTooltips = {}
Expect("Fremder Tooltip bleibt ohne Spalten", other, "[Neuer Helm]", { "Tank" }, {})

-- Das Spiel ruft CompareItem mehrmals pro Sekunde auf, solange die Maus auf
-- dem Item steht. Die Tooltips werden dabei nur einmal gebaut.
Expect("Helm, erster Aufruf", GameTooltip, "[Neuer Helm]", { "Tank" }, {
    "Tank: [Alter Helm] (angelegt) |  | Bei Ersatz: | [Neuer Helm] statt [Alter Helm]"
        .. " @ TOPLEFT an ShoppingTooltip1 TOPRIGHT +0 +0",
})
local before = processed
TooltipComparisonManager:CompareItem({ hyperlink = "[Neuer Helm]" }, GameTooltip)
Check("Wiederholter Aufruf baut nicht neu", tostring(processed), tostring(before))

-- Wandert die Maus von einem Item direkt auf das nächste, kommt kein Clear
-- dazwischen. Die Tooltips, die das neue Item nicht mehr braucht, müssen
-- trotzdem verschwinden.
sets = { "Tank", "PvP" }
GameTooltip.link = "[Zweihänder]"
TooltipComparisonManager:CompareItem({ hyperlink = "[Zweihänder]" }, GameTooltip)
GameTooltip.link = "[Dolch]"
TooltipComparisonManager:CompareItem({ hyperlink = "[Dolch]" }, GameTooltip)
Check("Wechsel des Items ohne Clear", Visible(),
    "Tank: [Schwert] (angelegt) |  | Bei Ersatz: | [Dolch] statt [Schwert]"
        .. " @ TOPLEFT an ShoppingTooltip1 TOPRIGHT +0 +0")

TooltipComparisonManager:Clear(ItemRefTooltip)
Check("Clear für einen anderen Tooltip lässt die Spalten stehen", tostring(Visible() ~= ""), "true")
TooltipComparisonManager:Clear(GameTooltip)
Check("Clear blendet die Spalten aus", Visible(), "")

-- Die Einstellungsseite: eine Checkbox je Set, angehakt sind in der Vorgabe
-- die obersten drei.
local function Checkboxes()
    local out = {}
    for _, check in ipairs(checks) do
        if check.shown then
            out[#out + 1] = (check.checked and "[x] " or "[ ] ") .. check.Text.text
        end
    end
    return table.concat(out, "\n")
end

sets = { "Tank", "PvP", "Bank", "Angeln" }
settingsPanel.scripts.OnShow(settingsPanel)
Check("Einstellungen: Vorgabe", Checkboxes(),
    "[x] <1001> Tank\n[x] <1002> PvP\n[x] <1003> Bank\n[ ] <1004> Angeln")

-- Der Spieler nimmt den Haken bei Tank weg und setzt ihn bei Angeln.
checks[1].checked = false
checks[1].scripts.OnClick(checks[1])
checks[4].checked = true
checks[4].scripts.OnClick(checks[4])
Expect("Helm nach eigener Auswahl: ohne Tank, mit Angeln",
    GameTooltip, "[Neuer Helm]", sets, {
        "PvP: [Alter Helm] (angelegt) |  | Bei Ersatz: | [Neuer Helm] statt [Alter Helm]"
            .. " @ TOPLEFT an ShoppingTooltip1 TOPRIGHT +0 +0",
        "Bank: [Bankhelm] |  | Bei Ersatz: | [Neuer Helm] statt [Bankhelm]"
            .. " |  | Nicht im Inventar. Das sind die Grundwerte des Items."
            .. " @ TOPLEFT an SetCompareTooltip1 TOPRIGHT +0 +0",
        "Angeln: Leerer Platz @ TOPLEFT an SetCompareTooltip2 TOPRIGHT +0 +0",
    })

-- Fällt ein Set weg, verschwindet seine Checkbox beim nächsten Öffnen.
sets = { "Tank", "PvP" }
settingsPanel.scripts.OnShow(settingsPanel)
Check("Einstellungen: Auswahl bleibt, weggefallene Sets verschwinden", Checkboxes(),
    "[ ] <1001> Tank\n[x] <1002> PvP")

settingsPanel:OnDefault()
Check("Einstellungen: Standard wiederherstellen", Checkboxes(), "[x] <1001> Tank\n[x] <1002> PvP")

SlashCmdList.SETCOMPARE("")
Check("Slash-Befehl öffnet die Einstellungsseite", tostring(openedCategory), "Set Compare")

if failures > 0 then
    os.exit(1)
end
print("smoke: ok")
