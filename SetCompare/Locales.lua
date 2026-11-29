-- Copyright (c) 2026 Manuel Hilgert <hilman2@gmail.com>

local _, ns = ...

-- Nur die eigenen Texte stehen hier. Alles andere in den Tooltips schreibt
-- das Spiel selbst und damit schon in der Sprache des Clients.
local L = {
    EMPTY = "Empty slot",
    BASE = "Not in your bags. These are the base stats of the item.",
    LOADING = "Loading item data. Hover the item again.",
    SETTINGS_INTRO = "Items are compared with the checked sets. Each set gets its own column "
        .. "in the comparison at the bottom of the screen. By default, the top three sets are checked.",
    -- %s ist die Beschriftung, die das Spiel über seinen Vergleich setzt.
    HIDE_EQUIPPED = "Hide the game's \"%s\" tooltip while set tooltips are shown",
    NO_SETS = "This character has no equipment sets.",
}

if GetLocale() == "deDE" then
    L.EMPTY = "Leerer Platz"
    L.BASE = "Nicht im Inventar. Das sind die Grundwerte des Items."
    L.LOADING = "Itemdaten werden geladen. Erneut auf das Item zeigen."
    L.SETTINGS_INTRO = "Mit den angehakten Sets wird ein Item verglichen. Jedes Set bekommt eine "
        .. "eigene Spalte im Vergleich am unteren Bildschirmrand. Vorgabe sind die obersten drei Sets."
    L.HIDE_EQUIPPED = "Den Tooltip \"%s\" des Spiels ausblenden, solange Set-Tooltips zu sehen sind"
    L.NO_SETS = "Dieser Charakter hat keine Ausrüstungssets."
end

ns.L = L
