-- Pooled searchable manager screens for BarVault (Spell ranks, Bar profiles, Characters, Spell log).

local _, Helper = ...
local Manager = Helper.Manager
if not Manager then return end

local Managers = {}
Helper.Managers = Managers

local FALLBACK_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"

local function Strip(text) return Manager.StripFormatting(text) end

local function Plain(v)
  if v == nil then return nil end
  if issecretvalue and issecretvalue(v) then return nil end
  return v
end

local function StoreEdit(feature, label, fn, opts)
  if Helper.Store and Helper.Store.Edit then
    return Helper.Store.Edit(feature, label, fn, opts)
  end
  return fn()
end

local function SafeClearCursor()
  if type(ClearCursor) == "function" and not (InCombatLockdown and InCombatLockdown()) then
    pcall(ClearCursor)
  end
end

local function ComparePlainName(a, b)
  local an = (a.sortName or ""):lower()
  local bn = (b.sortName or ""):lower()
  if an ~= bn then return an < bn end
  return tostring(a.id or a.key or "") < tostring(b.id or b.key or "")
end

-- #1 Spell Ranks Manager ----------------------------------------------------------------------------------

local spellRanksMgr = Manager.Create({
  frameName = "BarVaultSpellRanksWindow",
  icon = "INV_Misc_Book_03",
  title = "Spell ranks",
  width = 620,
  metaWidth = 112,
  searchPlaceholder = "Search spell name, rank, or ID...",
  defaultFilter = "pinned",
  filters = {
    { key = "pinned", label = "Pinned", width = 86 },
    { key = "onbars", label = "On bars", width = 86 },
    { key = "all", label = "All lower", width = 96 },
  },
  barMode = "drop",
  dropHint = "Drop a ranked spell from your spellbook or bars to pin its rank",
  onDrop = function()
    local ms = Helper.MaxSpells
    if not (ms and ms.CursorSpell) then return false end
    local id, label = ms.CursorSpell()
    if not id then return false end
    SafeClearCursor()
    StoreEdit("maxSpells", "Keep lower rank", function()
      ms.SetKept(id, true, label)
    end)
    if Helper.RefreshSettings then Helper.RefreshSettings("Spell ranks") end
    return true
  end,
  getData = function(mgr)
    local db = Helper.db and Helper.db.maxSpells
    local keepRanks = type(db and db.keepRanks) == "table" and db.keepRanks or {}
    local ms = Helper.MaxSpells
    local byID, list = {}, {}

    for id, stored in pairs(keepRanks) do
      local label = (ms and ms.Label and ms.Label(id)) or (type(stored) == "string" and stored) or ("Spell #" .. tostring(id))
      local plain = Strip(label)
      local rec = {
        id = id,
        isSpell = true,
        label = label,
        sortName = plain,
        icon = (ms and ms.Icon and ms.Icon(id)) or FALLBACK_ICON,
        pinned = true,
        onBar = false,
        search = (plain .. " " .. tostring(id)):lower(),
      }
      byID[id] = rec
      list[#list + 1] = rec
    end

    local choices = (ms and ms.LowerRankChoices and ms.LowerRankChoices()) or {}
    for _, ch in ipairs(choices) do
      local id = ch.id
      if id then
        local existing = byID[id]
        if existing then
          existing.onBar = existing.onBar or (ch.onBar == true)
        else
          local label = ch.label or ("Spell #" .. tostring(id))
          local plain = Strip(label)
          local rec = {
            id = id,
            isSpell = true,
            label = label,
            sortName = plain,
            icon = (ms and ms.Icon and ms.Icon(id)) or FALLBACK_ICON,
            pinned = false,
            onBar = ch.onBar == true,
            search = (plain .. " " .. tostring(id)):lower(),
          }
          byID[id] = rec
          list[#list + 1] = rec
        end
      end
    end

    table.sort(list, ComparePlainName)

    local pinnedCount, onBarCount = 0, 0
    for _, rec in ipairs(list) do
      if rec.pinned then pinnedCount = pinnedCount + 1 end
      if rec.onBar then onBarCount = onBarCount + 1 end
      if rec.pinned and rec.onBar then
        rec.meta = "Pinned · On bar"
        rec.metaColor = { 0.32, 0.92, 0.68, 1 }
      elseif rec.pinned then
        rec.meta = "Pinned"
        rec.metaColor = { 0.32, 0.92, 0.68, 1 }
      elseif rec.onBar then
        rec.meta = "On bar"
        rec.metaColor = { 0.96, 0.80, 0.36, 1 }
      else
        rec.meta = "Spellbook"
        rec.metaColor = { 0.66, 0.72, 0.80, 1 }
      end
      local spellID, spellLabel, isPinned = rec.id, rec.label, rec.pinned
      rec.actions = {
        {
          label = isPinned and "Unpin" or "Pin",
          width = 68,
          primary = not isPinned,
          onClick = function()
            StoreEdit("maxSpells", isPinned and "Unpin spell rank" or "Keep lower rank", function()
              if ms and ms.SetKept then
                ms.SetKept(spellID, not isPinned, spellLabel)
              elseif db then
                db.keepRanks = db.keepRanks or {}
                db.keepRanks[spellID] = (not isPinned) and spellLabel or nil
              end
            end)
            if Helper.RefreshSettings then Helper.RefreshSettings("Spell ranks") end
          end,
        },
      }
    end

    local anyPinnedInFilter = (mgr.filter == "pinned") or (pinnedCount > 0)
    return {
      title = ("Spell ranks (%d pinned)"):format(pinnedCount),
      subtitle = "Pinned lower-rank spells never auto-upgrade, even when no higher rank is on your bars.",
      items = list,
      counts = { pinned = pinnedCount, onbars = onBarCount, all = #list },
      showClear = mgr.filter == "pinned",
      canClear = anyPinnedInFilter and pinnedCount > 0,
      clearLabel = "Clear pinned",
      emptyText = mgr.filter == "pinned"
        and "No pinned lower-rank spells. Drop a ranked spell above or switch to All lower."
        or "No matching lower-rank spells found in your spellbook.",
    }
  end,
  matchesFilter = function(rec, filter)
    if filter == "pinned" then return rec.pinned == true end
    if filter == "onbars" then return rec.onBar == true end
    return true
  end,
  onTooltip = function(tip, rec)
    local shown = false
    if rec.id and type(tip.SetSpellByID) == "function" then
      shown = pcall(tip.SetSpellByID, tip, rec.id)
    end
    if not shown then
      tip:SetText(rec.label or ("Spell #" .. tostring(rec.id)), 1, 1, 1)
    end
    tip:AddLine(" ")
    tip:AddLine("Spell ID: " .. tostring(rec.id), 0.70, 0.76, 0.84)
    tip:AddLine(rec.pinned and "Status: Pinned (never auto-upgrades)" or "Status: Eligible for rank upgrades",
      rec.pinned and 0.32 or 0.80, rec.pinned and 0.92 or 0.84, rec.pinned and 0.68 or 0.90)
  end,
  onClear = function(_, matches)
    local db = Helper.db and Helper.db.maxSpells
    local ms = Helper.MaxSpells
    StoreEdit("maxSpells", "Clear pinned spell ranks", function()
      for _, rec in ipairs(matches) do
        if rec.pinned then
          if ms and ms.SetKept then ms.SetKept(rec.id, false)
          elseif db and type(db.keepRanks) == "table" then db.keepRanks[rec.id] = nil end
        end
      end
    end)
    if Helper.RefreshSettings then Helper.RefreshSettings("Spell ranks") end
  end,
})

Managers.OpenSpellRanks = function(tab, search) return spellRanksMgr:Open(tab, search) end
if Helper.MaxSpells then Helper.MaxSpells.OpenManager = Managers.OpenSpellRanks end

-- #2 Bar Profiles Manager ---------------------------------------------------------------------------------

local barProfilesMgr = Manager.Create({
  frameName = "BarVaultBarProfilesWindow",
  icon = "INV_Misc_Book_09",
  title = "Bar profiles",
  width = 650,
  metaWidth = 116,
  searchPlaceholder = "Search profile name, spec, or pending spell...",
  defaultFilter = "all",
  filters = {
    { key = "all", label = "All", width = 68 },
    { key = "spec1", label = "Spec 1", width = 80 },
    { key = "spec2", label = "Spec 2", width = 80 },
    { key = "pending", label = "Pending", width = 88 },
  },
  barMode = "input",
  addPlaceholder = "New profile name (saves current bars)...",
  addLabel = "+ Save",
  addWidth = 86,
  onAdd = function(_, text)
    local name = (text or ""):match("^%s*(.-)%s*$")
    if name == "" or not (Helper.BarLayouts and Helper.BarLayouts.SaveNew) then return false end
    local ok = Helper.BarLayouts.SaveNew(name)
    if Helper.RefreshSettings then Helper.RefreshSettings("Bar profiles") end
    return ok == true
  end,
  getData = function(mgr)
    local bars = Helper.BarLayouts
    local ui = Helper.BarUI
    local spec = bars and bars.ActiveSpec and bars.ActiveSpec() or 1
    local own, other = {}, {}
    if bars and bars.Profiles then own, other = bars.Profiles(spec) end
    local pending = (bars and bars.PendingSpells and bars.PendingSpells(spec)) or {}

    local allProfiles = {}
    local s1Count, s2Count = 0, 0
    for _, group in ipairs({ own, other }) do
      for _, entry in ipairs(group) do
        if entry.spec == 1 then s1Count = s1Count + 1
        elseif entry.spec == 2 then s2Count = s2Count + 1 end
        local specLbl = (bars and bars.SpecName and bars.SpecName(entry.spec)) or ("Spec " .. tostring(entry.spec or 1))
        local eKey, eName, eActive = entry.key, entry.name, entry.active == true
        allProfiles[#allProfiles + 1] = {
          key = eKey,
          name = eName,
          label = eName,
          sortName = eName,
          spec = entry.spec or 1,
          active = eActive,
          icon = "Interface\\Icons\\INV_Misc_Book_09",
          meta = eActive and ("Active · " .. specLbl) or specLbl,
          metaColor = eActive and { 0.32, 0.92, 0.68, 1 } or { 0.72, 0.78, 0.86, 1 },
          search = (eName .. " " .. specLbl .. (eActive and " active" or "")):lower(),
          actions = {
            {
              label = "Load",
              width = 48,
              primary = not eActive,
              onClick = function()
                if bars and bars.Load then bars.Load(eKey, spec) end
                if Helper.RefreshSettings then Helper.RefreshSettings("Bar profiles") end
              end,
            },
            { label = "Copy", width = 48, onClick = function() if ui and ui.AskCopy then ui.AskCopy(eName) end end },
            { label = "Rename", width = 58, onClick = function() if ui and ui.AskRename then ui.AskRename(eName) end end },
            { label = "Delete", width = 54, danger = true, onClick = function() if ui and ui.AskDelete then ui.AskDelete(eName) end end },
          },
        }
      end
    end

    if mgr.filter == "pending" then
      local pRows = {}
      for _, p in ipairs(pending) do
        local sid = p.entry and p.entry.id
        local sIcon = (sid and Helper.MaxSpells and Helper.MaxSpells.Icon and Helper.MaxSpells.Icon(sid)) or "Interface\\Icons\\INV_Misc_Book_03"
        pRows[#pRows + 1] = {
          id = sid,
          isSpell = true,
          slot = p.slot,
          label = p.label or ("Slot " .. tostring(p.slot)),
          icon = sIcon,
          meta = "Action slot " .. tostring(p.slot or "?"),
          metaColor = { 0.96, 0.80, 0.36, 1 },
          search = ((p.label or "") .. " slot " .. tostring(p.slot or "")):lower(),
          isPending = true,
        }
      end
      return {
        title = ("Pending talent spells (%d)"):format(#pRows),
        subtitle = "Unlearned spells saved in your active profile — placed automatically once you learn them.",
        items = pRows,
        counts = { all = #allProfiles, spec1 = s1Count, spec2 = s2Count, pending = #pending },
        emptyText = "No pending unlearned spells waiting for your active profile.",
      }
    end

    local specName = (bars and bars.SpecName and bars.SpecName(spec)) or ("Spec " .. tostring(spec))
    return {
      title = ("Bar profiles (%d saved)"):format(#allProfiles),
      subtitle = ("Active spec: %s. Type a name above and click + Save to snapshot your current action bars."):format(specName),
      items = allProfiles,
      counts = { all = #allProfiles, spec1 = s1Count, spec2 = s2Count, pending = #pending },
      emptyText = "No bar profiles saved yet. Enter a name above and click + Save.",
    }
  end,
  matchesFilter = function(rec, filter)
    if filter == "pending" then return rec.isPending == true end
    if filter == "spec1" then return rec.spec == 1 end
    if filter == "spec2" then return rec.spec == 2 end
    return not rec.isPending
  end,
  onTooltip = function(tip, rec)
    if rec.isPending and rec.id and type(tip.SetSpellByID) == "function" then
      local ok = pcall(tip.SetSpellByID, tip, rec.id)
      if ok then
        tip:AddLine("Waiting for action slot " .. tostring(rec.slot), 0.96, 0.80, 0.36)
        return
      end
    end
    tip:SetText(rec.label or "Bar profile", 1, 1, 1)
    if rec.meta then tip:AddLine(rec.meta, 0.72, 0.78, 0.86) end
  end,
})

Managers.OpenBarProfiles = function(tab, search) return barProfilesMgr:Open(tab, search) end
if Helper.BarLayouts then Helper.BarLayouts.OpenManager = Managers.OpenBarProfiles end

-- #3 Characters Copy & Cleanup Manager --------------------------------------------------------------------

local CHAR_TOGGLES = {
  { key = "maxSpells", label = "Spell ranks", width = 104 },
}

local function SelectedCharFeatures(mgr)
  local sel = mgr.state.selected
  if type(sel) ~= "table" then
    sel = { maxSpells = true }
    mgr.state.selected = sel
  end
  local out = {}
  for _, t in ipairs(CHAR_TOGGLES) do
    if sel[t.key] then out[#out + 1] = t.key end
  end
  return out, sel
end

local charactersMgr = Manager.Create({
  frameName = "BarVaultCharactersWindow",
  icon = "INV_Misc_Gear_01",
  title = "Character settings copy & cleanup",
  width = 640,
  metaWidth = 158,
  searchPlaceholder = "Search character name, realm, or class...",
  defaultFilter = "all",
  filters = {
    { key = "all", label = "All", width = 68 },
    { key = "realm", label = "Same realm", width = 102 },
    { key = "class", label = "Same class", width = 102 },
  },
  barMode = "toggles",
  toggles = CHAR_TOGGLES,
  isToggleOn = function(mgr, key)
    local _, sel = SelectedCharFeatures(mgr)
    return sel[key] == true
  end,
  onToggle = function(mgr, key)
    local _, sel = SelectedCharFeatures(mgr)
    sel[key] = not sel[key]
    mgr.state.confirmDeleteKey = nil
  end,
  onOpen = function(mgr)
    mgr.state.selected = { maxSpells = true }
    mgr.state.confirmDeleteKey = nil
  end,
  onRowRightClick = function() end,
  getData = function(mgr)
    local selectedList = SelectedCharFeatures(mgr)
    local others = (Helper.Characters and Helper.Characters.List and Helper.Characters.List()) or {}
    local curChar
    if Helper.Characters and Helper.Characters.Current then
      local _, rec = Helper.Characters.Current()
      curChar = rec
    end
    local curRealm = curChar and curChar.realm or (type(GetRealmName) == "function" and Plain(GetRealmName())) or ""
    local curClass = curChar and curChar.class or (type(UnitClass) == "function" and Plain(select(2, UnitClass("player")))) or ""

    local realmCount, classCount = 0, 0
    local rows = {}
    for _, info in ipairs(others) do
      local sameRealm = curRealm ~= "" and info.realm == curRealm
      local sameClass = curClass ~= "" and info.class == curClass
      if sameRealm then realmCount = realmCount + 1 end
      if sameClass then classCount = classCount + 1 end
      local cKey = info.key
      local confirming = mgr.state.confirmDeleteKey == cKey
      local lvlText = info.level and ("Lv " .. tostring(info.level)) or nil
      local metaParts = {}
      if lvlText then metaParts[#metaParts + 1] = lvlText end
      if info.class then metaParts[#metaParts + 1] = info.class end
      if info.realm then metaParts[#metaParts + 1] = info.realm end

      rows[#rows + 1] = {
        key = cKey,
        label = info.name or info.label or cKey,
        sortName = Strip(info.name or info.label or cKey),
        icon = "Interface\\Icons\\INV_Misc_Gear_01",
        sameRealm = sameRealm,
        sameClass = sameClass,
        meta = table.concat(metaParts, " · "),
        metaColor = { 0.76, 0.82, 0.90, 1 },
        search = (tostring(info.label or "") .. " " .. tostring(info.name or "") .. " " .. tostring(info.realm or "") .. " " .. tostring(info.class or "")):lower(),
        actions = {
          {
            label = "Copy",
            width = 58,
            primary = true,
            enabled = #selectedList > 0,
            onClick = function()
              mgr.state.confirmDeleteKey = nil
              if Helper.Characters and Helper.Characters.CopySelected then
                Helper.Characters.CopySelected(cKey, selectedList)
              end
              if Helper.RefreshSettings then Helper.RefreshSettings("General") end
            end,
          },
          {
            label = confirming and "Confirm?" or "Delete",
            width = 72,
            danger = true,
            onClick = function()
              if mgr.state.confirmDeleteKey ~= cKey then
                mgr.state.confirmDeleteKey = cKey
                return
              end
              mgr.state.confirmDeleteKey = nil
              if Helper.Characters and Helper.Characters.Delete then
                Helper.Characters.Delete(cKey)
              end
              if Helper.RefreshSettings then Helper.RefreshSettings("General") end
            end,
          },
        },
      }
    end

    return {
      title = ("Characters (%d other%s)"):format(#rows, #rows == 1 and "" or "s"),
      subtitle = "Copy per-character Spell ranks settings from another character, or clean up deleted alts.",
      items = rows,
      counts = { all = #rows, realm = realmCount, class = classCount },
      emptyText = "Log in on another character on this account to copy settings or clean up old characters.",
    }
  end,
  matchesFilter = function(rec, filter)
    if filter == "realm" then return rec.sameRealm == true end
    if filter == "class" then return rec.sameClass == true end
    return true
  end,
  onTooltip = function(tip, rec)
    tip:SetText(rec.label or "Character", 1, 1, 1)
    if rec.meta and rec.meta ~= "" then tip:AddLine(rec.meta, 0.74, 0.80, 0.88) end
    tip:AddLine("Click Copy to import Spell ranks settings with one Undo step. Click Delete twice to remove saved data.", 0.66, 0.72, 0.80, true)
  end,
})

Managers.OpenCharacters = function(tab, search) return charactersMgr:Open(tab, search) end
if Helper.Characters then Helper.Characters.OpenManager = Managers.OpenCharacters end

-- #4 Spell Upgrade Log ------------------------------------------------------------------------------------

local diagnosticsMgr = Manager.Create({
  frameName = "BarVaultDiagnosticsWindow",
  icon = "INV_Misc_Note_01",
  title = "Spell upgrade log",
  width = 640,
  metaWidth = 104,
  searchPlaceholder = "Search spell upgrades and placements...",
  defaultFilter = "spells",
  filters = {
    { key = "spells", label = "Spell log", width = 100 },
  },
  getData = function()
    local db = Helper.db and Helper.db.maxSpells
    local log = type(db and db.learnLog) == "table" and db.learnLog or {}
    local rows = {}
    for i = #log, 1, -1 do
      local entry = tostring(log[i])
      rows[#rows + 1] = {
        label = entry,
        icon = "Interface\\Icons\\INV_Misc_Book_03",
        meta = "#" .. tostring(i),
        metaColor = { 0.66, 0.72, 0.80, 1 },
        search = entry:lower(),
      }
    end
    return {
      title = ("Spell upgrade log (%d)"):format(#rows),
      subtitle = "Recent automatic rank upgrades and new spell placements on this character.",
      items = rows,
      counts = { spells = #rows },
      emptyText = "No spell rank upgrades or new placements recorded yet.",
    }
  end,
  matchesFilter = function() return true end,
})

Managers.OpenDiagnostics = function(tab, search) return diagnosticsMgr:Open(tab or "spells", search) end
