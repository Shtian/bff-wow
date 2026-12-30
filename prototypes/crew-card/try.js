// PROTOTYPE. node try.js: checks the draw, then how often made-up Crews finish the card. Hours are guesses.
const Card = require("./rules.js"), assert = require("assert");
const { HOUR, DAY } = Card, W0 = Card.weekOf(Date.UTC(2026, 11, 30) / 1000);
const last = {}, gaps = {};
for (let w = W0; w < W0 + 600; w++) {
  const ids = Card.draw("EMBER-FOX", w);
  assert.deepEqual(ids, Card.draw("EMBER-FOX", w)); assert.equal(new Set(ids).size, 9); assert.equal(ids.filter((id) => id !== "fire" && !id.startsWith("epic")).length, 8);
  for (const id of ids) if (id !== "fire" && !id.startsWith("epic")) { if (last[id]) gaps[w - last[id]] = (gaps[w - last[id]] || 0) + 1; last[id] = w; }
}
console.log("weeks between the same square", gaps, "squares used", Object.keys(last).length);
let epics = 0, raids = 0, same = 0; const cards = new Set();
for (let w = W0; w < W0 + 400; w++) {
  const with60 = Card.draw("EMBER-FOX", w, true), without = Card.draw("EMBER-FOX", w);
  assert.deepEqual(with60.filter((_, i) => i !== 4), without.filter((_, i) => i !== 4));
  if (with60[4] !== "fire") epics++; if (with60[4].startsWith("raid")) raids++; assert(!without[4].startsWith("raid"));
  cards.add(without.filter((_, i) => i !== 4).sort().join());
}
console.log("400 weeks:", epics, "epics,", raids, "of them raids once someone is 60;", cards.size, "different cards");
const all = Object.values(Card.DECK).flatMap((g) => g.squares), src = (f) => all.filter(f).length;
console.log(all.length, "squares:", src((s) => s.from === "bff"), "seen by BFF,", src((s) => typeof s.from === "number"), "from the game's statistics,", src((s) => s.from === "new"), "need new watching");
const F = [[9, 4], [5, 2], [20, 6], [7, 3], [4, 2], [12, 5], [6, 3], [3, 1], [10, 4], [5, 2], [8, 3], [25, 7], [4, 2], [7, 3], [6, 2]];
const CREWS = { "alone, 4 h": [[4, 2]], "alone, 8 h": [[8, 3]], "alone, 15 h": [[15, 5]], "two": [[10, 4], [5, 2]], "one keen, three casual": [[30, 7], [6, 3], [5, 2], [4, 2]], "five": F.slice(0, 5), "eight": F.slice(0, 8), "fifteen": F };
const pct = (x) => (Math.round(x * 100) + "%").padStart(9), N = 3000;
console.log("".padEnd(24), "finished   by Wed  squares  on the card  colours per square");
for (const [name, crew] of Object.entries(CREWS)) {
  let full = 0, wed = 0, count = 0, on = 0, colours = 0;
  for (let i = 0; i < N; i++) {
    const w = W0 + i % 50, code = "C" + i, ids = Card.draw(code, w).filter((_, i) => i !== 4);
    const recs = crew.map(([hours, days], m) => {
      const h = hours * (.5 + Math.random()), each = h / days, d = {};
      const which = [0, 1, 2, 3, 4, 5, 6].map((x) => [Math.random() - (x >= 4 ? .35 : 0), x]).sort((a, b) => a[0] - b[0]).slice(0, days).map((x) => x[1]).sort();
      for (const id of ids) {
        const need = Card.SQUARES[id].hours * (.4 - Math.log(Math.random()) * .9);
        if (need < h) { const k = Math.floor(need / each); d[id] = Math.floor(Card.startOf(w) + which[k] * DAY + 18 * HOUR + (need - k * each) * HOUR); }
      }
      return { id: "m" + m, card: { w, d } };
    });
    const v = Card.card(code, w, recs), cut = Card.startOf(w) + 3 * DAY;
    full += v.full; count += v.count; on += v.joined.length / crew.length; colours += v.squares.reduce((n, s) => n + (s === v.squares[4] ? 0 : s.by.length), 0) / 8;
    wed += Card.card(code, w, recs.map((r) => ({ id: r.id, card: { w, d: Object.fromEntries(Object.entries(r.card.d).filter(([, t]) => t < cut)) } }))).full;
  }
  console.log(name.padEnd(23), pct(full / N), pct(wed / N), (count / N).toFixed(1).padStart(8), pct(on / N).padStart(12), (colours / N).toFixed(1).padStart(12));
}
