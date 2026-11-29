-- Copyright (c) 2026 Manuel Hilgert <hilman2@gmail.com>

-- Zeigt neben den Vergleichstooltips des Spiels weitere Tooltips an, einen je
-- Item aus ns.Columns. Vorbild ist TooltipComparisonManager aus dem Client
-- (Blizzard_SharedXMLGame/Tooltip/TooltipComparisonManager.lua): dieselbe
-- Vorlage für die Fenster, derselbe Weg, sie zu füllen, und dieselbe Funktion
-- für die Änderung der Werte.

local _, ns = ...
local L = ns.L

-- So viel breiter als ihr Text ist die Beschriftung über einem Tooltip. Der
-- Wert ist der des Spiels für "Angelegt".
local HEADER_PADDING = 30

-- Abstand zwischen zwei Tooltips, die in einer Spalte untereinander stehen.
-- Die Beschriftung des unteren Tooltips ragt 22 Pixel über ihn hinaus und
-- braucht diesen Platz.
local STACK_GAP = 24

local frames = {}

-- An welchem Tooltip die eigenen Tooltips gerade hängen und für welches Item
-- sie gefüllt sind. Beides ist nil, solange keiner sichtbar ist.
local owner, shownFor

local function Acquire(index)
    local tip = frames[index]
    if not tip then
        local name = "ForeverCompareStatsTooltip" .. index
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
    owner, shownFor = nil, nil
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
    tip:ClearAllPoints()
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

-- Setzt die gefüllten Tooltips neben den Tooltip des Spiels und dessen
-- eigene Vergleichstooltips.
--
-- tooltip: der Tooltip des Spiels, zu dem verglichen wird.
-- stacks (table): je Spalte eine Liste ihrer Tooltips von oben nach unten.
local function Layout(tooltip, stacks)
    -- Der Tooltip des Spiels und seine Vergleichstooltips bilden einen Block.
    -- Die eigenen Spalten schließen außen an diesen Block an.
    local leftmost, rightmost = tooltip, tooltip
    for _, shopping in ipairs(tooltip.shoppingTooltips) do
        if shopping:IsShown() then
            if shopping:GetLeft() < leftmost:GetLeft() then
                leftmost = shopping
            end
            if shopping:GetRight() > rightmost:GetRight() then
                rightmost = shopping
            end
        end
    end

    local widths, needed = {}, 0
    for i, stack in ipairs(stacks) do
        widths[i] = 0
        for _, tip in ipairs(stack) do
            widths[i] = math.max(widths[i], tip:GetWidth())
        end
        needed = needed + widths[i]
    end

    -- Die Spalten setzen die Reihe fort, die das Spiel angefangen hat, und
    -- stehen sonst rechts. Reicht der Platz auf dieser Seite nicht und ist
    -- auf der anderen mehr, wechseln die Spalten die Seite. Sonst lägen sie
    -- über dem Block.
    local spaceLeft = leftmost:GetLeft()
    local spaceRight = GetScreenWidth() - rightmost:GetRight()
    local toLeft = leftmost ~= tooltip
    if toLeft and needed > spaceLeft and spaceRight > spaceLeft then
        toLeft = false
    elseif not toLeft and needed > spaceRight and spaceLeft > spaceRight then
        toLeft = true
    end

    local point = toLeft and "TOPRIGHT" or "TOPLEFT"
    local outer = toLeft and "TOPLEFT" or "TOPRIGHT"
    local below = toLeft and "BOTTOMRIGHT" or "BOTTOMLEFT"
    local previous = toLeft and leftmost or rightmost
    -- Um so viel ist die vorige Spalte breiter als ihr oberster Tooltip, an
    -- dem die nächste Spalte hängt.
    local overhang = 0
    for i, stack in ipairs(stacks) do
        stack[1]:SetPoint(point, previous, outer, toLeft and -overhang or overhang, 0)
        for j = 2, #stack do
            stack[j]:SetPoint(point, stack[j - 1], below, 0, -STACK_GAP)
        end
        previous = stack[1]
        overhang = widths[i] - stack[1]:GetWidth()
    end
end

local function ShowColumns(tooltip, comparisonItem)
    local _, link = TooltipUtil.GetDisplayedItem(tooltip)
    local columns = link and ns.Columns(link) or {}

    local used = 0
    local stacks = {}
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
    if used > 0 then
        Layout(tooltip, stacks)
    end
end

-- Das Spiel ruft CompareItem auf, wann immer es seine Vergleichstooltips
-- zeigt: bei gedrückter Vergleichstaste oder immer, wenn die CVar
-- alwaysCompareItems gesetzt ist (TooltipUtil.ShouldDoItemComparison). Die
-- eigenen Tooltips erscheinen damit genau dann, wenn auch der Vergleich des
-- Spiels erscheint.
hooksecurefunc(TooltipComparisonManager, "CompareItem", function(_, comparisonItem, tooltip)
    if not comparisonItem or (tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip) then
        return
    end

    -- Solange die Maus auf einem Item steht, kommt der Aufruf mehrmals pro
    -- Sekunde. Die Tooltips werden nur neu gebaut, wenn sich das Item
    -- geändert hat.
    local key = comparisonItem.guid or comparisonItem.hyperlink
    if owner == tooltip and shownFor == key then
        return
    end

    ShowColumns(tooltip, comparisonItem)
    owner, shownFor = tooltip, key
end)

-- Clear räumt die Vergleichstooltips des Spiels ab: wenn der Tooltip
-- verschwindet, wenn er etwas anderes zeigt oder wenn die Vergleichstaste
-- losgelassen wird. Ohne Argument gilt der Aufruf für jeden Tooltip.
hooksecurefunc(TooltipComparisonManager, "Clear", function(_, tooltip)
    if owner and (not tooltip or tooltip == owner) then
        HideAll()
    end
end)
