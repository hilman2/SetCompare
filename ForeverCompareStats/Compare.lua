-- Copyright (c) 2026 Manuel Hilgert <hilman2@gmail.com>

local _, ns = ...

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

    local link
    if location ~= EQUIPMENT_SET_ITEM_MISSING then
        local where = EquipmentManager_GetLocationData(location)
        if where.isBags then
            link = C_Container.GetContainerItemLink(where.bag, where.slot)
        elseif where.isPlayer or where.isBank then
            link = GetInventoryItemLink("player", where.slot)
        end
    end
    if link then
        return { link = link }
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
        -- Schild oder einen leeren Platz wäre er nur Rauschen im Tooltip.
        local pointless = equipLoc == "INVTYPE_WEAPON"
            and slots[1] == INVSLOT_OFFHAND
            and not IsWeapon(items[1])

        if tracked and not pointless then
            result[#result + 1] = items
        end
    end
    return result
end

-- Rechnet aus, wie sich die Werte ändern, wenn das Item mit den Werten
-- newStats die Items in oldItems ersetzt.
--
-- Rückgabe: nil, wenn zu einem der alten Items noch keine Daten geladen sind.
-- Sonst eine Liste von Tabellen { label = string, value = number }. Gewinne
-- stehen vor Verlusten, innerhalb davon ist nach label sortiert. Werte, die
-- sich nicht ändern, fehlen.
local function Delta(newStats, oldItems)
    local diff = {}
    for key, value in pairs(newStats) do
        diff[key] = value
    end
    for _, item in ipairs(oldItems) do
        local stats = item.link and C_Item.GetItemStats(item.link)
        if not stats then
            return nil
        end
        for key, value in pairs(stats) do
            diff[key] = (diff[key] or 0) - value
        end
    end

    local list = {}
    for key, value in pairs(diff) do
        -- Schaden pro Sekunde ist eine Kommazahl. Auf eine Nachkommastelle
        -- gerundet verschwinden die Reste der Gleitkommarechnung, die sonst
        -- als "+0.0" im Tooltip stünden.
        value = math.floor(value * 10 + 0.5) / 10
        if value ~= 0 then
            list[#list + 1] = { label = _G[key] or key, value = value }
        end
    end
    table.sort(list, function(a, b)
        if (a.value > 0) ~= (b.value > 0) then
            return a.value > 0
        end
        return a.label < b.label
    end)
    return list
end

-- Vergleicht ein Item mit allen gespeicherten Ausrüstungssets.
--
-- link (string): Itemlink des Items, das verglichen wird.
--
-- Rückgabe: eine Liste von Gruppen in der Reihenfolge der Sets. Sets, die auf
-- dem betroffenen Platz dasselbe Item führen, teilen sich eine Gruppe. Die
-- Liste ist leer, wenn das Item nicht anlegbar ist oder kein Set den Platz
-- führt. Jede Gruppe ist eine Tabelle:
--   sets (table): Namen der Sets dieser Gruppe.
--   kind (string): "same", wenn die Sets das Item schon enthalten.
--       "pending", wenn Itemdaten noch geladen werden. Sonst "delta".
--   items (table): nur bei "delta". Die Items der Sets, die ersetzt würden,
--       wie SetItem sie liefert. Leer, wenn die Sets den Platz leeren.
--   delta (table): nur bei "delta". Die Änderung der Werte, wie Delta sie
--       liefert.
function ns.Compare(link)
    local itemID, _, _, equipLoc = C_Item.GetItemInfoInstant(link)
    local newStats = ALTERNATIVES[equipLoc] and C_Item.GetItemStats(link)
    if not newStats then
        return {}
    end

    local groups, byKey = {}, {}
    local function Join(key, setName, makeGroup)
        local group = byKey[key]
        if not group then
            group = makeGroup()
            group.sets = {}
            byKey[key] = group
            groups[#groups + 1] = group
        end
        group.sets[#group.sets + 1] = setName
    end

    for _, setID in ipairs(C_EquipmentSet.GetEquipmentSetIDs()) do
        local setName = C_EquipmentSet.GetEquipmentSetInfo(setID)
        local locations = C_EquipmentSet.GetItemLocations(setID)
        local itemIDs = C_EquipmentSet.GetItemIDs(setID)
        if setName and locations and itemIDs then
            local replaced = Replaced(equipLoc, locations, itemIDs)

            local contained = false
            for _, items in ipairs(replaced) do
                for _, item in ipairs(items) do
                    if item.link == link or (item.base and item.id == itemID) then
                        contained = true
                    end
                end
            end

            if contained then
                -- Enthält das Set den Ring schon auf einem Platz, hilft der
                -- Vergleich mit dem zweiten Ringplatz niemandem. Das Set
                -- bekommt deshalb nur den einen Hinweis.
                Join("same", setName, function()
                    return { kind = "same" }
                end)
            else
                for _, items in ipairs(replaced) do
                    local parts = {}
                    for i, item in ipairs(items) do
                        parts[i] = item.link or ("id:" .. item.id)
                    end
                    Join(table.concat(parts, "+"), setName, function()
                        local delta = Delta(newStats, items)
                        if not delta then
                            return { kind = "pending" }
                        end
                        return { kind = "delta", items = items, delta = delta }
                    end)
                end
            end
        end
    end
    return groups
end
