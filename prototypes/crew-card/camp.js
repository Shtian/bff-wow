// PROTOTYPE. What a finished card could bring to the Camp for a week. Draws on the addon's own backdrop and sprites; only PIECES is new art.
(function (root) {
  const { PAL, outlined } = root.Glyphs;
  const W = 213, H = 40, FIRE = 106;
  const PIECES = {
    table: ["....RR...........N....", "...RrRR..GG..Y..NNN...", "..RRRRRR.GGN.Y.NAAAN..", "AAAAAAAAAAAAAAAAAAAAAA", "aNNaNNaNNaNNaNNaNNaNNa", ".BB................BB.", ".BB................BB.", ".BB................BB."],
    whelp: ["........N.N...", "........LLLL..", "..ll....LKLLL.", ".llll...LLLLNN", ".lllll..LLL...", "..lllll.LLl...", "...lllLLLLl...", "L...LLLNNLl...", "LL..LLLNNNl...", ".LLLLLLNNLl...", "..LLLLL.LLL..."],
    fair: ["..........G..........", "..........R..........", ".........RNR.........", "........RRNRR........", ".......RRNNNRR.......", ".....RRRNNNNNRRR.....", "...RRRRNNNRNNNRRRR...", ".RRRRRNNNRRRNNNRRRRR.", "RRRRNNNNRRRRRNNNNRRRR", "R.RRN.NNR.RRN.NNR.RRR", ".RRNNRRNNbbbNNRRNNRR.", ".RRNNRRNbKKKbNRRNNRR.", ".RRNNRRNbKKKbNRRNNRR.", ".RRNNRRNbKKKbNRRNNRR.", ".RRNNRRNbKKKbNRRNNRR."],
    balloon: [".RRR.", "RPRRR", "RRRRR", ".RRR.", "..r.."],
    lute: [".......BB", "......AB.", ".AA..A...", "AAAAA....", "AAKAA....", "AAAAA....", ".AAA....."],
    note: ["..GG", "..G.", "GGG.", "GG.."],
    hat: ["..G..", "..P..", ".PPF.", ".PFP.", "PFPPF", "FPPFP"],
  };
  const PRIZES = [["feast", "A feast"], ["bard", "A bard drops by"], ["lights", "Northern lights"], ["whelp", "A whelp moves in"], ["hats", "Party hats for everyone"], ["fair", "The fair comes to town"], ["fire", "Green fire"], ["fireworks", "Fireworks"], ["gold", "Epic: a golden whelp and a golden fire"]];
  let sheet, back;
  const rows = (ctx, grid, x, bottom) => grid.forEach((row, j) => [...row].forEach((ch, i) => { if (ch !== ".") { ctx.fillStyle = PAL[ch]; ctx.fillRect(x + i, H - bottom - grid.length + j, 1, 1); } }));
  const tint = document.createElement("canvas");
  function sprite(ctx, name, x, bottom, o = {}) {
    const [sx, sy, w, h] = root.SPRITES[name];
    tint.width = w; tint.height = h; const t = tint.getContext("2d");
    t.drawImage(sheet, sx, sy, w, h, 0, 0, w, h);
    if (o.color) { t.globalCompositeOperation = "multiply"; t.fillStyle = o.color; t.fillRect(0, 0, w, h); t.globalCompositeOperation = "destination-in"; t.drawImage(sheet, sx, sy, w, h, 0, 0, w, h); }
    if (o.fel) { const d = t.getImageData(0, 0, w, h); for (let i = 0; i < d.data.length; i += 4) { const g = d.data[i + 1]; d.data[i + 1] = d.data[i + 2]; d.data[i] = g; d.data[i + 2] = g * 0.6; } t.putImageData(d, 0, 0); }
    ctx.save(); ctx.translate(o.flip ? x + w : x, H - bottom - h); if (o.flip) ctx.scale(-1, 1); ctx.drawImage(tint, 0, 0); ctx.restore();
  }
  const GILD = { L: "G", l: "O", N: "W" };
  // state: { prize, members: [{ color, asleep }] }
  function draw(canvas, s, tick = 0) {
    canvas.width = W; canvas.height = H;
    const ctx = canvas.getContext("2d"), is = (p) => s.prize === p, dot = (color, x, y, w = 1, h = 1) => { ctx.fillStyle = color; ctx.fillRect(Math.round(x), Math.round(y), w, h); };
    ctx.drawImage(back, 256 - FIRE, back.height - H, W, H, 0, 0, W, H);
    if (is("lights")) for (let x = 0; x < W; x++) for (const [i, color] of [[0, "#70e370"], [1, "#c799ff"], [2, "#7fc4ee"]]) {
      const y = 3 + i * 4 + Math.round(2.5 * Math.sin(x / 15 + tick / 9 + i) + 1.5 * Math.sin(x / 6 - tick / 13)), tall = 5 + Math.round(2 * Math.sin(x / 4 + i * 2 + tick / 7));
      for (let j = 0; j < tall; j++) if ((x + y + j) % 2 === 0) { ctx.globalAlpha = 0.6 * (1 - j / tall); dot(color, x, y + j); ctx.globalAlpha = 1; }
    }
    if (is("fireworks")) for (let k = 0; k < 4; k++) {
      const at = (tick + k * 7) % 28, n = Math.floor((tick + k * 7) / 28), cx = 24 + ((n * 67 + k * 47) % 165), cy = 8 + ((n + k) % 3) * 3, color = [PAL.G, PAL.P, PAL.F, PAL.L][(n + k) % 4];
      if (at < 8) dot(PAL.Y, cx, H - 14 - (at / 8) * (H - 14 - cy)); else if (at < 18) for (let a = 0; a < 12; a++) { const reach = Math.min(7, at - 7), t = (a * Math.PI) / 6; dot(at > 14 && a % 2 ? PAL.W : color, cx + Math.cos(t) * reach, cy + Math.sin(t) * reach * 0.8 + (at > 13 ? at - 13 : 0) / 2); }
    }
    if (is("fair")) { rows(ctx, outlined(PIECES.fair), 142, 12); rows(ctx, outlined(PIECES.fair.map((r) => r.replace(/R/g, "f"))), 48, 12);
      [[172, 6], [40, 3], [128, 9]].forEach(([x, y], i) => { const up = y + Math.round(Math.sin(tick / 6 + i)); for (let j = up + 6; j < 26; j++) dot(PAL.n, x + 3, j); rows(ctx, outlined(PIECES.balloon.map((r) => (i === 1 ? r.replace(/R/g, "G").replace(/r/g, "O") : r))), x, H - up - 7); }); }
    if (is("feast")) { rows(ctx, outlined(PIECES.table), 136, 11); rows(ctx, outlined(PIECES.table), 53, 11); }
    let left = FIRE - 12, right = FIRE + 12, side = 0;
    const place = (w) => { const isRight = side++ % 2 === 1, x = isRight ? right : left - w; if (isRight) right += w + 5; else left -= w + 5; return [x, isRight]; };
    const members = is("bard") ? [...s.members.slice(0, 2), { color: "#70b860", bard: 1 }, ...s.members.slice(2)] : s.members;
    members.forEach((m) => {
      const [x, isRight] = place(m.asleep ? 18 : 12), lively = is("feast") || is("bard") || is("gold");
      let headX = x + 3, headY = 14;
      if (m.asleep) {
        const breath = (tick >> 3) % 2 ? "2" : ""; sprite(ctx, "asleepCloth" + breath, x, 2, { color: m.color, flip: isRight }); sprite(ctx, "asleep" + breath, x, 2, { flip: isRight });
        headX = isRight ? x + 10 : x + 1; headY = 7;
      } else {
        const up = lively && (tick + side * 3) % 12 < 4 ? "hop" : "seated"; sprite(ctx, "seat", x - 1, 1);
        sprite(ctx, up + "Cloth", x, 3, { color: m.color, flip: isRight }); sprite(ctx, up, x, 3, { flip: isRight });
        if (up === "hop") headY++;
      }
      if (is("hats")) rows(ctx, outlined(PIECES.hat), headX, headY);
      if (m.bard) { rows(ctx, outlined(PIECES.lute), x + 1, 4); for (let k = 0; k < 3; k++) { const t = (tick + k * 8) % 24; ctx.globalAlpha = t > 18 ? 0.4 : 1; rows(ctx, PIECES.note, x + 2 + k * 5 + Math.round(Math.sin(t / 3)), 17 + Math.floor(t / 2)); ctx.globalAlpha = 1; } }
    });
    if (is("whelp") || is("gold")) { const [x] = place(16), rise = (tick >> 3) % 2, skin = is("gold") ? PIECES.whelp.map((r) => r.replace(/[LlN]/g, (c) => GILD[c])) : PIECES.whelp;
      rows(ctx, outlined(skin), x, 2); if (rise) dot(is("gold") ? PAL.Y : PAL.Z, x + 16, H - 11 - (tick % 8) / 2, 2, 1); }
    sprite(ctx, "logs", FIRE - 7, 1);
    const n = (tick % 3) + 1; if (is("feast") || is("gold")) sprite(ctx, "bonfire" + n, FIRE - 6, 3); else sprite(ctx, (is("fire") ? "flare" : "fire") + n, FIRE - 5, 3, { fel: is("fire") });
    if (is("gold") || is("fire")) for (let i = 0; i < 12; i++) { const y = 27 - ((i * 11 + tick) % 27), x = FIRE + Math.round(Math.sin(i * 2.4 + y / 5) * (5 + i)); ctx.globalAlpha = y / 27; dot(is("fire") ? PAL.L : [PAL.G, PAL.W][i % 2], x, y); ctx.globalAlpha = 1; }
  }
  async function load(assets) {
    const image = (src) => new Promise((done) => { const i = new Image(); i.onload = () => done(i); i.src = src; });
    [sheet, back] = await Promise.all([image(assets.sheet), image(assets.backdrop)]);
  }
  root.Camp = { PRIZES, load, draw, W, H };
})(this);
