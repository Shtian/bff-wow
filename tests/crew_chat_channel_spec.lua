local wow = require("tests.wow_stubs")

local function started(characterDb)
  local game = wow()
  local said = {}
  local ns = game.load("Game/CrewChatChannel.lua", { say = function(text) said[#said + 1] = text end })
  local core = { refused = {} }
  function core.crewChat() return core.chat end
  function core.crewChatRefused(_, name) core.refused[#core.refused + 1] = name end
  local db = characterDb or {}
  ns.CrewChatChannel.start(core, nil, db)
  return game, ns.CrewChatChannel, core, db, said
end

local function notice(game, kind, name)
  game.fire("CHAT_MSG_CHANNEL_NOTICE", kind, "", "", "6. " .. name, "", "", 0, 6, name)
end

describe("The Crew chat channel", function()
  it("joins the Crew chat with its password once the channel list has settled", function()
    local game, channel, _, db = started()
    channel.setTarget({ name = "Campfire", password = "pw" })
    assert.is_nil(game.joined)
    game.advance(11)
    assert.same({ "Campfire" }, game.joined)
    assert.same({ "pw" }, game.passwords)
    assert.same({ "Campfire" }, game.added)
    assert.same({ CAMPFIRE = { joined = true } }, db.crewChats)
  end)

  it("says in chat each time it joins you, with the channel number", function()
    local game, channel, _, db, said = started()
    channel.setTarget({ name = "Campfire" })
    game.advance(11)
    assert.same({ "joined the Crew chat Campfire. Type /5 to talk in it." }, said)

    local again, after, _, _, saidAgain = started(db)
    after.setTarget({ name = "Campfire" })
    again.advance(11)
    assert.same({ "joined the Crew chat Campfire. Type /5 to talk in it." }, saidAgain)
  end)

  it("says the Crew chat's number once a session when the game joined you to it already", function()
    local game, channel, core, _, said = started()
    core.chat = { name = "Campfire" }
    game.channels.CAMPFIRE = 7
    channel.setTarget({ name = "Campfire" })
    game.advance(30)
    channel.setTarget({ name = "Campfire" })
    game.advance(30)
    assert.same({ "Your Crew chat Campfire is /7." }, said)
  end)

  it("says the number even with joining the Crew chat turned off, and in lockdown", function()
    local game, _, core, _, said = started()
    core.chat = { name = "Campfire" }
    game.channels.CAMPFIRE = 7
    game.lockdown = true
    game.advance(11)
    assert.same({ "Your Crew chat Campfire is /7." }, said)
  end)

  it("says nothing about a Crew chat you left by hand", function()
    local game, channel, core, _, said = started()
    core.chat = { name = "Campfire" }
    channel.setTarget({ name = "Campfire" })
    game.channels.CAMPFIRE = 6
    notice(game, "YOU_LEFT", "Campfire")
    game.channels.CAMPFIRE = nil
    game.advance(30)
    assert.same({}, said)
  end)

  it("gives the Crew chat's number while you're in it", function()
    local game, channel = started()
    assert.is_nil(channel.number("Campfire"))
    game.channels.CAMPFIRE = 7
    assert.equal(7, channel.number("Campfire"))
    assert.is_nil(channel.number(nil))
  end)

  describe("when you type in BFF's hidden channel", function()
    local HIDDEN = "That's BFF's hidden channel, so nobody sees what you type there. "

    it("points you to the Crew chat's number", function()
      local game, channel, core, _, said = started()
      core.chat = { name = "Campfire" }
      game.channels.CAMPFIRE = 7
      channel.pointToCrewChat()
      assert.same({ HIDDEN .. "Talk to your Crew in /7 (Campfire)." }, said)
    end)

    it("says it at most every 30 seconds", function()
      local game, channel, _, _, said = started()
      channel.pointToCrewChat()
      game.advance(29)
      channel.pointToCrewChat()
      game.advance(1)
      channel.pointToCrewChat()
      assert.equal(2, #said)
    end)

    it("names the Crew chat when you're not in it", function()
      local _, channel, core, _, said = started()
      core.chat = { name = "Campfire" }
      channel.pointToCrewChat()
      assert.same({ HIDDEN .. "Your Crew chat is Campfire, but you're not in it. "
        .. "Its name and password are in BFF's Settings." }, said)
    end)

    it("sends you to Settings when the Crew has no Crew chat", function()
      local game, channel, core, _, said = started()
      core.chat = {}
      channel.pointToCrewChat()
      game.advance(30)
      core.crewChat = function() return nil end
      channel.pointToCrewChat()
      local settings = HIDDEN .. "Set up a Crew chat in BFF's Settings to talk to your Crew."
      assert.same({ settings, settings }, said)
    end)
  end)

  it("adds the channel to the chat window only the first time BFF joins it", function()
    local game, channel = started({ crewChats = { CAMPFIRE = {} } })
    channel.setTarget({ name = "Campfire" })
    game.advance(11)
    assert.same({ "Campfire" }, game.joined)
    assert.is_nil(game.added)
  end)

  it("does nothing when you're in the channel already", function()
    local game, channel = started()
    game.channels.CAMPFIRE = 6
    channel.setTarget({ name = "Campfire" })
    game.advance(30)
    assert.is_nil(game.joined)
  end)

  it("waits out chat lockdown without a word", function()
    local game, channel, _, _, said = started()
    game.lockdown = true
    channel.setTarget({ name = "Campfire" })
    game.advance(30)
    assert.is_nil(game.joined)
    assert.same({}, said)
    game.lockdown = false
    game.advance(3)
    assert.same({ "Campfire" }, game.joined)
  end)

  it("keeps out of a Crew chat you left by hand until the next login or reload", function()
    local game, channel, _, db = started()
    channel.setTarget({ name = "Campfire" })
    game.advance(11)
    game.channels.CAMPFIRE = nil
    notice(game, "YOU_LEFT", "Campfire")
    game.advance(30)
    assert.same({ "Campfire" }, game.joined)
    assert.is_nil(db.crewChats.CAMPFIRE.joined)

    local reloaded, after = started(db)
    after.setTarget({ name = "Campfire" })
    reloaded.advance(11)
    assert.same({ "Campfire" }, reloaded.joined)
  end)

  it("leaves the previous Crew chat on a rename, but only one BFF joined", function()
    local game, channel, _, db = started()
    channel.setTarget({ name = "Campfire" })
    game.advance(11)

    channel.leave("Campfire")
    assert.is_nil(game.left)
    channel.setTarget({ name = "Hearth" })
    channel.leave("Campfire")
    assert.same({ "Campfire" }, game.left)
    notice(game, "YOU_LEFT", "Campfire")
    game.advance(11)
    assert.same({ "Campfire", "Hearth" }, game.joined)
    assert.is_nil(db.crewChats.CAMPFIRE.joined)

    channel.leave("Somewhere")
    game.channels.ELSEWHERE = 7
    channel.leave("Elsewhere")
    assert.same({ "Campfire" }, game.left)
  end)

  it("waits out lockdown before leaving", function()
    local game, channel = started()
    channel.setTarget({ name = "Campfire" })
    game.advance(11)
    game.lockdown = true
    channel.setTarget(nil)
    channel.leave("Campfire")
    game.advance(10)
    assert.is_nil(game.left)
    game.lockdown = false
    game.advance(3)
    assert.same({ "Campfire" }, game.left)
  end)

  it("never leaves when the target goes away without a rename", function()
    local game, channel = started()
    channel.setTarget({ name = "Campfire" })
    game.advance(11)
    channel.setTarget(nil)
    channel.setTarget({ name = "OtherCrew" })
    game.advance(30)
    assert.is_nil(game.left)
  end)

  it("tells Core when the game won't let you in, and stops trying", function()
    for _, kind in ipairs({ "WRONG_PASSWORD", "INVALID_NAME", "BANNED" }) do
      local game, channel, core = started()
      game.joinAnswer = function() return kind end
      game.channels = setmetatable({}, { __newindex = function() end })
      channel.setTarget({ name = "Campfire" })
      game.advance(40)
      assert.same({ "Campfire" }, core.refused)
      assert.same({ "Campfire" }, game.joined)
    end
  end)

  it("tells Core when the game won't let you in with a user notice", function()
    local game, channel, core = started()
    game.joinAnswer = function() return "none" end
    channel.setTarget({ name = "Campfire" })
    game.advance(11)
    game.fire("CHAT_MSG_CHANNEL_NOTICE_USER", "INVALID_NAME", "", "", "6. Campfire", "", "", 0, 6, "Campfire")
    assert.same({ "Campfire" }, core.refused)
  end)

  it("tries a refused name again when its password changes", function()
    local game, channel, core = started()
    game.joinAnswer = function() return "WRONG_PASSWORD" end
    game.channels = setmetatable({}, { __newindex = function() end })
    channel.setTarget({ name = "Campfire", password = "old" })
    game.advance(20)
    channel.setTarget({ name = "Campfire", password = "old" })
    game.advance(10)
    assert.same({ "Campfire" }, game.joined)
    channel.setTarget({ name = "Campfire", password = "new" })
    game.advance(1)
    assert.same({ "old", "new" }, game.passwords)
    assert.same({ "Campfire", "Campfire" }, core.refused)
  end)

  it("ignores notices for other channels", function()
    local game, channel, core = started()
    channel.setTarget({ name = "Campfire" })
    notice(game, "WRONG_PASSWORD", "Trade")
    notice(game, "YOU_LEFT", "General")
    assert.same({}, core.refused)
  end)

  it("says once per session when the channel limit is full", function()
    local game, channel, _, _, said = started()
    game.refuseJoin = true
    channel.setTarget({ name = "Campfire" })
    game.advance(11)
    game.fire("CHAT_MSG_SYSTEM", "You can only be in 10 channels at a time.")
    game.fire("UI_ERROR_MESSAGE", 0, "You can only be in 10 channels at a time.")
    channel.setTarget({ name = "Hearth" })
    game.advance(30)
    assert.same({ "Campfire" }, game.joined)
    assert.same({ "Can't join the Crew chat Campfire: you're in too many chat channels. Leave one and /reload." }, said)
  end)

  it("tries a join that's never confirmed at most 3 times", function()
    local game, channel = started()
    game.refuseJoin = true
    channel.setTarget({ name = "Campfire" })
    game.advance(120)
    assert.same({ "Campfire", "Campfire", "Campfire" }, game.joined)
  end)
end)
