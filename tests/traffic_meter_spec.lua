local ns = require("tests.load")()
local Traffic = ns.Traffic

describe("Live outgoing traffic", function()
  it("prices compact sends against every header in the full encoding", function()
    local meter = Traffic.new()
    local framing = ns.Framing.new({})
    local expected, count = 0, 0
    for _, size in ipairs({ 247, 248, 494, 495 }) do
      local chunks = framing:split(string.rep("x", size))
      for _, chunk in ipairs(chunks) do expected = expected + #chunk end
      count = count + #chunks
      meter:record(4, "Bob", "Dabc", size)
    end
    assert.same({ expected, count, 16, 4, 4 }, { meter.full, meter.fullChunks, meter.sent, meter.chunks, meter.compact })
    assert.same({ name = "Bob", kind = "DATA", full = 519, sent = 4 }, meter.last)
  end)

  it("counts full chunks at actual cost and shares the scale even when a compact update is bigger", function()
    local meter = Traffic.new()
    meter:record(3, "Bob", "G1234567890", 1)
    meter:record(4, "Cat", "2|hello")
    local bins, peak = meter:history(5)
    assert.equal(11, peak)
    assert.equal(9, bins[Traffic.BARS - 1].full)
    assert.equal(7, bins[Traffic.BARS].full)
    assert.equal(7, bins[Traffic.BARS].sent)
    assert.same({ 16, 18, 2, 1 }, { meter.full, meter.sent, meter.chunks, meter.compact })
  end)

  it("expires old bars after a gap without losing totals or growing the buffer", function()
    local meter = Traffic.new()
    meter:record(0, "Bob", "Wall", 40)
    local bins = meter:history(119)
    assert.equal(48, bins[1].full)
    local _, peak = meter:history(120)
    assert.equal(0, peak)
    meter:record(3600, "Cat", "Gx", 30)
    bins, peak = meter:history(3600)
    assert.equal(38, peak)
    assert.equal(2, bins[Traffic.BARS].sent)
    assert.equal(86, meter.full)
    assert.equal(Traffic.BARS, #meter.bins)
  end)
end)
