local load = require("tests.load")

local NAMES = { "Ann", "Bob", "Cat", "Dan", "Eve", "Fay", "Gus" }
local MINUTE = 60

local function character(name, fields)
  local result = {
    guid = "Player-0-" .. name, name = name, lastName = "Smith", classFilename = "WARRIOR",
    level = 10, xp = 0, maxXp = 1000, zone = "Elwynn Forest", deaths = 0,
  }
  for key, value in pairs(fields or {}) do result[key] = value end
  return result
end

local function byMemberId(a, b) return a.memberId < b.memberId end

local function stopWhispering(net, client)
  client.whispersMissing = false
  client:reload()
  net:run(90)
end

local function crewOf(count, versions)
  local ns = load()
  local net = ns.FakeNet.new({ channels = true })
  local members, code = {}, nil
  for i = 1, count do
    local older = versions and versions[NAMES[i]]
    local client = net:add(NAMES[i], { character = character(NAMES[i]), version = older or ns.SplitCrew.FIRST_VERSION,
      whispersMissing = older == nil }):login()
    code = client:join(code)
    members[i] = client
  end
  table.sort(members, byMemberId)
  net:run(90)
  return net, members
end

local function moveUp(client, generations)
  for _ = 1, generations or 1 do client.core:channelBroken() end
end

local function split(net, members, generations)
  for i, generation in ipairs(generations) do moveUp(members[i], generation) end
  net:run(5)
  return #net.wire
end

local function generationsOf(members)
  local list = {}
  for i, client in ipairs(members) do list[i] = client.core:crew().generation end
  return list
end

local function allSeeEachOther(members)
  for _, client in ipairs(members) do
    for _, other in ipairs(members) do
      if client ~= other and not client:rowFor(other).online then return false end
    end
  end
  return true
end

local function whispersInOrder(net, mark, from)
  local names = {}
  for _, message in ipairs(net:sent(mark, from and from.name)) do
    if message.direct then
      assert.equal("DIGEST", message.type)
      names[#names + 1] = message.to
    end
  end
  return names
end

local function whispersTo(net, mark, from)
  local names = whispersInOrder(net, mark, from)
  table.sort(names)
  return names
end

local function fullNames(...)
  local names = {}
  for i, client in ipairs({ ... }) do names[i] = client.character.name .. " Smith" end
  table.sort(names)
  return names
end

describe("A split Crew", function()
  for name, generations in pairs({
    ["two and two, the lowest Member id behind"] = { 0, 0, 1, 1 },
    ["two and two, the lowest Member id ahead"] = { 1, 1, 0, 0 },
    ["one Member behind"] = { 1, 1, 0, 1 },
    ["one Member behind with the lowest Member id"] = { 0, 1, 1, 1 },
    ["one Member ahead"] = { 0, 0, 1, 0 },
    ["one Member ahead with the lowest Member id"] = { 1, 0, 0, 0 },
    ["three groups over three generations"] = { 0, 0, 0, 1, 1, 2, 2 },
    ["three groups, the lowest Member id furthest ahead"] = { 2, 2, 1, 1, 0, 0, 0 },
    ["seven Members mixed over three generations"] = { 1, 0, 2, 0, 1, 2, 0 },
  }) do
    it("joins up again on the highest generation: " .. name, function()
      local net, members = crewOf(#generations)
      split(net, members, generations)
      assert.same(generations, generationsOf(members))
      assert.is_false(allSeeEachOther(members))

      net:run(11 * MINUTE)
      local highest = math.max(unpack(generations))
      for _, generation in ipairs(generationsOf(members)) do assert.equal(highest, generation) end
      assert.is_true(allSeeEachOther(members))
    end)
  end

  it("shows as offline on both sides at once", function()
    local net, members = crewOf(3)
    split(net, members, { 0, 1, 1 })
    net:run(5)
    assert.is_false(members[1]:rowFor(members[2]).online)
    assert.is_false(members[2]:rowFor(members[1]).online)
    assert.is_true(members[2]:rowFor(members[3]).online)
    assert.is_true(members[3]:rowFor(members[2]).online)
  end)

  it("is whispered by the one who moved too", function()
    local net, members = crewOf(2)
    stopWhispering(net, members[1])
    local mark = split(net, members, { 0, 1 })
    net:run(MINUTE + 30)
    assert.same(fullNames(members[1]), whispersTo(net, mark, members[2]))
    assert.same({ 1, 1 }, generationsOf(members))
  end)

  it("brings the friends a whisperer left behind when it moved up", function()
    local net, members = crewOf(4)
    stopWhispering(net, members[4])
    split(net, members, { 0, 0, 0, 1 })
    net:run(5 * MINUTE + 5)
    members[4]:logout()
    net:run(20)
    assert.equal(1, members[1].core:crew().generation)
    assert.same({ 0, 0 }, { members[2].core:crew().generation, members[3].core:crew().generation })
    members[4]:login()
    net:run(16 * MINUTE)
    assert.same({ 1, 1, 1, 1 }, generationsOf(members))
    assert.is_true(allSeeEachOther(members))
  end)

  it("is reached by a later round when the others log in after the first", function()
    local net, members = crewOf(4)
    members[1]:logout()
    members[2]:logout()
    net:run(5)
    split(net, { members[3], members[4] }, { 1, 1 })
    net:run(12 * MINUTE)
    members[1]:login()
    members[2]:login()
    local mark = #net.wire
    net:run(4 * MINUTE)
    assert.same(fullNames(members[1], members[2]), whispersTo(net, mark))
    assert.same(fullNames(members[1], members[2]), whispersTo(net, mark, members[3]))
    assert.same({ 1, 1, 1, 1 }, generationsOf(members))
    assert.is_true(allSeeEachOther(members))
  end)
end)

describe("Whispers to missing Members", function()
  it("start after 5 minutes and repeat every 10, from one Member only", function()
    local net, members = crewOf(4)
    local mark = #net.wire
    members[3]:logout()
    members[4]:logout()
    net:run(5 * MINUTE - 10)
    assert.same({}, whispersTo(net, mark))
    net:run(30)
    local expected = fullNames(members[3], members[4])
    assert.same(expected, whispersTo(net, mark))
    assert.same(expected, whispersTo(net, mark, members[1]))

    mark = #net.wire
    net:run(9 * MINUTE)
    assert.same({}, whispersTo(net, mark))
    net:run(MINUTE)
    assert.same(expected, whispersTo(net, mark))
  end)

  it("never go out while everyone is in the channel", function()
    local net = crewOf(4)
    net:run(30 * MINUTE)
    assert.same({}, whispersTo(net, 0))
  end)

  it("wait 5 minutes again once no one has been missing", function()
    local net, members = crewOf(3)
    members[2]:logout()
    net:run(4 * MINUTE)
    members[2]:login()
    net:run(MINUTE)
    members[2]:logout()
    local mark = #net.wire
    net:run(4 * MINUTE)
    assert.same({}, whispersTo(net, mark))
    net:run(MINUTE + 20)
    assert.same(fullNames(members[2]), whispersTo(net, mark))
  end)

  it("don't come more often when the link goes down and up", function()
    local net, members = crewOf(3)
    members[2]:logout()
    net:run(5 * MINUTE + 20)
    local mark = #net.wire
    members[1]:relink()
    net:run(9 * MINUTE)
    assert.same({}, whispersTo(net, mark))
    net:run(MINUTE)
    assert.same(fullNames(members[2]), whispersTo(net, mark))
  end)

  it("still go out when short lockdowns keep interrupting the wait", function()
    local net, members = crewOf(3)
    members[2]:logout()
    local mark = #net.wire
    for _ = 1, 2 do
      net:run(4 * MINUTE)
      members[1]:lockdown(true)
      net:run(10)
      members[1]:lockdown(false)
    end
    assert.same(fullNames(members[2]), whispersTo(net, mark))
  end)

  it("don't count time in lockdown towards the 5 minutes", function()
    local net, members = crewOf(3)
    members[2]:logout()
    net:run(3 * MINUTE)
    members[1]:lockdown(true)
    net:run(5 * MINUTE)
    members[1]:lockdown(false)
    local mark = #net.wire
    net:run(MINUTE)
    assert.same({}, whispersTo(net, mark))
    net:run(MINUTE + 20)
    assert.same(fullNames(members[2]), whispersTo(net, mark))
  end)

  it("pass to the next Member, after its own 5 minutes, when the whisperer logs out", function()
    local net, members = crewOf(4)
    members[4]:logout()
    net:run(4 * MINUTE)
    members[1]:logout()
    local mark = #net.wire
    net:run(4 * MINUTE)
    assert.same({}, whispersTo(net, mark))
    net:run(MINUTE + 30)
    local expected = fullNames(members[1], members[4])
    assert.same(expected, whispersTo(net, mark))
    assert.same(expected, whispersTo(net, mark, members[2]))
  end)

  it("come after 5 minutes from a whisperer who takes over again", function()
    local net, members = crewOf(3)
    members[1]:logout()
    members[3]:logout()
    net:run(5 * MINUTE + 20)
    members[1]:login()
    net:run(MINUTE)
    members[1]:logout()
    local mark = #net.wire
    net:run(4 * MINUTE)
    assert.same({}, whispersTo(net, mark))
    net:run(MINUTE + 30)
    assert.same(fullNames(members[1], members[3]), whispersTo(net, mark, members[2]))
  end)

  it("pass over a lower Member id who is appearing offline", function()
    local net, members = crewOf(3)
    members[1].core:setPaused(true)
    members[3]:logout()
    local mark = #net.wire
    net:run(6 * MINUTE)
    assert.same({}, whispersTo(net, mark, members[1]))
    assert.same(fullNames(members[1], members[3]), whispersTo(net, mark, members[2]))
  end)

  it("pass over a lower Member id who is in the channel but quiet", function()
    local net, members = crewOf(3)
    members[1]:lockdown(true)
    members[3]:logout()
    local mark = #net.wire
    net:run(18 * MINUTE)
    assert.is_true(members[2]:rowFor(members[1]).quiet)
    assert.same({}, whispersTo(net, mark, members[1]))
    assert.same(fullNames(members[3]), whispersTo(net, mark, members[2]))
  end)

  for name, version in pairs({ ["an older BFF"] = "2.40.0", ["no BFF version"] = "dev" }) do
    it("pass over a lower Member id with " .. name, function()
      local _, sameIds = crewOf(3)
      local net, members = crewOf(3, { [sameIds[1].name] = version })
      assert.equal(sameIds[1].name, members[1].name)
      members[3]:logout()
      local mark = #net.wire
      net:run(6 * MINUTE)
      assert.same(fullNames(members[3]), whispersTo(net, mark))
      assert.same(fullNames(members[3]), whispersTo(net, mark, members[2]))
    end)
  end

  it("don't go out while appearing offline or in messaging lockdown", function()
    for _, stop in ipairs({
      function(client) client.core:setPaused(true) end,
      function(client) client:lockdown(true) end,
    }) do
      local net, members = crewOf(2)
      members[2]:logout()
      net:run(MINUTE)
      stop(members[1])
      local mark = #net.wire
      net:run(20 * MINUTE)
      assert.same({}, whispersTo(net, mark))
    end
  end)

  it("never go to a Member who left or was Removed", function()
    local net, members = crewOf(4)
    members[3].core:leaveCrew()
    net:run(20)
    members[3]:logout()
    members[4]:logout()
    assert.is_true(members[1].core:removeMember(members[4].memberId))
    members[2]:logout()
    local mark = #net.wire
    net:run(6 * MINUTE)
    assert.same(fullNames(members[2]), whispersTo(net, mark, members[1]))
  end)

  it("go only to Characters with a last name, and skip a Member with none", function()
    local net, members = crewOf(3)
    members[2].character = character("Zed", { lastName = "Jones" })
    members[2]:play()
    net:run(90)
    members[2].character = character("Yan", { guid = "Player-0-Yan" })
    members[2].character.lastName = nil
    members[2]:play()
    net:run(90)
    members[2]:logout()
    local nameless = net:add("Hal", { version = members[1].version }):login()
    nameless:join(members[1].core:crew().code)
    net:run(90)
    assert.is_table(members[1]:rowFor(nameless))
    nameless:logout()
    local mark = #net.wire
    net:run(6 * MINUTE)
    assert.same({ members[2].name .. " Smith", "Zed Jones" }, whispersTo(net, mark))
  end)

  local DAY = 24 * 60 * MINUTE

  local function switchTo(net, client, name)
    client:logout()
    net:step()
    client.character = character(name)
    client:login()
    net:run(90)
  end

  it("try up to 4 Characters in the first round, the last played first, then only that one", function()
    local net, members = crewOf(2)
    local friend = members[2]
    for _, name in ipairs({ "Una", "Vic", "Wes", "Xia", "Yan" }) do switchTo(net, friend, name) end
    friend:logout()
    local mark = #net.wire
    net:run(9 * MINUTE)
    assert.same({ "Yan Smith", "Xia Smith", "Wes Smith", "Vic Smith" }, whispersInOrder(net, mark))
    mark = #net.wire
    net:run(10 * MINUTE)
    assert.same({ "Yan Smith" }, whispersTo(net, mark))
  end)

  it("go to the last played Character even after 30 days, but not to older ones", function()
    local net, members = crewOf(2)
    switchTo(net, members[2], "Zed")
    members[2]:logout()
    members[1]:logout()
    net:step(net.clock + 40 * DAY)
    members[1]:login()
    local mark = #net.wire
    net:run(2 * MINUTE)
    assert.same({ "Zed Smith" }, whispersTo(net, mark))
  end)

  it("bring two friends together who both switched to an Alt the other knows", function()
    local net, members = crewOf(2)
    local mains, alts = { members[1].name, members[2].name }, { "Alta", "Altb" }
    for i, client in ipairs(members) do switchTo(net, client, alts[i]) end
    for i, client in ipairs(members) do switchTo(net, client, mains[i]) end
    members[1]:logout()
    members[2]:logout()
    net:run(5)
    for i, client in ipairs(members) do client.character = character(alts[i]) end
    members[1]:login()
    moveUp(members[1])
    members[2]:login()
    net:run(2 * MINUTE)
    assert.same({ 1, 1 }, generationsOf(members))
    assert.is_true(allSeeEachOther(members))
  end)

  it("say each round in the sync trace", function()
    local net, members = crewOf(2)
    local rounds = 0
    members[1].core:setTrace(function(line)
      if line:find("^split Crew check:") and line:find(fullNames(members[2])[1], 1, true) then rounds = rounds + 1 end
    end)
    members[2]:logout()
    net:run(6 * MINUTE)
    assert.equal(1, rounds)
  end)
end)

describe("Logging in alone", function()
  for name, generations in pairs({
    ["ahead of the Crew"] = { 1, 0, 0, 0, 0 },
    ["behind the Crew"] = { 0, 1, 1, 1, 1 },
  }) do
    it("brings everyone together in under 2 minutes, " .. name, function()
      local net, members = crewOf(5)
      members[1]:logout()
      net:run(5)
      for i = 2, 5 do moveUp(members[i], generations[i]) end
      net:run(9 * MINUTE)
      members[1]:login()
      if generations[1] > 0 then moveUp(members[1], generations[1]) end
      net:run(110)
      assert.same({ 1, 1, 1, 1, 1 }, generationsOf(members))
      assert.is_true(allSeeEachOther(members))
    end)
  end

  it("whispers the others after a minute, then every 10", function()
    local net, members = crewOf(3)
    for _, client in ipairs(members) do client:logout() end
    net:run(20 * MINUTE)
    members[1]:login()
    local mark = #net.wire
    net:run(50)
    assert.same({}, whispersTo(net, mark))
    net:run(25)
    assert.same(fullNames(members[2], members[3]), whispersTo(net, mark))
    mark = #net.wire
    net:run(9 * MINUTE)
    assert.same({}, whispersTo(net, mark))
    net:run(MINUTE + 10)
    assert.same(fullNames(members[2], members[3]), whispersTo(net, mark))
  end)

  it("keeps the 10 minutes between rounds across relogs", function()
    local net, members = crewOf(2)
    members[2]:logout()
    members[1]:logout()
    net:run(20 * MINUTE)
    members[1]:login()
    net:run(2 * MINUTE)
    for _ = 1, 3 do
      members[1]:logout()
      net:run(5)
      members[1]:login()
      local mark = #net.wire
      net:run(2 * MINUTE)
      assert.same({}, whispersTo(net, mark))
    end
    local mark = #net.wire
    net:run(MINUTE)
    assert.same({}, whispersTo(net, mark))
    net:run(2 * MINUTE)
    assert.same(fullNames(members[2]), whispersTo(net, mark))
  end)

  it("counts the minute from when the last friend left", function()
    local net, members = crewOf(3)
    members[3]:logout()
    net:run(3 * MINUTE)
    members[2]:logout()
    local mark = #net.wire
    net:run(45)
    assert.same({}, whispersTo(net, mark))
    net:run(30)
    assert.same(fullNames(members[2], members[3]), whispersTo(net, mark))
  end)
end)

describe("Find them", function()
  for name, generations in pairs({
    ["ahead of the Crew"] = { 0, 0, 1 },
    ["behind the Crew"] = { 1, 1, 0 },
  }) do
    it("brings a Member together with friends at once, " .. name, function()
      local net, members = crewOf(3)
      local mark = split(net, members, generations)
      assert.is_true(members[3].core:searchAhead())
      assert.same(fullNames(members[1], members[2]), whispersTo(net, mark, members[3]))
      net:run(20)
      assert.same({ 1, 1, 1 }, generationsOf(members))
      assert.is_true(allSeeEachOther(members))
    end)
  end

  it("whispers the missing even when another Member would, at most once a minute", function()
    local net, members = crewOf(4)
    members[4]:logout()
    net:run(5)
    local mark = #net.wire
    for _ = 1, 3 do
      members[2].core:searchAhead()
      net:run(15)
    end
    assert.same(fullNames(members[4]), whispersTo(net, mark, members[2]))
    net:run(30)
    mark = #net.wire
    members[2].core:searchAhead()
    assert.same(fullNames(members[4]), whispersTo(net, mark, members[2]))
  end)

  it("tries a friend's Alts, and leaves them to the first automatic round too", function()
    local net, members = crewOf(2)
    local main = members[2].name
    members[2]:logout()
    members[2].character = character("Alta")
    members[2]:login()
    net:run(90)
    members[2]:logout()
    net:run(5)
    local both = { "Alta Smith", main .. " Smith" }
    for _, wait in ipairs({ 0, 11 * MINUTE }) do
      local mark = #net.wire
      if wait == 0 then members[1].core:searchAhead() end
      net:run(wait)
      assert.same(both, whispersInOrder(net, mark))
    end
  end)

  it("tells a full Crew that everyone is here, and whispers no one", function()
    local net, members = crewOf(3)
    split(net, members, { 1, 1, 1 })
    net:run(60)
    local mark = #net.wire
    members[1].core:searchAhead()
    net:run(5)
    assert.same({}, whispersTo(net, mark))
    assert.equal(1, members[1]:count("notice", "everyoneHere"))
  end)

  it("whispers a friend who goes missing right after the last press", function()
    local net, members = crewOf(3)
    members[3]:logout()
    net:run(5)
    members[1].core:searchAhead()
    members[2]:logout()
    net:run(5)
    local mark = #net.wire
    members[1].core:searchAhead()
    assert.same(fullNames(members[2]), whispersTo(net, mark))
  end)

  it("doesn't say everyone is here when the only friend left the Crew", function()
    local net, members = crewOf(2)
    members[2].core:leaveCrew()
    net:run(30)
    members[1].core:searchAhead()
    net:run(5)
    assert.equal(0, members[1]:count("notice", "everyoneHere"))
    assert.equal(1, members[1]:count("notice", "crewNotFound"))
  end)

  it("says it messaged the missing when no later channel has them", function()
    local net, members = crewOf(3)
    members[3]:logout()
    net:run(5)
    members[1].core:searchAhead()
    net:run(5)
    assert.equal(1, members[1]:count("notice", "crewAsked"))
  end)
end)
