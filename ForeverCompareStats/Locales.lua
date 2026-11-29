-- Copyright (c) 2026 Manuel Hilgert <hilman2@gmail.com>

local _, ns = ...

-- Nur die eigenen Texte stehen hier. Alles andere in den Tooltips schreibt
-- das Spiel selbst und damit schon in der Sprache des Clients.
local L = {
    EMPTY = "Empty slot",
    BASE = "Not in your bags. These are the base stats of the item.",
    LOADING = "Loading item data. Hover the item again.",
}

if GetLocale() == "deDE" then
    L.EMPTY = "Leerer Platz"
    L.BASE = "Nicht im Inventar. Das sind die Grundwerte des Items."
    L.LOADING = "Itemdaten werden geladen. Erneut auf das Item zeigen."
end

ns.L = L
