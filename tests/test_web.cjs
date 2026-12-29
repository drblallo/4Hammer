// Plays the web page of the game with the mouse in headless Chromium, until
// the battle ends or the seconds are over:
//
//     ninja web && node tests/test_web.cjs build/web [--seconds N] [--screenshot FILE]
//
// It needs playwright. Every click lands on the middle of a widget and must
// change what the game, or the selection, says.
const fs = require("fs");
const http = require("http");
const path = require("path");
const { chromium } = require("playwright");

const [root, ...rest] = process.argv.slice(2);
const option = (name, otherwise) => (rest.includes(name) ? rest[rest.indexOf(name) + 1] : otherwise);
const seconds = Number(option("--seconds", 60));
const types = { ".html": "text/html", ".js": "text/javascript", ".mjs": "text/javascript", ".wasm": "application/wasm" };
// the buttons that end a phase or refuse an occasion, which are clicked less
// often so that more of the game is played
const ends = /^(Done|End|Finish|Skip|No|Nothing|Pass|Cancel|Restart|Go on|Keep)\b/;

const server = http.createServer((request, response) => {
  const name = new URL(request.url, "http://x").pathname;
  fs.readFile(path.join(root, name === "/" ? "index.html" : name), (error, data) => {
    response.writeHead(error ? 404 : 200, { "Content-Type": types[path.extname(name)] ?? "text/html" });
    response.end(data);
  });
});

let seed = 7;
const random = () => (seed = (seed * 48271) % 2147483647) / 2147483647;

server.listen(0, "127.0.0.1", async () => {
  const browser = await chromium.launch();
  const problems = [];
  const page = await browser.newPage({ viewport: { width: 1500, height: 900 } });
  page.on("pageerror", (error) => problems.push(`page error: ${error.message}`));
  await page.goto(`http://127.0.0.1:${server.address().port}/`);
  // before the page sets it, game is the canvas, by its id
  await page.waitForFunction(() => window.game?.state, null, { timeout: 30000 });

  const settled = () => page.waitForFunction(() => !game.state.busy, null, { timeout: 30000 });
  const snapshot = () => page.evaluate(() => JSON.stringify([game.state.version, game.state.selection]));
  // the widgets that take a click at their middle, with what they are
  const targets = () => page.evaluate(async () => {
    const { prepare } = await import("./base.mjs");
    const { state, ctx } = game;
    const { items, as_text } = await import("./base.mjs");
    // the texts of the orders without a place on the table, in the order of
    // their buttons
    const orders = items(state.rl.choices(state.game).list).map((order) => as_text(order.text));
    const label = (node) => (node.indices.length === 1 && !node.constructor.name.includes("Reserve") && orders[node.indices[0]]) || node.constructor.name;
    const found = ctx.targets.flatMap((node) => node.buttons.filter((button) => button !== 0)
      .map((button) => ({ node, button, effect: prepare(state, node, button) }))
      .filter(({ effect }) => effect !== null));
    const inside = ({ x, y, w, h }, px, py) => px >= x && py >= y && px < x + w && py < y + h;
    return found.filter(({ node, button }, i) => {
      const { x, y, w, h } = node.rect;
      return !found.slice(i + 1).some((other) => other.button === button && inside(other.node.rect, x + w / 2, y + h / 2));
    }).map(({ node, button, effect }) => ({
      // an order that game_orders.rl chooses is of any type
      name: effect instanceof state.rl.AnyGameAction ? label(node) : node.constructor.name, button, rect: node.rect,
    }));
  });

  const start = Date.now();
  let clicks = 0;
  let done = false;
  while (!done && problems.length === 0 && Date.now() - start < seconds * 1000) {
    await settled();
    done = await page.evaluate(() => Boolean(game.state.is_done()));
    if (done) break;
    const all = await targets();
    if (all.length === 0) {
      problems.push("nothing can be clicked");
      break;
    }
    const names = [...new Set(all.map(({ name }) => name))];
    const kept = names.filter((name) => !ends.test(name) || random() < 0.1);
    const name = (kept.length ? kept : names)[Math.floor(random() * (kept.length || names.length))];
    const same = all.filter((target) => target.name === name);
    const { rect, button } = same[Math.floor(random() * same.length)];
    const before = await snapshot();
    const shown = await page.evaluate(() => parseFloat(document.getElementById("game").style.width));
    const box = await page.locator("#game").boundingBox();
    // the canvas can be drawn with more pixels than it is shown with
    const scale = box.width / shown;
    await page.mouse.click(box.x + (rect.x + rect.w / 2) * scale, box.y + (rect.y + rect.h / 2) * scale, { button: button === 3 ? "right" : "left" });
    await settled();
    if (before === (await snapshot())) problems.push(`a click on ${name} did nothing`);
    clicks++;
    if (clicks === Number(option("--at", 60)) && option("--screenshot")) await page.screenshot({ path: option("--screenshot") });
  }
  const round = await page.evaluate(() => Number(game.state.game.board.current_round.value) + 1);
  console.log(`${clicks} clicks, ${done ? "the battle ended" : `round ${round}`}`);
  for (const problem of problems) console.log(`FAIL: ${problem}`);
  await browser.close();
  server.close();
  process.exitCode = problems.length || clicks === 0 ? 1 : 0;
});
