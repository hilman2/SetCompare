std = "lua51"
max_line_length = 110

-- Was der Client von WoW Forever dem Addon bereitstellt.
read_globals = {
    "C_AddOns",
    "C_Container",
    "C_EquipmentSet",
    "C_Item",
    "C_TooltipComparison",
    "C_TooltipInfo",
    "CreateFrame",
    "CreateSimpleTextureMarkup",
    "EquipmentManager_GetLocationData",
    "GameTooltip",
    "GameTooltip_AddBlankLineToTooltip",
    "GameTooltip_AddDisabledLine",
    "GameTooltip_AddHighlightLine",
    "GameTooltip_AddNormalLine",
    "GetInventoryItemLink",
    "GetLocale",
    "ItemRefTooltip",
    "Settings",
    "SortEquipmentSetIDs",
    "TooltipComparisonManager",
    "TooltipUtil",
    "UIParent",
    "hooksecurefunc",
    "EQUIPPED",
    "ITEM_DELTA_DESCRIPTION",
    "ITEM_DELTA_MULTIPLE_COMPARISON_DESCRIPTION",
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

-- Was das Addon selbst global anlegt: die gespeicherten Variablen aus der
-- TOC-Datei, die Funktion für das Addon-Fach und den Slash-Befehl. Den
-- Slash-Befehl trägt es in die Tabelle SlashCmdList des Clients ein.
globals = {
    "SlashCmdList",
    "SetCompareCharDB",
    "SetCompareDB",
    "SetCompare_OpenSettings",
    "SLASH_SETCOMPARE1",
}

-- Der Smoke-Test baut genau diese Namen nach und muss sie deshalb setzen.
files["tests/smoke.lua"] = {
    allow_defined_top = true,
    ignore = { "121", "122", "131" },
}
