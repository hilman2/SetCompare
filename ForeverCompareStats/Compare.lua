-- Copyright (c) 2026 Manuel Hilgert <hilman2@gmail.com>

local _, ns = ...

-- Mit so vielen Sets wird verglichen. Es zählen die obersten Sets in der
-- Liste des Ausrüstungsmanagers.
local MAX_SETS = 3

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
-- ersten MAX_SETS Sets des Ausrüstungsmanagers auf den betroffenen Plätzen
-- führen.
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
    -- SortEquipmentSetIDs ordnet die Sets so, wie der Ausrüstungsmanager sie
    -- auflistet. "Die ersten drei" sind damit die, die der Spieler dort oben
    -- sieht.
    local setIDs = SortEquipmentSetIDs(C_EquipmentSet.GetEquipmentSetIDs())
    for i = 1, math.min(MAX_SETS, #setIDs) do
        local setName = C_EquipmentSet.GetEquipmentSetInfo(setIDs[i])
        local locations = C_EquipmentSet.GetItemLocations(setIDs[i])
        local itemIDs = C_EquipmentSet.GetItemIDs(setIDs[i])
        if setName and locations and itemIDs then
            local replaced = Replaced(equipLoc, locations, itemIDs)
            if #replaced > 0 and not Contains(replaced, link, itemID) then
                local entries, key = Entries(replaced)
                local column = byKey[key]
                if not column then
                    column = { sets = {}, entries = entries }
                    byKey[key] = column
                    columns[#columns + 1] = column
                end
                column.sets[#column.sets + 1] = setName
            end
        end
    end
    return columns
end
