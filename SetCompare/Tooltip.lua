-- Copyright (c) 2026 Manuel Hilgert <hilman2@gmail.com>

-- Zeigt zu den Vergleichstooltips des Spiels weitere Tooltips an, einen je
-- Item aus ns.Columns, und setzt alle zusammen als Reihe in das untere Drittel
-- des Bildschirms. Vorbild ist TooltipComparisonManager aus dem Client
-- (Blizzard_SharedXMLGame/Tooltip/TooltipComparisonManager.lua): dieselbe
-- Vorlage für die Fenster, derselbe Weg, sie zu füllen, und dieselbe Funktion
-- für die Änderung der Werte.

local _, ns = ...
local L = ns.L

-- So viel breiter als ihr Text ist die Beschriftung über einem Tooltip. Der
-- Wert ist der des Spiels für "Angelegt".
local HEADER_PADDING = 30

-- So weit ragt die Beschriftung über ihren Tooltip hinaus. Der Wert ist die
-- Höhe von CompareHeader in ShoppingTooltipTemplate.
local HEADER_HEIGHT = 22

-- Abstand zwischen zwei Tooltips, die in einer Spalte untereinander stehen.
-- Die Beschriftung des unteren Tooltips braucht diesen Platz.
local STACK_GAP = HEADER_HEIGHT + 2

-- So viel Abstand hält die Reihe der Tooltips mindestens zum unteren
-- Bildschirmrand.
local BOTTOM_MARGIN = 8

local frames = {}

-- Zu welchem Tooltip des Spiels die eigenen Tooltips gerade gehören und für
-- welches Item sie gefüllt sind. Beides ist nil, solange das Addon zu keinem
-- Item etwas zusammengestellt hat.
local owner, shownFor

-- Die sichtbaren eigenen Tooltips: je Spalte aus ns.Columns eine Liste ihrer
-- Tooltips von oben nach unten.
local stacks = {}

local function Acquire(index)
    local tip = frames[index]
    if not tip then
        local name = "SetCompareTooltip" .. index
        tip = CreateFrame("GameTooltip", name, UIParent, "ShoppingTooltipTemplate")
        tip:SetFrameStrata("TOOLTIP")
        tip:SetClampedToScreen(true)
        frames[index] = tip
    end
    return tip
end

local function HideAll()
    for _, tip in ipairs(frames) do
        tip:Hide()
    end
    owner, shownFor, stacks = nil, nil, {}
end

-- Liefert die Tooltipdaten zu einem Item, wie ns.Columns es in entry.item
-- führt. Ein Item mit bekanntem Ort wird von dort gelesen, damit der Tooltip
-- genau dieses Exemplar zeigt, mit Haltbarkeit und Verzauberung.
local function ItemData(item)
    if not item.link then
        return nil
    end
    if item.base then
        return C_TooltipInfo.GetHyperlink(item.link)
    end
    if item.bag then
        return C_TooltipInfo.GetBagItem(item.bag, item.slot)
    end
    return C_TooltipInfo.GetInventoryItem("player", item.slot)
end

-- Hängt an tip an, wie sich die Werte ändern, wenn comparisonItem das Item
-- aus entry ersetzt. Die Zeilen kommen fertig formatiert vom Spiel.
local function AddDelta(tip, comparisonItem, entry)
    local paired = entry.paired and entry.paired.link and { hyperlink = entry.paired.link } or nil
    -- Das letzte Argument sagt, ob die Werte von paired dazugezählt werden.
    -- Hier werden sie abgezogen, weil paired mit verdrängt wird.
    local lines = C_TooltipComparison.GetItemComparisonDelta(
        comparisonItem, { hyperlink = entry.item.link }, paired, false)
    if not lines or #lines == 0 then
        return
    end
    GameTooltip_AddBlankLineToTooltip(tip)
    local summary = paired and ITEM_DELTA_MULTIPLE_COMPARISON_DESCRIPTION or ITEM_DELTA_DESCRIPTION
    GameTooltip_AddNormalLine(tip, summary)
    for _, line in ipairs(lines) do
        GameTooltip_AddHighlightLine(tip, line)
    end
end

-- Füllt einen Tooltip mit einem Eintrag aus ns.Columns und zeigt ihn an.
--
-- tip: der Tooltip aus Acquire.
-- tooltip: der Tooltip des Spiels, zu dem verglichen wird.
-- header (string): die Beschriftung über dem Tooltip, die Namen der Sets.
-- entry (table): der Eintrag aus column.entries.
-- comparisonItem (table): das Item unter der Maus, so wie das Spiel es an
--     TooltipComparisonManager:CompareItem übergibt.
local function Fill(tip, tooltip, header, entry, comparisonItem)
    tip:SetOwner(tooltip, "ANCHOR_NONE")
    tip:ClearLines()

    -- ClearLines blendet die Beschriftung aus. Sie wird deshalb erst danach
    -- gesetzt.
    tip.CompareHeader:Show()
    tip.CompareHeader.Label:SetText(header)
    tip.CompareHeader:SetWidth(tip.CompareHeader.Label:GetWidth() + HEADER_PADDING)

    local data = not entry.empty and ItemData(entry.item)
    if entry.empty then
        GameTooltip_AddDisabledLine(tip, L.EMPTY)
    elseif not data then
        GameTooltip_AddDisabledLine(tip, L.LOADING)
    else
        tip:ProcessInfo({ tooltipData = data, append = true })
        if not entry.noDelta then
            AddDelta(tip, comparisonItem, entry)
        end
        if entry.item.base then
            GameTooltip_AddBlankLineToTooltip(tip)
            GameTooltip_AddDisabledLine(tip, L.BASE)
        end
    end
    tip:Show()
end

-- Liefert, wie weit links die Reihe der Tooltips beginnt: so, dass sie
-- waagerecht in der Bildschirmmitte steht. Läge sie dort über dem Tooltip des
-- Spiels, rückt sie neben ihn, auf die Seite, die näher an der Mitte liegt.
-- Passt sie auf keiner Seite neben ihn, bleibt sie in der Mitte.
--
-- tooltip: der Tooltip des Spiels, zu dem verglichen wird.
-- rowWidth, rowHeight (number): Breite und Höhe der Reihe.
-- top (number): Abstand der Oberkante der Reihe vom unteren Bildschirmrand.
local function RowLeft(tooltip, rowWidth, rowHeight, top)
    local screenWidth = UIParent:GetWidth()
    local centered = (screenWidth - rowWidth) / 2

    -- Ein Tooltip, den das Spiel noch nicht platziert hat, hat keine Kanten.
    local tipLeft, tipRight = tooltip:GetLeft(), tooltip:GetRight()
    local tipTop, tipBottom = tooltip:GetTop(), tooltip:GetBottom()
    if not (tipLeft and tipRight and tipTop and tipBottom) then
        return centered
    end

    local apart = tipBottom >= top + HEADER_HEIGHT or tipTop <= top - rowHeight
        or tipRight <= centered or tipLeft >= centered + rowWidth
    if apart then
        return centered
    end

    local leftOf, rightOf = tipLeft - rowWidth, tipRight
    local fitsLeft, fitsRight = leftOf >= 0, rightOf + rowWidth <= screenWidth
    if fitsLeft and (not fitsRight or centered - leftOf <= rightOf - centered) then
        return leftOf
    elseif fitsRight then
        return rightOf
    end
    return centered
end

-- Setzt alle Vergleichstooltips zu tooltip als eine Reihe in das untere
-- Drittel des Bildschirms: links die des Spiels mit dem angelegten Item,
-- soweit sie sichtbar sind, daneben die eigenen Spalten aus stacks.
--
-- Die Reihe steht dort und nicht neben dem Tooltip des Spiels, weil sie neben
-- ihm das Fenster überdeckt, in dem der Spieler gerade ein Item ansieht, etwa
-- das Auktionshaus oder einen Händler. Diese Fenster stehen oben links.
local function Arrange(tooltip)
    local row = {}
    local equipped = {}
    for _, shopping in ipairs(tooltip.shoppingTooltips) do
        if shopping:IsShown() then
            equipped[#equipped + 1] = shopping
        end
    end
    if #equipped > 0 then
        row[1] = equipped
    end
    for _, stack in ipairs(stacks) do
        row[#row + 1] = stack
    end
    if #row == 0 then
        return
    end

    local widths, rowWidth, rowHeight = {}, 0, 0
    for i, stack in ipairs(row) do
        local width, height = 0, (#stack - 1) * STACK_GAP
        for _, tip in ipairs(stack) do
            width = math.max(width, tip:GetWidth())
            height = height + tip:GetHeight()
        end
        widths[i] = width
        rowWidth = rowWidth + width
        rowHeight = math.max(rowHeight, height)
    end

    -- Die Oberkanten aller Spalten liegen auf einem Drittel der
    -- Bildschirmhöhe. Ist die höchste Spalte höher als dieses Drittel, rückt
    -- die Reihe so weit nach oben, dass die Spalte über dem unteren Rand
    -- endet.
    local top = math.max(UIParent:GetHeight() / 3, rowHeight + BOTTOM_MARGIN)
    local left = RowLeft(tooltip, rowWidth, rowHeight, top)

    for i, stack in ipairs(row) do
        for j, tip in ipairs(stack) do
            -- Arrange läuft mehrmals für dieselben Tooltips, und die des
            -- Spiels tragen noch die Anker, die das Spiel ihnen gab.
            tip:ClearAllPoints()
            if j == 1 then
                tip:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
            else
                tip:SetPoint("TOPLEFT", stack[j - 1], "BOTTOMLEFT", 0, -STACK_GAP)
            end
        end
        left = left + widths[i]
    end
end

-- Bringt die Vergleichstooltips zu tooltip auf den Stand der eigenen Spalten:
-- blendet die des Spiels aus, wenn der Spieler es so eingestellt hat, und
-- ordnet die übrigen an.
local function Apply(tooltip)
    -- Ohne eigene Spalte bleibt der Vergleich des Spiels stehen. Sonst sähe
    -- der Spieler zu einem Item, das in keinem ausgewählten Set einen Platz
    -- hat, gar keinen Vergleich.
    if #stacks > 0 and ns.HidesEquipped() then
        for _, shopping in ipairs(tooltip.shoppingTooltips) do
            shopping:Hide()
        end
    end
    Arrange(tooltip)
end

local function ShowColumns(tooltip, comparisonItem)
    local _, link = TooltipUtil.GetDisplayedItem(tooltip)
    local columns = link and ns.Columns(link) or {}

    local used = 0
    stacks = {}
    for i, column in ipairs(columns) do
        local header = table.concat(column.sets, ", ")
        stacks[i] = {}
        for j, entry in ipairs(column.entries) do
            used = used + 1
            stacks[i][j] = Acquire(used)
            Fill(stacks[i][j], tooltip, header, entry, comparisonItem)
        end
    end
    for index = used + 1, #frames do
        frames[index]:Hide()
    end
end

local function IsSupported(tooltip)
    return tooltip == GameTooltip or tooltip == ItemRefTooltip
end

local function Key(comparisonItem)
    return comparisonItem.guid or comparisonItem.hyperlink
end

-- Das Spiel ruft CompareItem auf, wann immer es seine Vergleichstooltips
-- zeigt: bei gedrückter Vergleichstaste oder immer, wenn die CVar
-- alwaysCompareItems gesetzt ist (TooltipUtil.ShouldDoItemComparison). Die
-- eigenen Tooltips erscheinen damit genau dann, wenn auch der Vergleich des
-- Spiels erscheint.
hooksecurefunc(TooltipComparisonManager, "CompareItem", function(_, comparisonItem, tooltip)
    if not comparisonItem or not IsSupported(tooltip) then
        return
    end

    -- Solange die Maus auf einem Item steht, kommt der Aufruf mehrmals pro
    -- Sekunde. Die Tooltips werden nur neu gebaut, wenn sich das Item
    -- geändert hat. Für ein unverändertes Item hat der Hook an
    -- AnchorShoppingTooltips in diesem Aufruf schon alles angeordnet.
    local key = Key(comparisonItem)
    if owner == tooltip and shownFor == key then
        return
    end

    ShowColumns(tooltip, comparisonItem)
    owner, shownFor = tooltip, key
    Apply(tooltip)
end)

-- Mit AnchorShoppingTooltips zeigt das Spiel seine Vergleichstooltips und
-- setzt sie neben den Tooltip des Items. Das tut es bei jedem CompareItem
-- und dazu, wenn der Spieler mit CycleItem zum nächsten angelegten Item
-- wechselt. Danach muss jedes Mal neu ausgeblendet und angeordnet werden.
hooksecurefunc(TooltipComparisonManager, "AnchorShoppingTooltips", function(self)
    -- Bei einem neuen Item stammen die eigenen Spalten noch vom vorigen.
    -- Dann folgt der Hook an CompareItem, baut sie neu und ordnet an.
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
        HideAll()
    end
end)
