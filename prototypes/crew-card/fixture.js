// node fixture.js > ../../tests/fixtures/crew-card-draws.txt: cards for the addon's tests, "code week 60? squares".
const Card = require("./rules.js");
for (const code of ["7K3Q-M9TA", "0000-0000", "ZZZZ-ZZZZ", "AB12-CD34"])
  for (let week = 2970; week < 2994; week++)
    for (const sixty of [false, true]) console.log(code, week, sixty ? "60" : "-", Card.draw(code, week, sixty).join(","));
