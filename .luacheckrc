std = "lua51"
max_line_length = 110

-- Was der Client von WoW Forever dem Addon bereitstellt.
read_globals = {
    "C_Container",
    "C_EquipmentSet",
    "C_Item",
    "Enum",
    "EquipmentManager_GetLocationData",
    "GameTooltip",
    "GetInventoryItemLink",
    "GetLocale",
    "ItemRefTooltip",
    "TooltipDataProcessor",
    "TooltipUtil",
    "EQUIPMENT_SET_EMPTY_SLOT",
    "EQUIPMENT_SET_IGNORED_SLOT",
    "EQUIPMENT_SET_ITEM_MISSING",
    "INVSLOT_BACK",
    "INVSLOT_CHEST",
    "INVSLOT_FEET",
    "INVSLOT_FINGER1",
    "INVSLOT_FINGER2",
    "INVSLOT_HAND",
    "INVSLOT_HEAD",
    "INVSLOT_LEGS",
    "INVSLOT_MAINHAND",
    "INVSLOT_NECK",
    "INVSLOT_OFFHAND",
    "INVSLOT_RANGED",
    "INVSLOT_SHOULDER",
    "INVSLOT_TRINKET1",
    "INVSLOT_TRINKET2",
    "INVSLOT_WAIST",
    "INVSLOT_WRIST",
}

-- Der Smoke-Test baut genau diese Namen nach und muss sie deshalb setzen.
files["tests/smoke.lua"] = {
    allow_defined_top = true,
    ignore = { "121", "122", "131" },
}
