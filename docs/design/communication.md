# Reusing addon whispers

The four files in `Comm/` can load into another addon's private Lua table. They do not import BFF, know the Crew channel, or read SavedVariables. The inventory example in `tests/comm_spec.lua` loads those files alone, delivers a full inventory out of order, changes one field and delivers a single compact packet.

## Loading and sending

Load LibStub, LibSerialize, LibDeflate and ChatThrottleLib, then Framing, Outbox, Payload and Whispers in manifest order. Each sender and receiver must agree on the prefix, message formats and the application rules for accepting updates.

```lua
local _, ns = ...
local wire = ns.Whispers.new("Inventory", {
  key = string.lower,
  name = tostring,
  received = function(text, sender)
    local items = ns.Payload.decode(text)
    if type(items) == "table" then showInventory(sender, items) end
  end,
})
wire:listen()
C_Timer.NewTicker(1, function() wire:tick() end)
wire:send({ "Bob-Realm" }, function() return ns.Payload.encode(inventory) end)
```

Use a unique addon prefix. The host selects recipients, checks messaging restrictions and decides whom to trust. For additional filtering, pass a callback to `listen` that calls `wire:receive(text, sender)` only for accepted messages. The `key` function identifies a queue and reassembly stream. The `name` function gives the application its preferred name for callbacks and compact recipient lookup.

`send(names, encode, shorter, progress, kind)` calls the full encoder at most once. A non-nil kind lets a newer waiting update replace an unsent one of the same kind for the same recipient. Omit it for events that must stay distinct. Progress reports queueing and completion of the local send. Only a reply can confirm receipt. Optional handlers include `queued`, `chunk`, `failed` and `lost`. Call `forget(key)` on departure and `clear()` on disconnect.

## Compact updates

For a shared baseline, call `Payload.delta(previous, current)` with two stable strings from `Payload.serialize`. Wrap the result with `Payload.packet("I", delta)`. A nil packet means to use full delivery. Supply a compact alternative to `send` as `{ text = packet, peers = { Bob = true } }`. Reserve a distinct one-byte tag for each compact type and put a separate marker on full values so the receiver can distinguish them after reassembly. The chunk prefix is reserved for framing.

The receiver calls `Payload.restore(previous, Payload.body(packet))` after checking the tag and body. If the dictionary is missing or different, keep the last good value and request a full copy. Validate the result and its owner before applying it. A fingerprint can signal disagreement but cannot authenticate the sender.

## BFF responsibilities

`Game/ChannelLink.lua` supplies presence, lockdown, sender names and admission. `Core/Codec.lua` owns the full message version. `Core/Compact.lua` selects eligible peers, tracks the previous published record and defines the four message formats. Gossip schedules retries and Ledger decides which records to keep. These policies stay with the addon when extracting the four files.
