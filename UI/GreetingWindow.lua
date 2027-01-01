local _, ns = ...

local GreetingWindow = {}
ns.GreetingWindow = GreetingWindow

local Skin = ns.Skin

local WIDTH = 482
local INSET = 18
local PICTURE_HEIGHT = ns.Greeting.SCENE.height
local GAPS = { heading = 14, text = 8, invite = 10, link = 10, button = 14, bottom = 14 }

local frame

local function line(font, color, above, gap, indent)
  local label = Skin.label(frame, font, color)
  label:SetWidth(WIDTH - 2 * INSET)
  label:SetWordWrap(true)
  label:SetPoint("TOPLEFT", above, "BOTTOMLEFT", indent or 0, -gap)
  return label
end

local function create(greeting)
  frame = Skin.window("BFFGreeting", WIDTH, greeting.window)
  frame:SetPoint("CENTER", 0, 48)
  frame.scene = ns.GatheringScene.new(frame)
  frame.scene:SetPoint("TOPLEFT", 1, -Skin.HEADER_HEIGHT)
  frame.heading = line("story", Skin.WARM, frame.scene, GAPS.heading, INSET - 1)
  frame.text = line("text", Skin.TEXT, frame.heading, GAPS.text)
  frame.invite = line("text", Skin.TEXT, frame.text, GAPS.invite)
  frame.link = Skin.linkBox(frame, WIDTH - 2 * INSET, greeting.url)
  frame.link:SetPoint("TOPLEFT", frame.invite, "BOTTOMLEFT", 0, -GAPS.link)
  frame.done = Skin.button(frame, "", function() frame:Hide() end, true)
  frame.done:SetPoint("BOTTOMRIGHT", -INSET, GAPS.bottom)
  -- WoW: with the whole UI hidden, OnShow waits until it is back.
  frame:SetScript("OnShow", function() frame.onShown() end)
  frame:SetScript("OnHide", function()
    -- WoW: hiding the whole UI runs OnHide too, and the frame still says it's shown.
    if frame:IsShown() then return end
    -- WoW: Escape goes on to close any window in UISpecialFrames that opens while it closes this one.
    C_Timer.After(0, frame.onClosed)
  end)
end

local function fit()
  local tall = Skin.HEADER_HEIGHT + PICTURE_HEIGHT + frame.link:GetHeight() + frame.done:GetHeight()
  for _, gap in pairs(GAPS) do tall = tall + gap end
  for _, label in ipairs({ frame.heading, frame.text, frame.invite }) do
    tall = tall + label:GetStringHeight()
  end
  frame:SetHeight(tall)
  frame:SetScale(math.min(1, (UIParent:GetHeight() - 24) / tall))
end

function GreetingWindow.show(greeting, onShown, onClosed)
  if not frame then create(greeting) end
  frame.onShown, frame.onClosed = onShown, onClosed
  frame:SetScale(1)
  frame.scene:Draw(greeting.place, greeting.members)
  frame.heading:SetText(greeting.title)
  frame.text:SetText(greeting.text)
  frame.invite:SetText(greeting.invite)
  frame.done:SetFittedText(greeting.button)
  fit()
  frame:Show()
end
