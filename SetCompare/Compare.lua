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
-- wird, solange das Addon eigene Tooltips zeigt. Die Vorgabe ist false.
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
--   bag, slot (number|nil): wo das Item liegt. Mit bag ist es ein Platz in
--       einer Tasche, ohne bag ein Ausrüstungsplatz des Charakters. Beide
--       fehlen, wenn base gesetzt ist.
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
        if where.isBags then
            local link = C_Container.GetContainerItemLink(where.bag, where.slot)
            if link then
                return { link = link, bag = where.bag, slot = where.slot }
            end
        elseif where.isPlayer or where.isBank then
            local link = GetInventoryItemLink("player", where.slot)
            if link then
                return { link = link, slot = where.slot }
            end
        end
    end

    -- Das Item ist nicht greifbar: es fehlt, oder es liegt in der Bank und
    -- die Bank ist zu. Dann bleibt nur die Item-ID, die das Set gespeichert
    -- hat. Ein Link aus der bloßen ID beschreibt das Item in seiner
    -- Grundform. Worin sich das gespeicherte Exemplar davon unterscheidet,
    -- geht dabei verloren. Deshalb wird der Eintrag mit base markiert, und
    -- der Tooltip weist darauf hin.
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

local function IsWeapon(item)
    if not item or not item.link then
        return false
    end
    local _, _, _, equipLoc = C_Item.GetItemInfoInstant(item.link)
    return equipLoc == "INVTYPE_WEAPON" or equipLoc == "INVTYPE_WEAPONOFFHAND"
end

-- Stellt für ein Set zusammen, was ein Item mit dem angegebenen equipLoc
-- verdrängen würde: eine Liste je Alternative aus ALTERNATIVES, darin die
-- Items des Sets auf den betroffenen Plätzen. Eine leere Liste heißt, dass
-- das Set die Plätze leert. Alternativen, deren Plätze das Set alle
-- ignoriert, fehlen im Ergebnis.
local function Replaced(equipLoc, locations, itemIDs)
    local result = {}
    for _, slots in ipairs(ALTERNATIVES[equipLoc]) do
        local items = {}
        local tracked = false
        for _, slot in ipairs(slots) do
            local item = SetItem(locations, itemIDs, slot)
            if item then
                tracked = true
                if not item.empty then
                    items[#items + 1] = item
                end
            end
        end

        -- Eine Einhandwaffe passt in die Schildhand nur bei Beidhändigkeit.
        -- Ob der Charakter sie beherrscht, lässt sich am Set ablesen: führt
        -- es dort schon eine Waffe, ist der Vergleich sinnvoll. Gegen einen
        -- Schild oder einen leeren Platz wäre er nur ein weiterer Tooltip
        -- ohne Aussage.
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

-- Macht aus dem Ergebnis von Replaced die Einträge einer Spalte, einen je
-- Tooltip, und dazu einen Schlüssel, an dem sich Spalten mit gleichem Inhalt
-- erkennen lassen. Den Aufbau eines Eintrags beschreibt ns.Columns.
local function Entries(replaced)
    local entries, keys = {}, {}
    for _, items in ipairs(replaced) do
        if #items == 0 then
            entries[#entries + 1] = { empty = true }
            keys[#keys + 1] = "empty"
        end
        for i, item in ipairs(items) do
            -- Verdrängt das neue Item zwei Items auf einmal, steht die
            -- Änderung der Werte nur am ersten der beiden Tooltips, und zwar
            -- für beide zusammen. So macht es das Spiel in seinem eigenen
            -- Vergleich auch.
            entries[#entries + 1] = {
                item = item,
                paired = i == 1 and items[2] or nil,
                noDelta = i > 1 or nil,
            }
            keys[#keys + 1] = item.link or ("id:" .. item.id)
        end
    end
    return entries, table.concat(keys, "+")
end

-- Stellt zusammen, womit ein Item verglichen wird: mit den Items, die die
-- ausgewählten Sets aus ns.Sets auf den betroffenen Plätzen führen.
--
-- link (string): Itemlink des Items, das verglichen wird.
--
-- Rückgabe: eine Liste von Spalten in der Reihenfolge der Sets. Sets, die auf
-- den betroffenen Plätzen dieselben Items führen, teilen sich eine Spalte.
-- Ein Set, das die Plätze ignoriert oder das Item schon enthält, hat keine
-- Spalte. Die Liste ist leer, wenn das Item nicht anlegbar ist. Jede Spalte
-- ist eine Tabelle:
--   sets (table): Namen der Sets dieser Spalte.
--   entries (table): die Tooltips der Spalte von oben nach unten. Jeder
--       Eintrag ist eine Tabelle:
--         empty (boolean|nil): true, wenn die Sets den Platz leeren. Dann
--             fehlt der Rest.
--         item (table): das Item der Sets, wie SetItem es liefert.
--         paired (table|nil): ein zweites Item, das zusammen mit item
--             verdrängt würde (Schildhand bei einer Zweihandwaffe).
--         noDelta (boolean|nil): true, wenn die Änderung der Werte schon am
--             Eintrag davor steht.
function ns.Columns(link)
    local itemID, _, _, equipLoc = C_Item.GetItemInfoInstant(link)
    if not ALTERNATIVES[equipLoc] then
        return {}
    end

    local columns, byKey = {}, {}
    for _, set in ipairs(ns.Sets()) do
        local locations = set.selected and C_EquipmentSet.GetItemLocations(set.id)
        local itemIDs = set.selected and C_EquipmentSet.GetItemIDs(set.id)
        if locations and itemIDs then
            local replaced = Replaced(equipLoc, locations, itemIDs)
            if #replaced > 0 and not Contains(replaced, link, itemID) then
                local entries, key = Entries(replaced)
                local column = byKey[key]
                if not column then
                    column = { sets = {}, entries = entries }
                    byKey[key] = column
                    columns[#columns + 1] = column
                end
                column.sets[#column.sets + 1] = set.name
            end
        end
    end
    return columns
end
