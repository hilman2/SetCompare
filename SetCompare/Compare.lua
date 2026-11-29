-- Copyright (c) 2026 Manuel Hilgert <hilman2@gmail.com>

local _, ns = ...

-- So viele Sets sind ausgewählt, solange der Spieler in den Einstellungen
-- nichts anderes festlegt: die obersten in der Liste des Ausrüstungsmanagers.
local DEFAULT_SETS = 3

-- Liefert die Auswahl des Spielers aus den gespeicherten Variablen des
-- Charakters: eine Tabelle Setname -> true oder false. Ein Set ohne Eintrag
-- folgt der Vorgabe aus DEFAULT_SETS.
--
-- Der Schlüssel ist der Name des Sets und nicht seine ID. Ob das Spiel die ID
-- eines gelöschten Sets neu vergibt, ist nicht geprüft. Am Namen hängt die
-- Auswahl in jedem Fall an dem Set, das der Spieler meint.
local function Choices()
    SetCompareCharDB = SetCompareCharDB or {}
    SetCompareCharDB.sets = SetCompareCharDB.sets or {}
    return SetCompareCharDB.sets
end

-- Listet die Sets des Charakters in der Reihenfolge des Ausrüstungsmanagers.
--
-- Rückgabe: eine Liste von Tabellen:
--   id (number): die ID des Sets.
--   name (string): der Name des Sets.
--   icon (number): das Symbol des Sets als Datei-ID.
--   selected (boolean): true, wenn mit dem Set verglichen wird.
function ns.Sets()
    local choices = Choices()
    local sets = {}
    -- SortEquipmentSetIDs ordnet die Sets so, wie der Ausrüstungsmanager sie
    -- auflistet. "Die obersten drei" sind damit die, die der Spieler dort
    -- oben sieht.
    for position, setID in ipairs(SortEquipmentSetIDs(C_EquipmentSet.GetEquipmentSetIDs())) do
        local name, icon = C_EquipmentSet.GetEquipmentSetInfo(setID)
        if name then
            local selected = choices[name]
            if selected == nil then
                selected = position <= DEFAULT_SETS
            end
            sets[#sets + 1] = { id = setID, name = name, icon = icon, selected = selected }
        end
    end
    return sets
end

-- Legt fest, ob mit dem Set dieses Namens verglichen wird.
function ns.SelectSet(name, selected)
    Choices()[name] = selected
end

-- Verwirft die Auswahl des Spielers. Danach gilt wieder die Vorgabe.
function ns.ResetSelection()
    for name in pairs(Choices()) do
        SetCompareCharDB.sets[name] = nil
    end
end

-- Sagt, ob der Vergleich des Spiels mit dem angelegten Item ausgeblendet
-- wird, solange das Vergleichsfenster zu sehen ist. Die Vorgabe ist false.
--
-- Die Einstellung steht in SetCompareDB und gilt damit für alle Charaktere
-- des Accounts. Die Auswahl der Sets gilt dagegen je Charakter, weil jeder
-- Charakter andere Sets hat.
function ns.HidesEquipped()
    return SetCompareDB ~= nil and SetCompareDB.hideEquipped == true
end

function ns.SetHidesEquipped(hide)
    SetCompareDB = SetCompareDB or {}
    SetCompareDB.hideEquipped = hide
end

-- Welche Ausrüstungsplätze ein Item je nach itemEquipLoc ersetzen kann. Jeder
-- Eintrag ist eine Liste von Alternativen, und jede Alternative ist die Liste
-- der Plätze, die das Item dabei gleichzeitig verdrängt. Ein Ring hat zwei
-- Alternativen mit je einem Platz. Eine Zweihandwaffe hat eine Alternative
-- mit zwei Plätzen, weil sie Waffenhand und Schildhand zusammen ersetzt.
-- Hemd, Wappenrock, Munition und Taschen fehlen, weil es bei ihnen keine
-- Werte zu vergleichen gibt.
local ALTERNATIVES = {
    INVTYPE_HEAD = { { INVSLOT_HEAD } },
    INVTYPE_NECK = { { INVSLOT_NECK } },
    INVTYPE_SHOULDER = { { INVSLOT_SHOULDER } },
    INVTYPE_CHEST = { { INVSLOT_CHEST } },
    INVTYPE_ROBE = { { INVSLOT_CHEST } },
    INVTYPE_WAIST = { { INVSLOT_WAIST } },
    INVTYPE_LEGS = { { INVSLOT_LEGS } },
    INVTYPE_FEET = { { INVSLOT_FEET } },
    INVTYPE_WRIST = { { INVSLOT_WRIST } },
    INVTYPE_HAND = { { INVSLOT_HAND } },
    INVTYPE_FINGER = { { INVSLOT_FINGER1 }, { INVSLOT_FINGER2 } },
    INVTYPE_TRINKET = { { INVSLOT_TRINKET1 }, { INVSLOT_TRINKET2 } },
    INVTYPE_CLOAK = { { INVSLOT_BACK } },
    INVTYPE_WEAPON = { { INVSLOT_MAINHAND }, { INVSLOT_OFFHAND } },
    INVTYPE_WEAPONMAINHAND = { { INVSLOT_MAINHAND } },
    INVTYPE_2HWEAPON = { { INVSLOT_MAINHAND, INVSLOT_OFFHAND } },
    INVTYPE_WEAPONOFFHAND = { { INVSLOT_OFFHAND } },
    INVTYPE_SHIELD = { { INVSLOT_OFFHAND } },
    INVTYPE_HOLDABLE = { { INVSLOT_OFFHAND } },
    INVTYPE_RANGED = { { INVSLOT_RANGED } },
    INVTYPE_RANGEDRIGHT = { { INVSLOT_RANGED } },
    INVTYPE_THROWN = { { INVSLOT_RANGED } },
    INVTYPE_RELIC = { { INVSLOT_RANGED } },
}

-- Liest aus, welches Item ein Set auf einem Ausrüstungsplatz führt.
--
-- locations und itemIDs sind die Tabellen aus C_EquipmentSet.GetItemLocations
-- und C_EquipmentSet.GetItemIDs, beide nach Platznummer indiziert.
--
-- Rückgabe: nil, wenn das Set den Platz ignoriert. Sonst eine Tabelle:
--   empty (boolean): true, wenn das Set den Platz leert. Dann fehlt der Rest.
--   link (string|nil): Itemlink. nil, solange der Client die Itemdaten noch
--       nicht geladen hat.
--   id (number|nil): Item-ID, nur gesetzt, wenn base gesetzt ist.
--   base (boolean|nil): true, wenn der Link nur aus der Item-ID stammt.
local function SetItem(locations, itemIDs, slot)
    local location = locations[slot]
    if not location or location == EQUIPMENT_SET_IGNORED_SLOT then
        return nil
    end
    if location == EQUIPMENT_SET_EMPTY_SLOT then
        return { empty = true }
    end

    if location ~= EQUIPMENT_SET_ITEM_MISSING then
        local where = EquipmentManager_GetLocationData(location)
        local link
        if where.isBags then
            link = C_Container.GetContainerItemLink(where.bag, where.slot)
        elseif where.isPlayer or where.isBank then
            link = GetInventoryItemLink("player", where.slot)
        end
        if link then
            return { link = link }
        end
    end

    -- Das Item ist nicht greifbar: es fehlt, oder es liegt in der Bank und
    -- die Bank ist zu. Dann bleibt nur die Item-ID, die das Set gespeichert
    -- hat. Ein Link aus der bloßen ID beschreibt das Item in seiner
    -- Grundform. Worin sich das gespeicherte Exemplar davon unterscheidet,
    -- geht dabei verloren. Deshalb wird der Eintrag mit base markiert, und
    -- das Vergleichsfenster weist darauf hin.
    local itemID = itemIDs[slot]
    if not itemID or itemID <= EQUIPMENT_SET_IGNORED_SLOT then
        return nil
    end
    local _, baseLink = C_Item.GetItemInfo(itemID)
    if not baseLink then
        C_Item.RequestLoadItemDataByID(itemID)
    end
    return { id = itemID, link = baseLink, base = true }
end

-- Liest aus, welches Item der Charakter auf einem Ausrüstungsplatz trägt.
-- Die Rückgabe hat die Form der Rückgabe von SetItem.
local function EquippedItem(slot)
    local link = GetInventoryItemLink("player", slot)
    if link then
        return { link = link }
    end
    return { empty = true }
end

local function IsWeapon(item)
    if not item or not item.link then
        return false
    end
    local _, _, _, equipLoc = C_Item.GetItemInfoInstant(item.link)
    return equipLoc == "INVTYPE_WEAPON" or equipLoc == "INVTYPE_WEAPONOFFHAND"
end

-- Stellt zusammen, was ein Item mit dem angegebenen equipLoc verdrängen
-- würde: eine Liste je Alternative aus ALTERNATIVES, darin die Items auf den
-- betroffenen Plätzen. Eine leere Liste heißt, dass die Plätze leer sind.
-- Alternativen, deren Plätze alle ignoriert werden, fehlen im Ergebnis.
--
-- itemOn: liefert das Item auf einem Platz. Aufruf: itemOn(slot). Die
--     Rückgabe hat die Form der Rückgabe von SetItem.
local function Replaced(equipLoc, itemOn)
    local result = {}
    for _, slots in ipairs(ALTERNATIVES[equipLoc]) do
        local items = {}
        local tracked = false
        for _, slot in ipairs(slots) do
            local item = itemOn(slot)
            if item then
                tracked = true
                if not item.empty then
                    items[#items + 1] = item
                end
            end
        end

        -- Eine Einhandwaffe passt in die Schildhand nur bei Beidhändigkeit.
        -- Ob der Charakter sie beherrscht, lässt sich an der Schildhand
        -- ablesen: liegt dort schon eine Waffe, ist der Vergleich sinnvoll.
        -- Gegen einen Schild oder einen leeren Platz wäre er nur eine
        -- weitere Spalte ohne Aussage.
        local pointless = equipLoc == "INVTYPE_WEAPON"
            and slots[1] == INVSLOT_OFFHAND
            and not IsWeapon(items[1])

        if tracked and not pointless then
            result[#result + 1] = items
        end
    end
    return result
end

-- Prüft, ob unter den Items aus Replaced das Item mit dem angegebenen Link
-- und der angegebenen Item-ID selbst ist.
local function Contains(replaced, link, itemID)
    for _, items in ipairs(replaced) do
        for _, item in ipairs(items) do
            if item.link == link or (item.base and item.id == itemID) then
                return true
            end
        end
    end
    return false
end

-- Liefert zu den Items einer Alternative aus Replaced einen Schlüssel, an dem
-- sich gleiche Alternativen verschiedener Sets erkennen lassen.
local function Key(items)
    if #items == 0 then
        return "empty"
    end
    local keys = {}
    for i, item in ipairs(items) do
        keys[i] = item.link or ("id:" .. item.id)
    end
    return table.concat(keys, "+")
end

-- Stellt zusammen, womit ein Item verglichen wird: mit dem, was der Charakter
-- auf den betroffenen Plätzen trägt, und mit dem, was die ausgewählten Sets
-- aus ns.Sets dort führen.
--
-- link (string): Itemlink des Items, das verglichen wird.
--
-- Rückgabe: eine Liste von Spalten, eine je Item, das verdrängt würde. Zuerst
-- kommt, was der Charakter trägt, dann folgen die Sets in ihrer Reihenfolge.
-- Führen mehrere Sets dasselbe Item, teilen sie sich die Spalte. Ein Ring hat
-- je Ringplatz eine Spalte. Ein Set, das die Plätze ignoriert oder das Item
-- schon enthält, kommt in keiner Spalte vor. Die Liste ist leer, wenn das
-- Item nicht anlegbar ist. Jede Spalte ist eine Tabelle:
--   sets (table): wer das Item der Spalte führt: der Text EQUIPPED des Spiels
--       für den Charakter und die Namen der Sets.
--   items (table): die Items, die zusammen verdrängt würden, jedes wie SetItem
--       es liefert. Das sind zwei bei einer Zweihandwaffe, die Waffenhand und
--       Schildhand ersetzt, sonst eines. Die Liste ist leer, wenn der Platz
--       leer ist.
function ns.Columns(link)
    local itemID, _, _, equipLoc = C_Item.GetItemInfoInstant(link)
    if not ALTERNATIVES[equipLoc] then
        return {}
    end

    local sources = { { name = EQUIPPED, itemOn = EquippedItem } }
    for _, set in ipairs(ns.Sets()) do
        local locations = set.selected and C_EquipmentSet.GetItemLocations(set.id)
        local itemIDs = set.selected and C_EquipmentSet.GetItemIDs(set.id)
        if locations and itemIDs then
            sources[#sources + 1] = {
                name = set.name,
                itemOn = function(slot)
                    return SetItem(locations, itemIDs, slot)
                end,
            }
        end
    end

    local columns, byKey = {}, {}
    for _, source in ipairs(sources) do
        local replaced = Replaced(equipLoc, source.itemOn)
        if not Contains(replaced, link, itemID) then
            for _, items in ipairs(replaced) do
                local key = Key(items)
                local column = byKey[key]
                if not column then
                    column = { sets = {}, items = items }
                    byKey[key] = column
                    columns[#columns + 1] = column
                end
                -- Zwei gleiche Ringe in einem Set ergeben zweimal dieselbe
                -- Spalte. Der Name des Sets steht trotzdem nur einmal darin.
                if column.sets[#column.sets] ~= source.name then
                    column.sets[#column.sets + 1] = source.name
                end
            end
        end
    end
    return columns
end

-- Zerlegt eine Zeile aus C_TooltipComparison.GetItemComparisonDelta in die
-- Änderung und den Namen des Werts, etwa "+12 Ausdauer" in "+12" und
-- "Ausdauer".
--
-- Die Form der Zeilen ist am Tooltip des Spiels abgelesen und nicht belegt:
-- der Quelltext des Clients zeigt nur, dass die Funktion fertige Texte
-- liefert. Eine Zeile, die anders aussieht, wird deshalb nicht verworfen.
--
-- Rückgabe: die Änderung mit Vorzeichen und der Name des Werts. Passt die
-- Zeile nicht zur erwarteten Form, ist die Änderung nil und der Name die
-- ganze Zeile ohne Farbcodes.
function ns.ParseDelta(line)
    local text = line:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    text = text:gsub("^%s+", ""):gsub("%s+$", "")
    local value, label = text:match("^([+%-][%d%.,]*%d%%?)%s+(.+)$")
    if not value then
        return nil, text
    end
    return value, label
end
