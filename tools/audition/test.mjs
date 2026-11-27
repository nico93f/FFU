// The listening page driven in headless Chromium over the DevTools protocol:
// every key, the verdicts and notes reaching feedback.json, the A switch, an
// address naming a proposal. Run by `tools/audition.sh --page-test`, which
// serves a made-up batch of three proposals from a scratch folder; this file
// knows that batch. Audio is replaced by an OfflineAudioContext before the
// page runs, so nothing can sound; Chromium is headless and muted besides.
//
//   node tools/audition/test.mjs URL FEEDBACK_JSON PROFILE_DIR
import { spawn } from "node:child_process";
import { existsSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { setTimeout as wait } from "node:timers/promises";

const [url, feedbackPath, profile] = process.argv.slice(2);
const BATCH = "2026-01-02-test";
const browser = spawn(
  process.env.CHROMIUM || "chromium",
  [
    "--headless=new", "--mute-audio", "--disable-gpu", "--no-first-run", "--hide-scrollbars",
    `--user-data-dir=${profile}`, "--remote-debugging-port=0", "--window-size=1440,1000", "about:blank",
  ],
  { stdio: ["ignore", "ignore", "ignore"] },
);

let failures = 0;
function expect(condition, what) {
  console.log(`${condition ? "ok  " : "FAIL"}  ${what}`);
  if (!condition) failures++;
}
function finish(code) {
  browser.kill();
  process.exit(code);
}

// Chromium writes the port it chose into the profile.
let target = null;
for (let i = 0; i < 100 && !target; i++) {
  await wait(100);
  const file = join(profile, "DevToolsActivePort");
  if (!existsSync(file)) continue;
  const port = readFileSync(file, "utf8").split("\n")[0];
  try {
    const list = await (await fetch(`http://127.0.0.1:${port}/json/list`)).json();
    target = list.find((entry) => entry.type === "page");
  } catch {
    // Not answering yet.
  }
}
if (!target) {
  console.log("FAIL  headless Chromium did not start");
  finish(1);
}

const socket = new WebSocket(target.webSocketDebuggerUrl);
await new Promise((resolve) => socket.addEventListener("open", resolve));
let lastId = 0;
const pending = new Map();
const errors = [];
socket.addEventListener("message", (event) => {
  const message = JSON.parse(event.data);
  if (message.id && pending.has(message.id)) {
    pending.get(message.id)(message);
    pending.delete(message.id);
  } else if (message.method === "Runtime.exceptionThrown") {
    const details = message.params.exceptionDetails;
    errors.push(details.exception?.description || details.text);
  } else if (message.method === "Runtime.consoleAPICalled" && message.params.type === "error") {
    errors.push(message.params.args.map((arg) => arg.value ?? arg.description).join(" "));
  }
});
function send(method, params = {}) {
  return new Promise((resolve) => {
    const id = ++lastId;
    pending.set(id, resolve);
    socket.send(JSON.stringify({ id, method, params }));
  });
}
async function evaluate(expression) {
  const reply = await send("Runtime.evaluate", { expression, returnByValue: true, awaitPromise: true });
  if (reply.result.exceptionDetails) throw new Error(JSON.stringify(reply.result.exceptionDetails));
  return reply.result.result.value;
}
async function key(name) {
  const text = name.length === 1 ? name : undefined;
  const codes = { Enter: 13, Escape: 27, ArrowDown: 40, ArrowUp: 38, " ": 32, "?": 191 };
  const keyCode = codes[name] || (text ? text.toUpperCase().charCodeAt(0) : 0);
  await send("Input.dispatchKeyEvent", { type: text ? "keyDown" : "rawKeyDown", key: name, text, windowsVirtualKeyCode: keyCode });
  await send("Input.dispatchKeyEvent", { type: "keyUp", key: name, windowsVirtualKeyCode: keyCode });
}
async function until(expression, ms = 3000) {
  for (let waited = 0; waited < ms; waited += 50) {
    if (await evaluate(expression)) return true;
    await wait(50);
  }
  return false;
}
const feedback = () => JSON.parse(readFileSync(feedbackPath, "utf8"));
const entry = (id) => feedback()[`${BATCH}/${id}`] || {};
const title = () => evaluate("document.querySelector('#title').textContent");
const playing = () => evaluate("document.body.classList.contains('playing')");

await send("Runtime.enable");
await send("Page.enable");
await send("Page.addScriptToEvaluateOnNewDocument", {
  source:
    "window.AudioContext = function () { const c = new OfflineAudioContext(2, 48000 * 30, 48000); c.resume = () => Promise.resolve(); return c; };",
});
await send("Page.navigate", { url });

try {
  expect(await until("document.querySelectorAll('.row').length === 3"), "the rail lists the three proposals");
  expect(await evaluate("[...document.querySelectorAll('.group')].map((g) => g.textContent).join(',') === 'First,Second'"), "under their groups");
  expect((await title()) === "One", "it opens on the first one without a verdict");
  expect(await until("document.querySelector('#time-all').textContent === '0:03'"), "its sound is decoded and its length shown");
  expect(await evaluate("document.querySelector('#spectrogram').getAttribute('src').includes('one.spectrogram.jpg')"), "with its spectrogram");
  expect(await evaluate("[...document.querySelectorAll('.take')].map((t) => t.textContent.replace('A', '')).join(',') === 'Proposal,Now in the game'"), "and its two takes");

  await key("j");
  expect((await title()) === "Two", "J goes to the next");
  expect((await evaluate("location.hash")).includes("two"), "the address follows");
  expect(await until("document.body.classList.contains('playing')"), "and it starts playing");
  expect(await evaluate("!document.querySelector('#wave').hidden"), "a take with no spectrogram shows its waveform");
  await key("k");
  expect((await title()) === "One", "K goes back");

  await key("a");
  expect(await evaluate("document.querySelector('.take.on').textContent.startsWith('Now in the game')"), "A switches to what the game has now");
  await key("a");
  expect(await evaluate("document.querySelector('.take.on').textContent.startsWith('Proposal')"), "and back");

  await key("1");
  expect(await until("document.querySelector('#title').textContent === 'Two'"), "1 keeps it and goes on");
  expect(entry("one").verdict === "keep" && Boolean(entry("one").at), "the verdict is in feedback.json, with the time");
  expect(await evaluate("document.querySelector('.row.v-keep .name').textContent === 'One'"), "the rail shows it kept");

  await key("n");
  expect(await evaluate("document.activeElement.id === 'note'"), "N opens the note");
  await send("Input.insertText", { text: "a bit too dull" });
  await key("Enter");
  expect(await until("document.querySelector('#title').textContent === 'Three'"), "Enter saves the note and goes on");
  await wait(300);
  expect(entry("two").note === "a bit too dull" && !entry("two").verdict, "a note on its own is saved, with no verdict");
  expect(await evaluate("document.querySelector('#player').hidden && document.querySelectorAll('#pictures img').length === 1"), "a proposal with only a picture shows the picture");

  await key("k");
  await key("2");
  expect(await until("document.activeElement.id === 'note'"), "2 (improve) opens the note");
  await send("Input.insertText", { text: " and slower" });
  await wait(1000);
  expect(entry("two").verdict === "improve" && entry("two").note === "a bit too dull and slower", "improve and the note are saved while typing");
  await key("Escape");
  expect(await evaluate("document.activeElement.id !== 'note'"), "Esc leaves the note");
  expect((await title()) === "Two", "and stays");

  await key("3");
  expect(await until("document.querySelector('#title').textContent === 'Three'"), "3 throws it away and goes on");
  expect(entry("two").verdict === "throw" && entry("two").note === "a bit too dull and slower", "the note stays with it");
  await key("k");
  await key("0");
  await wait(400);
  expect(!entry("two").verdict && entry("two").note, "0 takes the verdict back, the note stays");

  await key("u");
  expect((await title()) === "Three", "U goes to the next one without a verdict");
  await key("u");
  expect((await title()) === "Two", "and round to the first again, past the kept one");

  await key("?");
  expect(await evaluate("!document.querySelector('#help').hidden"), "? shows every key");
  await key("Escape");
  expect(await evaluate("document.querySelector('#help').hidden"), "Esc hides them");

  await key("k");
  expect(await until("document.body.classList.contains('playing')"), "moving on plays");
  await key(" ");
  expect(!(await playing()), "Space pauses");
  await key(" ");
  expect(await until("document.body.classList.contains('playing')"), "Space plays");

  await send("Page.navigate", { url: `${url}#${BATCH}%2Fthree` });
  expect(await until("document.querySelector('#title').textContent === 'Three'"), "an address naming a proposal opens it");
  expect(errors.length === 0, `no errors on the page${errors.length ? ": " + errors.join(" / ") : ""}`);
} catch (problem) {
  expect(false, `the test itself failed: ${problem.message}`);
}
console.log(failures ? `page test failed: ${failures} problems` : "page test passed");
socket.close();
finish(failures ? 1 : 0);
