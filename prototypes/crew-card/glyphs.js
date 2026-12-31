// PROTOTYPE. The mission glyphs: fills of at most 9 x 9 art pixels, outlined in K, in the Feed glyphs' palette (scripts/camp-art.mjs).
// The first five are the Feed's own, copied here, with a new sack for spare. The rest are new.
(function (root) {
  const PAL = { K: "#0b0a12", S: "#e8b890", s: "#b98465", W: "#fff3c4", Y: "#ffe9a0", G: "#ffd14a", O: "#f0a21c", R: "#c9481c",
    B: "#5a3a24", b: "#3a2518", T: "#8c8796", t: "#5d5966", L: "#70e370", l: "#3fa84a", P: "#f2b8d0", p: "#c97a9a", Z: "#adabb8",
    F: "#7fc4ee", f: "#3f7fb8", N: "#ece8d8", n: "#b9b3a0", A: "#c89a5a", a: "#8f6a3a", r: "#5a1620", h: "#5e3b22", H: "#86562f", V: "#c799ff" };
  const FEED = ["ding", "death", "spare", "given", "profession"];
  const GLYPHS = {
    ding: ["....L....", "...LLl...", "..LLLLl..", ".LLLLLLl.", "LLLLLLLLl", "..LLLLl..", "..LLLLl..", "..LLLLl..", "..LLLLl.."],
    death: ["..NNNNN..", ".NNNNNNn.", "NNNNNNNNn", "NKKNNNKKn", "NKKNNNKKn", "NNNNKNNNn", ".nNNNNNn.", "..NnNnN..", "..n.n.n.."],
    spare: ["..AA.AA..", "..AAAAA..", "...AAA...", "..RRRRR..", "..AAAAa..", ".AWAAAAa.", "AAAAAAAAa", "AAAAAAAAa", ".aaaaaaa."],
    given: ["NNNNNNNNn", "NnNNNNNnn", "NNnNNNnNn", "NNNnVnNNn", "NNNNVNNNn", "nnnnnnnnn"],
    profession: [".NNN.NNN.", "NNnNaNnNN", "NNNNaNNNN", "NNnNaNnNN", "NNNNaNNNN", "aaaaaaaaa", "...aaa..."],

    levelUp: ["....G....", "...GGG...", "..GGOGG..", ".GGO.OGG.", "GGO.G.OGG", "GO.GGG.OG", "..GGOGG..", ".GGO.OGG.", "GGO...OGG"],
    turnIn: ["..GGGGG..", ".GYYGGGO.", ".GGO.GGO.", ".OO..GGO.", "....GGO..", "...GGO...", "...GGO...", ".........", "...GGO..."],
    quest: ["AAAAAAAAA", "aNNNRNNNa", ".NNNRNNN.", ".NNNRNNN.", ".NNNRNNN.", ".NNNNNNN.", ".NNNRNNN.", "aNNNNNNNa", "AAAAAAAAA"],
    boot: [".NNNNN...", ".HHHHA...", ".HHHHA...", ".HHHHA...", ".HHHHHA..", ".HHHHHHHA", ".HHHHHHHH", ".BBBBBBBB", ".BBB....."],
    gryphon: ["A..NNN..A", "AA.NNKGAA", "AAANNNAAA", "AAAHHHAAA", "aAAHHHAAa", ".aAHHHAa.", "..aHHHa..", "...HHH...", "..N.N.N.."],
    hearth: ["..NNNNN..", ".NfffffN.", "NNfNNNfNn", "NNfNfNfNn", "NNfNfffNn", "NNfNNNNNn", ".NfffffNn", ".nNNNNNn.", "..nnnnn.."],
    legacy: ["FF.....FF", "fFF...FFf", ".fFF.FFf.", "..fFFFf..", "...GGG...", "..GWYGO..", "..GYGGO..", "..GGGOO..", "...OOO..."],
    banner: ["aaaaaaaaa", ".FFFFFFf.", ".FFFGFFf.", ".FFGGGFf.", ".FGGWGGf.", ".FFGGGFf.", ".FFFGFFf.", ".FFF.FFf.", ".FF...Ff."],
    gavel: ["....AA...", "...AAAa..", "..AAAa...", ".AAAaA...", "AAAa.AA..", ".Aa...AA.", ".......AA", ".........", "AAAAA...."],
    door: ["...NNN...", ".ZZNNNZZ.", "ZZfffffTT", "ZffFFFffT", "ZfFKKKFfT", "ZfFKKKFfT", "ZfFKKKFfT", "ZfFKKKFfT", "ZfFKKKFfT"],
    boss: ["N.......N", "NN.....NN", "NNNNNNNNN", ".NNNNNNn.", ".KKNNNKK.", ".NRRNRRn.", ".NNNKNNn.", "..NKNKn..", "..N.N.n.."],
    wolf: ["Z.......Z", "ZZ.....ZZ", "ZTZZZZZTZ", "ZZZZZZZZZ", "ZGKZZZKGZ", ".ZZZNZZZ.", ".TZNNNZT.", "..TNKNT..", "...NNN..."],
    elite: ["..LLLLL..", ".LLLLLLL.", "LLLLlLLLL", "LKKLLLKKL", ".LRKlKRL.", ".WLlllLW.", ".WKKKKKW.", ".lWlllWl.", "..lllll.."],
    sword: [".......NN", "......NNn", ".....NNn.", "....NNn..", "A..NNn...", "AANNn....", ".AAA.....", ".BAAA....", "BB......."],
    shield: ["ZZZZZZZZZ", "ZNNNNNNNT", "ZNRRNRRNT", "ZNRRRRRNT", "ZNRRRRRNT", ".ZNRRRNT.", ".ZNNRNNT.", "..ZNNNT..", "...TTT..."],
    potion: ["...AAA...", "...ZZZ...", "...ZNZ...", "..ZRRRZ..", ".ZRRRRRZ.", ".ZRWRRRZ.", ".ZRRRRrZ.", ".ZRRRrrZ.", "..ZZZZZ.."],
    flag: ["A........", "aRRRR....", "aRRRRRRRR", "aRRWWRRRr", "aRRWWRRr.", "aRRRRRRRR", "a....rrrr", "a........", "a........"],
    helmet: ["...RRR...", "..RRRRR..", ".ZZZRZZT.", "ZNZZZZZTT", "ZNZZZZZTT", "ZKKKZKKKT", "ZZZKZKZTT", ".ZZK.KTT.", ".ZZ...TT."],
    duel: ["N.......N", "NN.....NN", ".Nn...NN.", "..Nn.NN..", "...NNn...", "A..NNn..A", ".AN...nA.", ".BAA.AAB.", "BB.....BB"],
    pot: ["..Z...Z..", "...Z...Z.", "..Z...Z..", "TAAAAAAAT", "tTTTTTTTt", ".TZTTTTt.", ".TTTTTTt.", "..Ttttt..", ".RO.RO.R."],
    fish: ["...ff....", "..FFFFf.f", ".FFFFFFFf", "FKFFFFFFf", "FFFFfFFFf", ".NNNNNF.f", "..NN....."],
    hook: ["......RR.", "......ZZ.", "......ZT.", ".N....ZT.", ".NN...ZT.", ".NNN..ZT.", ".N....ZT.", ".ZZ..ZZT.", "..ZZZZT.."],
    leaf: ["...L.....", "..LLl..P.", "..LlL.PYP", "L.Ll...P.", "LLLl..l..", ".LLL.ll..", "..Lll....", "...l.....", "...l....."],
    scroll: [".AAAAAAA.", "ANNNNNNNA", ".NttttNN.", ".NNNNNNN.", ".NtttNNN.", ".NNNNFFN.", ".NttNFfN.", "ANNNNfNNA", ".AAAAAAA."],
    bandage: [".....NNN.", "....NtNtN", "...NNNNtN", "..NNRNNNN", ".NNRRRNN.", "NNNNRNN..", "NtNNNN...", "NtNtN....", ".NNN....."],
    elixir: ["...A...", "..ZZZ..", "..ZNZ..", "..ZLZ..", ".ZLLLZ.", ".ZWLLZ.", ".ZLLLZ.", ".ZLLlZ.", ".ZZZZZ."],
    hat: ["....VV...", "...VVVV..", "...VVV.V.", "..VVVVV..", "..VVYVV..", ".VVVVVVV.", ".GGGGGGO.", "VVVVVVVVV"],
    campfire: ["....O....", "...OO....", "..OOGO...", "..OGGOO..", ".OGYYGO..", ".OGYWYGO.", "..OGYGO..", "BBaBBBaBB", ".BB...BB."],
    bed: [".....FFFF", ".......F.", "B.....F..", "B....FFFF", "BNN......", "BNNRRRRRB", "BRRRRRRRB", "BBBBBBBBB", "B.......B"],
    mug: [".NN.NNN..", "NNNNNNNN.", "ANNANNA..", "AGGAGGAAA", "AGGAGGA.A", "AGGAGGA.A", "AGGAGGAAA", "AGGAGGA..", "aaaaaaa.."],
    heart: [".RR...RR.", "RPPR.RRRR", "RPRRRRRRR", "RRRRRRRRr", ".RRRRRRr.", "..RRRRr..", "...RRr...", "....r...."],
    sweat: ["..GGGGG.F", ".GGGGGGFF", "GGGGGGGFF", "GKKKGKKKO", "GGGGGGGGO", "GGGGGGGGO", "GGKKKKKGO", ".GGGGGGO.", "..OOOOO.."],
    notes: ["..GGGGGGG", "..GGGGGGG", "..G.....G", "..G.....G", "..G...GGG", "..G...GGG", "GGG......", "GGG......"],
    laugh: ["..GGGGG..", ".GGGGGGG.", "GGKGGGKGG", "GKGKGKGKG", "GGGGGGGGO", "GKKKKKKKO", "GGKRRRKGO", ".GGKKKGO.", "..OOOOO.."],
    wave: ["..S.S.S..", "..S.S.S.S", "..S.S.S.S", "..SSSSSSS", "S.SSSSSSS", "SSSSSSSSs", ".SSSSSSs.", "..SSSSs..", "...sss..."],
    rabbit: ["..N..N...", "..NP.NP..", "..NP.NP..", "..NNNNN..", ".NKNNKNn.", ".NNPPNNn.", "..NNNNn..", ".NNNNNNn.", ".NNNNNnn."],
    meal: ["....AAAA.", "...AAAAAA", "..AAWAAAa", "..AAAAAAa", "..AAAAAa.", "...AAaa..", "..NNaa...", "NNN......", ".NN......"],
    fall: ["LLL..G...", "ZT...G...", "Zt...G...", "ZT.G.G.G.", "Zt.GGGGG.", "ZT..GGG..", "Zt...G...", "ZT.......", "Zt......."],
    drown: ["..S.S.S..", "..S.S.S..", "S.SSSSS..", "SSSSSSs..", "..SSSs...", "FF.SSs.FF", "FFFFFFFFF", "fFFfffFFf", "fffffffff"],
    // Parked with their missions: lava, gnoll and billow.
    lava: ["...NNN...", "..NNNNN..", "..NKNKN..", "..NNNNN..", "O..NKN..O", "GO.....OG", "ROOGGOORR", "RRROOORRR", "rRRRRRRRr"],
    gnoll: ["A.......A", "AA.BBB.AA", "aAABBBAAa", ".AAAAAAA.", ".AGAAAGA.", ".AAaaaAA.", "..AKKKA..", "..NaaaN..", "...aaa..."],
    billow: ["...FFFF..", "..FFFFFF.", ".FFWf..FF", ".FFf....F", "FFF......", "FFFf.....", "FFFFff..F", "FFFFFFFFF", "fffffffff"],

    dragon: ["N...N....", "NN.NN....", ".VVVVV...", "VVVGKVVVV", "VVVVVVVKV", "VV.N..N..", "VV...ROGG", "VVV.N..RR", "VVVVV...."],
    firelord: ["...R..R..", "R..RR.RR.", "RR.ROORR.", "RRROOOORR", "RKKOGGKKR", "RKKKGKKKR", "RRGOYOGRR", ".ROKKKOR.", "..RRRRR.."],
    tiger: ["OO.....OO", "OKOOKOOKO", "OOOKKKOOO", "KOOOKOOOK", "OOLOOOLOO", "KOONNNOOK", ".ONNKNNO.", "..NNNNN..", "..N...N.."],
    barrow: ["...lLLl..", "..LLLLLL.", ".LLlLLlLL", "LLAAAAALL", "LAaKKKaAL", "AaKKKKKaA", "AaKKVKKaA", "AaKVVVKaA", "aaKVVVKaa"],
    tree: ["...LLL...", ".LLLLLLL.", "LLLlLLLLl", "LLLLLLlLL", ".lLLBLLl.", "...lBl...", "....B....", "...BBb...", "..BB.Bb.."],
  };
  // One glyph per type of mission: missions that ask for the same thing share it.
  const OF = {
    level: "levelUp", altLevel: "levelUp", quests: "turnIn", quests20: "turnIn", zones: "boot", flights: "gryphon", hearth: "hearth", legacy: "legacy",
    faction: "banner", auctions: "gavel", bought: "gavel",
    dungeon: "door", enter: "door", boss: "boss", rare: "wolf", elite: "elite", kills: "sword", deathless: "shield", potions: "potion",
    battleground: "flag", battleWon: "flag", honor: "helmet", duelWon: "duel",
    skill: "profession", skillTwo: "profession", milestone: "profession", secondary: "pot", fish: "fish", fish40: "fish", fishTypes: "hook",
    gather: "leaf", recipe: "scroll", bandages: "bandage", elixir: "elixir",
    look: "hat", offer: "spare", together: "quest", camped: "campfire", rest: "bed", letter: "given", drinks: "mug",
    hugElite: "heart", facepalmDeath: "sweat", violinKill: "notes", lolDungeon: "laugh", waveZones: "wave", critters: "rabbit", meals: "meal",
    die: "death", fall: "fall", drown: "drown",
    epicDungeons: "door", epicRares: "wolf", epicRareElite: "elite", epicDeathless: "shield", epicQuests: "turnIn", epicKills: "sword",
    epicFish: "fish", epicPagle: "hook", epicSkill: "profession",
    raidAny: "boss", raidMoltenCore: "firelord", raidOnyxia: "dragon", raidZulGurub: "tiger", raidBarrow: "barrow", raidHyjal: "tree",
  };
  function outlined(rows) {
    const w = rows[0].length, at = (x, y) => (rows[y] && rows[y][x] && rows[y][x] !== "." ? rows[y][x] : null), out = [];
    for (let y = -1; y <= rows.length; y++) {
      let line = "";
      for (let x = -1; x <= w; x++) {
        let near = false;
        for (let j = -1; j <= 1; j++) for (let i = -1; i <= 1; i++) if (at(x + i, y + j)) near = true;
        line += at(x, y) || (near ? "K" : ".");
      }
      out.push(line);
    }
    return out;
  }
  const api = { PAL, FEED, GLYPHS, OF, outlined };
  if (typeof module !== "undefined") module.exports = api; else root.Glyphs = api;
})(this);
