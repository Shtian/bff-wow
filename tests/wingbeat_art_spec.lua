local function sheet()
  local ns = {}
  assert(loadfile("UI/CampSheet.lua"))("BFF", ns)
  return ns.CampSheet
end

describe("The Camp's wingbeat art", function()
  for _, mount in ipairs({ "griffin", "windRider" }) do
    it("has every frame of the " .. mount .. "'s wingbeat, each as wide as its glide so the mount's room holds",
      function()
        local sprites = sheet().sprites
        local glide = sprites[mount .. "Wing"]
        for _, frame in ipairs({ "WingUp", "WingHigh", "WingDown" }) do
          local sprite = sprites[mount .. frame]
          assert.is_truthy(sprite, mount .. frame)
          assert.equal(glide[3], sprite[3], mount .. frame)
        end
      end)
  end
end)
