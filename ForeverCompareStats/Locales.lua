-- Copyright (c) 2026 Manuel Hilgert <hilman2@gmail.com>

local _, ns = ...

-- Nur die eigenen Texte stehen hier. Die Namen der Werte (Ausdauer, Rüstung
-- usw.) kommen aus den Textkonstanten des Spiels und sind damit schon in der
-- Sprache des Clients.
local L = {
    HEADER = "Equipment sets",
    SAME = "already in the set",
    EMPTY = "empty slot",
    NO_CHANGE = "same stats",
    BASE = "(not in bags, base stats)",
    LOADING = "loading item data, hover again",
}

if GetLocale() == "deDE" then
    L.HEADER = "Ausrüstungssets"
    L.SAME = "bereits im Set"
    L.EMPTY = "leerer Platz"
    L.NO_CHANGE = "gleiche Werte"
    L.BASE = "(nicht im Inventar, Grundwerte)"
    L.LOADING = "Itemdaten werden geladen, erneut zeigen"
end

ns.L = L
