local Icons = { wanted = {} }

local ok, items = pcall(require, "items")
if not ok then items = {} end

Icons.FILE_IDS = {
  [136240] = "trade_alchemy", [136246] = "trade_herbalism", [136248] = "trade_mining",
  [136241] = "trade_blacksmithing", [136249] = "trade_tailoring", [134366] = "inv_misc_pelt_wolf_01",
  [136244] = "trade_engraving", [136243] = "trade_engineering", [136247] = "inv_misc_armorkit_17",
  [135966] = "spell_holy_sealofsacrifice", [136245] = "trade_fishing", [133971] = "inv_misc_food_15",
}

local function itemId(value)
  return tonumber(value) or tonumber(tostring(value):match("item:(%d+)"))
end

function Icons.itemInfo(value)
  local id = itemId(value)
  local item = items[id]
  if not item then
    if id then Icons.wanted[id] = true end
    return nil
  end
  return item.name, "|cff" .. "ffffff|Hitem:" .. id .. "|h[" .. item.name .. "]|h|r", item.quality, item.level or 1,
    1, "Miscellaneous", "Junk", 1, "", "Interface\\Icons\\" .. item.icon, 0
end

function Icons.itemIcon(value)
  local id = itemId(value)
  local item = items[id]
  if not item then
    if id then Icons.wanted[id] = true end
    return nil
  end
  return "Interface\\Icons\\" .. item.icon
end

Icons.STAND_INS = {
  ["interface\\targetingframe\\ui-targetingframe-skull"] = "inv_misc_bone_humanskull_01",
  ["interface\\targetingframe\\ui-raidtargetingicon_1"] = "spell_holy_powerinfusion",
  ["interface\\friendsframe\\ui-toast-friendrequesticon"] = "inv_misc_groupneedmore",
  ["interface\\friendsframe\\ui-toast-friendonlineicon"] = "inv_misc_grouplooking",
  ["interface\\buttons\\ui-grouploot-pass-up"] = "inv_misc_questionmark",
  ["interface\\gossipframe\\vendorgossipicon"] = "inv_misc_bag_08",
  ["interface\\minimap\\tracking\\mailbox"] = "inv_letter_15",
}

function Icons.standIn(file)
  local name = type(file) == "string" and Icons.STAND_INS[file:lower()]
  return name and "Interface\\Icons\\" .. name or nil
end

function Icons.nameOf(file)
  if type(file) == "number" then return Icons.FILE_IDS[file] end
  return nil
end

return Icons
