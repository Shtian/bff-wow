local _, ns = ...

local CrewMenu = {}
ns.CrewMenu = CrewMenu

local core

local function say(reason)
  if reason and ns.MESSAGES[reason] then ns.say(ns.MESSAGES[reason]) end
end

local function run(command)
  return function()
    local _, reason = command()
    say(reason)
  end
end

local function locked(element, row, crews)
  if not row.locked then return end
  element:SetEnabled(false)
  element:SetTooltip(function(tooltip) tooltip:AddLine(crews.lockedText, 1, 1, 1, true) end)
end

local function addLeft(parent, crews)
  for _, row in ipairs(crews.left) do
    local item = parent:CreateButton(row.leftLine)
    locked(item:CreateButton("Rejoin", run(function() return core:rejoinCrew(row.id) end)), row, crews)
    item:CreateButton("Delete…", function()
      ns.Dialog.show({
        title = "Delete Crew",
        text = ("Delete %s? Its Feed, goals and records on this computer are gone for good."):format(row.label),
        accept = "Delete",
        onAccept = run(function() return core:deleteLeftCrew(row.id) end),
      })
    end)
  end
end

function CrewMenu.show(owner)
  local crews = core:crews()
  MenuUtil.CreateContextMenu(owner, function(_, root)
    root:CreateTitle("Your Crews")
    for _, row in ipairs(crews.list) do
      local radio = root:CreateRadio(row.label, function() return row.current end,
        run(function() return core:switchCrew(row.id) end))
      locked(radio, row, crews)
    end
    root:CreateDivider()
    if crews.current then
      root:CreateButton("Rename this Crew…", function()
        ns.Dialog.show({
          title = "Name this Crew",
          text = "Only you see the name.",
          edit = crews.current.renamed and crews.current.label or "",
          accept = "Save name",
          primary = true,
          alt = crews.current.renamed and "Reset name" or nil,
          onAlt = run(function() return core:renameCrew(nil) end),
          onAccept = function(label)
            local _, reason = core:renameCrew(label)
            say(reason)
          end,
        })
      end)
      locked(root:CreateButton("Start or join another Crew…", run(function()
        local ok, reason = core:startAnother()
        if ok then ns.Panel.show("roster") end
        return ok, reason
      end)), { locked = crews.locked }, crews)
    end
    if #crews.left > 0 then addLeft(root:CreateButton("Left Crews"), crews) end
  end)
end

function CrewMenu.showLeft(owner)
  local crews = core:crews()
  MenuUtil.CreateContextMenu(owner, function(_, root)
    root:CreateTitle("Left Crews")
    addLeft(root, crews)
  end)
end

function CrewMenu.start(theCore)
  core = theCore
end
