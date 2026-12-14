local Wow = require("wow")
local Icons = require("icons")

local Api = {}

local function packageVersion()
  local file = io.open("package.json")
  if not file then return nil end
  local text = file:read("*a")
  file:close()
  return text:match('"version"%s*:%s*"([^"]+)"')
end
Api.version = packageVersion()

local function noop() end
local function none() return nil end

local player = {
  name = "Rowan", lastName = "Ashby", classFilename = "MAGE", className = "Mage", level = 42,
  guid = "Player-6001-0A1B2C3D", faction = "Alliance", zone = "Elwynn Forest", mapId = 1429,
}
Api.player = player

local CLASS_NAMES = {
  WARRIOR = "Warrior", PALADIN = "Paladin", HUNTER = "Hunter", ROGUE = "Rogue", PRIEST = "Priest",
  SHAMAN = "Shaman", MAGE = "Mage", WARLOCK = "Warlock", DRUID = "Druid",
}

local function color(r, g, b, a)
  local c = { r = r, g = g, b = b, a = a or 1 }
  function c:GetRGB() return self.r, self.g, self.b end
  function c:GetRGBA() return self.r, self.g, self.b, self.a end
  function c:GenerateHexColor() return ("ff%02x%02x%02x"):format(self.r * 255, self.g * 255, self.b * 255) end
  function c:WrapTextInColorCode(text) return "|c" .. self:GenerateHexColor() .. text .. "|r" end
  return c
end

local RAID_CLASS_COLORS = {
  WARRIOR = color(0.78, 0.61, 0.43), PALADIN = color(0.96, 0.55, 0.73), HUNTER = color(0.67, 0.83, 0.45),
  ROGUE = color(1.0, 0.96, 0.41), PRIEST = color(1.0, 1.0, 1.0), SHAMAN = color(0.0, 0.44, 0.87),
  MAGE = color(0.25, 0.78, 0.92), WARLOCK = color(0.53, 0.53, 0.93), DRUID = color(1.0, 0.49, 0.04),
}
for _, c in pairs(RAID_CLASS_COLORS) do c.colorStr = c:GenerateHexColor() end

local function position(x, y)
  return { x = x, y = y, GetXY = function(self) return self.x, self.y end }
end

local MAPS = {
  [947] = { mapID = 947, name = "Azeroth", mapType = 0 },
  [1415] = { mapID = 1415, name = "Eastern Kingdoms", mapType = 2, parentMapID = 947 },
  [1414] = { mapID = 1414, name = "Kalimdor", mapType = 2, parentMapID = 947 },
}

local function tooltip()
  local tip = Wow.CreateFrame("GameTooltip", "GameTooltip", nil)
  tip.__tipLines = {}
  tip.__shown = false
  function tip:SetOwner(owner) self.owner = owner; self.__tipLines = {} end
  function tip:GetOwner() return self.owner end
  function tip:IsOwned(owner) return self.owner == owner end
  function tip:ClearLines() self.__tipLines = {} end
  function tip:AddLine(text, r, g, b) self.__tipLines[#self.__tipLines + 1] = { text = text, color = { r, g, b } } end
  function tip:AddDoubleLine(left, right) self.__tipLines[#self.__tipLines + 1] = { text = left, right = right } end
  function tip:SetText(text) self.__tipLines = { { text = text } } end
  function tip:NumLines() return #self.__tipLines end
  function tip:SetHyperlink() end
  function tip:SetItemByID() end
  function tip:SetMinimumWidth() end
  function tip:SetPadding() end
  function tip:AddTexture() end
  return tip
end

function Api.install(dbOverride)
  local G = _G
  G.UIParent = Wow.CreateFrame("Frame", "UIParent", nil)
  G.UIParent.__isRoot = true
  G.WorldFrame = G.UIParent
  G.Minimap = Wow.CreateFrame("Frame", "Minimap", G.UIParent)
  G.Minimap:SetSize(140, 140)
  G.Minimap:SetPoint("TOPRIGHT", -20, -20)
  G.WorldMapFrame = Wow.CreateFrame("Frame", "WorldMapFrame", G.UIParent)
  G.WorldMapFrame:Hide()
  function G.WorldMapFrame.GetMapID() return player.mapId end
  G.WorldMapFrame.ScrollContainer = Wow.CreateFrame("Frame", nil, G.WorldMapFrame)
  G.GameTooltip = tooltip()
  G.GameTooltip:SetParent(G.UIParent)
  G.GameTooltip:Hide()

  G.CreateFrame = Wow.CreateFrame
  G.CreateFont = Wow.CreateFont
  G.GetTime = function() return Wow.now end
  G.GetServerTime = function() return math.floor(Wow.serverTime) end
  G.GetGameTime = function()
    local t = os.date("*t", math.floor(Wow.serverTime))
    return t.hour, t.min
  end
  G.time = function(t) if t then return os.time(t) end return math.floor(Wow.serverTime) end
  G.date = function(fmt, t) return os.date(fmt, t or math.floor(Wow.serverTime)) end
  G.C_Timer = {
    After = function(delay, fn) Wow.schedule(delay, fn) end,
    NewTimer = function(delay, fn) return Wow.schedule(delay, fn) end,
    NewTicker = function(interval, fn, iterations)
      local count = 0
      local timer
      timer = Wow.schedule(interval, function(t)
        count = count + 1
        fn(t)
        if iterations and count >= iterations then timer:Cancel() end
      end, interval)
      return timer
    end,
  }
  G.C_AddOns = {
    GetAddOnMetadata = function(_, key) if key == "Version" then return Api.version end end,
    IsAddOnLoaded = function() return false end,
  }
  G.C_ChatInfo = {
    InChatMessagingLockdown = function() return false end,
    RegisterAddonMessagePrefix = function() return true end,
    SendAddonMessage = function() return 0 end,
    IsAddonMessagePrefixRegistered = function() return true end,
  }
  G.C_BattleNet = {
    GetGameAccountInfoByGUID = function()
      return { richPresence = "Forever - Normal - Elwynn Forest" }
    end,
  }
  G.C_GameRules = { GetCurrentGameModeRecordID = function() return 1 end }
  G.C_DateAndTime = {
    IsDayTime = function() return false end,
    GetServerTimeLocal = function() return math.floor(Wow.serverTime) end,
  }
  G.C_EventUtils = { IsEventValid = function() return true end }
  G.C_PartyInfo = { InviteUnit = noop }
  G.C_UnitAuras = { GetPlayerAuraBySpellID = none }
  G.C_Cursor = { GetCursorItem = none }
  G.C_Container = {
    GetContainerNumSlots = function() return 0 end,
    GetContainerItemLink = none,
    GetContainerItemInfo = none,
  }
  G.C_TradeSkillUI = { GetBaseProfessionInfo = none }
  G.C_XMLUtil = { GetTemplateInfo = none }
  G.C_Map = {
    GetBestMapForUnit = function() return player.mapId end,
    GetPlayerMapPosition = function() return position(0.42, 0.66) end,
    GetMapInfo = function(id)
      if MAPS[id] then return MAPS[id] end
      return { mapID = id, name = "Map " .. tostring(id), mapType = 3, parentMapID = 1415 }
    end,
    GetMapChildrenInfo = function() return {} end,
    GetWorldPosFromMapPos = function() return 0, position(0, 0) end,
  }
  G.C_Item = {
    GetItemInfo = function(id) return Icons.itemInfo(id) end,
    GetItemIconByID = function(id) return Icons.itemIcon(id) end,
    GetItemInfoInstant = function(id) return id, nil, nil, nil, Icons.itemIcon(id) end,
    IsItemGUIDInInventory = function() return false end,
    IsBound = function() return false end,
    GetItemLocation = none,
    GetItemLink = none,
    GetItemGUID = none,
    DoesItemExist = function() return false end,
    RequestLoadItemDataByID = noop,
    GetItemQualityColor = function() return 1, 1, 1 end,
  }
  G.GetItemInfo = G.C_Item.GetItemInfo
  G.GetItemIcon = G.C_Item.GetItemIconByID
  G.ItemLocation = { CreateFromBagAndSlot = function() return {} end }
  G.Enum = {
    UIMapType = { Cosmic = 0, World = 1, Continent = 2, Zone = 3, Dungeon = 4, Micro = 5, Orphan = 6, City = 3 },
    SendAddonMessageResult = { Success = 0 },
    ItemQuality = { Poor = 0, Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5 },
    AddOnRestrictionType = {},
  }
  G.PixelUtil = {
    GetPixelToUIUnitFactor = function() return 1 end,
    SetPoint = function(region, ...) region:SetPoint(...) end,
    SetSize = function(region, w, h) region:SetSize(w, h) end,
    SetWidth = function(region, w) region:SetWidth(w) end,
    SetHeight = function(region, h) region:SetHeight(h) end,
    GetNearestPixelSize = function(v) return v end,
  }
  G.ChatFrameUtil = { SendTell = noop, OpenChat = noop, InsertLink = noop, AddMessageEventFilter = noop }
  G.ChatFrame_AddMessageEventFilter = noop
  G.ChatFrame_SendTell = noop
  G.ChatFrame_OpenChat = noop
  G.ChatEdit_InsertLink = noop
  G.MenuUtil = { CreateContextMenu = noop }
  G.MenuResponse = { Refresh = 1, Close = 2, Open = 3 }
  G.SOUNDKIT = setmetatable({}, { __index = function() return 0 end })
  G.PlaySound = noop
  G.PlaySoundFile = noop
  G.StaticPopupDialogs = {}
  G.StaticPopup_Show = none
  G.StaticPopup_Hide = noop
  G.UISpecialFrames = {}
  G.SlashCmdList = {}
  G.hooksecurefunc = function(target, name, fn)
    if type(target) == "string" then target, name, fn = G, target, name end
    local original = target[name]
    target[name] = function(...)
      local r = { original(...) }
      fn(...)
      return unpack(r)
    end
  end
  G.HideUIPanel = function(frame) if frame then frame:Hide() end end
  G.ShowUIPanel = function(frame) if frame then frame:Show() end end
  G.OpenWorldMap = noop
  G.CreateColor = color
  G.RAID_CLASS_COLORS = RAID_CLASS_COLORS
  G.LOCALIZED_CLASS_NAMES_MALE = CLASS_NAMES
  G.LOCALIZED_CLASS_NAMES_FEMALE = CLASS_NAMES
  G.WOW_PROJECT_CAMELOT = 15
  G.WOW_PROJECT_ID = 15
  G.YES, G.NO, G.OKAY, G.CANCEL, G.CLOSE = "Yes", "No", "Okay", "Cancel", "Close"
  G.ERR_CHAT_PLAYER_NOT_FOUND_S = "No player named '%s' is currently playing."
  G.ERR_TOO_MANY_CHAT_CHANNELS = "You can only be in %d channels at a time."
  G.NUM_CHAT_WINDOWS = 0
  G.BACKPACK_CONTAINER = 0
  G.NUM_BAG_SLOTS = 4
  G.NUM_TOTAL_EQUIPPED_BAG_SLOTS = 4
  G.HBD_PINS_WORLDMAP_SHOW_WORLD = 1
  G.Ambiguate = function(name) return (name:gsub("%-.*$", "")) end
  G.issecretvalue = function() return false end
  G.GetBuildInfo = function() return "1.16.1", "60000", "Nov 1 2026", 16001 end
  G.GetLocale = function() return "enUS" end
  G.GetNormalizedRealmName = function() return "Forever" end
  G.GetMaxLevelForPlayerExpansion = function() return 60 end
  local channels = {}
  G.GetChannelName = function(name)
    local index = channels[tostring(name):upper()]
    if index then return index, name end
    return 0
  end
  G.GetChannelList = function()
    local list = {}
    for name, index in pairs(channels) do
      list[#list + 1] = index
      list[#list + 1] = name
      list[#list + 1] = false
    end
    return unpack(list)
  end
  G.JoinTemporaryChannel = function(name)
    channels[name:upper()] = 5
    Wow.schedule(0.1, function()
      Wow.fire("CHAT_MSG_CHANNEL_NOTICE", "YOU_CHANGED", "", "", "5. " .. name, "", "", 0, 5, name)
    end)
  end
  G.LeaveChannelByName = function(name) channels[name:upper()] = nil end
  G.ListChannelByName = noop
  G.RemoveChatWindowChannel = noop
  G.GetCursorPosition = function() return 0, 0 end
  G.GetCursorInfo = none
  G.ClearCursor = noop
  G.GetInstanceInfo = function() return "Elwynn Forest", "none" end
  G.IsInInstance = function() return false, "none" end
  G.IsInRaid = function() return false end
  G.GetNumGroupMembers = function() return 0 end
  G.GetMoney = function() return 123456 end
  G.GetProfessions = function() return nil end
  G.GetProfessionInfo = none
  G.GetCraftDisplaySkillLine = none
  G.GetTradeSkillLine = none
  G.GetRealZoneText = function() return player.zone end
  G.GetSubZoneText = function() return "" end
  G.GetShapeshiftFormID = none
  G.GetLootSlotInfo = none
  G.GetLootSlotLink = none
  G.GetLootSourceInfo = none
  G.GetNumLootItems = function() return 0 end
  G.IsFishingLoot = function() return false end
  G.InCombatLockdown = function() return false end
  G.IsFlying = function() return false end
  G.IsResting = function() return false end
  G.IsModifiedClick = function() return false end
  G.IsShiftKeyDown = function() return false end
  G.IsControlKeyDown = function() return false end
  G.IsAltKeyDown = function() return false end
  G.IsMouseButtonDown = function() return false end
  G.UnitIsAFK = function() return false end
  G.UnitOnTaxi = function() return false end
  G.UnitExists = function(unit) return unit == "player" end
  G.UnitName = function(unit) if unit == "player" then return player.name, player.lastName end end
  G.UnitGUID = function(unit) if unit == "player" then return player.guid end end
  G.UnitClass = function() return player.className, player.classFilename, 8 end
  G.UnitLevel = function() return player.level end
  G.UnitXP = function() return 4200 end
  G.UnitXPMax = function() return 9000 end
  G.UnitRace = function() return "Human", "Human", 1 end
  G.UnitSex = function() return 3 end
  G.UnitFactionGroup = function() return player.faction, player.faction end
  G.UnitIsDead = function() return false end
  G.UnitIsDeadOrGhost = function() return false end
  G.UnitIsTapDenied = function() return false end
  G.UnitClassification = function() return "normal" end
  G.BFF_DB = dbOverride
  G.BFF_CharacterDB = nil
end

return Api
