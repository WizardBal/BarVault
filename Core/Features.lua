-- BarVault feature registry and declarations (Bar profiles, Spell ranks, Minimap button, General).

local _, Helper = ...

Helper.features, Helper.featureOrder = {}, {}

function Helper.Declare(spec)
  assert(type(spec) == "table" and type(spec.key) == "string", "Declare needs a key")
  if not Helper.features[spec.key] then
    Helper.featureOrder[#Helper.featureOrder + 1] = spec.key
  end
  spec.prefs, spec.tips, spec.atomic = spec.prefs or {}, spec.tips or {}, spec.atomic or {}
  spec.options = spec.options or {}
  Helper.features[spec.key] = spec
  return spec
end

local CORE_DEFAULTS = { positions = {}, chars = {} }

function Helper.Defaults()
  local defaults = {}
  for key, value in pairs(CORE_DEFAULTS) do defaults[key] = value end
  for _, key in ipairs(Helper.featureOrder) do
    local spec = Helper.features[key]
    if spec.defaults then defaults[key] = spec.defaults end
    for name, value in pairs(spec.data or {}) do defaults[name] = value end
  end
  return defaults
end

Helper.generalTips = {}
function Helper.Tip(name)
  if name == nil then return nil end
  if Helper.generalTips[name] then return Helper.generalTips[name] end
  for _, key in ipairs(Helper.featureOrder) do
    local spec = Helper.features[key]
    if spec.title == name then return spec.rowTip or spec.description end
    if spec.tips[name] then return spec.tips[name] end
    for _, option in ipairs(spec.options) do
      if option.tip and (option.label == name or option.name == name) then return option.tip end
    end
  end
end

function Helper.Explain(description, text, name, tip)
  tip = tip or Helper.Tip(name or text)
  if tip and description and type(description.SetTooltip) == "function" then
    description:SetTooltip(function(tooltip)
      tooltip:SetText(text, 1, 1, 1)
      tooltip:AddLine(tip, nil, nil, nil, true)
    end)
  end
  return description
end

function Helper.FeatureForCommand(word)
  for _, key in ipairs(Helper.featureOrder) do
    local spec = Helper.features[key]
    if spec.command == word then return key end
    for _, alias in ipairs(spec.aliases or {}) do
      if alias == word then return key end
    end
  end
end

function Helper.FeatureByName(name)
  if type(name) ~= "string" then return nil end
  local wanted = name:lower()
  for _, key in ipairs(Helper.featureOrder) do
    local spec = Helper.features[key]
    if (type(spec.title) == "string" and spec.title:lower() == wanted)
        or (type(spec.oldTitle) == "string" and spec.oldTitle:lower() == wanted)
        or key:lower() == wanted
        or (type(spec.command) == "string" and spec.command:lower() == wanted) then
      return spec
    end
    for _, alias in ipairs(spec.aliases or {}) do
      if type(alias) == "string" and alias:lower() == wanted then return spec end
    end
  end
end

local Declare = Helper.Declare

local function Count(list)
  local n = 0
  for _ in pairs(type(list) == "table" and list or {}) do n = n + 1 end
  return n
end

local DIRECTIONS = { { "auto", "Auto" }, { "left", "Left" }, { "right", "Right" }, { "up", "Up" }, { "down", "Down" } }

local function Direction(tip, extra)
  local option = {
    type = "choice", key = "direction", label = "Flyout direction", choices = DIRECTIONS, style = "direction",
    card = "appearance", tip = tip or "Which way the choices fan out from the button. Auto picks the side with the most room.",
  }
  for k, v in pairs(extra or {}) do option[k] = v end
  return option
end

local function Word(label, word, tip, extra)
  local option = { type = "action", label = label, tip = tip, run = function(_, command) if command then command(word) end end }
  for k, v in pairs(extra or {}) do option[k] = v end
  return option
end

local function NotMuted() return not (Helper.ChatMuted and Helper.ChatMuted()) end
local MUTE_REQ = "General settings: Mute routine chat reports off"

local function Bars() return Helper.BarLayouts, Helper.BarUI end

local function BarProfileChips(ctx, includeSaved)
  local bars = Bars()
  if not bars or not ctx.spec then
    return { { label = "Active spec", value = "Unavailable", tone = "dim" } }
  end
  local own, other = bars.Profiles(ctx.spec)
  local loaded
  for _, group in ipairs({ own, other }) do
    for _, entry in ipairs(group) do if entry.active then loaded = entry.name end end
  end
  local name, changed = bars.Updatable(ctx.spec)
  local chips = {
    { label = "Active spec", value = bars.SpecName(ctx.spec) },
    { label = "Loaded", value = loaded or "None", tone = loaded and "accent" or "dim" },
  }
  if includeSaved then
    chips[#chips + 1] = { label = "Saved", value = tostring(#own + #other) }
  end
  local pending = bars.PendingSpells and bars.PendingSpells(ctx.spec)
  if pending and #pending > 0 then
    chips[#chips + 1] = { label = "Waiting on talents", value = tostring(#pending), tone = "accent" }
  end
  if name and changed and changed > 0 then
    chips[#chips + 1] = { label = "Unsaved changes", value = tostring(changed), tone = "warn" }
  end
  return chips
end

Declare{
  key = "barProfiles", title = "Bar profiles", command = "bars",
  icon = "INV_Misc_Book_09", group = "Action bars", section = true, position = "barProfiles",
  frames = { barProfiles = "Bar profile swap button" },
  frameWhen = function(db) return db.button == true end,
  description = "Saved action bar layouts you can swap between, per spec.",
  defaults = { enabled = true, button = false, direction = "auto", reportChat = false, wipeGuard = true },
  data = { bars = {} },
  prefs = { "enabled", "button", "direction", "reportChat", "wipeGuard" },
  watchProfiles = true,
  context = function()
    local bars = Bars()
    return { spec = bars and bars.ActiveSpec() }
  end,
  status = function(_, ctx)
    local bars = Bars()
    if not bars or not ctx.spec then return { "Can't tell which spec is active" } end
    local own, other = bars.Profiles(ctx.spec)
    local loaded
    for _, group in ipairs({ own, other }) do
      for _, entry in ipairs(group) do if entry.active then loaded = entry.name end end
    end
    local name, changed = bars.Updatable(ctx.spec)
    local lines = { loaded and (("%s loaded on %s"):format(loaded, bars.SpecName(ctx.spec)))
      or ("No profile loaded on " .. bars.SpecName(ctx.spec)) }
    if name and changed and changed > 0 then lines[#lines + 1] = ("%d change%s since the load"):format(changed, changed == 1 and "" or "s") end
    lines[#lines + 1] = ("%d profile%s saved"):format(#own + #other, #own + #other == 1 and "" or "s")
    return lines
  end,
  statusChips = function(_, ctx) return BarProfileChips(ctx, true) end,
  strip = function(_, ctx) return { chips = BarProfileChips(ctx, false) } end,
  layout = {
    split = 0.52,
    left = {
      { id = "sync", title = "Sync & Actions", kind = "gutter", tone = "violet" },
      { id = "swap", title = "Swap Button", kind = "gutter", tone = "sky", frames = true },
    },
    right = {
      {
        id = "lists",
        title = "Saved Profiles",
        kind = "card",
        tone = "violet",
        badge = function(_, ctx)
          local bars = Bars()
          if not (bars and ctx.spec) then return "Unavailable" end
          local own, other = bars.Profiles(ctx.spec)
          return ("%d saved"):format(#own + #other)
        end,
        headerAction = {
          label = "Manage all",
          tip = "Opens the searchable Bar Profiles Manager to copy, rename, delete profiles, or inspect pending talent spells.",
          run = function()
            if Helper.BarLayouts and Helper.BarLayouts.OpenManager then Helper.BarLayouts.OpenManager("all")
            elseif Helper.Managers and Helper.Managers.OpenBarProfiles then Helper.Managers.OpenBarProfiles("all") end
          end,
        },
      },
      {
        title = "Profiles & Talents",
        kind = "hub",
        tone = "violet",
        when = function(_, ctx)
          local bars = Bars()
          if not (bars and ctx.spec) then return false end
          local own, other = bars.Profiles(ctx.spec)
          local pending = bars.PendingSpells and bars.PendingSpells(ctx.spec)
          return (pending and #pending > 0) or (#own + #other > 5)
        end,
        jumpers = function(_, ctx)
          local bars = Bars()
          local own, other = bars and ctx.spec and bars.Profiles(ctx.spec) or {}, {}
          local total = #own + #other
          local pending = bars and ctx.spec and bars.PendingSpells and bars.PendingSpells(ctx.spec) or {}
          local openMgr = function(tab)
            if Helper.BarLayouts and Helper.BarLayouts.OpenManager then Helper.BarLayouts.OpenManager(tab)
            elseif Helper.Managers and Helper.Managers.OpenBarProfiles then Helper.Managers.OpenBarProfiles(tab) end
          end
          local list = {}
          if #pending > 0 then
            list[#list + 1] = {
              label = "Pending talent spells",
              badge = tostring(#pending),
              tone = "violet",
              tab = "pending",
              tip = "Spells saved in a profile that are waiting for you to train or re-pick their talent.",
              run = function() openMgr("pending") end,
            }
          end
          list[#list + 1] = {
            label = "Browse all profiles",
            badge = tostring(total),
            tone = total > 0 and "violet" or "dim",
            tab = "all",
            tip = "Opens the searchable, paginated Bar Profiles Manager.",
            run = function() openMgr("all") end,
          }
          return list
        end,
      },
    },
  },
  options = {
    { type = "toggle", label = "Auto-update current spec profile", card = "sync",
      hint = "Saves bar edits into the loaded profile automatically",
      tip = "Writes your bar changes into the profile loaded on this spec as you make them.",
      get = function() return Helper.BarLayouts and Helper.BarLayouts.AutoUpdate and Helper.BarLayouts.AutoUpdate() == true or false end,
      set = function(value) if Helper.BarLayouts and Helper.BarLayouts.AutoUpdate then Helper.BarLayouts.AutoUpdate(value) end end },
    { type = "toggle", key = "wipeGuard", label = "Auto-restore wiped bars", cmd = "guard", card = "sync",
      hint = "Puts back spells cleared by loading screens or spec bugs",
      tip = "Watches for action slots suddenly wiped by zoning, loading screens, or spec swaps and puts them back automatically out of combat without overwriting your edits." },
    { type = "toggle", key = "reportChat", label = "Report in chat", cmd = "chat", card = "sync",
      hint = "Logs profile loads, saves, renames, and undos",
      requires = MUTE_REQ, enabled = NotMuted,
      tip = "Says in chat when profiles are loaded, saved, updated, renamed, deleted, or undone." },
    { type = "action", label = "Save as new profile...", card = "sync", tip = "Saves your current bars under a new name.",
      when = function(_, ctx) return ctx.spec ~= nil end,
      run = function() local _, ui = Bars(); if ui and ui.AskSaveNew then ui.AskSaveNew() end end },
    { type = "action", name = "Update", label = "Update", card = "sync", tip = "Updates this profile with the action slots you changed.",
      when = function(_, ctx)
        if not ctx.spec then return false end
        local name, changed = Helper.BarLayouts.Updatable(ctx.spec)
        return name ~= nil and changed > 0
      end,
      labelFn = function(_, ctx)
        local name, changed = Helper.BarLayouts.Updatable(ctx.spec)
        return ('Update "%s" (%d change%s)'):format(name, changed, changed == 1 and "" or "s")
      end,
      run = function(_, _, ctx) Helper.BarLayouts.UpdateActive(ctx.spec, (Helper.BarLayouts.Updatable(ctx.spec))) end },
    { type = "action", name = "Undo last load", label = "Undo last load", card = "sync",
      tip = "Puts your bars back as they were before the last load on this spec, keeping slots you changed since. Kept until logout or UI reload.",
      when = function(_, ctx) return ctx.spec ~= nil and Helper.BarLayouts.HasUndo(ctx.spec) end,
      labelFn = function(_, ctx) return ("Undo last load (%s)"):format(Helper.BarLayouts.SpecName(ctx.spec)) end,
      run = function(_, _, ctx) Helper.BarLayouts.Undo(ctx.spec) end },
    { type = "custom", render = "profiles", card = "lists", label = "Saved profiles",
      tip = "Your bar profiles. Load, copy, rename or delete them here." },
    { type = "toggle", key = "button", label = "Swap button", cmd = "button", card = "swap",
      hint = "Blue book button to quick-swap bar profiles",
      tip = "The blue book button that switches bar profiles. Alt-drag it to move it." },
    Direction(nil, { card = "swap", requires = "Swap button", when = function(db) return db.button == true end }),
    Word("Reset swap button", "button reset", "Puts the blue book swap button back where it started.",
      { card = "swap", requires = "Swap button", when = function(db) return db.button == true end }),
  },
  tips = {
    ["Load profile"] = "Puts this profile's spells, items and macros on your bars.",
    ["Copy..."] = "Saves a duplicate of a profile under a new name.",
    ["Rename..."] = "Gives a saved profile a new name.",
    ["Delete..."] = "Deletes a saved profile, after asking.",
  },
  apply = function()
    if Helper.BarUI and Helper.BarUI.Refresh then Helper.BarUI.Refresh() end
  end,
}

Declare{
  key = "maxSpells", title = "Spell ranks", oldTitle = "Max spell ranks", command = "spells", aliases = { "maxspells" },
  icon = "INV_Misc_Book_03", group = "Action bars", section = true, perChar = true,
  description = "Keeps your bars on the highest rank of each spell, and places new spells.",
  rowTip = "Keeps your action bars on the highest rank of each spell you know, and places newly learned spells in empty slots.",
  defaults = { enabled = true, autoPlace = true, placeFormBars = true, reportChanges = false, keepLowerMulti = true, keepRanks = {} },
  prefs = { "enabled", "autoPlace", "placeFormBars", "reportChanges", "keepLowerMulti", "keepRanks" },
  noReset = { keepRanks = true },
  status = function(db)
    return { db.enabled and "Upgrading bar spells" or "Rank upgrades off",
      db.autoPlace and "Places new spells" or "New spells manual" }
  end,
  statusChips = function(db)
    local kept = Count(db.keepRanks)
    return {
      { label = "Rank upgrades", value = db.enabled and "Active" or "Off", tone = db.enabled and "accent" or "dim" },
      { label = "New spells", value = db.autoPlace and "Auto-place" or "Manual", tone = db.autoPlace and "accent" or "dim" },
      { label = "Kept ranks", value = tostring(kept), tone = kept > 0 and "accent" or nil },
    }
  end,
  strip = function(db)
    local kept = Count(db.keepRanks)
    return {
      chips = {
        { label = "Rank upgrades", value = db.enabled and "Active" or "Off", tone = db.enabled and "accent" or "dim" },
        { label = "New spells", value = db.autoPlace and "Auto-place" or "Manual", tone = db.autoPlace and "accent" or "dim" },
        { label = "Kept ranks", value = tostring(kept), tone = kept > 0 and "accent" or nil },
      },
    }
  end,
  layout = {
    split = 0.57,
    left = {
      { id = "upgrades", title = "Automatic Upgrades & Placement", kind = "gutter", tone = "violet" },
      { id = "chat", title = "Chat & Actions", kind = "gutter", tone = "sky" },
    },
    right = {
      {
        title = "Pinned Lower Ranks & Log",
        kind = "hub",
        tone = "violet",
        drop = "spell",
        jumpers = function(db)
          local kept = Count(db.keepRanks)
          local openMgr = function(tab)
            if Helper.MaxSpells and Helper.MaxSpells.OpenManager then Helper.MaxSpells.OpenManager(tab)
            elseif Helper.Managers and Helper.Managers.OpenSpellRanks then Helper.Managers.OpenSpellRanks(tab) end
          end
          return {
            {
              label = "Pinned lower ranks",
              badge = tostring(kept),
              tone = kept > 0 and "violet" or "dim",
              tab = "pinned",
              tip = "Specific downranked spells pinned so they never auto-upgrade on your bars.",
              run = function() openMgr("pinned") end,
            },
            {
              label = "Lower ranks on bars",
              badge = "Browse",
              tone = "sky",
              tab = "onbars",
              tip = "Inspect lower-rank spells currently placed on your action bars and pin any you want to keep.",
              run = function() openMgr("onbars") end,
            },
            {
              label = "All spellbook lower ranks",
              badge = "Browse",
              tone = "dim",
              tab = "all",
              tip = "Browse every downranked spell in your spellbook to pin before placing it.",
              run = function() openMgr("all") end,
            },
            {
              label = "Spell upgrade log",
              badge = "Log",
              tone = "emerald",
              tab = "spells",
              tip = "Inspect recent automatic rank upgrades and new spell placements.",
              run = function()
                if Helper.Managers and Helper.Managers.OpenDiagnostics then Helper.Managers.OpenDiagnostics("spells") end
              end,
            },
          }
        end,
      },
    },
  },
  options = {
    { type = "toggle", key = "autoPlace", label = "Place new spells", cmd = "place", card = "upgrades",
      hint = "Puts brand-new spells in empty bar slots",
      tip = "Puts spells new to this character in empty bar slots. Spells you had before, or that come back with a spec switch, stay off." },
    { type = "toggle", key = "placeFormBars", label = "Place form/stance spells on their own bar", cmd = "formbars", card = "upgrades",
      sub = true, requires = "Place new spells",
      enabled = function(db) return db.autoPlace == true end,
      tip = "Places newly learned Druid form spells, Warrior stance spells, and any other form-locked spells whose form pages Bar 1 onto their own form/stance bar." },
    { type = "toggle", key = "keepLowerMulti", label = "Keep lower ranks when higher rank is on bars", cmd = "multi", card = "upgrades",
      hint = "Only upgrades the highest rank when multiple ranks sit on bars",
      tip = "When the same spell appears on your bars at two or more different ranks, only the highest rank on your bars upgrades." },
    { type = "toggle", key = "reportChanges", label = "Report in chat", card = "chat",
      hint = "Prints each automatic rank upgrade or placement",
      requires = MUTE_REQ, enabled = NotMuted,
      tip = "Says in chat each time a bar slot is upgraded or a new spell is placed." },
    Word("Scan now", "scan", "Looks at your bars for lower spell ranks now.", { card = "chat" }),
  },
  apply = function(changed, db, command)
    if Helper.MaxSpells and Helper.MaxSpells.Apply then
      Helper.MaxSpells.Apply(changed)
    elseif command and changed.autoPlace then
      command(db.autoPlace and "place on" or "place off")
    end
  end,
}

Declare{
  key = "minimap", title = "Minimap button", command = "minimap",
  defaults = { enabled = true, locked = false, angle = 215 },
  prefs = { "enabled", "locked", "angle" },
  noReset = { angle = true },
  apply = function()
    if Helper.RefreshMinimapButton then Helper.RefreshMinimapButton() end
  end,
}

Declare{
  key = "general", title = "General settings", oldTitle = "General",
  icon = "INV_Misc_Gear_01", section = true,
  description = "Minimap button, moving frames, key bindings, chat reports and character copies.",
  defaults = { hints = {}, quietChat = false },
  prefs = { "quietChat" },
  status = function()
    local count = 0
    for _ in pairs(Helper.Frames and Helper.Frames.Movable() or {}) do count = count + 1 end
    return { ("%d movable frames"):format(count), "Key bindings under Options > Keybindings > BarVault" }
  end,
  statusChips = function()
    local count = 0
    for _ in pairs(Helper.Frames and Helper.Frames.Movable() or {}) do count = count + 1 end
    return { { label = "Movable frames", value = tostring(count), tone = "accent" } }
  end,
  layout = {
    split = 0.55,
    left = {
      { id = "controls", title = "Global Controls", kind = "gutter", tone = "violet" },
    },
    right = {
      {
        title = "Character Settings",
        kind = "hub",
        tone = "sky",
        intro = "Copy per-character Spell ranks settings from another character on this account, or clean up old characters.",
        jumpers = function()
          local list = Helper.Characters and Helper.Characters.List and Helper.Characters.List() or {}
          local total = #list
          local realmName = type(GetRealmName) == "function" and GetRealmName() or nil
          local sameRealm = 0
          if realmName then
            for _, entry in ipairs(list) do
              if entry.realm == realmName then sameRealm = sameRealm + 1 end
            end
          end
          local openMgr = function(tab)
            if Helper.Characters and Helper.Characters.OpenManager then Helper.Characters.OpenManager(tab)
            elseif Helper.Managers and Helper.Managers.OpenCharacters then Helper.Managers.OpenCharacters(tab) end
          end
          local out = {
            {
              label = "Copy or clean up characters",
              badge = tostring(total),
              tone = total > 0 and "sky" or "dim",
              tab = "all",
              tip = "Opens the searchable Characters Copy & Cleanup Manager.",
              run = function() openMgr("all") end,
            },
          }
          if sameRealm > 0 then
            out[#out + 1] = {
              label = "Same realm characters",
              badge = tostring(sameRealm),
              tone = "emerald",
              tab = "realm",
              tip = "Filter directly to other characters on your current realm.",
              run = function() openMgr("realm") end,
            }
          end
          return out
        end,
      },
      {
        kind = "tip",
        tipText = "Move frames outlines every BarVault frame so you can drag to move, scroll to resize, or right-click to reset. Alt-drag moves and Alt-scroll resizes anytime.",
      },
    },
  },
  options = {
    { type = "toggle", key = "enabled", feature = "minimap", label = "Show minimap button", card = "controls",
      hint = "Quick-access orb around your minimap (works with Minimap Fan)",
      tip = "Shows the BarVault minimap orb for one-click access to Settings and Bar profiles." },
    { type = "toggle", key = "locked", feature = "minimap", label = "Lock minimap button", card = "controls",
      sub = true, requires = "Show minimap button",
      when = function() return Helper.db and Helper.db.minimap and Helper.db.minimap.enabled == true end,
      tip = "Stops the minimap button from being dragged around the minimap." },
    { type = "toggle", key = "quietChat", label = "Mute routine chat reports", card = "controls", caution = true,
      hint = "Silences routine summaries at once",
      tip = "Silences automatic chat summaries from BarVault. Slash command replies and warnings still print." },
    { type = "action", label = "Move frames", card = "controls",
      tip = "Outlines every BarVault frame so you can drag to move, scroll to resize, or right-click to reset.",
      run = function()
        if Helper.OpenMoveFrames then Helper.OpenMoveFrames() elseif Helper.commands.unlock then Helper.commands.unlock() end
      end },
    { type = "action", label = "Key bindings", card = "controls",
      tip = "Opens the game's key bindings, where BarVault's are under BarVault.",
      run = function() if Helper.OpenKeyBindings then Helper.OpenKeyBindings() end end },
    { type = "action", label = "Reset positions", card = "controls", danger = true,
      tip = "Resets every BarVault frame back to its default position and scale.",
      run = function() Helper.ResetPositions() end },
  },
}
