-- Copyright (c) 2026 Manuel Hilgert <hilman2@gmail.com>

local _, ns = ...
local L = ns.L

local GAIN = "|cff20ff20"
local LOSS = "|cffff2020"
local MUTED = "|cff808080"
local RESET = "|r"

-- Macht aus einer Werteliste, wie ns.Compare sie in group.delta liefert, eine
-- Tooltipzeile: Gewinne grün, Verluste rot.
local function FormatDelta(delta)
    if #delta == 0 then
        return MUTED .. L.NO_CHANGE .. RESET
    end
    local parts = {}
    for i, entry in ipairs(delta) do
        local number = string.format(entry.value % 1 == 0 and "%+d" or "%+.1f", entry.value)
        parts[i] = (entry.value > 0 and GAIN or LOSS) .. number .. " " .. entry.label .. RESET
    end
    return table.concat(parts, "  ")
end

-- Liefert zu einer Gruppe aus ns.Compare den Text hinter den Setnamen und,
-- falls es Werte zu zeigen gibt, die Zeile darunter.
local function Describe(group)
    if group.kind == "same" then
        return MUTED .. L.SAME .. RESET
    end
    if group.kind == "pending" then
        return MUTED .. L.LOADING .. RESET
    end
    if #group.items == 0 then
        return MUTED .. L.EMPTY .. RESET, FormatDelta(group.delta)
    end
    local names = {}
    for i, item in ipairs(group.items) do
        names[i] = item.link
        if item.base then
            names[i] = names[i] .. " " .. MUTED .. L.BASE .. RESET
        end
    end
    return table.concat(names, " + "), FormatDelta(group.delta)
end

local function AddComparison(tooltip, link)
    local groups = ns.Compare(link)
    if #groups == 0 then
        return
    end
    tooltip:AddLine(" ")
    tooltip:AddLine(L.HEADER)
    for _, group in ipairs(groups) do
        local what, values = Describe(group)
        tooltip:AddLine(table.concat(group.sets, ", ") .. ": " .. what, 1, 1, 1, true)
        if values then
            tooltip:AddLine("  " .. values, 1, 1, 1, true)
        end
    end
end

TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip)
    -- Der Aufruf kommt für jeden Tooltip, der ein Item zeigt, auch für die
    -- Vergleichstooltips des Spiels neben dem Haupttooltip. Dort stünde die
    -- Liste ein zweites und drittes Mal, und zwar für das angelegte Item
    -- statt für das, auf das die Maus zeigt.
    if tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip then
        return
    end
    local _, link = TooltipUtil.GetDisplayedItem(tooltip)
    if link then
        AddComparison(tooltip, link)
    end
end)
