local _, ns = ...

local Skin, Traffic = ns.Skin, ns.Traffic
local SENT = { 0.29, 0.87, 0.78 }
local STEP, HEIGHT = 14, 98
local WIDTH = STEP * Traffic.BARS + 32
local frame, meter, source
ns.TrafficWindow = {}

local function bytes(n)
  if n >= 1048576 then return ("%.2f MiB"):format(n / 1048576) end
  if n >= 1024 then return ("%.1f KiB"):format(n / 1024) end
  return n .. " B"
end

local function label(font, color, x, y, text)
  local line = Skin.label(frame, font, color)
  line:SetPoint("TOPLEFT", x, -y)
  if text then line:SetText(text) end
  return line
end

local function bar(x, color)
  local texture = frame:CreateTexture(nil, "ARTWORK")
  texture:SetColorTexture(unpack(color))
  texture:SetWidth(5)
  texture:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", x, -222)
  return texture
end

local function scale(texture, value, peak)
  texture:SetShown(value > 0)
  if value > 0 then texture:SetHeight(math.max(1, HEIGHT * value / peak)) end
end

local function refresh()
  local state = source.state()
  local status = "Live"
  if not state.up then
    status = "Paused · " .. (state.reason or "offline")
  elseif state.peers == 0 then
    status = "No friends online"
  end
  if state.simulated then
    status = state.up and ("Simulation · %d online"):format(state.peers) or "Simulation paused"
  end
  frame.headerRight:SetText(status)
  local bins, peak = meter:history(GetTime())
  for i, bin in ipairs(bins) do
    scale(frame.bars[i].full, bin.full, peak)
    scale(frame.bars[i].sent, bin.sent, peak)
  end
  frame.peak:SetText("Peak  " .. bytes(peak))
  frame.full:SetText(bytes(meter.full))
  frame.sent:SetText(bytes(meter.sent))
  frame.fullCount:SetText(meter.fullChunks == 1 and "1 whisper" or meter.fullChunks .. " whispers")
  frame.sentCount:SetText(meter.chunks == 1 and "1 whisper" or meter.chunks .. " whispers")
  frame.ratio:SetText(meter.sent > 0 and ("%.1fx"):format(meter.full / meter.sent) or "-")
  frame.compact:SetText(meter.compact .. " compact")
  local last = meter.last
  if last then
    frame.detail:SetText(("Last compact   %s to %s    %d B to %d B"):format(last.kind, last.name, last.full, last.sent))
  elseif meter.chunks > 0 then
    frame.detail:SetText("Full whispers only so far. Compact updates need a BFF 3 friend.")
  else
    frame.detail:SetText("Waiting for outgoing sync. Try moving with a Crew friend online.")
  end
end

local function reset()
  meter = Traffic.new()
  source.setTraffic(function(name, chunk, fullSize)
    meter:record(GetTime(), name, chunk, fullSize)
  end)
  refresh()
end

local function build()
  frame = Skin.window("BFFTraffic", WIDTH, "BFF  /  Outgoing sync")
  frame:SetHeight(290)
  frame:SetPoint("CENTER")
  label("text", Skin.GOLD, 16, 41, "Full estimate (v2)")
  label("text", SENT, 164, 41, "Actually sent")
  label("text", Skin.TEXT, 312, 41, "Full / sent")
  frame.full = label("figure", Skin.GOLD, 16, 58)
  frame.sent = label("figure", SENT, 164, 58)
  frame.ratio = label("figure", Skin.TEXT, 312, 58)
  frame.fullCount = label("small", Skin.MUTED, 16, 80)
  frame.sentCount = label("small", Skin.MUTED, 164, 80)
  frame.compact = label("small", Skin.MUTED, 312, 80)
  label("small", Skin.MUTED, 16, 104, ("Totals since reset  ·  Framed bytes per %d s below"):format(Traffic.INTERVAL))
  frame.peak = label("small", Skin.MUTED, 312, 104)
  for i = 0, 2 do
    local rule = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
    rule:SetColorTexture(unpack(Skin.RULE))
    rule:SetPoint("TOPLEFT", 16, -222 + i * HEIGHT / 2)
    rule:SetSize(WIDTH - 32, 1)
  end
  frame.bars = {}
  for i = 1, Traffic.BARS do
    local x = 17 + (i - 1) * STEP
    frame.bars[i] = { full = bar(x, Skin.GOLD), sent = bar(x + 6, SENT) }
  end
  label("small", Skin.MUTED, 16, 228, "2 min ago")
  label("small", Skin.MUTED, WIDTH - 41, 228, "Now")
  frame.detail = label("small", Skin.TEXT, 16, 258)
  frame.detail:SetWidth(WIDTH - 110)
  local button = Skin.button(frame, "Reset", reset)
  button:SetWidth(66)
  button:SetPoint("BOTTOMRIGHT", -16, 12)
  frame:SetScript("OnShow", reset)
  frame:SetScript("OnHide", function()
    source.setTraffic(nil)
    meter = nil
  end)
  local elapsed = 0
  frame:SetScript("OnUpdate", function(_, delta)
    elapsed = elapsed + delta
    if elapsed < 1 then return end
    elapsed = 0
    refresh()
  end)
end

function ns.TrafficWindow.toggle(link)
  if not frame then build() end
  if frame:IsShown() then return frame:Hide() end
  source = link
  frame:Show()
end
