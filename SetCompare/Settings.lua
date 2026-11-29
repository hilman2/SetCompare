-- Copyright (c) 2026 Manuel Hilgert <hilman2@gmail.com>

-- Die Seite des Addons in den Einstellungen des Spiels: oben die Checkbox,
-- die den Vergleich des Spiels mit dem angelegten Item ausblendet, darunter
-- eine Checkbox je Set des Charakters. Bei einem Set heißt angehakt, dass mit
-- ihm verglichen wird.

local addonName, ns = ...
local L = ns.L

local title = C_AddOns.GetAddOnMetadata(addonName, "Title")

-- Die Seite wird versteckt angelegt, weil ihr Inhalt in OnShow entsteht. Bei
-- einem Rahmen, der beim Registrieren schon sichtbar war, blieb die Seite auf
-- Forever beim ersten Öffnen leer. Das ist eine Beobachtung aus den Notizen
-- des Addons ForeverPlusPlus (docs/forever-api.md), hier nicht nachgestellt.
local panel = CreateFrame("Frame")
panel:Hide()

local heading = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
heading:SetPoint("TOPLEFT", 16, -16)
heading:SetText(title)

local hideEquipped = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
-- Der Haken einer Checkbox sitzt 4 Pixel rechts von ihrem linken Rand. Um so
-- viel ist sie nach links versetzt, damit er unter der Überschrift steht.
hideEquipped:SetPoint("TOPLEFT", heading, "BOTTOMLEFT", -4, -8)
hideEquipped.Text:SetFontObject("GameFontHighlight")
hideEquipped.Text:SetText(L.HIDE_EQUIPPED:format(EQUIPPED))
hideEquipped:SetScript("OnClick", function(self)
    ns.SetHidesEquipped(self:GetChecked())
end)

local intro = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
intro:SetPoint("TOPLEFT", hideEquipped, "BOTTOMLEFT", 4, -12)
intro:SetPoint("RIGHT", -16, 0)
intro:SetJustifyH("LEFT")
intro:SetText(L.SETTINGS_INTRO)

local noSets = panel:CreateFontString(nil, "ARTWORK", "GameFontDisable")
noSets:SetPoint("TOPLEFT", intro, "BOTTOMLEFT", 0, -16)
noSets:SetText(L.NO_SETS)

local checks = {}

local function AcquireCheck(index)
    local check = checks[index]
    if not check then
        check = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
        if index == 1 then
            check:SetPoint("TOPLEFT", intro, "BOTTOMLEFT", -4, -12)
        else
            check:SetPoint("TOPLEFT", checks[index - 1], "BOTTOMLEFT", 0, 0)
        end
        check.Text:SetFontObject("GameFontHighlight")
        check:SetScript("OnClick", function(self)
            ns.SelectSet(self.setName, self:GetChecked())
        end)
        checks[index] = check
    end
    return check
end

-- Bringt die Checkboxen auf den Stand der Einstellungen und der Sets. Sets
-- können dazukommen, wegfallen und umbenannt werden, während das Spiel läuft.
-- Die Seite wird deshalb bei jedem Öffnen neu befüllt und nicht einmal beim
-- Laden.
local function Refresh()
    hideEquipped:SetChecked(ns.HidesEquipped())
    local sets = ns.Sets()
    noSets:SetShown(#sets == 0)
    for i, set in ipairs(sets) do
        local check = AcquireCheck(i)
        check.setName = set.name
        check.Text:SetText(CreateSimpleTextureMarkup(set.icon, 20, 20) .. " " .. set.name)
        check:SetChecked(set.selected)
        check:Show()
    end
    for i = #sets + 1, #checks do
        checks[i]:Hide()
    end
end

panel:SetScript("OnShow", Refresh)
panel:SetScript("OnEvent", function(self)
    if self:IsShown() then
        Refresh()
    end
end)
panel:RegisterEvent("EQUIPMENT_SETS_CHANGED")

-- Das Spiel ruft OnDefault auf, wenn der Spieler in den Einstellungen die
-- Standardwerte wiederherstellt.
function panel.OnDefault()
    ns.SetHidesEquipped(false)
    ns.ResetSelection()
    Refresh()
end

local category = Settings.RegisterCanvasLayoutCategory(panel, title)
Settings.RegisterAddOnCategory(category)

-- Öffnet die Einstellungsseite. Die TOC-Datei nennt die Funktion als
-- AddonCompartmentFunc, das Spiel ruft sie also bei einem Klick auf den
-- Eintrag des Addons im Addon-Fach an der Minikarte auf.
function SetCompare_OpenSettings()
    Settings.OpenToCategory(category:GetID())
end

SLASH_SETCOMPARE1 = "/setcompare"
SlashCmdList.SETCOMPARE = SetCompare_OpenSettings
