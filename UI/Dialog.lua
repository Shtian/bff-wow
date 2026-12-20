local _, ns = ...
local Skin = ns.Skin
local Dialog = {}
ns.Dialog = Dialog

local frame, active, crewId
local pending = {}
local WIDTH, INSET = 366, 14

local function updateName(box)
  frame.accept:SetEnabled(box:GetText():find("%S") ~= nil)
end

local function choose(alternate)
  local action = alternate and active.onAlt or active.onAccept
  local value
  if active.edit and not alternate then
    value = frame.edit:GetText():match("^%s*(.-)%s*$")
    if value == "" then return end
  end
  frame:Hide()
  action(value)
end

local function accept() choose(false) end

local function nextPrompt()
  if not active and #pending > 0 then Dialog.show(table.remove(pending, 1)) end
end

local function currentCrewId()
  local current = ns.core:crews().current
  return current and current.id
end

local function keyboard(f, event)
  if event == "PLAYER_REGEN_DISABLED" then
    f:SetPropagateKeyboardInput(true)
    f:EnableKeyboard(false)
  elseif not InCombatLockdown() then
    f:SetPropagateKeyboardInput(true)
    f:EnableKeyboard(f:IsShown())
  end
end

local function build()
  local f = Skin.window("BFFDialog", WIDTH, "")
  f:SetFrameStrata("FULLSCREEN_DIALOG")
  f:SetPoint("CENTER")
  f:RegisterEvent("PLAYER_REGEN_DISABLED")
  f:RegisterEvent("PLAYER_REGEN_ENABLED")
  f:SetScript("OnEvent", keyboard)
  f:SetScript("OnShow", keyboard)
  f:SetScript("OnKeyDown", function(self, key)
    if InCombatLockdown() then return end
    self:SetPropagateKeyboardInput(key ~= "ESCAPE")
    if key == "ESCAPE" then self:Hide() end
  end)
  f.body = Skin.label(f, "text", Skin.TEXT)
  f.body:SetPoint("TOPLEFT", INSET, -Skin.HEADER_HEIGHT - INSET)
  f.body:SetWidth(WIDTH - 2 * INSET)
  f.body:SetJustifyH("LEFT")
  f.edit = Skin.editBox(f, WIDTH - 2 * INSET)
  f.edit:SetPoint("BOTTOMLEFT", INSET, INSET * 2 + 24)
  f.edit:SetMaxLetters(ns.Core.MAX_CREW_LABEL)
  f.edit:SetScript("OnTextChanged", updateName)
  f.edit:SetScript("OnEnterPressed", accept)
  f.edit:SetScript("OnEscapePressed", function() f:Hide() end)
  f.cancel = Skin.button(f, CANCEL, function() f:Hide() end)
  f.cancel:SetPoint("BOTTOMLEFT", INSET, INSET)
  f.accept = Skin.button(f, "", accept)
  f.accept:SetPoint("BOTTOMRIGHT", -INSET, INSET)
  f.alt = Skin.button(f, "", function() choose(true) end)
  f.alt:SetPoint("RIGHT", f.accept, "LEFT", -8, 0)
  f:SetScript("OnHide", function()
    f.edit:ClearFocus()
    active = nil
    if #pending > 0 then C_Timer.After(0, nextPrompt) end
  end)
  return f
end

function Dialog.show(prompt)
  if active and prompt.queue then
    pending[#pending + 1] = prompt
    return
  end
  if active and active.queue then table.insert(pending, 1, active) end
  crewId = currentCrewId()
  frame = frame or build()
  active = prompt
  frame.title:SetText(prompt.title)
  frame.body:SetText(prompt.text)
  frame:SetHeight(Skin.HEADER_HEIGHT + INSET * 3 + frame.body:GetStringHeight() + 24 + (prompt.edit and 38 or 0))
  frame.cancel:SetText(prompt.cancel or CANCEL)
  frame.accept:SetText(prompt.accept)
  frame.accept:SetPrimary(prompt.primary)
  frame.accept:Enable()
  frame.alt:SetShown(prompt.alt ~= nil)
  frame.alt:SetText(prompt.alt or "")
  frame.edit:SetShown(prompt.edit ~= nil)
  frame:Show()
  frame:Raise()
  if prompt.edit then
    frame.edit:SetText(prompt.edit)
    updateName(frame.edit)
    frame.edit:SetFocus()
    frame.edit:HighlightText()
  end
end

function Dialog.crewChanged()
  if not active and #pending == 0 then return end
  if crewId == currentCrewId() then return end
  pending = {}
  if frame then frame:Hide() end
end
