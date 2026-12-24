-- Blizzard Options > AddOns > BarVault panel and key bindings.

local _, Helper = ...
local W = Helper.Widgets

BINDING_HEADER_BARVAULT = "BarVault"
BINDING_NAME_BARVAULT_SETTINGS = "Open BarVault settings"
BINDING_NAME_BARVAULT_UNLOCK = "Unlock frames (move, resize, reset)"

function BarVault_Binding(which)
  if not Helper.db then return end
  if which == "settings" then
    if Helper.OpenSettings then Helper.OpenSettings("barProfiles") end
  elseif which == "unlock" then
    if Helper.commands and Helper.commands.unlock then Helper.commands.unlock() end
  end
end

local category

function Helper.OpenKeyBindings()
  if InCombatLockdown and InCombatLockdown() then
    Helper.Print("Leave combat first to open Blizzard Keybindings (Game Menu > Options > Keybindings > BarVault).")
    return
  end
  local id = Settings and Settings.KEYBINDINGS_CATEGORY_ID
  if id and Settings.OpenToCategory then
    local ok = pcall(Settings.OpenToCategory, id)
    if ok then return end
  end
  Helper.Print("Key bindings: Game Menu > Options > Keybindings > BarVault.")
end

local function BuildPanel()
  local panel = CreateFrame("Frame")
  panel:Hide()
  local icon = W.Icon(panel, W.MEDIA .. "icon_barvault.png", 36)
  icon:SetPoint("TOPLEFT", 16, -16)
  local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  title:SetPoint("TOPLEFT", icon, "TOPRIGHT", 12, -2)
  title:SetText("BarVault " .. Helper.version)
  local text = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  text:SetPoint("TOPLEFT", icon, "BOTTOMLEFT", 0, -14)
  text:SetWidth(560)
  text:SetJustifyH("LEFT")
  text:SetText("BarVault saves and swaps named action bar profiles per spec—and keeps your bars updated to your highest spell ranks automatically. Open settings below, with /bv or /barvault, or by clicking the BarVault minimap button.")

  local function CloseOptions()
    if SettingsPanel and SettingsPanel.Close and not (InCombatLockdown and InCombatLockdown()) then
      pcall(SettingsPanel.Close, SettingsPanel)
    end
  end

  local buttons = {
    { "Open BarVault settings", function() CloseOptions(); if Helper.OpenSettings then Helper.OpenSettings("barProfiles") end end },
    { "Unlock frames", function() CloseOptions(); if Helper.commands and Helper.commands.unlock then Helper.commands.unlock() end end },
    { "Key bindings", function() Helper.OpenKeyBindings() end },
  }
  local previous
  for _, info in ipairs(buttons) do
    local b = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    b:SetSize(200, 26)
    if previous then b:SetPoint("TOPLEFT", previous, "BOTTOMLEFT", 0, -8) else b:SetPoint("TOPLEFT", text, "BOTTOMLEFT", 0, -18) end
    b:SetText(info[1])
    b:SetScript("OnClick", info[2])
    previous = b
  end
  return panel
end

Helper.Feature(function()
  if category then return end
  if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return end
  local ok, made = pcall(function()
    local registered = Settings.RegisterCanvasLayoutCategory(BuildPanel(), "BarVault")
    Settings.RegisterAddOnCategory(registered)
    return registered
  end)
  if ok then category = made end
end)

function Helper.OpenBlizzardEntry()
  if InCombatLockdown and InCombatLockdown() then
    Helper.Print("Leave combat first to open Blizzard Options.")
    return
  end
  if category and category.GetID and Settings.OpenToCategory then
    pcall(Settings.OpenToCategory, category:GetID())
  end
end
