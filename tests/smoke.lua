-- Copyright (c) 2026 Manuel Hilgert <hilman2@gmail.com>

-- Smoke-Test: lädt das Addon gegen eine nachgebaute Spiel-API und prüft für
-- den Hauptpfad, was im Vergleichsfenster steht, woran es hängt und was die
-- Einstellungsseite zeigt. Aufruf aus dem Projektroot:
--   lua5.1 tests/smoke.lua

-- Die Werte der Testwelt in der Reihenfolge, in der ein Item sie in stats
-- führt.
local STATS = { "Rüstung", "Ausdauer", "Stärke", "Intelligenz" }

-- Itemdaten der Testwelt, nach Link. loaded = false stellt ein Item dar,
-- dessen Daten der Client noch nicht geladen hat. note ist eine Zeile, die
-- das Spiel beim Ersetzen des Items zusätzlich zu den Werten schreibt.
local ITEMS = {
    ["[Neuer Helm]"] = { id = 1, loc = "INVTYPE_HEAD", stats = { 50, 20, 10, 0 } },
    ["[Alter Helm]"] = { id = 2, loc = "INVTYPE_HEAD", stats = { 30, 8, 0, 5 } },
    ["[Bankhelm]"] = { id = 3, loc = "INVTYPE_HEAD", stats = { 60, 20, 0, 0 } },
    ["[Fremder Helm]"] = { id = 4, loc = "INVTYPE_HEAD", loaded = false },
    ["[Neuer Ring]"] = { id = 10, loc = "INVTYPE_FINGER", stats = { 0, 10, 0, 10 } },
    ["[Ring A]"] = { id = 11, loc = "INVTYPE_FINGER", stats = { 0, 5, 0, 0 } },
    ["[Ring B]"] = {
        id = 12, loc = "INVTYPE_FINGER", stats = { 0, 0, 7, 10 }, note = "Setbonus geht verloren",
    },
    ["[Zweihänder]"] = { id = 20, loc = "INVTYPE_2HWEAPON", stats = { 0, 30, 40, 0 } },
    ["[Schwert]"] = { id = 21, loc = "INVTYPE_WEAPON", stats = { 0, 5, 15, 0 } },
    ["[Schild]"] = { id = 22, loc = "INVTYPE_SHIELD", stats = { 100, 10, 0, 0 } },
    ["[Dolch]"] = { id = 23, loc = "INVTYPE_WEAPON", stats = { 0, 0, 12, 0 } },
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
    GetItemIconByID = function(link)
        return 500 + ITEMS[link].id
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

-- Das Spiel beschreibt die Änderung der Werte in fertigen Zeilen, Gewinne
-- grün und Verluste rot. deltaCalls zählt, wie oft das Addon danach fragt.
local deltaCalls = 0
C_TooltipComparison = {
    GetItemComparisonDelta = function(new, old, paired, addPaired)
        deltaCalls = deltaCalls + 1
        assert(addPaired == false)
        local lines = {}
        for i, name in ipairs(STATS) do
            local delta = ITEMS[new.hyperlink].stats[i] - ITEMS[old.hyperlink].stats[i]
            if paired then
                delta = delta - ITEMS[paired.hyperlink].stats[i]
            end
            if delta > 0 then
                lines[#lines + 1] = ("|cff20ff20+%d %s|r"):format(delta, name)
            elseif delta < 0 then
                lines[#lines + 1] = ("|cffff2020%d %s|r"):format(delta, name)
            end
        end
        lines[#lines + 1] = ITEMS[old.hyperlink].note
        return lines
    end,
}

-- Ein Tooltip des Spiels. rect sind seine Kanten auf dem Bildschirm, left,
-- right, top und bottom, gemessen von der linken unteren Ecke. Ohne rect hat
-- das Spiel den Tooltip noch nicht platziert.
local function NewTooltip(name, rect)
    local tooltip = { name = name, shown = false, rect = rect or {} }
    function tooltip:Hide()
        self.shown = false
    end
    function tooltip:IsShown()
        return self.shown
    end
    function tooltip:GetLeft()
        return self.rect.left
    end
    function tooltip:GetBottom()
        return self.rect.bottom
    end
    return tooltip
end

-- Ein Text des Vergleichsfensters. Ein Zeichen ist 6 breit, eine Zeile 12
-- hoch.
local function NewFontString()
    local fontString = { shown = true }
    local function ignore() end
    fontString.SetFontObject, fontString.ClearAllPoints = ignore, ignore
    fontString.SetWidth, fontString.SetHeight = ignore, ignore
    fontString.SetWordWrap, fontString.SetMaxLines = ignore, ignore
    fontString.SetJustifyH, fontString.SetJustifyV = ignore, ignore
    function fontString:SetText(text)
        self.text = text
    end
    function fontString:GetStringWidth()
        return 6 * #self.text
    end
    function fontString:GetStringHeight()
        return 12 * (select(2, self.text:gsub("\n", "")) + 1)
    end
    function fontString:SetPoint(_, _, _, x, y)
        self.x, self.y = x, y
    end
    function fontString:Show()
        self.shown = true
    end
    function fontString:Hide()
        self.shown = false
    end
    return fontString
end

-- Das Vergleichsfenster, sobald das Addon es angelegt hat.
local window
local function NewWindow()
    window = { shown = true, texts = {}, points = {} }
    function window.SetFrameStrata() end
    function window.SetClampedToScreen() end
    function window:CreateFontString()
        self.texts[#self.texts + 1] = NewFontString()
        return self.texts[#self.texts]
    end
    function window:SetSize(width, height)
        self.width, self.height = width, height
    end
    function window:GetHeight()
        return self.height
    end
    function window:ClearAllPoints()
        self.points = {}
    end
    function window:SetPoint(point, relative, relativePoint, x, y)
        self.points[#self.points + 1] =
            ("%s an %s %s %+d %+d"):format(point, relative.name, relativePoint, x, y)
    end
    function window:Hide()
        self.shown = false
    end
    function window:SetShown(shown)
        self.shown = shown
    end
    function window:IsShown()
        return self.shown
    end
    return window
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

-- checks sind die Checkboxen der Einstellungsseite in der Reihenfolge, in
-- der das Addon sie anlegt.
local checks = {}
function CreateFrame(frameType, name)
    if name == "SetCompareWindow" then
        return NewWindow()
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

-- Der Tooltip des Spiels steht oben in der Bildschirmmitte. Sein erster
-- Vergleichstooltip steht rechts daneben und reicht tiefer.
local HIGH = { left = 800, right = 1000, top = 900, bottom = 700 }
GameTooltip = NewTooltip("GameTooltip", HIGH)
GameTooltip.shoppingTooltips = {
    NewTooltip("ShoppingTooltip1", { left = 1000, right = 1200, top = 900, bottom = 600 }),
    NewTooltip("ShoppingTooltip2"),
}
-- Der Tooltip für Chatlinks steht dicht über dem unteren Bildschirmrand.
ItemRefTooltip = NewTooltip("ItemRefTooltip", { left = 900, right = 1100, top = 300, bottom = 100 })
ItemRefTooltip.shoppingTooltips = {
    NewTooltip("ItemRefShoppingTooltip1"),
    NewTooltip("ItemRefShoppingTooltip2"),
}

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
for _, file in ipairs({ "Locales.lua", "Compare.lua", "Window.lua", "Settings.lua" }) do
    assert(loadfile("SetCompare/" .. file))("SetCompare", ns)
end

local failures = 0
local function Check(what, got, want)
    if got ~= want then
        failures = failures + 1
        print("FEHLER: " .. what .. "\n--- erwartet\n" .. want .. "\n--- erhalten\n" .. got .. "\n")
    end
end

-- Beschreibt das Vergleichsfenster so, wie der Spieler es liest: je Zeile der
-- Tabelle eine Textzeile, die Felder von links nach rechts durch " | "
-- getrennt. Ein Zeilenumbruch in einem Feld steht als "/". Die Farben stehen
-- als Vorsatz: "g:" grün, "r:" rot, "m:" grau. Ohne sichtbares Fenster ist
-- das Ergebnis leer.
local function Table()
    if not window.shown then
        return ""
    end
    local xs, ys, cells = {}, {}, {}
    for _, text in ipairs(window.texts) do
        if text.shown then
            if not cells[text.y] then
                cells[text.y] = {}
                ys[#ys + 1] = text.y
            end
            if not xs[text.x] then
                xs[text.x] = true
                xs[#xs + 1] = text.x
            end
            cells[text.y][text.x] = text.text
                :gsub("|cff20ff20", "g:"):gsub("|cffff2020", "r:"):gsub("|cff808080", "m:")
                :gsub("|r", ""):gsub("\n", "/")
        end
    end
    table.sort(xs)
    table.sort(ys, function(a, b)
        return a > b
    end)
    local out = {}
    for _, y in ipairs(ys) do
        local row = {}
        for i, x in ipairs(xs) do
            row[i] = cells[y][x] or ""
        end
        while row[#row] == "" do
            row[#row] = nil
        end
        out[#out + 1] = table.concat(row, " | ")
    end
    return table.concat(out, "\n")
end

-- Nennt die Vergleichstooltips des Spiels, die zu sehen sind.
local function GameTooltips()
    local out = {}
    for _, tooltip in ipairs({ GameTooltip, ItemRefTooltip }) do
        for _, shopping in ipairs(tooltip.shoppingTooltips) do
            if shopping.shown then
                out[#out + 1] = shopping.name
            end
        end
    end
    return table.concat(out, ",")
end

-- Stellt die Lage her, in der das Spiel zu link vergleicht, und prüft, was
-- das Vergleichsfenster daraufhin zeigt.
local function Expect(what, tooltip, link, setNames, expected)
    TooltipComparisonManager:Clear()
    sets = setNames
    tooltip.link = link
    TooltipComparisonManager:CompareItem({ hyperlink = link }, tooltip)
    Check(what, Table(), table.concat(expected, "\n"))
end

Expect("Helm: nur die ersten drei Sets, gleiche Items in einer Spalte",
    GameTooltip, "[Neuer Helm]", { "Tank", "PvP", "Bank", "Angeln" }, {
        " | Angelegt/Tank/PvP | Bank",
        " | <502> [Alter Helm] | <503> [Bankhelm] *",
        "Rüstung | g:+20 | r:-10",
        "Ausdauer | g:+12",
        "Stärke | g:+10 | g:+10",
        "Intelligenz | r:-5",
        "* Nicht im Inventar: Grundwerte des Items.",
    })
-- Die längste Bezeichnung, "Intelligenz", ist 66 breit. Dazu kommen zwei
-- Spalten zu 110, die Abstände und der Rand. In der Höhe sind es drei Zeilen
-- Kopf, eine Zeile Item, vier Werte und die Fußnote.
Check("Helm: Größe des Fensters", window.width .. "x" .. window.height, "322x148")
-- Der Vergleichstooltip des Spiels reicht tiefer als der Tooltip des Items.
-- Das Fenster hängt unter ihm und beginnt am linken Rand des Item-Tooltips.
Check("Helm: das Fenster hängt unter dem tiefsten Tooltip", table.concat(window.points, "; "),
    "TOPLEFT an ShoppingTooltip1 BOTTOMLEFT -200 -2")

Expect("Helm: enthaltenes Item, leerer Platz, ungeladenes Item",
    GameTooltip, "[Neuer Helm]", { "Heal", "Angeln", "Alt" }, {
        " | Angelegt | Angeln | Alt",
        " | <502> [Alter Helm] | m:Leerer Platz | m:Wird geladen...",
        "Rüstung | g:+20",
        "Ausdauer | g:+12",
        "Stärke | g:+10",
        "Intelligenz | r:-5",
    })

Expect("Zweihänder: Waffenhand und Schildhand in einer Spalte, Werte für beide zusammen",
    GameTooltip, "[Zweihänder]", { "Tank", "PvP" }, {
        " | Angelegt/Tank | PvP",
        " | <521> [Schwert]/<522> [Schild] | <521> [Schwert]/<523> [Dolch]",
        "Rüstung | r:-100",
        "Ausdauer | g:+15 | g:+25",
        "Stärke | g:+25 | g:+13",
    })

Expect("Einhandwaffe: Schildhand nur gegen eine Waffe, Set mit dem Item ohne Spalte",
    GameTooltip, "[Dolch]", { "Tank", "PvP" }, {
        " | Angelegt/Tank",
        " | <521> [Schwert]",
        "Ausdauer | r:-5",
        "Stärke | r:-3",
    })

-- Das Spiel zeigt hier beide angelegten Ringe. Ring B bringt eine Zeile mit,
-- die sich nicht in Änderung und Wert zerlegen lässt.
equipped = { true, true }
Expect("Ring: je Ringplatz eine Spalte, unzerlegbare Zeile als Ganzes",
    ItemRefTooltip, "[Neuer Ring]", { "Tank", "PvP", "Farm" }, {
        " | Angelegt/Tank/PvP | Angelegt/Tank",
        " | <511> [Ring A] | <512> [Ring B]",
        "Ausdauer | g:+5 | g:+10",
        "Intelligenz | g:+10",
        "Stärke |  | r:-7",
        "Setbonus geht verloren |  | x",
    })
-- Unter dem Tooltip für Chatlinks ist kein Platz für das Fenster. Es steht
-- über ihm, mit Abstand für die Beschriftung der Vergleichstooltips.
Check("Ring: das Fenster steht über dem Tooltip", table.concat(window.points, "; "),
    "BOTTOMLEFT an ItemRefTooltip TOPLEFT +0 +24")

-- Zu einem Item, das sich nicht anlegen lässt, zeigt auch das Spiel nichts.
equipped = { false, false }
Expect("Nicht anlegbares Item", GameTooltip, "[Trank]", { "Tank", "PvP" }, {})
equipped = { true, false }

local other = NewTooltip("AndererTooltip", { left = 0, right = 200, top = 900, bottom = 700 })
other.shoppingTooltips = {}
Expect("Fremder Tooltip bleibt ohne Fenster", other, "[Neuer Helm]", { "Tank" }, {})

-- Das Spiel ruft CompareItem mehrmals pro Sekunde auf, solange die Maus auf
-- dem Item steht. Die Tabelle wird dabei nur einmal gebaut.
Expect("Helm, erster Aufruf", GameTooltip, "[Neuer Helm]", { "Tank" }, {
    " | Angelegt/Tank",
    " | <502> [Alter Helm]",
    "Rüstung | g:+20",
    "Ausdauer | g:+12",
    "Stärke | g:+10",
    "Intelligenz | r:-5",
})
local before = deltaCalls
TooltipComparisonManager:CompareItem({ hyperlink = "[Neuer Helm]" }, GameTooltip)
Check("Wiederholter Aufruf baut nicht neu", tostring(deltaCalls), tostring(before))

-- Wandert die Maus von einem Item direkt auf das nächste, kommt kein Clear
-- dazwischen. Die Texte, die die neue Tabelle nicht mehr braucht, müssen
-- trotzdem verschwinden.
sets = { "Tank", "PvP" }
GameTooltip.link = "[Zweihänder]"
TooltipComparisonManager:CompareItem({ hyperlink = "[Zweihänder]" }, GameTooltip)
GameTooltip.link = "[Dolch]"
TooltipComparisonManager:CompareItem({ hyperlink = "[Dolch]" }, GameTooltip)
Check("Wechsel des Items ohne Clear", Table(),
    " | Angelegt/Tank\n | <521> [Schwert]\nAusdauer | r:-5\nStärke | r:-3")

TooltipComparisonManager:Clear(ItemRefTooltip)
Check("Clear für einen anderen Tooltip lässt das Fenster stehen", tostring(Table() ~= ""), "true")
TooltipComparisonManager:Clear(GameTooltip)
Check("Clear blendet das Fenster aus", Table(), "")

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
    "false Den Tooltip \"Angelegt\" des Spiels ausblenden, solange das Vergleichsfenster zu sehen ist")

-- Der Spieler nimmt den Haken bei Tank weg und setzt ihn bei Angeln.
checks[1].checked = false
checks[1].scripts.OnClick(checks[1])
checks[4].checked = true
checks[4].scripts.OnClick(checks[4])
local chosen = {
    " | Angelegt/PvP | Bank | Angeln",
    " | <502> [Alter Helm] | <503> [Bankhelm] * | m:Leerer Platz",
    "Rüstung | g:+20 | r:-10",
    "Ausdauer | g:+12",
    "Stärke | g:+10 | g:+10",
    "Intelligenz | r:-5",
    "* Nicht im Inventar: Grundwerte des Items.",
}
Expect("Helm nach eigener Auswahl: ohne Tank, mit Angeln", GameTooltip, "[Neuer Helm]", sets, chosen)
Check("Der Vergleich des Spiels steht neben dem Fenster", GameTooltips(), "ShoppingTooltip1")

-- Der Spieler blendet den Vergleich des Spiels aus. Das Fenster hängt dann
-- unter dem Tooltip des Items.
hideEquipped.checked = true
hideEquipped.scripts.OnClick(hideEquipped)
Expect("Helm ohne den Vergleich des Spiels", GameTooltip, "[Neuer Helm]", sets, chosen)
Check("Der Vergleich des Spiels ist ausgeblendet", GameTooltips(), "")
Check("Das Fenster hängt unter dem Tooltip des Items", table.concat(window.points, "; "),
    "TOPLEFT an GameTooltip BOTTOMLEFT +0 -2")
TooltipComparisonManager:CompareItem({ hyperlink = "[Neuer Helm]" }, GameTooltip)
Check("Wiederholter Aufruf blendet den Vergleich des Spiels wieder aus", GameTooltips(), "")

-- Die Maus wandert ohne Clear auf den Helm, den der Charakter trägt und den
-- auch PvP führt. Dazu gibt es keine Spalte und kein Fenster. Der Vergleich
-- des Spiels bleibt dann stehen, auch wenn zum vorigen Item ein Fenster da
-- war.
sets = { "PvP" }
GameTooltip.link = "[Alter Helm]"
TooltipComparisonManager:CompareItem({ hyperlink = "[Alter Helm]" }, GameTooltip)
Check("Ohne Spalten gibt es kein Fenster", Table(), "")
Check("Ohne Fenster bleibt der Vergleich des Spiels trotz Einstellung", GameTooltips(), "ShoppingTooltip1")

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
