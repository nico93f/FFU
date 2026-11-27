// The listening room: one proposal at a time, a player that starts at once,
// and a verdict saved the moment it is given. Served by tools/audition.py.
"use strict";

const SEEK_SECONDS = 3;
const SEEK_LONG_SECONDS = 10;
// How long a note waits after the last key before it is saved.
const NOTE_SAVE_MS = 500;
// After a verdict, how long it shows before the next proposal.
const ADVANCE_MS = 320;
// Decoded sounds kept, the least recently used dropped first.
const CACHE_SIZE = 18;
const FADE = 0.006;

const $ = (selector) => document.querySelector(selector);

function make(tag, props = {}, ...children) {
  const node = document.createElement(tag);
  for (const [name, value] of Object.entries(props)) {
    if (name === "class") node.className = value;
    else if (name === "text") node.textContent = value;
    else if (name.startsWith("on")) node.addEventListener(name.slice(2), value);
    else if (value !== undefined && value !== null && value !== false) node.setAttribute(name, value === true ? "" : value);
  }
  for (const child of children.flat()) {
    if (child !== null && child !== undefined && child !== false) node.append(child);
  }
  return node;
}

function clock(seconds) {
  if (!Number.isFinite(seconds) || seconds < 0) seconds = 0;
  const whole = Math.floor(seconds);
  return `${Math.floor(whole / 60)}:${String(whole % 60).padStart(2, "0")}`;
}

// --- the player ---------------------------------------------------------------
//
// Every take of a proposal (the proposal, what the game has now) plays at
// once, from the same moment, each through its own gain; only the chosen one
// is heard. So switching between them is instant and keeps the place.

class Player {
  constructor() {
    this.ctx = null;
    this.out = null;
    this.cache = new Map();
    this.takes = [];
    this.buffers = [];
    this.voices = [];
    this.current = 0;
    this.playing = false;
    this.offset = 0;
    this.startedAt = 0;
    this.loop = false;
    this.waiting = false;
    this.onchange = () => {};
  }

  context() {
    if (!this.ctx) {
      const Context = window.AudioContext || window.webkitAudioContext;
      this.ctx = new Context({ latencyHint: "interactive" });
      this.out = this.ctx.createGain();
      this.out.connect(this.ctx.destination);
    }
    return this.ctx;
  }

  load(url) {
    let entry = this.cache.get(url);
    if (!entry) {
      entry = { buffer: null, used: 0 };
      entry.promise = fetch(url)
        .then((response) => {
          if (!response.ok) throw new Error(`${response.status} for ${url}`);
          return response.arrayBuffer();
        })
        .then((data) => this.context().decodeAudioData(data))
        .then((buffer) => {
          entry.buffer = buffer;
          return buffer;
        });
      entry.promise.catch(() => this.cache.delete(url));
      this.cache.set(url, entry);
      this.trim();
    }
    entry.used = performance.now();
    return entry.promise;
  }

  trim() {
    if (this.cache.size <= CACHE_SIZE) return;
    const wanted = new Set(this.takes.map((take) => take.url));
    const old = [...this.cache.entries()].filter(([url]) => !wanted.has(url)).sort((a, b) => a[1].used - b[1].used);
    for (const [url] of old.slice(0, this.cache.size - CACHE_SIZE)) this.cache.delete(url);
  }

  buffer(index) {
    const take = this.takes[index];
    return (take && take.url && this.cache.get(take.url)?.buffer) || null;
  }

  // A new proposal: its takes start loading, nothing plays yet.
  open(takes, current) {
    this.stopVoices();
    this.playing = false;
    this.offset = 0;
    this.takes = takes;
    this.current = current;
    this.buffers = takes.map((_, index) => this.buffer(index));
    takes.forEach((take, index) => {
      if (!take.url) return;
      this.load(take.url)
        .then((buffer) => {
          if (this.takes !== takes) return;
          this.buffers[index] = buffer;
          this.join(index);
          this.onchange();
        })
        .catch(() => {});
    });
  }

  preload(takes) {
    for (const take of takes) if (take.url) this.load(take.url).catch(() => {});
  }

  duration() {
    const buffer = this.buffers[this.current];
    return buffer ? buffer.duration : 0;
  }

  position() {
    if (!this.playing) return this.offset;
    return Math.max(0, this.offset + (this.ctx.currentTime - this.startedAt));
  }

  async play(from = null) {
    const takes = this.takes;
    const take = takes[this.current];
    if (!take || !take.url) return;
    const ctx = this.context();
    if (ctx.state !== "running") ctx.resume();
    if (!this.buffers[this.current]) {
      this.waiting = true;
      this.onchange();
      try {
        this.buffers[this.current] = await this.load(take.url);
      } catch {
        this.waiting = false;
        this.onchange();
        return;
      }
      this.waiting = false;
      if (this.takes !== takes) return;
    }
    if (from !== null) this.offset = from;
    if (this.offset >= this.duration() - 0.02) this.offset = 0;
    this.stopVoices();
    this.startedAt = ctx.currentTime + 0.025;
    this.playing = true;
    this.buffers.forEach((_, index) => this.startVoice(index, this.startedAt, this.offset));
    this.onchange();
  }

  startVoice(index, when, offset) {
    const buffer = this.buffers[index];
    if (!buffer || offset >= buffer.duration) return;
    const gain = this.ctx.createGain();
    gain.gain.value = 0;
    gain.gain.setTargetAtTime(index === this.current ? 1 : 0, when, FADE);
    gain.connect(this.out);
    const source = this.ctx.createBufferSource();
    source.buffer = buffer;
    source.connect(gain);
    source.start(when, offset);
    this.voices[index] = { source, gain };
  }

  // A take that finished loading while the others play comes in at their place.
  join(index) {
    if (!this.playing || this.voices[index]) return;
    const when = this.ctx.currentTime + 0.02;
    this.startVoice(index, when, this.offset + (when - this.startedAt));
  }

  stopVoices() {
    if (!this.ctx) return;
    const now = this.ctx.currentTime;
    for (const voice of this.voices) {
      if (!voice) continue;
      voice.gain.gain.cancelScheduledValues(now);
      voice.gain.gain.setTargetAtTime(0, now, FADE);
      try {
        voice.source.stop(now + 0.05);
      } catch {
        // It had not started yet.
      }
    }
    this.voices = [];
  }

  pause() {
    if (!this.playing) return;
    this.offset = this.position();
    this.stopVoices();
    this.playing = false;
    this.onchange();
  }

  toggle() {
    if (this.playing) this.pause();
    else this.play();
  }

  seek(seconds) {
    const to = Math.min(Math.max(seconds, 0), Math.max(this.duration() - 0.05, 0));
    if (this.playing) this.play(to);
    else {
      this.offset = to;
      this.onchange();
    }
  }

  choose(index) {
    if (index === this.current || !this.takes[index] || !this.takes[index].url) return;
    const was = this.current;
    this.current = index;
    if (this.playing) {
      const now = this.ctx.currentTime;
      const at = this.position();
      if (!this.voices[index]) {
        // Not loaded yet, or shorter than where the other one is.
        this.play(at);
      } else if (at >= this.duration()) {
        this.play(0);
      } else {
        this.voices[was]?.gain.gain.setTargetAtTime(0, now, FADE);
        this.voices[index].gain.gain.setTargetAtTime(1, now, FADE);
      }
    }
    this.onchange();
  }

  // Called every frame: notices the end.
  tick() {
    if (!this.playing || this.position() < this.duration()) return;
    if (this.loop) {
      this.play(0);
      return;
    }
    this.stopVoices();
    this.playing = false;
    this.offset = 0;
    this.onchange();
  }
}

// --- the state ------------------------------------------------------------------

const player = new Player();
const state = {
  batches: [],
  feedback: {},
  flat: [],
  index: -1,
  take: 0,
  drafts: new Map(),
  timers: new Map(),
  failed: new Set(),
  advancing: null,
};

function current() {
  return state.flat[state.index] || null;
}

function verdictOf(key) {
  return state.feedback[key]?.verdict || null;
}

function noteOf(key) {
  if (state.drafts.has(key)) return state.drafts.get(key);
  return state.feedback[key]?.note || "";
}

// --- saving -------------------------------------------------------------------------

async function send(key, change) {
  const response = await fetch("/api/feedback", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ key, ...change }),
  });
  if (!response.ok) throw new Error((await response.json().catch(() => ({}))).error || response.status);
  const { entry } = await response.json();
  if (entry) state.feedback[key] = entry;
  else delete state.feedback[key];
  return entry;
}

async function save(key, change) {
  if ("note" in change) {
    clearTimeout(state.timers.get(key));
    state.timers.delete(key);
  }
  showSaving(key, "saving");
  try {
    await send(key, change);
    if ("note" in change && state.drafts.get(key) === change.note) state.drafts.delete(key);
    state.failed.delete(key);
    showSaving(key, "saved");
  } catch (problem) {
    state.failed.add(key);
    showSaving(key, "failed", String(problem.message || problem));
  }
  drawRail();
}

function noteChanged(key, text) {
  state.drafts.set(key, text);
  clearTimeout(state.timers.get(key));
  state.timers.set(
    key,
    setTimeout(() => save(key, { note: text }), NOTE_SAVE_MS),
  );
  showSaving(key, "typing");
}

function flushNote(key) {
  if (key && state.drafts.has(key) && (state.timers.has(key) || state.failed.has(key))) {
    save(key, { note: state.drafts.get(key) });
  }
}

// If the tab closes with a note not yet sent, it goes out anyway.
window.addEventListener("pagehide", () => {
  for (const [key, note] of state.drafts) {
    if (state.timers.has(key) || state.failed.has(key)) {
      navigator.sendBeacon("/api/feedback", new Blob([JSON.stringify({ key, note })], { type: "application/json" }));
    }
  }
});

window.addEventListener("beforeunload", (event) => {
  if (state.failed.size) event.preventDefault();
});

function showSaving(key, how, why = "") {
  const entry = current();
  if (!entry || entry.item.key !== key) return;
  const label = $("#saved");
  label.classList.toggle("failed", how === "failed");
  if (how === "typing" || how === "saving") label.textContent = "";
  else if (how === "failed") label.textContent = `Not saved: ${why}. Is tools/audition.sh still running?`;
  else {
    const at = state.feedback[key]?.at;
    label.textContent = at ? `Saved ${new Date(at).toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" })}` : "";
  }
}

// --- the rail ---------------------------------------------------------------------

const rows = new Map();

const NOTE_ICON = '<svg class="noted" viewBox="0 0 24 24" aria-hidden="true"><path d="M5 5h14v10H9l-4 4z"/></svg>';

function buildRail() {
  const nav = $("#batches");
  nav.replaceChildren();
  rows.clear();
  for (const batch of state.batches) {
    const box = make("section", { class: "batch" });
    const count = batch.items.length;
    box.append(
      make(
        "div",
        { class: "batch-head" },
        make("div", { class: "batch-title", text: batch.title }),
        make("div", { class: "batch-sub" }, make("span", { text: [batch.date, batch.made_by].filter(Boolean).join("  ·  ") }), make("span", { class: "batch-count", "data-batch": batch.name })),
        batch.about ? make("p", { class: "batch-about", text: batch.about, title: batch.about }) : null,
      ),
    );
    if (batch.error) box.append(make("p", { class: "batch-error", text: `This batch could not be read: ${batch.error}` }));
    if (count) box.append(make("div", { class: "progress", "data-batch": batch.name }));
    let group = null;
    for (const item of batch.items) {
      if (item.group && item.group !== group) {
        group = item.group;
        box.append(make("div", { class: "group", text: group }));
      }
      const index = state.flat.findIndex((entry) => entry.item.key === item.key);
      const row = make(
        "button",
        { class: "row", type: "button", title: item.title, onclick: () => select(index, { play: true }) },
        make("span", { class: "dot" }),
        make("span", { class: "name", text: item.title }),
      );
      rows.set(item.key, row);
      box.append(row);
    }
    nav.append(box);
  }
  drawRail();
}

function drawRail() {
  const here = current();
  for (const [key, row] of rows) {
    const verdict = verdictOf(key);
    row.classList.toggle("current", here?.item.key === key);
    for (const name of ["keep", "improve", "throw"]) row.classList.toggle(`v-${name}`, verdict === name);
    const noted = Boolean(noteOf(key));
    const icon = row.querySelector(".noted");
    if (noted && !icon) row.insertAdjacentHTML("beforeend", NOTE_ICON);
    if (!noted && icon) icon.remove();
  }
  for (const batch of state.batches) {
    const counts = { keep: 0, improve: 0, throw: 0 };
    for (const item of batch.items) {
      const verdict = verdictOf(item.key);
      if (verdict) counts[verdict] += 1;
    }
    const done = counts.keep + counts.improve + counts.throw;
    const label = document.querySelector(`.batch-count[data-batch="${CSS.escape(batch.name)}"]`);
    if (label) label.textContent = batch.items.length ? `${done} of ${batch.items.length}` : "";
    const bar = document.querySelector(`.progress[data-batch="${CSS.escape(batch.name)}"]`);
    if (bar) {
      bar.replaceChildren(
        ...["keep", "improve", "throw"].map((name) => make("span", { class: `p-${name}`, style: `width:${(100 * counts[name]) / batch.items.length}%` })),
      );
    }
  }
}

// --- the stage --------------------------------------------------------------------

function select(index, { play = false } = {}) {
  if (index < 0 || index >= state.flat.length) return;
  clearTimeout(state.advancing);
  const before = current();
  if (before) flushNote(before.item.key);
  state.index = index;
  const { batch, item } = current();
  const takes = item.takes;
  state.take = Math.max(
    0,
    takes.findIndex((take) => take.url && !take.now),
  );
  if (!takes[state.take]?.url) state.take = Math.max(0, takes.findIndex((take) => take.url));
  player.open(takes, state.take);
  const next = state.flat[index + 1];
  if (next) player.preload(next.item.takes);

  history.replaceState(null, "", `#${encodeURIComponent(item.key)}`);
  $("#empty").hidden = true;
  $("#item").hidden = false;
  $("#crumb-batch").textContent = batch.title;
  $("#crumb-group").textContent = item.group;
  const inBatch = batch.items.indexOf(item);
  $("#crumb-count").textContent = `${inBatch + 1} of ${batch.items.length}`;
  $("#title").textContent = item.title;
  $("#about").textContent = item.about;
  $("#tags").replaceChildren(make("span", { class: "tag kind", text: item.kind }), ...item.tags.map((tag) => make("span", { class: "tag", text: tag })));

  drawTakes();
  drawMeta();
  drawPictures();
  drawVerdict();
  const note = $("#note");
  note.value = noteOf(item.key);
  fitNote();
  showSaving(item.key, "saved");
  drawRail();
  rows.get(item.key)?.scrollIntoView({ block: "nearest" });
  $("#stage").scrollTo({ top: 0 });
  if (play) player.play(0);
}

function drawTakes() {
  const { batch, item } = current();
  const box = $("#takes");
  box.replaceChildren();
  const playable = item.takes.filter((take) => take.url).length;
  if (item.takes.length > 1) {
    item.takes.forEach((take, index) => {
      box.append(
        make(
          "button",
          {
            type: "button",
            class: `take${index === state.take ? " on" : ""}${take.now ? " now" : ""}`,
            disabled: !take.url,
            title: take.url ? `${take.file}${playable > 1 ? "  (A switches)" : ""}` : `${take.file} is not rendered yet`,
            onclick: () => chooseTake(index),
          },
          take.label,
          index === state.take && playable > 1 ? make("kbd", { text: "A" }) : null,
        ),
      );
    });
  }
  $("#player").hidden = item.takes.length === 0;
  const take = item.takes[state.take];
  const image = $("#spectrogram");
  const note = $("#scope-note");
  if (take?.spectrogram) {
    if (image.getAttribute("src") !== take.spectrogram) image.src = take.spectrogram;
  } else image.removeAttribute("src");
  if (!take?.url) {
    note.hidden = false;
    note.innerHTML = "";
    note.append(make("span", {}, "Not rendered yet. ", make("code", { text: `tools/audition.sh --render ${batch.name}` })));
  } else note.hidden = true;
  drawWave();
}

function drawWave() {
  const canvas = $("#wave");
  const take = current()?.item.takes[state.take];
  const buffer = player.buffers[state.take];
  if (!take || take.spectrogram || !buffer) {
    canvas.hidden = true;
    return;
  }
  canvas.hidden = false;
  const width = (canvas.width = canvas.clientWidth * devicePixelRatio || 1200);
  const height = (canvas.height = canvas.clientHeight * devicePixelRatio || 300);
  const paint = canvas.getContext("2d");
  paint.clearRect(0, 0, width, height);
  paint.fillStyle = getComputedStyle(document.documentElement).getPropertyValue("--accent");
  const data = buffer.getChannelData(0);
  const per = Math.max(1, Math.floor(data.length / width));
  for (let x = 0; x < width; x++) {
    let low = 0;
    let high = 0;
    for (let i = x * per; i < (x + 1) * per && i < data.length; i += 4) {
      if (data[i] < low) low = data[i];
      if (data[i] > high) high = data[i];
    }
    const top = ((1 - high) / 2) * height;
    paint.fillRect(x, top, 1, Math.max(1, ((high - low) / 2) * height));
  }
}

function drawMeta() {
  const { item } = current();
  const meta = $("#meta");
  meta.replaceChildren();
  if (item.replaces) meta.append(make("span", {}, make("b", { text: "Would replace " }), make("code", { text: item.replaces })));
  if (item.source) {
    const name = make("code", { text: item.source });
    meta.append(make("span", {}, make("b", { text: "Made from " }), item.source_url ? make("a", { href: item.source_url, target: "_blank", rel: "noopener" }, name) : name));
  }
}

function drawPictures() {
  const { item } = current();
  const box = $("#pictures");
  box.replaceChildren();
  box.hidden = item.pictures.length === 0;
  for (const picture of item.pictures) {
    if (!picture.url) {
      box.append(make("div", { class: "missing", text: `${picture.file} is missing` }));
      continue;
    }
    box.append(make("a", { href: picture.url, target: "_blank", rel: "noopener", title: picture.file }, make("img", { src: picture.url, alt: picture.file, loading: "lazy" })));
  }
}

function drawVerdict() {
  const verdict = verdictOf(current().item.key);
  for (const button of document.querySelectorAll(".choice")) button.classList.toggle("on", button.dataset.verdict === verdict);
}

function drawTransport() {
  const duration = player.duration();
  const position = Math.min(player.position(), duration || 0);
  document.body.classList.toggle("playing", player.playing);
  $("#play").classList.toggle("waiting", player.waiting);
  $("#time-now").textContent = clock(position);
  // Not known until the sound is decoded.
  $("#time-all").textContent = duration ? clock(duration) : "-:--";
  const fraction = duration ? position / duration : 0;
  const started = position > 0 || player.playing;
  $("#head").style.left = `${fraction * 100}%`;
  $("#head").classList.toggle("shown", started);
  // The part still to come is a little darker once it has started.
  $("#veil").style.left = started ? `${fraction * 100}%` : "100%";
  $("#loop").setAttribute("aria-pressed", String(player.loop));
}

function frame() {
  player.tick();
  drawTransport();
  requestAnimationFrame(frame);
}

player.onchange = () => {
  if (!current()) return;
  drawTransport();
  // A take with no spectrogram shows its waveform, once it is loaded.
  if (!current().item.takes[state.take]?.spectrogram) drawWave();
};

// --- doing things -------------------------------------------------------------------

function chooseTake(index) {
  const takes = current()?.item.takes || [];
  if (!takes[index]?.url) return;
  state.take = index;
  player.choose(index);
  drawTakes();
}

function nextTake() {
  const takes = current()?.item.takes || [];
  for (let step = 1; step <= takes.length; step++) {
    const index = (state.take + step) % takes.length;
    if (takes[index].url) {
      chooseTake(index);
      return;
    }
  }
}

function give(verdict) {
  const entry = current();
  if (!entry) return;
  const key = entry.item.key;
  const note = $("#note").value;
  state.drafts.set(key, note);
  state.feedback[key] = { ...(state.feedback[key] || {}), verdict };
  if (!verdict) delete state.feedback[key].verdict;
  drawVerdict();
  drawRail();
  save(key, { verdict: verdict || null, note });
  const button = document.querySelector(`.choice[data-verdict="${verdict}"]`);
  if (button) {
    button.classList.remove("flash");
    void button.offsetWidth;
    button.classList.add("flash");
  }
  if (verdict === "improve") {
    $("#note").focus();
    return;
  }
  if (verdict) {
    clearTimeout(state.advancing);
    state.advancing = setTimeout(() => move(1), ADVANCE_MS);
  }
}

function move(step) {
  const index = state.index + step;
  if (index < 0 || index >= state.flat.length) return;
  select(index, { play: true });
}

function nextUnrated() {
  for (let step = 1; step <= state.flat.length; step++) {
    const index = (state.index + step) % state.flat.length;
    if (!verdictOf(state.flat[index].item.key)) {
      select(index, { play: true });
      return;
    }
  }
}

function fitNote() {
  const note = $("#note");
  note.style.height = "auto";
  note.style.height = `${Math.max(70, note.scrollHeight + 2)}px`;
}

function toggleHelp(show) {
  const help = $("#help");
  help.hidden = show === undefined ? !help.hidden : !show;
}

document.addEventListener("keydown", (event) => {
  const note = $("#note");
  if (event.target === note) {
    if (event.key === "Escape") {
      event.preventDefault();
      note.blur();
      flushNote(current()?.item.key);
    } else if (event.key === "Enter" && !event.shiftKey && !event.altKey) {
      event.preventDefault();
      note.blur();
      flushNote(current()?.item.key);
      move(1);
    }
    return;
  }
  if (event.ctrlKey || event.metaKey || event.altKey) return;
  if (!$("#help").hidden) {
    if (event.key === "Escape" || event.key === "?") toggleHelp(false);
    event.preventDefault();
    return;
  }
  if (!current()) return;
  const key = event.key.length === 1 ? event.key.toLowerCase() : event.key;
  const actions = {
    " ": () => player.toggle(),
    j: () => move(1),
    ArrowDown: () => move(1),
    k: () => move(-1),
    ArrowUp: () => move(-1),
    u: () => nextUnrated(),
    a: () => nextTake(),
    ArrowLeft: () => player.seek(player.position() - (event.shiftKey ? SEEK_LONG_SECONDS : SEEK_SECONDS)),
    ArrowRight: () => player.seek(player.position() + (event.shiftKey ? SEEK_LONG_SECONDS : SEEK_SECONDS)),
    r: () => player.play(0),
    Home: () => player.play(0),
    l: () => {
      player.loop = !player.loop;
      drawTransport();
    },
    1: () => give("keep"),
    2: () => give("improve"),
    3: () => give("throw"),
    0: () => give(null),
    Backspace: () => give(null),
    n: () => note.focus(),
    Enter: () => note.focus(),
    "?": () => toggleHelp(),
  };
  const action = actions[key];
  if (!action) return;
  event.preventDefault();
  action();
});

$("#note").addEventListener("input", () => {
  fitNote();
  const entry = current();
  if (entry) {
    noteChanged(entry.item.key, $("#note").value);
    drawRail();
  }
});

$("#note").addEventListener("blur", () => flushNote(current()?.item.key));
$("#play").addEventListener("click", () => player.toggle());
$("#loop").addEventListener("click", () => {
  player.loop = !player.loop;
  drawTransport();
});
for (const button of document.querySelectorAll(".choice")) {
  button.addEventListener("click", () => give(button.dataset.verdict));
}
$("#help").addEventListener("click", (event) => {
  if (event.target === $("#help")) toggleHelp(false);
});

const scope = $("#scope");
function scopeFraction(event) {
  const box = scope.getBoundingClientRect();
  return Math.min(Math.max((event.clientX - box.left) / box.width, 0), 1);
}
scope.addEventListener("mousemove", (event) => {
  const fraction = scopeFraction(event);
  const hover = $("#hover");
  hover.style.left = `${fraction * 100}%`;
  const label = hover.firstElementChild;
  label.textContent = clock(fraction * player.duration());
  label.style.left = fraction > 0.9 ? "auto" : "6px";
  label.style.right = fraction > 0.9 ? "6px" : "auto";
});

// A button that was clicked gives the focus back, so that Space is play
// again and never presses it a second time.
document.addEventListener("click", (event) => event.target.closest?.("button")?.blur());
document.addEventListener("keyup", (event) => {
  if (event.key === " " && event.target.closest?.("button")) event.preventDefault();
});
scope.addEventListener("click", (event) => {
  const duration = player.duration();
  if (!duration) {
    player.play(0);
    return;
  }
  player.play(scopeFraction(event) * duration);
});
window.addEventListener("resize", () => drawWave());

// --- starting ------------------------------------------------------------------------

async function start() {
  try {
    const [batches, feedback] = await Promise.all([fetch("/api/batches").then((r) => r.json()), fetch("/api/feedback").then((r) => r.json())]);
    state.batches = batches;
    state.feedback = feedback;
  } catch {
    const empty = $("#empty");
    empty.hidden = false;
    empty.replaceChildren("The server is not answering. Start it with ", make("code", { text: "tools/audition.sh" }), " and reload.");
    return;
  }
  state.flat = state.batches.flatMap((batch) => batch.items.map((item) => ({ batch, item })));
  buildRail();
  if (!state.flat.length) {
    const empty = $("#empty");
    empty.hidden = false;
    empty.replaceChildren("Nothing to listen to yet. A batch is a folder ", make("code", { text: "auditions/<date>-<what>/" }), " with a batch.json.");
    return;
  }
  const wanted = decodeURIComponent(location.hash.slice(1));
  let index = state.flat.findIndex((entry) => entry.item.key === wanted);
  if (index < 0) index = state.flat.findIndex((entry) => !verdictOf(entry.item.key));
  select(Math.max(index, 0));
  requestAnimationFrame(frame);
}

// An address that names a proposal (#<batch>/<id>) opens it, also when it is
// changed by hand on a page that is already open.
window.addEventListener("hashchange", () => {
  const wanted = decodeURIComponent(location.hash.slice(1));
  const index = state.flat.findIndex((entry) => entry.item.key === wanted);
  if (index >= 0 && index !== state.index) select(index);
});

start();
