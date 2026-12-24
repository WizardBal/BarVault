-- BarVault standalone identity, slash commands, and one-time ReadyToWorkDB import.

local ADDON, Helper = ...

local function DeepCopy(value)
  if type(value) ~= "table" then return value end
  local out = {}
  for k, v in pairs(value) do
    out[k] = DeepCopy(v)
  end
  return out
end

local function ImportFromReadyToWork(saved)
  local rtw = rawget(_G, "ReadyToWorkDB")
  if type(rtw) ~= "table" then return end
  local imported = false
  if type(rtw.bars) == "table" and next(rtw.bars) ~= nil then
    saved.bars = DeepCopy(rtw.bars)
    imported = true
  end
  if type(rtw.barProfiles) == "table" then
    saved.barProfiles = DeepCopy(rtw.barProfiles)
    imported = true
  end
  if type(rtw.maxSpells) == "table" then
    saved.maxSpells = DeepCopy(rtw.maxSpells)
    imported = true
  end
  if type(rtw.chars) == "table" then
    saved.chars = type(saved.chars) == "table" and saved.chars or {}
    for charKey, info in pairs(rtw.chars) do
      if type(info) == "table" then
        local dst = {
          name = info.name,
          realm = info.realm,
          faction = info.faction,
          class = info.class,
          className = info.className,
          level = info.level,
          seen = info.seen,
        }
        if type(info.maxSpells) == "table" then
          dst.maxSpells = DeepCopy(info.maxSpells)
          imported = true
        end
        saved.chars[charKey] = dst
      end
    end
  end
  if type(rtw.positions) == "table" then
    saved.positions = type(saved.positions) == "table" and saved.positions or {}
    for _, posKey in ipairs({ "barProfiles", "barProfileBox" }) do
      if type(rtw.positions[posKey]) == "table" then
        saved.positions[posKey] = DeepCopy(rtw.positions[posKey])
        imported = true
      end
    end
  end
  if imported then
    saved.importedFromRTW = "Imported your bar profiles and spell rank settings from ReadyToWork."
  end
end

Helper.APP = {
  id = ADDON,
  title = "BarVault",
  shortCmd = "/bv",
  printColor = "|cffa78bfa",
  icon = "icon_barvault.png",
  framePrefix = "BarVault",
  bindingPrefix = "BARVAULT",
  linkPrefix = "addon:BarVault:",
  savedVar = "BarVaultDB",
  standalone = true,
  defaultPage = "barProfiles",
  showHome = false,
  showUpdates = false,
  legacyBalHelperCheck = false,
  slashKey = "BARVAULT",
  slashList = { "/barvault", "/bv" },
  onDefaultSlash = function()
    if Helper.OpenSettings then
      Helper.OpenSettings("barProfiles")
    end
  end,
  onFirstFreshSaved = ImportFromReadyToWork,
}
