-- Lightweight, combat-safe draggable minimap orb for BarVault (MinimapFan-compatible).

local _, Helper = ...
local W = Helper.Widgets

local button
local dragging = false
local dragEdit

local function isSquareMinimap()
  if type(GetMinimapShape) ~= "function" then return false end
  local ok, shape = pcall(GetMinimapShape)
  return ok and type(shape) == "string" and shape:upper():find("SQUARE", 1, true) ~= nil
end

local function placeButton()
  if not button or not Minimap then return end
  local db = Helper.db and Helper.db.minimap
  local angle = tonumber(db and db.angle) or 215
  local rad = math.rad(angle)
  local w = (Minimap.GetWidth and Minimap:GetWidth()) or 140
  local h = (Minimap.GetHeight and Minimap:GetHeight()) or 140
  local rx = w * 0.5 + 8
  local ry = h * 0.5 + 8
  local cosA, sinA = math.cos(rad), math.sin(rad)
  local x, y
  if isSquareMinimap() then
    local scale = math.max(math.abs(cosA), math.abs(sinA))
    if scale > 0 then
      x, y = (cosA / scale) * rx, (sinA / scale) * ry
    else
      x, y = rx, 0
    end
  else
    x, y = cosA * rx, sinA * ry
  end
  button:ClearAllPoints()
  button:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

local function updateDrag()
  if not dragging or not Minimap or type(GetCursorPosition) ~= "function" then return end
  local cx, cy = GetCursorPosition()
  local scale = Minimap.GetEffectiveScale and Minimap:GetEffectiveScale() or 1
  local mx, my = Minimap:GetCenter()
  if not (cx and cy and mx and my and scale and scale > 0) then return end
  local angle = math.deg(math.atan2(cy / scale - my, cx / scale - mx)) % 360
  if Helper.db and Helper.db.minimap then
    Helper.db.minimap.angle = angle
  end
  placeButton()
end

local function stopDrag()
  if not dragging then return end
  dragging = false
  if button then button:SetScript("OnUpdate", nil) end
  if dragEdit and Helper.Store and Helper.Store.Finish then
    Helper.Store.Finish(dragEdit)
  end
  dragEdit = nil
end

local function buildButton()
  if button or not Minimap then return end
  local frameName = ((Helper.APP and Helper.APP.framePrefix) or "BarVault") .. "MinimapButton"
  button = CreateFrame("Button", frameName, Minimap)
  button:SetSize(32, 32)
  button:SetFrameStrata("MEDIUM")
  button:SetFrameLevel(8)
  button:SetMovable(true)
  button:EnableMouse(true)
  button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  button:RegisterForDrag("LeftButton")

  local bg = button:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  bg:SetTexture(W.MEDIA .. "circle.png")
  W.SetColor(bg, 0.06, 0.065, 0.09, 0.96)

  local icon = button:CreateTexture(nil, "ARTWORK")
  icon:SetSize(22, 22)
  icon:SetPoint("CENTER")
  icon:SetTexture(W.MEDIA .. ((Helper.APP and Helper.APP.icon) or "icon_barvault.png"))
  if button.CreateMaskTexture and icon.AddMaskTexture then
    local mask = button:CreateMaskTexture()
    mask:SetAllPoints(icon)
    mask:SetTexture(W.MEDIA .. "mask_icon.png")
    icon:AddMaskTexture(mask)
  end

  local ring = button:CreateTexture(nil, "OVERLAY")
  ring:SetAllPoints()
  ring:SetTexture(W.MEDIA .. "circle_ring.png")
  W.SetColor(ring, 0.65, 0.55, 0.98, 0.85)

  button:SetScript("OnEnter", function(self)
    W.SetColor(ring, 0.82, 0.76, 1.0, 1)
    if GameTooltip then
      GameTooltip:SetOwner(self, "ANCHOR_LEFT")
      GameTooltip:SetText("BarVault", 1, 1, 1)
      GameTooltip:AddLine("Left-click: Open Settings", 0.86, 0.90, 0.96)
      GameTooltip:AddLine("Right-click: Manage bar profiles", 0.86, 0.90, 0.96)
      GameTooltip:AddLine("Shift-click: Move frames", 0.86, 0.90, 0.96)
      GameTooltip:AddLine("Drag: Move around minimap", 0.62, 0.66, 0.74)
      GameTooltip:Show()
    end
  end)

  button:SetScript("OnLeave", function()
    W.SetColor(ring, 0.65, 0.55, 0.98, 0.85)
    if GameTooltip then GameTooltip:Hide() end
  end)

  button:SetScript("OnDragStart", function()
    local db = Helper.db and Helper.db.minimap
    if db and db.locked then return end
    dragging = true
    if Helper.Store and Helper.Store.Begin then
      dragEdit = Helper.Store.Begin("minimap", "Move minimap button")
    end
    button:SetScript("OnUpdate", updateDrag)
  end)

  button:SetScript("OnDragStop", stopDrag)
  button:SetScript("OnHide", stopDrag)

  button:SetScript("OnClick", function(_, mouseButton)
    if type(IsShiftKeyDown) == "function" and IsShiftKeyDown() then
      if Helper.commands and Helper.commands.unlock then Helper.commands.unlock() end
      return
    end
    if mouseButton == "RightButton" then
      if Helper.Managers and Helper.Managers.OpenBarProfiles then
        Helper.Managers.OpenBarProfiles("all")
      elseif Helper.OpenSettings then
        Helper.OpenSettings("barProfiles")
      end
      return
    end
    if Helper.OpenSettings then Helper.OpenSettings("barProfiles") end
  end)
end

function Helper.RefreshMinimapButton()
  local db = Helper.db and Helper.db.minimap
  if not db then return end
  if db.enabled == false then
    if button then
      stopDrag()
      button:Hide()
    end
    return
  end
  buildButton()
  if button then
    placeButton()
    button:Show()
  end
end

Helper.Feature(function()
  Helper.RefreshMinimapButton()
  Helper.commands.minimap = function(rest)
    local db = Helper.db and Helper.db.minimap
    if not db then return end
    local word = (rest or ""):lower():match("^%s*(%S*)")
    if word == "on" then db.enabled = true
    elseif word == "off" then db.enabled = false
    elseif word == "lock" then db.locked = not db.locked
    elseif word == "reset" then db.angle = 215
    else db.enabled = not db.enabled end
    Helper.RefreshMinimapButton()
    Helper.Print("Minimap button: " .. (db.enabled and "shown" or "hidden") .. (db.locked and " (locked)" or "") .. ".")
  end
  Helper.help[#Helper.help + 1] = "/bv minimap [on|off|lock|reset] - show, hide, lock, or reset the minimap button"
end)
