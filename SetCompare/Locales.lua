-- Copyright (c) 2026 Manuel Hilgert <hilman2@gmail.com>

local _, ns = ...

-- Nur die eigenen Texte stehen hier. Die Namen der Werte und ihre Änderungen
-- schreibt das Spiel selbst und damit schon in der Sprache des Clients.
local L = {
    EMPTY = "Empty slot",
    BASE = "Not in your bags: base stats of the item.",
    LOADING = "Loading...",
    SETTINGS_INTRO = "Items are compared with the checked sets. Each set gets a column in the "
        .. "comparison window. By default, the top three sets are checked.",
    NO_SETS = "This character has no equipment sets.",
    -- %s ist die Beschriftung, die das Spiel über seinen Vergleich setzt.
    HIDE_EQUIPPED = "Hide the game's \"%s\" tooltip while the comparison window is shown",
}

if GetLocale() == "deDE" then
    L.EMPTY = "Leerer Platz"
    L.BASE = "Nicht im Inventar: Grundwerte des Items."
    L.LOADING = "Wird geladen..."
    L.SETTINGS_INTRO = "Mit den angehakten Sets wird ein Item verglichen. Jedes Set bekommt eine "
        .. "Spalte im Vergleichsfenster. Vorgabe sind die obersten drei Sets."
    L.NO_SETS = "Dieser Charakter hat keine Ausrüstungssets."
    L.HIDE_EQUIPPED = "Den Tooltip \"%s\" des Spiels ausblenden, solange das Vergleichsfenster zu sehen ist"
end

ns.L = L
