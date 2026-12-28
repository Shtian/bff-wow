return function(ns, kit)
  local Skin = ns.Skin
  local TEXT, MUTED, DIM, WARM, GOLD = Skin.TEXT, Skin.MUTED, Skin.DIM, Skin.WARM, Skin.GOLD
  local LINK = "https://bffcamp.com/crews#BFF1:7V1bc9s4sv4rKD2dU2XHN8lxHmYrvsQeOx5rLNmZndrZFEhCEmISYADSspKa_366AZCiJMqWZMeb2fE8jC2BQKPR9--"
  local WARNING = "Keep this link to yourself. Your Crew code is in it."
  local FIRE = "Opening it lights your Crew's fire on the site's world map, without names."
  local DIARY_OFF = "Keep a Diary is off, so new days aren't written down."

  local function para(parent, font, color, text, width, justify)
    local label = Skin.label(parent, font, color)
    label:SetJustifyH(justify or "LEFT")
    label:SetWordWrap(true)
    label:SetWidth(width)
    label:SetSpacing(2)
    label:SetText(text)
    return label
  end

  local function linkBox(parent, width, state)
    local box = Skin.editBox(parent, width)
    box:SetFontObject(Skin.fonts.small)
    box:SetText(kit.link or LINK)
    local wash = box:CreateTexture(nil, "ARTWORK")
    wash:SetColorTexture(WARM[1], WARM[2], WARM[3], state == "copied" and 0.08 or 0.2)
    wash:SetPoint("TOPLEFT", 6, -4)
    wash:SetPoint("BOTTOMRIGHT", -6, 4)
    kit.box = box
    if kit.live then wash:Hide() end
    return box
  end

  local function hint(parent, state, width, justify)
    if state == "copied" then
      return para(parent, "text", Skin.ONLINE, "Copied. Now paste it into your browser.", width, justify)
    end
    return para(parent, "text", TEXT, "Press Ctrl+C, then paste it into your browser.", width, justify)
  end

  local function turnOn(parent)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(300, 20)
    local button = Skin.button(row, "Keep a Diary", function() if kit.keepDiary then kit.keepDiary() end end)
    button:SetSize(92, 20)
    button.label:SetFontObject(Skin.fonts.small)
    button:SetPoint("LEFT")
    row.button = button
    return row
  end

  local function heightOf(item) return item.GetStringHeight and item:GetStringHeight() or item:GetHeight() end

  local function stack(parent, x, y, items)
    for _, item in ipairs(items) do
      y = y - (item.gap or 0)
      item[1]:ClearAllPoints()
      item[1]:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
      y = y - heightOf(item[1])
    end
    return y
  end

  local function pixels(parent, rows, colors, unit)
    local art = CreateFrame("Frame", nil, parent)
    art:SetSize(#rows[1] * unit, #rows * unit)
    for r, row in ipairs(rows) do
      local c = 1
      while c <= #row do
        local key, from = row:sub(c, c), c
        while row:sub(c + 1, c + 1) == key do c = c + 1 end
        if colors[key] then
          local bit = art:CreateTexture(nil, "OVERLAY")
          bit:SetColorTexture(unpack(colors[key]))
          bit:SetPoint("TOPLEFT", (from - 1) * unit, -(r - 1) * unit)
          bit:SetSize((c - from + 1) * unit, unit)
        end
        c = c + 1
      end
    end
    return art
  end

  local BOOK = {
    "..ppppp...ppppp..",
    ".pppppppsppppppp.",
    ".piiiippspiigipp.",
    ".pppppppsppggppp.",
    ".piiipppspiigiip.",
    ".pppppppsppppppp.",
    ".wwwwwwwswwwwwww.",
    ".bbbbbbbbbbbbbbb.",
  }
  local BOOK_COLORS = {
    w = { 0.84, 0.72, 0.5 }, p = { 1, 0.95, 0.82 }, i = { 0.66, 0.5, 0.33 }, g = { 0.94, 0.55, 0.11 },
    s = { 0.72, 0.55, 0.36 }, b = { 0.5, 0.31, 0.18 },
  }
  local PLAY = { "gg.......", "gggg.....", "gggggg...", "gggggggg.", "ggggggggg", "gggggggg.", "gggggg...", "gggg.....", "gg......." }
  local PLAY_COLORS = { g = GOLD }
  local QUILL = {
    ".........ww", ".......wwwl", "......wwwl.", ".....wwwl..", "....wwwl...", "....wwl....", "...www.....", "..b........", ".b.........",
    "iiiiiiii...",
  }
  local QUILL_COLORS = { w = { 1, 0.95, 0.82 }, l = { 0.72, 0.62, 0.48 }, b = { 0.6, 0.42, 0.26 }, i = { 0.45, 0.6, 0.86 } }
  local FLAME = { "....r.....", "...rr..r..", "..rror.r..", "..roorrr..", ".rrooorrr.", ".rooyoorr.", ".royyyoor.", ".rooyyoor.", "..rooooR..", ".bbbbbbbb." }
  local FLAME_COLORS = { r = { 0.79, 0.28, 0.11 }, R = { 0.79, 0.28, 0.11 }, o = { 0.94, 0.63, 0.11 }, y = { 1, 0.91, 0.63 }, b = { 0.42, 0.26, 0.16 } }
  local CHEST = { ".ddddddddddd.", "dllllgggllld.", "dbbbbgggbbbd.", "ggggggkggggg.", "dllllgkgllld.", "dbbbbgggbbbd.", "dbbbbbbbbbbd.", "dddddddddddd." }
  local CHEST_COLORS = { d = { 0.3, 0.17, 0.1 }, l = { 0.62, 0.37, 0.2 }, b = { 0.48, 0.27, 0.15 }, g = { 0.88, 0.65, 0.24 }, k = { 0.13, 0.08, 0.06 } }

  local ART = "Interface\\AddOns\\BFF\\Media\\"
  local function picture(parent, name, width, height, unit, crop)
    local art = CreateFrame("Frame", nil, parent)
    local left, top, w, h = 0, 0, width, height
    if crop then left, top, w, h = unpack(crop) end
    art:SetSize(w * unit, h * unit)
    art.texture = art:CreateTexture(nil, "ARTWORK")
    art.texture:SetTexture(ART .. name, "CLAMP", "CLAMP", "NEAREST")
    art.texture:SetTexCoord(left / width, (left + w) / width, top / height, (top + h) / height)
    art.texture:SetAllPoints()
    return art
  end

  local TURN = math.rad(0.41)
  local HOME = { x = 276, y = 175 }
  local function onGlobe(zone, middleX, middleY, radius)
    local lon, lat = (zone.x - 199.5) * TURN, (127.5 - zone.y) * TURN
    return middleX + math.cos(lat) * math.sin(lon) * radius, middleY - math.sin(lat) * radius
  end
  local function lightFire(art, middleX, middleY, radius, unit)
    local x, y = onGlobe(HOME, middleX, middleY, radius)
    local Sheet = ns.CampSheet
    local spot = Sheet.sprites.fire1
    local above = CreateFrame("Frame", nil, art)
    above:SetAllPoints()
    for _, reach in ipairs({ 13, 9, 5 }) do
      for row = -reach, reach - 1 do
        local half = math.floor(math.sqrt(reach * reach - (row + 0.5) ^ 2) + 0.5)
        local light = above:CreateTexture(nil, "ARTWORK")
        light:SetColorTexture(1, 0.5, 0.1, 0.16)
        light:SetSize(half * 2 * unit, unit)
        light:SetPoint("TOPLEFT", (math.floor(x) - half) * unit, -(math.floor(y) + row) * unit)
      end
    end
    local fire = above:CreateTexture(nil, "OVERLAY")
    fire:SetTexture(Sheet.file, "CLAMP", "CLAMP", "NEAREST")
    fire:SetTexCoord(spot[1] / Sheet.width, (spot[1] + spot[3]) / Sheet.width, spot[2] / Sheet.height, (spot[2] + spot[4]) / Sheet.height)
    fire:SetSize(spot[3] * unit, spot[4] * unit)
    fire:SetPoint("BOTTOM", art, "TOPLEFT", x * unit, -(y + 3) * unit)
    return above
  end

  local SPIN = { name = "StoryGlobeSpin", side = 1024, cell = 146, across = 7, frames = 48, takes = 2.4, lights = 0.5 }
  local function showFrame(art, frame)
    local left, top = (frame % SPIN.across) * SPIN.cell, math.floor(frame / SPIN.across) * SPIN.cell
    art.texture:SetTexCoord(left / SPIN.side, (left + SPIN.cell) / SPIN.side, top / SPIN.side, (top + SPIN.cell) / SPIN.side)
  end
  local POOL = { x = 62, y = 59, side = 28, across = 5, frames = 24, takes = 4.5, corner = 6 * SPIN.cell }
  local function whirl(art, unit)
    local pool = art:CreateTexture(nil, "ARTWORK", nil, 1)
    pool:SetTexture(ART .. SPIN.name, "CLAMP", "CLAMP", "NEAREST")
    pool:SetPoint("TOPLEFT", POOL.x * unit, -POOL.y * unit)
    pool:SetSize(POOL.side * unit, POOL.side * unit)
    pool:Hide()
    local passed, shown = 0, nil
    return function(elapsed)
      passed = (passed + elapsed) % POOL.takes
      local frame = math.floor(passed / POOL.takes * POOL.frames)
      if frame == shown then return end
      shown = frame
      local left, top = POOL.corner + (frame % POOL.across) * POOL.side, POOL.corner + math.floor(frame / POOL.across) * POOL.side
      pool:SetTexCoord(left / SPIN.side, (left + POOL.side) / SPIN.side, top / SPIN.side, (top + POOL.side) / SPIN.side)
      pool:Show()
    end
  end
  local function comeAlive(art, fire, turnPool, spins)
    if not spins then
      art:SetScript("OnUpdate", function(_, elapsed) turnPool(elapsed) end)
      return
    end
    local passed, shown = 0, 0
    showFrame(art, 0)
    fire:SetAlpha(0)
    art:SetScript("OnUpdate", function(_, elapsed)
      passed = passed + elapsed
      local frame = math.min(SPIN.frames - 1, math.floor(passed / SPIN.takes * SPIN.frames))
      if frame ~= shown then
        shown = frame
        showFrame(art, frame)
      end
      if passed >= SPIN.takes then turnPool(elapsed) end
      fire:SetAlpha(math.max(0, math.min(1, (passed - SPIN.takes) / SPIN.lights)))
    end)
  end

  local function footer(frame, page, state)
    local width = page.width - 24
    local foot = CreateFrame("Frame", nil, frame)
    foot:SetPoint("BOTTOMLEFT")
    foot:SetPoint("BOTTOMRIGHT")
    Skin.edge(foot, "TOP", Skin.LINE)
    local items = {}
    if state == "off" then
      local row = turnOn(foot)
      row:SetWidth(width)
      row.button:ClearAllPoints()
      row.button:SetPoint("RIGHT")
      para(row, "small", WARM, DIARY_OFF, width - 104):SetPoint("LEFT")
      items[1] = { row }
    end
    kit.hint = hint(foot, state, width)
    items[#items + 1] = { kit.hint, gap = state == "off" and 6 or 0 }
    items[#items + 1] = { linkBox(foot, width, state), gap = 6 }
    items[#items + 1] = { para(foot, "small", MUTED, WARNING .. " " .. FIRE, width), gap = 7 }
    local tall = 10 - stack(foot, 12, -10, items)
    foot:SetHeight(tall)
    return page.height - tall
  end

  local WORDS = {
    title = "18 days together", facts = "14 zones, 6 dungeon clears and 5 friends",
    perks = {
      { FLAME, FLAME_COLORS, "Light your Crew's fire", "It burns among other Crews' on the globe. Visit theirs, and leave a log to say hello.", "Visit other Crews' too, and leave a log." },
      { PLAY, PLAY_COLORS, "Play the story", "Watch it unfold on a map, day by day.", "Day by day, on a map." },
      { QUILL, QUILL_COLORS, "Add memories", "Log in to write about the best evenings together.", "Log in to write them down." },
      { CHEST, CHEST_COLORS, "Keep a backup", "Log in to save one. You can import it in Settings.", "Log in to save one." },
    },
  }
  local pitch
  function pitch(parent, words, x, room, width, isShort)
    local tight = isShort or room < 270
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetAllPoints()
    local items = {
      { para(frame, "story", GOLD, kit.title or words.title, width) },
      { para(frame, "text", TEXT, kit.facts or words.facts, width), gap = 3 },
      { para(frame, "text", TEXT, "On |cffffd14abffcamp.com|r you can", width), gap = tight and 8 or 14 },
    }
    for i, perk in ipairs(words.perks) do
      local row = CreateFrame("Frame", nil, frame)
      pixels(row, perk[1], perk[2], 1.6):SetPoint("TOPLEFT", 0, -1)
      local name = para(row, "body", WARM, perk[3], width - 32)
      name:SetPoint("TOPLEFT", 32, 0)
      local text = para(row, "text", MUTED, (isShort or width < 280) and perk[5] or perk[4], width - 32)
      text:SetPoint("TOPLEFT", 32, -name:GetStringHeight() - 2)
      row:SetSize(width, name:GetStringHeight() + 2 + text:GetStringHeight())
      items[#items + 1] = { row, gap = i == 1 and (tight and 6 or 9) or tight and 7 or 11 }
    end
    local tall = 0
    for _, item in ipairs(items) do tall = tall + (item.gap or 0) + heightOf(item[1]) end
    if tall > room - 16 and not isShort then
      frame:Hide()
      return pitch(parent, words, x, room, width, true)
    end
    stack(frame, x, -math.max(8, (room - tall) / 2), items)
  end

  local function draw(frame, page, state)
    local room = footer(frame, page, state)
    local unit = math.min(2, (page.width - 250) / 146, (room - 4) / 146)
    local globe = picture(frame, kit.live and SPIN.name or "StoryGlobe", 146, 146, unit)
    globe:SetPoint("TOPRIGHT", -8, -(room - 146 * unit) / 2)
    local fire = lightFire(globe, 73, 73, 64, unit)
    if kit.live then
      showFrame(globe, SPIN.frames - 1)
      comeAlive(globe, fire, whirl(globe, unit), kit.spins)
    end
    pitch(frame, WORDS, 16, room, math.min(350, page.width - 146 * unit - 34))
  end

  local pages = {}
  ns.StoryPage = {}
  function ns.StoryPage.draw(page)
    for _, frame in ipairs(pages) do frame:Hide() end
    local frame = CreateFrame("Frame", nil, page.frame)
    pages[#pages + 1] = frame
    frame:SetAllPoints()
    draw(frame, page, kit.state)
    frame:Show()
  end

  local function row(parent, y, text)
    local line = Skin.label(parent, "text", TEXT)
    line:SetPoint("TOPLEFT", 14, y)
    line:SetText(text)
    return line
  end
  local DIALOG_WIDTH = 366
  local function dialog(title, accept, cancel, primary)
    local f = Skin.window("BFFStoryImport" .. title, DIALOG_WIDTH, title)
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    f.accept = Skin.button(f, accept, function() end)
    f.accept:SetPrimary(primary)
    f.accept:SetPoint("BOTTOMRIGHT", -14, 14)
    if cancel then
      f.cancel = Skin.button(f, cancel, function() end)
      f.cancel:SetPoint("BOTTOMLEFT", 14, 14)
    end
    return f
  end
  local IMPORT = {}
  function IMPORT.paste(broken)
    local f = dialog("Import a backup", "Next", "Cancel", not broken)
    local words = para(f, "text", TEXT, "Copy your backup from your account on bffcamp.com, then press Ctrl+V here.", DIALOG_WIDTH - 28)
    words:SetPoint("TOPLEFT", 14, -Skin.HEADER_HEIGHT - 14)
    local box = Skin.editBox(f, DIALOG_WIDTH - 28)
    box:SetPoint("TOPLEFT", words, "BOTTOMLEFT", 0, -10)
    box:SetText(broken and "BFF1:7V1bc9s4sv4rKD2dU2XHN8lxHmYrvsQeOx5r" or "")
    local extra = 0
    if broken then
      local error = para(f, "small", Skin.ERROR, "Part of this backup is missing. Copy it again with the Copy button on the site.", DIALOG_WIDTH - 28)
      error:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 0, -6)
      extra = error:GetStringHeight() + 6
      f.accept:Disable()
    end
    f:SetHeight(Skin.HEADER_HEIGHT + 14 + words:GetStringHeight() + 10 + box:GetHeight() + extra + 14 + 24 + 14)
    kit.next = box
    return f
  end
  function IMPORT.check()
    local f = dialog("Import a backup", "Import", "Cancel", true)
    local y = -Skin.HEADER_HEIGHT - 14
    row(f, y, "Your backup from 27 November 2026 has:")
    for i, text in ipairs({ "A Crew on Normal, with 18 days in its Diary", "Old guild, a Crew you left", "The settings you had changed" }) do
      local line = row(f, y - 6 - i * 20, text)
      line:SetPoint("TOPLEFT", 30, y - 6 - i * 20)
      local dot = Skin.unreadDot(f)
      dot:SetPoint("RIGHT", line, "LEFT", -7, 0)
      dot:SetVertexColor(MUTED[1], MUTED[2], MUTED[3])
    end
    local note = para(f, "small", MUTED, "It adds to what BFF has here and replaces nothing. Anything newer your friends have is kept too.", DIALOG_WIDTH - 28)
    note:SetPoint("TOPLEFT", 14, y - 96)
    f:SetHeight(Skin.HEADER_HEIGHT + 14 + 96 + note:GetStringHeight() + 14 + 24 + 14)
    kit.next = f.accept
    return f
  end
  function IMPORT.done()
    local f = dialog("Welcome back", "Open Our story", "Close", true)
    local words = para(f, "text", TEXT, "Your Crews, your Diary and your settings are back. Friends show up when they're online.", DIALOG_WIDTH - 28)
    words:SetPoint("TOPLEFT", 14, -Skin.HEADER_HEIGHT - 14)
    f:SetHeight(Skin.HEADER_HEIGHT + 14 + words:GetStringHeight() + 14 + 24 + 14)
    kit.next = f.accept
    return f
  end

  local function globeWithFire(parent, unit)
    local globe = picture(parent, "StoryGlobe", 146, 146, unit)
    lightFire(globe, 73, 73, 64, unit)
    return globe
  end

  local HEADLINE = {
    over = "NEW IN BFF 3.2.0", title = "Your Crew has a story now",
    text = "Watch it unfold on a map, day by day, and light your Crew's fire on the globe.",
    short = "Watch it on a map, day by day, at bffcamp.com.",
  }

  local function headlineText(parent, x, width, height, withButton)
    local items = {
      { Skin.label(parent, "section", GOLD) },
      { para(parent, "story", WARM, HEADLINE.title, width), gap = 8 },
      { para(parent, "text", TEXT, HEADLINE.text, width), gap = 5 },
    }
    items[1][1]:SetText(HEADLINE.over)
    if withButton then
      local open = Skin.button(parent, "Open Our story", function() end)
      open:SetPrimary(true)
      items[4] = { open, gap = 11 }
      kit.next = open
    end
    local tall = 0
    for _, item in ipairs(items) do tall = tall + (item.gap or 0) + heightOf(item[1]) end
    stack(parent, x, -(height - tall) / 2, items)
  end

  local whatsNew = {}
  function whatsNew.plate(parent, y, width)
    local HEIGHT = 158
    local plate = kit.plate
    if not plate then
      plate = CreateFrame("Frame", nil, parent)
      Skin.litWash(plate, Skin.LIT_PLATE_FROM, Skin.LIT_PLATE_TO)
      for _, side in ipairs({ "BOTTOM", "LEFT", "RIGHT" }) do Skin.edge(plate, side, Skin.LIT_PLATE_EDGE) end
      Skin.edge(plate, "TOP", Skin.LIT_PLATE_TOP)
      globeWithFire(plate, 1):SetPoint("RIGHT", -10, 0)
      headlineText(plate, 14, width - 146 - 38, HEIGHT, true)
      kit.plate = plate
    end
    plate:ClearAllPoints()
    plate:SetPoint("TOPLEFT", parent, "TOPLEFT", 12, y)
    plate:SetSize(width, HEIGHT)
    plate:Show()
    return y - HEIGHT - 14
  end

  local AWAY = {}
  local function onTop(away)
    if kit.over then kit.over:Hide() end
    kit.over = CreateFrame("Frame", nil, away)
    kit.over:SetAllPoints()
    kit.over:SetFrameLevel(away:GetFrameLevel() + 20)
    return kit.over
  end

  function AWAY.line(away, words)
    local over = onTop(away)
    local line = CreateFrame("Button", nil, over)
    line:SetHeight(40)
    line:SetPoint("BOTTOMLEFT", 14, 50)
    line:SetPoint("BOTTOMRIGHT", -14, 50)
    Skin.edge(line, "TOP", Skin.LINE)
    pixels(line, BOOK, BOOK_COLORS, 1.4):SetPoint("LEFT", 0, 0)
    local label = Skin.label(line, "body", TEXT)
    label:SetPoint("LEFT", 32, 0)
    label:SetText(words)
    local action = Skin.label(line, "text", WARM)
    action:SetPoint("RIGHT", -4, 0)
    action:SetText("Read it")
    away:SetHeight(away:GetHeight() + 40)
    return line
  end

  function AWAY.updateOnly(away)
    local over = onTop(away)
    away.hero:Hide()
    local hero = CreateFrame("Frame", nil, over)
    hero:SetPoint("TOPLEFT", 1, -Skin.HEADER_HEIGHT)
    hero:SetSize(480, 164)
    Skin.fill(hero, Skin.WINDOW)
    globeWithFire(hero, 1):SetPoint("RIGHT", -16, 0)
    headlineText(hero, 18, 280, 164)
    away.open:SetText("Open Our story")
    local more = Skin.button(over, "What's new", function() end)
    more:SetPoint("RIGHT", away.open, "LEFT", -8, 0)
    for _, child in ipairs({ away:GetChildren() }) do
      if child ~= away.open and child.label and child.label:GetText() == "Dismiss" then
        child:ClearAllPoints()
        child:SetPoint("RIGHT", more, "LEFT", -8, 0)
      end
    end
    return away.open
  end

  function AWAY.withNews(away)
    onTop(away)
    local open = Skin.button(kit.over, "Open Our story", function() end)
    open.label:SetFontObject(Skin.fonts.small)
    open:SetSize(open.label:GetStringWidth() + 16, 20)
    open:SetPoint("RIGHT", away.whatsNew, "LEFT", -8, 0)
    return open
  end

  local NIGHT = { 0.043, 0.039, 0.055 }
  local function pill(parent, color, inset, layer)
    local height = parent:GetHeight() - 2 * inset
    for _, side in ipairs({ "LEFT", "RIGHT" }) do
      local cap = Skin.fill(parent, color, layer)
      cap:ClearAllPoints()
      cap:SetSize(height, height)
      cap:SetPoint(side, side == "LEFT" and inset or -inset, 0)
      Skin.round(parent, cap)
    end
    local middle = Skin.fill(parent, color, layer)
    middle:ClearAllPoints()
    middle:SetPoint("TOPLEFT", inset + height / 2, -inset)
    middle:SetPoint("BOTTOMRIGHT", -inset - height / 2, inset)
  end
  local SPARK = { "...g...", "...g...", "..ggg..", "ggggggg", "..ggg..", "...g...", "...g..." }
  local INK = { 0.1, 0.08, 0 }
  local STYLES = {
    square = { ink = INK, height = 14, pad = 8, draw = function(tag) Skin.fill(tag, GOLD) end },
    solid = { ink = INK, height = 16, pad = 14, draw = function(tag) pill(tag, GOLD, 0) end },
    soft = { ink = GOLD, height = 16, pad = 14, draw = function(tag) pill(tag, { 0.25, 0.2, 0.09 }, 0) end },
    line = { ink = GOLD, height = 16, pad = 14, draw = function(tag)
      pill(tag, { 0.62, 0.5, 0.18 }, 0, "BACKGROUND")
      pill(tag, NIGHT, 1, "BORDER")
    end },
    text = { ink = GOLD, height = 16, pad = 0, draw = function() end },
    dot = { ink = WARM, height = 16, pad = 22, shift = 5, draw = function(tag)
      pill(tag, { 0.16, 0.15, 0.17 }, 0)
      Skin.unreadDot(tag):SetPoint("LEFT", 7, 0)
    end },
    spark = { spark = true },
  }
  local function badge(button, name, text)
    local style = STYLES[name]
    button.tags = button.tags or {}
    for _, tag in pairs(button.tags) do tag:Hide() end
    local tag = button.tags[name]
    if not tag then
      if style.spark and text == "New" then
        tag = pixels(button, SPARK, { g = GOLD }, 1.5)
      else
        style = style.spark and STYLES.text or style
        tag = CreateFrame("Frame", nil, button)
        local label = Skin.label(tag, "tiny", style.ink)
        label:SetText(text)
        tag:SetSize(math.max(style.height, label:GetStringWidth() + style.pad), style.height)
        style.draw(tag)
        label:SetPoint("CENTER", style.shift or 0, 0)
      end
      tag:SetPoint("RIGHT", -10, 0)
      button.tags[name] = tag
    end
    tag:Show()
  end

  return { badge = badge, import = IMPORT, away = AWAY, headline = HEADLINE, plate = whatsNew.plate }
end
