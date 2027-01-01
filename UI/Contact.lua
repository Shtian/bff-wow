local _, ns = ...

local Contact = {}
ns.Contact = Contact

local WIDTH = 380
local INSET = 14
local INTRO = "Found a bug, or have a question or an idea? Open an issue on GitHub, "
  .. "or leave a comment on CurseForge. Click a link and press Ctrl+C to copy it. "
  .. "For a bug, also paste in the bug report: Report a bug shows it, ready to copy."

local LINKS = {
  { label = "GitHub issues", url = "https://github.com/Shtian/bff-wow/issues" },
  { label = "CurseForge", url = "https://www.curseforge.com/wow/addons/bff-best-friends-in-forever" },
}

local frame

local function create()
  local Skin = ns.Skin
  frame = Skin.window("BFFContact", WIDTH, "Get in touch")
  frame:SetPoint("CENTER")

  local intro = Skin.label(frame, "small", Skin.MUTED)
  intro:SetPoint("TOPLEFT", INSET, -Skin.HEADER_HEIGHT - INSET)
  intro:SetWidth(WIDTH - 2 * INSET)
  intro:SetJustifyH("LEFT")
  intro:SetWordWrap(true)
  intro:SetText(INTRO)

  local above, gap = intro, 12
  for _, link in ipairs(LINKS) do
    local label = Skin.label(frame, "small", Skin.MUTED)
    label:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -gap)
    label:SetText(link.label)
    local box = Skin.linkBox(frame, WIDTH - 2 * INSET, link.url)
    box:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -4)
    above, gap = box, 10
  end
  frame.lastBox = above

  local close = Skin.button(frame, CLOSE, function() frame:Hide() end, true)
  close:SetPoint("BOTTOMRIGHT", -INSET, INSET)
  local report = Skin.button(frame, "Report a bug", function()
    frame:Hide()
    ns.Report.show()
  end)
  report:SetWidth(110)
  report:SetPoint("RIGHT", close, "LEFT", -8, 0)
end

function Contact.show()
  if not frame then create() end
  frame:SetHeight(1)
  frame:Show()
  local linksBottom = frame:GetTop() - frame.lastBox:GetBottom()
  frame:SetHeight(math.ceil(linksBottom) + 18 + 24 + INSET)
end
