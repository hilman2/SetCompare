-- Copyright (c) 2026 Manuel Hilgert <hilman2@gmail.com>

-- Smoke-Test: lädt das Addon gegen eine nachgebaute Spiel-API und prüft für
-- den Hauptpfad, welche Tooltips erscheinen, was in ihnen steht und woran sie
-- hängen. Aufruf aus dem Projektroot:
--   lua5.1 tests/smoke.lua

-- Itemdaten der Testwelt, nach Link. loaded = false stellt ein Item dar,
-- dessen Daten der Client noch nicht geladen hat. width und height sind die
-- Maße des Tooltips, der das Item zeigt, ohne Angabe 200 mal 150.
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
    ["[Schild]"] = { id = 22, loc = "INVTYPE_SHIELD", width = 260, height = 300 },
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
EQUIPPED = "Angelegt"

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

-- Ein Tooltip der Testwelt. rect sind seine Kanten auf dem Bildschirm, left,
-- right, top und bottom, gemessen von der linken unteren Ecke. Ohne rect hat
-- das Spiel den Tooltip noch nicht platziert.
local processed = 0
local function NewFrame(name, rect)
    local frame = { name = name, lines = {}, points = {}, shown = false, rect = rect or {} }
    frame.width, frame.height = 200, 150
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
        self.width, self.height = 200, 150
    end
    function frame:AddLine(text)
        self.lines[#self.lines + 1] = text
    end
    function frame:ProcessInfo(info)
        processed = processed + 1
        self.lines[#self.lines + 1] = info.tooltipData.text
        self.width = ITEMS[info.tooltipData.link].width or 200
        self.height = ITEMS[info.tooltipData.link].height or 150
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
    function frame:GetHeight()
        return self.height
    end
    function frame:GetLeft()
        return self.rect.left
    end
    function frame:GetRight()
        return self.rect.right
    end
    function frame:GetTop()
        return self.rect.top
    end
    function frame:GetBottom()
        return self.rect.bottom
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
-- Der Bildschirm der Testwelt ist 1920 mal 1080 groß. Ein Drittel seiner Höhe
-- sind 360.
UIParent = {
    name = "UIParent",
    GetWidth = function()
        return 1920
    end,
    GetHeight = function()
        return 1080
    end,
}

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

-- Der Tooltip des Spiels steht oben in der Bildschirmmitte, über dem unteren
-- Drittel.
local HIGH = { left = 800, right = 1000, top = 900, bottom = 700 }
GameTooltip = NewFrame("GameTooltip", HIGH)
GameTooltip.shoppingTooltips = { NewFrame("ShoppingTooltip1"), NewFrame("ShoppingTooltip2") }
-- Der Tooltip für Chatlinks steht unten in der Bildschirmmitte, dort, wo die
-- Reihe der Vergleichstooltips ihren Platz hat.
ItemRefTooltip = NewFrame("ItemRefTooltip", { left = 900, right = 1100, top = 400, bottom = 200 })
ItemRefTooltip.shoppingTooltips = { NewFrame("ItemRefShoppingTooltip1"), NewFrame("ItemRefShoppingTooltip2") }

TooltipUtil = {
    GetDisplayedItem = function(tooltip)
        return nil, tooltip.link
    end,
}
-- Welche seiner beiden Vergleichstooltips das Spiel in der laufenden Szene
-- zeigt: den ersten für das angelegte Item, den zweiten für ein zweites, etwa
-- den anderen Ring.
local equipped = { true, false }

-- Der Vergleich des Spiels, so weit das Addon ihn sieht: CompareItem merkt
-- sich Tooltip und Item und ruft AnchorShoppingTooltips, das die
-- Vergleichstooltips zeigt und neben den Tooltip des Items setzt.
TooltipComparisonManager = {
    CompareItem = function(self, comparisonItem, tooltip)
        self.tooltip, self.comparisonItem = tooltip, comparisonItem
        self:AnchorShoppingTooltips()
    end,
    AnchorShoppingTooltips = function(self)
        for i, shopping in ipairs(self.tooltip.shoppingTooltips) do
            shopping.shown = equipped[i]
            shopping.header = EQUIPPED
            shopping.lines = { "vom Spiel" }
            shopping.points = { "neben " .. self.tooltip.name }
        end
    end,
    Clear = function(self, tooltip)
        if self.tooltip and (self.tooltip == tooltip or not tooltip) then
            for _, shopping in ipairs(self.tooltip.shoppingTooltips) do
                shopping.shown = false
            end
            self.tooltip, self.comparisonItem = nil, nil
        end
    end,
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

-- Beschreibt alle sichtbaren Vergleichstooltips, einen je Zeile: Beschriftung,
-- Inhalt und Verankerung. Zuerst kommen die des Spiels, dann die des Addons.
local function Visible()
    local out = {}
    local function Describe(tips)
        for _, tip in ipairs(tips) do
            if tip.shown then
                out[#out + 1] = ("%s: %s @ %s"):format(
                    tip.header, table.concat(tip.lines, " | "), table.concat(tip.points, "; "))
            end
        end
    end
    Describe(GameTooltip.shoppingTooltips)
    Describe(ItemRefTooltip.shoppingTooltips)
    Describe(created)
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

-- Die Reihe aus dem Vergleich des Spiels und zwei Spalten ist 600 breit und
-- beginnt damit in der Bildschirmmitte bei 660. Ihre Oberkante liegt auf
-- einem Drittel der Bildschirmhöhe.
local GAME = "Angelegt: vom Spiel @ TOPLEFT an UIParent BOTTOMLEFT "

Expect("Helm: nur die ersten drei Sets, gleiche Items in einer Spalte",
    GameTooltip, "[Neuer Helm]", { "Tank", "PvP", "Bank", "Angeln" }, {
        GAME .. "+660 +360",
        "Tank, PvP: [Alter Helm] (angelegt) |  | Bei Ersatz: | [Neuer Helm] statt [Alter Helm]"
            .. " @ TOPLEFT an UIParent BOTTOMLEFT +860 +360",
        "Bank: [Bankhelm] |  | Bei Ersatz: | [Neuer Helm] statt [Bankhelm]"
            .. " |  | Nicht im Inventar. Das sind die Grundwerte des Items."
            .. " @ TOPLEFT an UIParent BOTTOMLEFT +1060 +360",
    })

Expect("Helm: enthaltenes Item, leerer Platz, ungeladenes Item",
    GameTooltip, "[Neuer Helm]", { "Heal", "Angeln", "Alt" }, {
        GAME .. "+660 +360",
        "Angeln: Leerer Platz @ TOPLEFT an UIParent BOTTOMLEFT +860 +360",
        "Alt: Itemdaten werden geladen. Erneut auf das Item zeigen."
            .. " @ TOPLEFT an UIParent BOTTOMLEFT +1060 +360",
    })

-- Die Spalte von Tank ist mit dem Schild 474 hoch und passt nicht unter ein
-- Drittel der Bildschirmhöhe. Die Reihe rückt deshalb nach oben auf 482.
Expect("Zweihänder: Waffenhand und Schildhand untereinander, Werte am oberen",
    GameTooltip, "[Zweihänder]", { "Tank", "PvP" }, {
        GAME .. "+630 +482",
        "Tank: [Schwert] (angelegt) |  | Bei Ersatz beider: | [Zweihänder] statt [Schwert] und [Schild]"
            .. " @ TOPLEFT an UIParent BOTTOMLEFT +830 +482",
        "Tank: [Schild] (angelegt) @ TOPLEFT an SetCompareTooltip1 BOTTOMLEFT +0 -24",
        "PvP: [Schwert] (angelegt) |  | Bei Ersatz beider: | [Zweihänder] statt [Schwert] und [Dolch]"
            .. " @ TOPLEFT an UIParent BOTTOMLEFT +1090 +482",
        "PvP: [Dolch] (Tasche) @ TOPLEFT an SetCompareTooltip3 BOTTOMLEFT +0 -24",
    })

Expect("Einhandwaffe: Schildhand nur gegen eine Waffe, enthaltenes Item ohne Spalte",
    GameTooltip, "[Dolch]", { "Tank", "PvP" }, {
        GAME .. "+760 +360",
        "Tank: [Schwert] (angelegt) |  | Bei Ersatz: | [Dolch] statt [Schwert]"
            .. " @ TOPLEFT an UIParent BOTTOMLEFT +960 +360",
    })

-- Der Tooltip für Chatlinks steht dort, wo die Reihe in der Bildschirmmitte
-- stünde. Links von ihm liegt sie näher an der Mitte als rechts. Das Spiel
-- zeigt hier beide angelegten Ringe.
equipped = { true, true }
Expect("Ring: je Ringplatz ein Tooltip, die Reihe weicht dem Tooltip nach links aus",
    ItemRefTooltip, "[Neuer Ring]", { "Tank", "PvP", "Farm" }, {
        GAME .. "+300 +360",
        "Angelegt: vom Spiel @ TOPLEFT an ItemRefShoppingTooltip1 BOTTOMLEFT +0 -24",
        "Tank: [Ring A] (angelegt) |  | Bei Ersatz: | [Neuer Ring] statt [Ring A]"
            .. " @ TOPLEFT an UIParent BOTTOMLEFT +500 +360",
        "Tank: [Ring B] (angelegt) |  | Bei Ersatz: | [Neuer Ring] statt [Ring B]"
            .. " @ TOPLEFT an SetCompareTooltip1 BOTTOMLEFT +0 -24",
        "PvP: [Ring A] (angelegt) |  | Bei Ersatz: | [Neuer Ring] statt [Ring A]"
            .. " @ TOPLEFT an UIParent BOTTOMLEFT +700 +360",
    })

-- Zu einem Item, das sich nicht anlegen lässt, zeigt auch das Spiel nichts.
equipped = { false, false }
Expect("Nicht anlegbares Item", GameTooltip, "[Trank]", { "Tank", "PvP" }, {})
equipped = { true, false }

local other = NewFrame("AndererTooltip", { left = 0, right = 200, top = 900, bottom = 700 })
other.shoppingTooltips = {}
Expect("Fremder Tooltip bleibt ohne Spalten", other, "[Neuer Helm]", { "Tank" }, {})

-- Das Spiel ruft CompareItem mehrmals pro Sekunde auf, solange die Maus auf
-- dem Item steht, und setzt dabei jedes Mal seinen Vergleich wieder neben
-- den Tooltip. Die Tooltips des Addons werden nur einmal gebaut, und die
-- Reihe steht nach jedem Aufruf wieder unten.
local once = {
    GAME .. "+760 +360",
    "Tank: [Alter Helm] (angelegt) |  | Bei Ersatz: | [Neuer Helm] statt [Alter Helm]"
        .. " @ TOPLEFT an UIParent BOTTOMLEFT +960 +360",
}
Expect("Helm, erster Aufruf", GameTooltip, "[Neuer Helm]", { "Tank" }, once)
local before = processed
TooltipComparisonManager:CompareItem({ hyperlink = "[Neuer Helm]" }, GameTooltip)
Check("Wiederholter Aufruf baut nicht neu", tostring(processed), tostring(before))
Check("Wiederholter Aufruf ordnet wieder an", Visible(), table.concat(once, "\n"))

-- Wandert die Maus von einem Item direkt auf das nächste, kommt kein Clear
-- dazwischen. Die Tooltips, die das neue Item nicht mehr braucht, müssen
-- trotzdem verschwinden.
sets = { "Tank", "PvP" }
GameTooltip.link = "[Zweihänder]"
TooltipComparisonManager:CompareItem({ hyperlink = "[Zweihänder]" }, GameTooltip)
GameTooltip.link = "[Dolch]"
TooltipComparisonManager:CompareItem({ hyperlink = "[Dolch]" }, GameTooltip)
Check("Wechsel des Items ohne Clear", Visible(),
    GAME .. "+760 +360\n"
        .. "Tank: [Schwert] (angelegt) |  | Bei Ersatz: | [Dolch] statt [Schwert]"
        .. " @ TOPLEFT an UIParent BOTTOMLEFT +960 +360")

TooltipComparisonManager:Clear(ItemRefTooltip)
Check("Clear für einen anderen Tooltip lässt die Spalten stehen", tostring(Visible() ~= ""), "true")
TooltipComparisonManager:Clear(GameTooltip)
Check("Clear blendet die Spalten aus", Visible(), "")

-- Die Einstellungsseite: oben die Checkbox für den Vergleich des Spiels,
-- darunter eine Checkbox je Set. Angehakt sind in der Vorgabe die obersten
-- drei Sets.
local hideEquipped = table.remove(checks, 1)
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
Check("Einstellungen: der Vergleich des Spiels bleibt in der Vorgabe stehen",
    tostring(hideEquipped.checked) .. " " .. hideEquipped.Text.text,
    "false Den Tooltip \"Angelegt\" des Spiels ausblenden, solange Set-Tooltips zu sehen sind")

-- Der Spieler nimmt den Haken bei Tank weg und setzt ihn bei Angeln.
checks[1].checked = false
checks[1].scripts.OnClick(checks[1])
checks[4].checked = true
checks[4].scripts.OnClick(checks[4])
Expect("Helm nach eigener Auswahl: ohne Tank, mit Angeln",
    GameTooltip, "[Neuer Helm]", sets, {
        GAME .. "+560 +360",
        "PvP: [Alter Helm] (angelegt) |  | Bei Ersatz: | [Neuer Helm] statt [Alter Helm]"
            .. " @ TOPLEFT an UIParent BOTTOMLEFT +760 +360",
        "Bank: [Bankhelm] |  | Bei Ersatz: | [Neuer Helm] statt [Bankhelm]"
            .. " |  | Nicht im Inventar. Das sind die Grundwerte des Items."
            .. " @ TOPLEFT an UIParent BOTTOMLEFT +960 +360",
        "Angeln: Leerer Platz @ TOPLEFT an UIParent BOTTOMLEFT +1160 +360",
    })

-- Der Spieler blendet den Vergleich des Spiels aus. Der Tooltip des Spiels
-- steht jetzt unten links von der Bildschirmmitte. Links von ihm ist kein
-- Platz für die Reihe, sie weicht nach rechts aus.
hideEquipped.checked = true
hideEquipped.scripts.OnClick(hideEquipped)
GameTooltip.rect = { left = 500, right = 700, top = 300, bottom = 100 }
local hidden = {
    "PvP: [Alter Helm] (angelegt) |  | Bei Ersatz: | [Neuer Helm] statt [Alter Helm]"
        .. " @ TOPLEFT an UIParent BOTTOMLEFT +700 +360",
    "Bank: [Bankhelm] |  | Bei Ersatz: | [Neuer Helm] statt [Bankhelm]"
        .. " |  | Nicht im Inventar. Das sind die Grundwerte des Items."
        .. " @ TOPLEFT an UIParent BOTTOMLEFT +900 +360",
    "Angeln: Leerer Platz @ TOPLEFT an UIParent BOTTOMLEFT +1100 +360",
}
Expect("Helm ohne den Vergleich des Spiels", GameTooltip, "[Neuer Helm]", sets, hidden)
TooltipComparisonManager:CompareItem({ hyperlink = "[Neuer Helm]" }, GameTooltip)
Check("Wiederholter Aufruf blendet den Vergleich des Spiels wieder aus",
    Visible(), table.concat(hidden, "\n"))

-- Neben einem Tooltip, der fast die ganze Breite einnimmt, ist auf keiner
-- Seite Platz für die Reihe. Sie bleibt dann in der Bildschirmmitte bei 660.
GameTooltip.rect = { left = 400, right = 1500, top = 300, bottom = 100 }
TooltipComparisonManager:CompareItem({ hyperlink = "[Neuer Helm]" }, GameTooltip)
Check("Ohne Platz neben dem Tooltip bleibt die Reihe in der Mitte",
    Visible():match("BOTTOMLEFT (%S+)"), "+660")
GameTooltip.rect = HIGH

-- Die Maus wandert ohne Clear vom Helm auf einen Ring. Heal ignoriert die
-- Ringplätze und bekommt keine Spalte. Ohne eine Spalte des Addons bleibt der
-- Vergleich des Spiels stehen, auch wenn zum Helm eben noch Spalten da waren.
sets = { "Heal" }
GameTooltip.link = "[Neuer Ring]"
TooltipComparisonManager:CompareItem({ hyperlink = "[Neuer Ring]" }, GameTooltip)
Check("Ohne Spalten bleibt der Vergleich des Spiels trotz Einstellung", Visible(), GAME .. "+860 +360")

-- Fällt ein Set weg, verschwindet seine Checkbox beim nächsten Öffnen.
sets = { "Tank", "PvP" }
settingsPanel.scripts.OnShow(settingsPanel)
Check("Einstellungen: Auswahl bleibt, weggefallene Sets verschwinden", Checkboxes(),
    "[ ] <1001> Tank\n[x] <1002> PvP")
Check("Einstellungen: der Haken für den Vergleich des Spiels bleibt",
    tostring(hideEquipped.checked), "true")

settingsPanel:OnDefault()
Check("Einstellungen: Standard wiederherstellen", Checkboxes(), "[x] <1001> Tank\n[x] <1002> PvP")
Check("Einstellungen: Standard zeigt den Vergleich des Spiels wieder",
    tostring(hideEquipped.checked), "false")

SlashCmdList.SETCOMPARE("")
Check("Slash-Befehl öffnet die Einstellungsseite", tostring(openedCategory), "Set Compare")

if failures > 0 then
    os.exit(1)
end
print("smoke: ok")
