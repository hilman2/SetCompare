-- Copyright (c) 2026 Manuel Hilgert <hilman2@gmail.com>

-- Das Vergleichsfenster: eine Tabelle unter dem Tooltip eines Items. Jede
-- Spalte aus ns.Columns steht für ein Item, das verdrängt würde, jede Zeile
-- für einen Wert, der sich dabei ändert.
--
-- Wann das Fenster erscheint, bestimmt TooltipComparisonManager aus dem
-- Client (Blizzard_SharedXMLGame/Tooltip/TooltipComparisonManager.lua): immer
-- dann, wenn das Spiel selbst mit dem angelegten Item vergleicht.

local _, ns = ...
local L = ns.L

-- Abstand des Inhalts vom Rand des Fensters.
local PADDING = 10
-- Breite einer Spalte und Abstand zwischen zwei Spalten.
local COLUMN_WIDTH = 110
local COLUMN_GAP = 8
-- Höhe einer Zeile mit einem Wert.
local ROW_HEIGHT = 14
-- Abstand zwischen den Kopfzeilen, den Items und den Werten.
local SECTION_GAP = 4
-- Abstand des Fensters vom Tooltip, an dem es hängt.
local TOOLTIP_GAP = 2
-- So weit ragt die Beschriftung "Angelegt" über einen Vergleichstooltip des
-- Spiels hinaus. Der Wert ist die Höhe von CompareHeader in
-- ShoppingTooltipTemplate.
local COMPARE_HEADER_HEIGHT = 22

local GAIN_COLOR, LOSS_COLOR, MUTED_COLOR = "|cff20ff20", "|cffff2020", "|cff808080"

local window = CreateFrame("Frame", "SetCompareWindow", UIParent, "TooltipBackdropTemplate")
window:SetFrameStrata("TOOLTIP")
window:SetClampedToScreen(true)
window:Hide()

-- Die Texte des Fensters. Sie werden bei jedem Aufbau der Tabelle von vorn
-- wiederverwendet. used zählt, wie viele die laufende Tabelle belegt.
local texts, used = {}, 0

-- Zu welchem Tooltip des Spiels das Fenster gerade gehört und für welches
-- Item es aufgebaut ist. Beides ist nil, solange das Addon zu keinem Item
-- etwas zusammengestellt hat.
local owner, shownFor

-- Liefert einen Text des Fensters, gefüllt und noch ohne Platz.
--
-- font (string): Name der Schriftart.
-- text (string): der Inhalt.
-- width (number|nil): Mit width bricht der Text auf diese Breite um. Ohne
--     width ist er so breit wie sein Inhalt.
-- justify (string|nil): waagerechte Ausrichtung, ohne Angabe "LEFT".
-- maxLines (number|nil): Mehr Zeilen zeigt der Text nicht. Ohne Angabe ist
--     die Zahl nicht begrenzt.
local function Text(font, text, width, justify, maxLines)
    used = used + 1
    local fontString = texts[used]
    if not fontString then
        fontString = window:CreateFontString(nil, "ARTWORK")
        texts[used] = fontString
    end
    fontString:SetFontObject(font)
    fontString:ClearAllPoints()
    -- Breite und Höhe 0 heben die Maße auf, die der Text bei seiner letzten
    -- Verwendung bekam.
    fontString:SetWidth(width or 0)
    fontString:SetHeight(0)
    fontString:SetWordWrap(width ~= nil)
    fontString:SetMaxLines(maxLines or 0)
    fontString:SetJustifyH(justify or "LEFT")
    fontString:SetText(text)
    fontString:Show()
    return fontString
end

-- Setzt einen Text aus Text an seinen Platz im Fenster.
--
-- x, y (number): Abstand seiner linken oberen Ecke von der des Fensters.
-- height (number): Höhe des Felds, in dem der Text steht.
-- justify (string): senkrechte Ausrichtung in diesem Feld.
local function Place(fontString, x, y, height, justify)
    fontString:SetHeight(height)
    fontString:SetJustifyV(justify)
    fontString:SetPoint("TOPLEFT", window, "TOPLEFT", x, -y)
end

-- Liefert den Text, der in der Tabelle für die Items einer Spalte steht: je
-- Item eine Zeile mit Symbol und Namen.
local function ItemText(column)
    if #column.items == 0 then
        return MUTED_COLOR .. L.EMPTY .. "|r"
    end
    local lines = {}
    for i, item in ipairs(column.items) do
        if not item.link then
            lines[i] = MUTED_COLOR .. L.LOADING .. "|r"
        else
            local icon = C_Item.GetItemIconByID(item.link)
            -- Ein Itemlink zeigt als Text den Namen des Items in der Farbe
            -- seiner Qualität.
            lines[i] = (icon and CreateSimpleTextureMarkup(icon, 12, 12) .. " " or "")
                .. item.link .. (item.base and " *" or "")
        end
    end
    return table.concat(lines, "\n")
end

-- Liefert, wie sich die Werte ändern, wenn comparisonItem die Items der
-- Spalte ersetzt: die Zeilen, die das Spiel dazu in seinen eigenen Vergleich
-- schreibt.
local function DeltaLines(comparisonItem, column)
    local first, second = column.items[1], column.items[2]
    if not first or not first.link then
        return {}
    end
    local paired = second and second.link and { hyperlink = second.link } or nil
    -- Das letzte Argument sagt, ob die Werte von paired dazugezählt werden.
    -- Hier werden sie abgezogen, weil paired mit verdrängt wird.
    return C_TooltipComparison.GetItemComparisonDelta(
        comparisonItem, { hyperlink = first.link }, paired, false) or {}
end

-- Baut die Tabelle für die Spalten aus ns.Columns auf und gibt dem Fenster
-- seine Größe.
--
-- comparisonItem (table): das Item unter der Maus, so wie das Spiel es an
--     TooltipComparisonManager:CompareItem übergibt.
local function Build(comparisonItem, columns)
    used = 0

    -- labels sind die Namen der Werte in der Reihenfolge, in der sie zum
    -- ersten Mal vorkommen. values[c][label] ist die Änderung des Werts in
    -- Spalte c, fertig eingefärbt.
    local labels, known, values = {}, {}, {}
    local hasBase = false
    for c, column in ipairs(columns) do
        values[c] = {}
        for _, line in ipairs(DeltaLines(comparisonItem, column)) do
            local value, label = ns.ParseDelta(line)
            if not known[label] then
                known[label] = true
                labels[#labels + 1] = label
            end
            if not value then
                -- Eine Zeile, die sich nicht zerlegen ließ, steht als Ganzes
                -- in label. Die Spalte bekommt dort nur eine Marke.
                values[c][label] = "x"
            elseif value:sub(1, 1) == "-" then
                values[c][label] = LOSS_COLOR .. value .. "|r"
            else
                values[c][label] = GAIN_COLOR .. value .. "|r"
            end
        end
        for _, item in ipairs(column.items) do
            -- Ein Item ohne Link steht ohne Namen und ohne Stern da.
            hasBase = hasBase or (item.base == true and item.link ~= nil)
        end
    end

    local labelTexts, labelWidth = {}, 0
    for r, label in ipairs(labels) do
        labelTexts[r] = Text("GameFontHighlightSmall", label)
        labelWidth = math.max(labelWidth, labelTexts[r]:GetStringWidth())
    end

    local headers, headerHeight, items, itemHeight = {}, 0, {}, 0
    for c, column in ipairs(columns) do
        headers[c] = Text("GameFontNormalSmall", table.concat(column.sets, "\n"), COLUMN_WIDTH, "CENTER")
        headerHeight = math.max(headerHeight, headers[c]:GetStringHeight())
        -- Ein langer Itemname bekommt höchstens zwei Zeilen.
        items[c] = Text("GameFontHighlightSmall", ItemText(column), COLUMN_WIDTH, "CENTER",
            2 * math.max(1, #column.items))
        itemHeight = math.max(itemHeight, items[c]:GetStringHeight())
    end

    local left = PADDING + (labelWidth > 0 and labelWidth + COLUMN_GAP or 0)
    local itemsTop = PADDING + headerHeight + SECTION_GAP
    local rowsTop = itemsTop + itemHeight + SECTION_GAP
    for c in ipairs(columns) do
        local x = left + (c - 1) * (COLUMN_WIDTH + COLUMN_GAP)
        Place(headers[c], x, PADDING, headerHeight, "BOTTOM")
        Place(items[c], x, itemsTop, itemHeight, "TOP")
        for r, label in ipairs(labels) do
            if values[c][label] then
                local cell = Text("GameFontHighlightSmall", values[c][label], COLUMN_WIDTH, "CENTER", 1)
                Place(cell, x, rowsTop + (r - 1) * ROW_HEIGHT, ROW_HEIGHT, "MIDDLE")
            end
        end
    end
    for r, labelText in ipairs(labelTexts) do
        Place(labelText, PADDING, rowsTop + (r - 1) * ROW_HEIGHT, ROW_HEIGHT, "MIDDLE")
    end

    local width = left + #columns * (COLUMN_WIDTH + COLUMN_GAP) - COLUMN_GAP + PADDING
    local height = rowsTop + #labels * ROW_HEIGHT
    if hasBase then
        local note = Text("GameFontDisableSmall", "* " .. L.BASE, width - 2 * PADDING)
        local noteHeight = note:GetStringHeight()
        Place(note, PADDING, height + SECTION_GAP, noteHeight, "TOP")
        height = height + SECTION_GAP + noteHeight
    end
    window:SetSize(width, height + PADDING)

    for index = used + 1, #texts do
        texts[index]:Hide()
    end
end

-- Hängt das Fenster unter tooltip. Zeigt das Spiel daneben seine eigenen
-- Vergleichstooltips und reicht einer davon tiefer, hängt das Fenster unter
-- diesem, damit es ihn nicht überdeckt. Ist bis zum unteren Bildschirmrand
-- nicht genug Platz, steht das Fenster über tooltip.
local function Position(tooltip)
    local lowest, anyShopping = tooltip, false
    for _, shopping in ipairs(tooltip.shoppingTooltips) do
        if shopping:IsShown() then
            anyShopping = true
            -- Ein Tooltip, den das Spiel noch nicht platziert hat, hat keine
            -- Kanten.
            local bottom, lowestBottom = shopping:GetBottom(), lowest:GetBottom()
            if bottom and lowestBottom and bottom < lowestBottom then
                lowest = shopping
            end
        end
    end

    window:ClearAllPoints()
    local bottom = lowest:GetBottom()
    if bottom and bottom < window:GetHeight() + TOOLTIP_GAP then
        local above = TOOLTIP_GAP + (anyShopping and COMPARE_HEADER_HEIGHT or 0)
        window:SetPoint("BOTTOMLEFT", tooltip, "TOPLEFT", 0, above)
        return
    end
    -- Das Fenster beginnt immer am linken Rand von tooltip, auch wenn es an
    -- einem Vergleichstooltip daneben hängt.
    local shift = 0
    local left, lowestLeft = tooltip:GetLeft(), lowest:GetLeft()
    if left and lowestLeft then
        shift = left - lowestLeft
    end
    window:SetPoint("TOPLEFT", lowest, "BOTTOMLEFT", shift, -TOOLTIP_GAP)
end

-- Bringt die Anzeige zu tooltip auf den Stand des Fensters: blendet die
-- Vergleichstooltips des Spiels aus, wenn der Spieler es so eingestellt hat,
-- und setzt das Fenster an seinen Platz.
local function Apply(tooltip)
    -- Ohne das Fenster bleibt der Vergleich des Spiels stehen. Sonst sähe der
    -- Spieler zu einem Item, für das die Tabelle keine Spalte hat, gar keinen
    -- Vergleich.
    if not window:IsShown() then
        return
    end
    if ns.HidesEquipped() then
        for _, shopping in ipairs(tooltip.shoppingTooltips) do
            shopping:Hide()
        end
    end
    Position(tooltip)
end

local function Key(comparisonItem)
    return comparisonItem.guid or comparisonItem.hyperlink
end

-- Das Spiel ruft CompareItem auf, wann immer es seine Vergleichstooltips
-- zeigt: bei gedrückter Vergleichstaste oder immer, wenn die CVar
-- alwaysCompareItems gesetzt ist (TooltipUtil.ShouldDoItemComparison). Das
-- Fenster erscheint damit genau dann, wenn auch der Vergleich des Spiels
-- erscheint.
hooksecurefunc(TooltipComparisonManager, "CompareItem", function(_, comparisonItem, tooltip)
    if not comparisonItem or (tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip) then
        return
    end

    -- Solange die Maus auf einem Item steht, kommt der Aufruf mehrmals pro
    -- Sekunde. Die Tabelle wird nur neu gebaut, wenn sich das Item geändert
    -- hat. Für ein unverändertes Item hat der Hook an AnchorShoppingTooltips
    -- in diesem Aufruf schon alles getan.
    local key = Key(comparisonItem)
    if owner == tooltip and shownFor == key then
        return
    end

    local _, link = TooltipUtil.GetDisplayedItem(tooltip)
    local columns = link and ns.Columns(link) or {}
    if #columns > 0 then
        Build(comparisonItem, columns)
    end
    window:SetShown(#columns > 0)
    owner, shownFor = tooltip, key
    Apply(tooltip)
end)

-- Mit AnchorShoppingTooltips zeigt das Spiel seine Vergleichstooltips und
-- setzt sie neben den Tooltip des Items. Das tut es bei jedem CompareItem
-- und dazu, wenn der Spieler mit CycleItem zum nächsten angelegten Item
-- wechselt. Danach muss jedes Mal neu ausgeblendet und das Fenster neu
-- gesetzt werden.
hooksecurefunc(TooltipComparisonManager, "AnchorShoppingTooltips", function(self)
    -- Bei einem neuen Item stammt die Tabelle noch vom vorigen. Dann folgt
    -- der Hook an CompareItem und baut sie neu.
    local item = self.comparisonItem
    if owner and self.tooltip == owner and item and Key(item) == shownFor then
        Apply(owner)
    end
end)

-- Clear räumt die Vergleichstooltips des Spiels ab: wenn der Tooltip
-- verschwindet, wenn er etwas anderes zeigt oder wenn die Vergleichstaste
-- losgelassen wird. Ohne Argument gilt der Aufruf für jeden Tooltip.
hooksecurefunc(TooltipComparisonManager, "Clear", function(_, tooltip)
    if owner and (not tooltip or tooltip == owner) then
        window:Hide()
        owner, shownFor = nil, nil
    end
end)
