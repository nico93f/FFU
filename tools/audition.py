#!/usr/bin/env python3
"""The listening page: proposals that agents made (sounds, kits, cartridges,
songs, instruments), listened to one after the other in a web browser, and
for each a verdict (keep, improve, throw away) and a note, saved as they are
clicked into auditions/feedback.json, where the next agents read them.

    tools/audition.sh                       serve the page; prints the address
    tools/audition.sh --port 9000           on another port (default 8765)
    tools/audition.sh --render BATCH        make a batch's audio from its sources
    tools/audition.sh --render BATCH --only kalimba --stats
    tools/audition.sh --check [BATCH]       check batches against the format
    tools/audition.sh --self-test           try the server on a scratch folder
    tools/audition.sh --page-test           drive the page in headless Chromium

It never opens a browser window and never plays sound: the user opens the
address. The page test's Chromium is headless and muted, and the page's audio
is replaced by an offline one before it loads.
Python's standard library only.

The format, which every batch keeps to, is in docs/specs/07-night-work.md
("N4" and "As built by package N4"):

    auditions/<batch>/batch.json   {"title", "made_by", "date", "about", "items"}
    item   {"id", "kind", "title", "about", "audio", "pictures", "source",
            "replaces", "tags"} and, if wanted, "group" (a heading the page
            puts it under)
    auditions/feedback.json        {"<batch>/<id>": {"verdict", "note", "at"}}

Audio and its spectrograms are not committed. `--render` makes them from the
batch's sources into .shots/auditions/<batch>/: every song file in the
batch's songs/ folder becomes <name>.mp3 with <name>.spectrogram.jpg beside
it, and then a render.sh or render.py at the top of the batch, if there is
one, is run with the batch folder and that output folder as its arguments.
A song file may carry "audition": {"tail", "bars", "seed", "args"}, which is
taken out before the renderer sees it.

On the page an audio file named <name>.now.mp3 is the sound the game has now,
played as the other side of <name>.mp3 (switch with A, at the same place).
"""

import argparse
import datetime
import email.utils
import json
import mimetypes
import os
import re
import shutil
import subprocess
import sys
import tempfile
import threading
import urllib.error
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from http import HTTPStatus
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import quote, unquote, urlparse

ROOT = Path(__file__).resolve().parent.parent
PAGE = ROOT / "tools" / "audition"
CARGO_MANIFEST = ROOT / "audio" / "Cargo.toml"
RENDERER = ROOT / "audio" / "target" / "release" / "groovebox-render"

KINDS = ("sound", "kit", "cartridge", "song", "instrument")
VERDICTS = ("keep", "improve", "throw")
ITEM_FIELDS = ("id", "kind", "title", "about", "audio", "pictures", "source", "replaces", "tags")
BATCH_FIELDS = ("title", "made_by", "date", "about", "items")
BATCH_NAME = re.compile(r"^\d{4}-\d{2}-\d{2}-[A-Za-z0-9][A-Za-z0-9._-]*$")
AUDIO_SUFFIXES = (".mp3", ".ogg", ".opus", ".wav", ".flac", ".m4a")
# Pictures of a sound that sit beside its audio file, in the order looked for.
SPECTROGRAM_SUFFIXES = (".spectrogram.jpg", ".spectrogram.png", ".spectrogram.webp", ".spectrogram.svg")
# How the spectrograms are drawn: time across, frequency up on a log scale
# from 25 Hz to 16 kHz, no legend, so that a point across the picture is the
# same point in time in the sound and the page can draw its playhead on it.
SPECTROGRAM = (
    "showspectrumpic=s=1600x400:legend=0:mode=combined:fscale=log:start=30:stop=14000"
    ":color=magma:scale=log:drange=75"
)
MP3_BITRATE = "192k"
DEFAULT_TAIL = 2.0
DEFAULT_PORT = 8765
# Peaks at or past this are reported: the engine's soft ceiling sits at 1.
LOUD_PEAK = 0.98
# A render quieter than this to the ear (A-weighted) is reported as near silent.
QUIET_DBA = -50.0


class Library:
    """Where the batches are, where their rendered audio goes, and the
    feedback file. The self-test points one at a scratch folder."""

    def __init__(self, auditions: Path, rendered: Path):
        self.auditions = auditions
        self.rendered = rendered
        self.feedback_path = auditions / "feedback.json"
        self.lock = threading.Lock()

    # --- batches ------------------------------------------------------------

    def batch_folders(self) -> list[Path]:
        if not self.auditions.is_dir():
            return []
        return [path for path in self.auditions.iterdir() if path.is_dir() and (path / "batch.json").is_file()]

    def find(self, batch: str, name: str) -> Path | None:
        """A file of a batch: committed in its folder, or rendered."""
        if not batch or batch in (".", "..") or "/" in batch or "\\" in batch:
            return None
        for base in (self.auditions / batch, self.rendered / batch):
            path = (base / name).resolve()
            if path.is_relative_to(base.resolve()) and path.is_file():
                return path
        return None

    def url(self, batch: str, name: str) -> str | None:
        path = self.find(batch, name)
        if path is None:
            return None
        # The time it was made, so a render made again is fetched again.
        return f"/files/{quote(batch)}/{quote(name)}?v={int(path.stat().st_mtime)}"

    def spectrogram(self, batch: str, audio: str) -> str | None:
        stem = audio
        for suffix in AUDIO_SUFFIXES:
            if stem.lower().endswith(suffix):
                stem = stem[: -len(suffix)]
                break
        for suffix in SPECTROGRAM_SUFFIXES:
            found = self.url(batch, stem + suffix)
            if found:
                return found
        return None

    def batches(self) -> list[dict]:
        """Every batch as the page shows it, newest first."""
        found = []
        for folder in self.batch_folders():
            try:
                raw = json.loads((folder / "batch.json").read_text())
                if not isinstance(raw, dict):
                    raise ValueError("batch.json is not a JSON object")
                found.append(self.describe(folder.name, raw))
            except (OSError, ValueError) as problem:
                found.append({"name": folder.name, "title": folder.name, "date": folder.name[:10], "error": str(problem), "items": []})
        found.sort(key=lambda batch: (str(batch.get("date") or batch["name"][:10]), batch["name"]), reverse=True)
        return found

    def describe(self, batch: str, raw: dict) -> dict:
        items = []
        for item in raw.get("items") or []:
            if not isinstance(item, dict) or not item.get("id"):
                continue
            item_id = str(item["id"])
            takes = []
            for name in as_list(item.get("audio")):
                url = self.url(batch, name)
                takes.append(
                    {
                        "file": name,
                        "label": take_label(item_id, name),
                        "now": is_now(name),
                        "url": url,
                        "spectrogram": self.spectrogram(batch, name) if url else None,
                    }
                )
            pictures = [{"file": name, "url": self.url(batch, name)} for name in as_list(item.get("pictures"))]
            source = str(item.get("source") or "")
            items.append(
                {
                    "key": f"{batch}/{item_id}",
                    "id": item_id,
                    "kind": str(item.get("kind") or "sound"),
                    "title": str(item.get("title") or item_id),
                    "about": str(item.get("about") or ""),
                    "group": str(item.get("group") or ""),
                    "tags": [str(tag) for tag in as_list(item.get("tags"))],
                    "source": source,
                    "source_url": self.source_url(batch, source),
                    "replaces": str(item.get("replaces") or ""),
                    "takes": takes,
                    "pictures": pictures,
                }
            )
        return {
            "name": batch,
            "title": str(raw.get("title") or batch),
            "made_by": str(raw.get("made_by") or ""),
            "date": str(raw.get("date") or batch[:10]),
            "about": str(raw.get("about") or ""),
            "items": items,
        }

    def source_url(self, batch: str, source: str) -> str | None:
        if self.find(batch, source):
            return self.url(batch, source)
        if self.source_in_repository(source):
            return "/source/" + quote(source)
        return None

    def source_in_repository(self, source: str) -> Path | None:
        """A source a batch names outside its own folder (a patch of the
        game, a script in tools/), if it is a file in the repository and not
        a hidden one."""
        if not source or "://" in source:
            return None
        path = (ROOT / source).resolve()
        if not path.is_relative_to(ROOT) or not path.is_file():
            return None
        if any(part.startswith(".") for part in path.relative_to(ROOT).parts):
            return None
        return path

    def named_sources(self) -> set[str]:
        sources = set()
        for folder in self.batch_folders():
            try:
                raw = json.loads((folder / "batch.json").read_text())
                sources.update(str(item.get("source") or "") for item in raw.get("items") or [] if isinstance(item, dict))
            except (OSError, ValueError, AttributeError):
                continue
        return sources

    # --- feedback -------------------------------------------------------------

    def feedback(self) -> dict:
        try:
            data = json.loads(self.feedback_path.read_text())
        except FileNotFoundError:
            return {}
        return data if isinstance(data, dict) else {}

    def record(self, key: str, change: dict) -> dict | None:
        """Changes one proposal's verdict or note and writes the file at once.
        A verdict of null takes it away; with no verdict and no note left the
        entry goes. Read again every time, so nothing written by anyone else
        in between is lost."""
        with self.lock:
            data = self.feedback()
            entry = dict(data.get(key) or {})
            if "verdict" in change:
                if change["verdict"]:
                    entry["verdict"] = change["verdict"]
                else:
                    entry.pop("verdict", None)
            if "note" in change:
                entry["note"] = change["note"]
            if not entry.get("verdict") and not entry.get("note"):
                data.pop(key, None)
                entry = None
            else:
                if not entry.get("note"):
                    entry.pop("note", None)
                entry["at"] = datetime.datetime.now().astimezone().isoformat(timespec="seconds")
                data[key] = {name: entry[name] for name in ("verdict", "note", "at") if name in entry}
            write_atomically(self.feedback_path, json.dumps(data, indent=2, sort_keys=True, ensure_ascii=False) + "\n")
            return data.get(key)


def as_list(value) -> list[str]:
    if value is None:
        return []
    if isinstance(value, str):
        return [value]
    return [str(entry) for entry in value if entry]


def is_now(name: str) -> bool:
    stem = Path(name).name
    for suffix in AUDIO_SUFFIXES:
        if stem.lower().endswith(suffix):
            stem = stem[: -len(suffix)]
    return stem.endswith(".now") or stem.endswith("-now") or stem == "now"


def take_label(item_id: str, name: str) -> str:
    """What a player is called on the page: "Now in the game" for the sound
    the game has today, "Proposal" for the one named after the item, else
    what is left of the file's name."""
    if is_now(name):
        return "Now in the game"
    stem = Path(name).name
    for suffix in AUDIO_SUFFIXES:
        if stem.lower().endswith(suffix):
            stem = stem[: -len(suffix)]
    if stem == item_id:
        return "Proposal"
    if stem.startswith(item_id) and len(stem) > len(item_id) + 1:
        stem = stem[len(item_id) + 1 :]
    words = re.sub(r"[._-]+", " ", stem).strip()
    return words[:1].upper() + words[1:] if words else "Sound"


def write_atomically(path: Path, text: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    handle, temporary = tempfile.mkstemp(prefix=".feedback-", dir=path.parent)
    try:
        with os.fdopen(handle, "w") as out:
            out.write(text)
            out.flush()
            os.fsync(out.fileno())
        os.replace(temporary, path)
    except BaseException:
        Path(temporary).unlink(missing_ok=True)
        raise


# --- the server ---------------------------------------------------------------


class Handler(BaseHTTPRequestHandler):
    server_version = "Listening/1"
    library: Library  # set on the class made for each server

    def log_message(self, format: str, *args) -> None:  # noqa: A002 - the base class names it so
        pass

    def do_GET(self) -> None:  # noqa: N802 - the base class names it so
        self.answer(send_body=True)

    def do_HEAD(self) -> None:  # noqa: N802
        self.answer(send_body=False)

    def answer(self, send_body: bool) -> None:
        path = unquote(urlparse(self.path).path)
        try:
            if path == "/api/batches":
                self.send_json(self.library.batches(), send_body)
            elif path == "/api/feedback":
                self.send_json(self.library.feedback(), send_body)
            elif path.startswith("/files/"):
                batch, _, name = path[len("/files/") :].partition("/")
                found = self.library.find(batch, name) if batch and name else None
                self.send_file(found, send_body)
            elif path.startswith("/source/"):
                # Only a file that some batch names as its source.
                source = path[len("/source/") :]
                named = source in self.library.named_sources()
                self.send_file(self.library.source_in_repository(source) if named else None, send_body)
            else:
                name = "index.html" if path in ("", "/") else path.lstrip("/")
                found = (PAGE / name).resolve()
                self.send_file(found if found.is_relative_to(PAGE) and found.is_file() else None, send_body, cache=False)
        except (BrokenPipeError, ConnectionResetError):
            pass

    def do_POST(self) -> None:  # noqa: N802
        if urlparse(self.path).path != "/api/feedback":
            self.send_error(HTTPStatus.NOT_FOUND)
            return
        try:
            length = int(self.headers.get("Content-Length") or 0)
            body = json.loads(self.rfile.read(length) or b"{}")
            key = body.get("key")
            if not isinstance(key, str) or "/" not in key:
                raise ValueError("needs a key: <batch>/<id>")
            change = {}
            if "verdict" in body:
                verdict = body["verdict"]
                if verdict not in (*VERDICTS, None, ""):
                    raise ValueError(f"a verdict is one of {', '.join(VERDICTS)}, or null")
                change["verdict"] = verdict
            if "note" in body:
                if not isinstance(body["note"], str):
                    raise ValueError("a note is text")
                change["note"] = body["note"].rstrip()
            entry = self.library.record(key, change)
        except (ValueError, json.JSONDecodeError) as problem:
            self.send_json({"error": str(problem)}, True, HTTPStatus.BAD_REQUEST)
            return
        self.send_json({"key": key, "entry": entry}, True)

    def send_json(self, data, send_body: bool, status: HTTPStatus = HTTPStatus.OK) -> None:
        body = json.dumps(data, ensure_ascii=False).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        if send_body:
            self.wfile.write(body)

    def send_file(self, path: Path | None, send_body: bool, cache: bool = True) -> None:
        if path is None:
            self.send_error(HTTPStatus.NOT_FOUND)
            return
        stat = path.stat()
        tag = f'"{int(stat.st_mtime)}-{stat.st_size}"'
        if cache and self.headers.get("If-None-Match") == tag:
            self.send_response(HTTPStatus.NOT_MODIFIED)
            self.send_header("ETag", tag)
            self.end_headers()
            return
        size = stat.st_size
        start, end = 0, size - 1
        ranged = self.byte_range(size)
        if ranged == "bad":
            self.send_response(HTTPStatus.REQUESTED_RANGE_NOT_SATISFIABLE)
            self.send_header("Content-Range", f"bytes */{size}")
            self.end_headers()
            return
        if ranged:
            start, end = ranged
        self.send_response(HTTPStatus.PARTIAL_CONTENT if ranged else HTTPStatus.OK)
        self.send_header("Content-Type", content_type(path))
        self.send_header("Content-Length", str(end - start + 1))
        self.send_header("Accept-Ranges", "bytes")
        self.send_header("Last-Modified", email.utils.formatdate(stat.st_mtime, usegmt=True))
        if ranged:
            self.send_header("Content-Range", f"bytes {start}-{end}/{size}")
        if cache:
            self.send_header("ETag", tag)
            self.send_header("Cache-Control", "no-cache")
        else:
            self.send_header("Cache-Control", "no-store")
        self.end_headers()
        if not send_body:
            return
        with path.open("rb") as source:
            source.seek(start)
            left = end - start + 1
            while left > 0:
                chunk = source.read(min(left, 1 << 16))
                if not chunk:
                    break
                self.wfile.write(chunk)
                left -= len(chunk)

    def byte_range(self, size: int):
        """(start, end) of a "Range: bytes=..." header, None for the whole
        file, "bad" for a range outside it."""
        header = self.headers.get("Range")
        match = re.fullmatch(r"bytes=(\d*)-(\d*)", header.strip()) if header else None
        if not match or not (match[1] or match[2]):
            return None
        if match[1]:
            start = int(match[1])
            end = min(int(match[2]), size - 1) if match[2] else size - 1
        else:
            start, end = max(size - int(match[2]), 0), size - 1
        if start >= size or start > end:
            return "bad"
        return start, end


def content_type(path: Path) -> str:
    known = {
        ".mp3": "audio/mpeg",
        ".svg": "image/svg+xml",
        ".json": "application/json; charset=utf-8",
        ".js": "text/javascript; charset=utf-8",
        ".css": "text/css; charset=utf-8",
        ".html": "text/html; charset=utf-8",
        ".py": "text/plain; charset=utf-8",
        ".sh": "text/plain; charset=utf-8",
        ".md": "text/plain; charset=utf-8",
        ".txt": "text/plain; charset=utf-8",
    }
    return known.get(path.suffix.lower()) or mimetypes.guess_type(path.name)[0] or "application/octet-stream"


def make_server(library: Library, host: str, port: int) -> ThreadingHTTPServer:
    handler = type("BoundHandler", (Handler,), {"library": library})
    for candidate in range(port, port + 20):
        try:
            server = ThreadingHTTPServer((host, candidate), handler)
            server.daemon_threads = True
            return server
        except OSError:
            if port == 0:
                raise
    raise OSError(f"no free port from {port} to {port + 19}")


def serve(library: Library, host: str, port: int) -> int:
    server = make_server(library, host, port)
    shown = "localhost" if host in ("127.0.0.1", "localhost") else host
    batches = library.batches()
    count = sum(len(batch["items"]) for batch in batches)
    feedback = library.feedback_path
    shown_feedback = feedback.relative_to(ROOT) if feedback.is_relative_to(ROOT) else feedback
    print(f"The listening page: http://{shown}:{server.server_address[1]}/")
    print(f"{len(batches)} batches, {count} proposals. Verdicts and notes are saved to {shown_feedback} as you click.")
    print("Open the address in your browser. Ctrl+C stops the server.", flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print()
    finally:
        server.server_close()
    return 0


# --- checking a batch -----------------------------------------------------------


def check(library: Library, names: list[str]) -> int:
    """Prints what is wrong with each batch. Errors are format problems;
    audio that is not rendered yet is only a note."""
    folders = {folder.name: folder for folder in library.batch_folders()}
    chosen = names or sorted(folders)
    failed = False
    for name in chosen:
        folder = library.auditions / name
        errors, notes = check_batch(library, folder)
        status = "ok" if not errors else f"{len(errors)} problems"
        print(f"{name}: {status}" + (f", {len(notes)} notes" if notes else ""))
        for line in errors:
            print(f"  error: {line}")
        for line in notes:
            print(f"  note: {line}")
        failed = failed or bool(errors)
    return 1 if failed else 0


def check_batch(library: Library, folder: Path) -> tuple[list[str], list[str]]:
    errors: list[str] = []
    notes: list[str] = []
    if not BATCH_NAME.match(folder.name):
        errors.append(f"the folder is called <date>-<what>, like 2026-11-27-sounds, not {folder.name!r}")
    try:
        raw = json.loads((folder / "batch.json").read_text())
    except FileNotFoundError:
        return [f"no {folder.name}/batch.json"], notes
    except ValueError as problem:
        return [f"batch.json is not JSON: {problem}"], notes
    if not isinstance(raw, dict):
        return ["batch.json is a JSON object"], notes
    for field in BATCH_FIELDS:
        if field not in raw:
            errors.append(f"the batch has no {field!r}")
    if not isinstance(raw.get("items", []), list):
        errors.append("'items' is a list")
        return errors, notes
    if raw.get("date") and not re.fullmatch(r"\d{4}-\d{2}-\d{2}", str(raw["date"])):
        errors.append(f"the date is YYYY-MM-DD, not {raw['date']!r}")
    seen = set()
    for number, item in enumerate(raw.get("items", []), start=1):
        where = f"item {number}"
        if not isinstance(item, dict):
            errors.append(f"{where} is not an object")
            continue
        item_id = item.get("id")
        where = f"{item_id or where}"
        for field in ITEM_FIELDS:
            if field not in item:
                errors.append(f"{where}: no {field!r}")
        if not isinstance(item_id, str) or not item_id:
            continue
        if item_id in seen:
            errors.append(f"{where}: the id is used twice")
        seen.add(item_id)
        if "/" in item_id:
            errors.append(f"{where}: an id has no '/'")
        if item.get("kind") not in KINDS:
            errors.append(f"{where}: kind is one of {', '.join(KINDS)}, not {item.get('kind')!r}")
        for field in ("title", "about"):
            if field in item and not isinstance(item[field], str):
                errors.append(f"{where}: {field} is text")
        for field in ("audio", "pictures", "tags"):
            if field in item and not (isinstance(item[field], list) and all(isinstance(entry, str) for entry in item[field])):
                errors.append(f"{where}: {field} is a list of text")
        for name in item.get("audio") or []:
            if isinstance(name, str) and not library.find(folder.name, name):
                notes.append(f"{where}: {name} is not there yet (tools/audition.sh --render {folder.name})")
        for name in item.get("pictures") or []:
            if isinstance(name, str) and not library.find(folder.name, name):
                errors.append(f"{where}: the picture {name} is missing")
        source = item.get("source")
        # A source may be a path or a sentence; only a path is looked for.
        looks_like_path = isinstance(source, str) and source and " " not in source
        if looks_like_path and not (library.find(folder.name, source) or (ROOT / source).exists()):
            notes.append(f"{where}: the source {source} is not in the batch folder or the repository")
        replaces = item.get("replaces")
        if replaces not in (None, "") and not (isinstance(replaces, str) and (ROOT / replaces).exists()):
            notes.append(f"{where}: it replaces {replaces!r}, which the game does not have")
    return errors, notes


# --- rendering -------------------------------------------------------------------


def build_renderer() -> bool:
    result = subprocess.run(
        ["cargo", "build", "-q", "--release", "--manifest-path", str(CARGO_MANIFEST), "-p", "groovebox-core", "--bin", "groovebox-render"],
        cwd=ROOT,
    )
    return result.returncode == 0 and RENDERER.is_file()


def render(library: Library, batch: str, only: str | None, jobs: int, stats: bool, keep_wav: bool) -> int:
    folder = library.auditions / batch
    if not (folder / "batch.json").is_file():
        print(f"no batch {batch}: there is no {folder.relative_to(ROOT) if folder.is_relative_to(ROOT) else folder}/batch.json", file=sys.stderr)
        return 1
    out = library.rendered / batch
    out.mkdir(parents=True, exist_ok=True)
    songs = sorted((folder / "songs").glob("*.json")) if (folder / "songs").is_dir() else []
    if only:
        songs = [song for song in songs if only in song.name]
    failed = False
    if songs:
        if not build_renderer():
            print("building the renderer failed", file=sys.stderr)
            return 1
        print(f"rendering {len(songs)} songs of {batch} into {out.relative_to(ROOT) if out.is_relative_to(ROOT) else out}/")
        with ThreadPoolExecutor(max(1, jobs)) as pool:
            results = list(pool.map(lambda song: render_song(song, out, stats, keep_wav), songs))
        width = max(len(result["name"]) for result in results)
        for result in results:
            line = f"  {result['name']:<{width}}  "
            if result.get("error"):
                failed = True
                line += "FAILED: " + result["error"].strip().splitlines()[-1]
            else:
                line += f"{result['seconds']:5.1f} s  peak {result['peak']:.3f}  {result['dba']:6.1f} dBA"
                warnings = []
                if result["peak"] >= LOUD_PEAK:
                    warnings.append("at the ceiling")
                if result["dba"] < QUIET_DBA:
                    warnings.append("nearly silent")
                if warnings:
                    line += "  <- " + ", ".join(warnings)
            print(line)
    for hook in ("render.sh", "render.py"):
        script = folder / hook
        if script.is_file() and not only:
            print(f"running {hook}")
            command = ["bash" if hook.endswith(".sh") else sys.executable, str(script), str(folder), str(out)]
            if subprocess.run(command, cwd=ROOT).returncode != 0:
                print(f"{hook} failed", file=sys.stderr)
                failed = True
    if not songs and not any((folder / hook).is_file() for hook in ("render.sh", "render.py")):
        print(f"{batch} has nothing to render: no songs/ folder and no render.sh or render.py")
    errors, notes = check_batch(library, folder)
    for line in errors + notes:
        print(f"  {line}")
    return 1 if failed or errors else 0


def render_song(song: Path, out: Path, stats: bool, keep_wav: bool) -> dict:
    name = song.stem
    result = {"name": name}
    try:
        data = json.loads(song.read_text())
    except ValueError as problem:
        return {**result, "error": f"not JSON: {problem}"}
    options = data.pop("audition", None) or {}
    sources = out / ".src"
    sources.mkdir(exist_ok=True)
    plain = sources / song.name
    plain.write_text(json.dumps(data, indent=1) + "\n")
    wav = out / f"{name}.wav"
    command = [str(RENDERER), "--song", str(plain), "--out", str(wav), "--tail", str(options.get("tail", DEFAULT_TAIL))]
    for option in ("bars", "seed"):
        if option in options:
            command += [f"--{option}", str(options[option])]
    command += [str(arg) for arg in options.get("args", [])]
    if not stats:
        command.append("--no-stats")
    run = subprocess.run(command, capture_output=True, text=True, cwd=ROOT)
    if run.returncode != 0 or not wav.is_file():
        return {**result, "error": run.stderr or run.stdout or "the renderer failed"}
    (out / f"{name}.txt").write_text(run.stdout)
    match = re.search(r"peak ([\d.]+).*?to the ear (-?[\d.]+|-inf) dBA", run.stdout)
    seconds = re.search(r"= ([\d.]+) s at", run.stdout)
    result["peak"] = float(match[1]) if match else 0.0
    result["dba"] = float(match[2]) if match and match[2] != "-inf" else -200.0
    result["seconds"] = float(seconds[1]) if seconds else 0.0
    for command in (
        ["-codec:a", "libmp3lame", "-b:a", MP3_BITRATE, str(out / f"{name}.mp3")],
        ["-lavfi", SPECTROGRAM, "-frames:v", "1", "-q:v", "3", str(out / f"{name}.spectrogram.jpg")],
    ):
        made = subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(wav), *command], capture_output=True, text=True)
        if made.returncode != 0:
            return {**result, "error": made.stderr or "ffmpeg failed"}
    # Pictures of an older render in another format would be found first.
    for suffix in SPECTROGRAM_SUFFIXES[1:]:
        (out / f"{name}{suffix}").unlink(missing_ok=True)
    if not keep_wav:
        wav.unlink()
    return result


# --- the self-test ------------------------------------------------------------------


def self_test() -> int:
    """Starts a server on a scratch folder with a made-up batch, and goes
    through what the page does: list, fetch a file and part of it, save a
    verdict and a note, take them away."""
    problems = []

    def expect(condition: bool, what: str) -> None:
        print(("ok    " if condition else "FAIL  ") + what)
        if not condition:
            problems.append(what)

    with tempfile.TemporaryDirectory(prefix="audition-test-") as scratch:
        base = Path(scratch)
        library = Library(base / "auditions", base / "rendered")
        batch = "2026-01-02-test"
        (library.auditions / batch).mkdir(parents=True)
        (library.rendered / batch).mkdir(parents=True)
        (library.auditions / batch / "batch.json").write_text(
            json.dumps(
                {
                    "title": "Test",
                    "made_by": "self-test",
                    "date": "2026-01-02",
                    "about": "",
                    "items": [
                        {
                            "id": "hum",
                            "kind": "sound",
                            "title": "Hum",
                            "about": "A test.",
                            "audio": ["hum.mp3", "hum.now.mp3"],
                            "pictures": ["hum.svg"],
                            "source": "hum.json",
                            "replaces": None,
                            "tags": ["test"],
                        }
                    ],
                }
            )
        )
        (library.auditions / batch / "hum.svg").write_text("<svg xmlns='http://www.w3.org/2000/svg'/>")
        (library.auditions / batch / "hum.json").write_text("{}")
        (library.rendered / batch / "hum.mp3").write_bytes(bytes(range(256)) * 4)
        (library.rendered / batch / "hum.spectrogram.png").write_bytes(b"png")
        older = library.auditions / "2025-12-31-older"
        older.mkdir()
        (older / "batch.json").write_text("{not json")

        server = make_server(library, "127.0.0.1", 0)
        thread = threading.Thread(target=server.serve_forever, daemon=True)
        thread.start()
        address = f"http://127.0.0.1:{server.server_address[1]}"

        def fetch(path: str, data: dict | None = None, headers: dict | None = None):
            request = urllib.request.Request(address + path, headers=headers or {})
            if data is not None:
                request.data = json.dumps(data).encode()
                request.add_header("Content-Type", "application/json")
            try:
                with urllib.request.urlopen(request, timeout=5) as response:
                    return response.status, dict(response.headers), response.read()
            except urllib.error.HTTPError as error:
                return error.code, dict(error.headers), error.read()

        try:
            status, _, body = fetch("/")
            expect(status == 200 and b"<html" in body.lower(), "the page is served")
            status, _, body = fetch("/api/batches")
            listed = json.loads(body)
            expect(status == 200 and [entry["name"] for entry in listed] == [batch, "2025-12-31-older"], "batches come newest first")
            expect("error" in listed[1], "a broken batch is listed with its error")
            item = listed[0]["items"][0]
            expect([take["label"] for take in item["takes"]] == ["Proposal", "Now in the game"], "takes are named")
            expect(item["takes"][0]["spectrogram"] is not None and item["takes"][1]["url"] is None, "a spectrogram is found, a missing render is said")
            expect(item["pictures"][0]["url"] is not None and item["source_url"] is not None, "pictures and the source are found")
            status, headers, body = fetch(item["takes"][0]["url"])
            expect(status == 200 and len(body) == 1024 and headers.get("Content-Type") == "audio/mpeg", "an audio file is served")
            status, headers, body = fetch(item["takes"][0]["url"], headers={"Range": "bytes=10-19"})
            expect(status == 206 and body == bytes(range(10, 20)) and headers.get("Content-Range") == "bytes 10-19/1024", "part of it is served")
            status, _, _ = fetch(f"/files/{batch}/../../../etc/passwd")
            expect(status == 404, "nothing outside the batch is served")
            status, _, _ = fetch("/files/../tools/audition.py")
            expect(status == 404, "nothing outside the batches is served")
            status, _, _ = fetch("/source/tools/audition.py")
            expect(status == 404, "a file no batch names as its source is not served")
            key = f"{batch}/hum"
            status, _, body = fetch("/api/feedback", {"key": key, "verdict": "keep"})
            expect(status == 200 and json.loads(body)["entry"]["verdict"] == "keep", "a verdict is saved")
            fetch("/api/feedback", {"key": key, "note": "warmer, please  "})
            saved = json.loads(library.feedback_path.read_text())
            expect(saved[key]["verdict"] == "keep" and saved[key]["note"] == "warmer, please", "a note is added to it, in the file")
            expect("at" in saved[key], "the time is written")
            status, _, _ = fetch("/api/feedback", {"key": key, "verdict": "maybe"})
            expect(status == 400, "an unknown verdict is refused")
            fetch("/api/feedback", {"key": key, "verdict": None, "note": ""})
            expect(json.loads(library.feedback_path.read_text()) == {}, "taking both away removes the entry")
            errors, notes = check_batch(library, library.auditions / batch)
            expect(not errors and any("hum.now.mp3" in note for note in notes), "the check finds the missing render")
        finally:
            server.shutdown()
            server.server_close()
    print("self-test passed" if not problems else f"self-test failed: {len(problems)} problems")
    return 1 if problems else 0


def page_test() -> int:
    """Serves a made-up batch of three proposals from a scratch folder and
    has tools/audition/test.mjs drive the page in headless Chromium (muted,
    its audio replaced by an offline one, so nothing sounds): every key, and
    the verdicts and notes reaching the scratch feedback.json."""
    node = shutil.which("node")
    chromium = next((shutil.which(name) for name in ("chromium", "chromium-browser", "google-chrome") if shutil.which(name)), None)
    if not node or not chromium or not shutil.which("ffmpeg"):
        print("the page test needs node, chromium and ffmpeg", file=sys.stderr)
        return 1
    with tempfile.TemporaryDirectory(prefix="audition-page-") as scratch:
        base = Path(scratch)
        library = Library(base / "auditions", base / "rendered")
        batch = "2026-01-02-test"
        folder = library.auditions / batch
        rendered = library.rendered / batch
        folder.mkdir(parents=True)
        rendered.mkdir(parents=True)

        def item(item_id: str, group: str, audio: list[str], pictures: list[str], kind: str = "sound") -> dict:
            return {
                "id": item_id, "kind": kind, "title": item_id.capitalize(), "about": f"The {item_id}.", "audio": audio,
                "pictures": pictures, "source": "", "replaces": None, "tags": ["test"], "group": group,
            }

        items = [
            item("one", "First", ["one.mp3", "one.now.mp3"], []),
            item("two", "First", ["two.mp3"], []),
            item("three", "Second", [], ["three.svg"], kind="instrument"),
        ]
        (folder / "batch.json").write_text(json.dumps({"title": "Test", "made_by": "page test", "date": "2026-01-02", "about": "", "items": items}))
        (folder / "three.svg").write_text("<svg xmlns='http://www.w3.org/2000/svg' width='400' height='100'><rect width='400' height='100' fill='#345'/></svg>")
        for name, hz in (("one", 440), ("one.now", 330), ("two", 550)):
            subprocess.run(
                ["ffmpeg", "-v", "error", "-y", "-f", "lavfi", "-i", f"sine=frequency={hz}:duration=3", "-ac", "2", "-b:a", "128k", str(rendered / f"{name}.mp3")],
                check=True,
            )
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(rendered / "one.mp3"), "-lavfi", SPECTROGRAM, "-frames:v", "1", str(rendered / "one.spectrogram.jpg")], check=True)
        library.feedback_path.write_text("{}\n")

        server = make_server(library, "127.0.0.1", 0)
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            run = subprocess.run(
                [node, str(PAGE / "test.mjs"), f"http://127.0.0.1:{server.server_address[1]}/", str(library.feedback_path), str(base / "profile")],
                env={**os.environ, "CHROMIUM": chromium},
                timeout=120,
            )
        except subprocess.TimeoutExpired:
            print("the page test took more than two minutes", file=sys.stderr)
            return 1
        finally:
            server.shutdown()
            server.server_close()
    return run.returncode


def main() -> int:
    parser = argparse.ArgumentParser(prog="tools/audition.sh", description="The listening page, and making its audio.")
    parser.add_argument("--port", type=int, default=DEFAULT_PORT, help=f"port to serve on (default {DEFAULT_PORT}, or the next free one)")
    parser.add_argument("--host", default="127.0.0.1", help="address to serve on (default 127.0.0.1, this machine only)")
    parser.add_argument("--render", metavar="BATCH", help="make the batch's audio from its sources")
    parser.add_argument("--only", metavar="TEXT", help="with --render: only songs whose file name contains TEXT")
    parser.add_argument("--jobs", type=int, default=3, help="with --render: songs rendered at once (default 3)")
    parser.add_argument("--stats", action="store_true", help="with --render: also each track's numbers in <name>.txt (slower)")
    parser.add_argument("--keep-wav", action="store_true", help="with --render: keep the WAV files")
    parser.add_argument("--check", nargs="*", metavar="BATCH", help="check batches against the format (all if none named)")
    parser.add_argument("--self-test", action="store_true", help="try the server on a scratch folder")
    parser.add_argument("--page-test", action="store_true", help="drive the page in headless Chromium on a scratch folder")
    parser.add_argument("--auditions", type=Path, default=ROOT / "auditions", help="the batches and feedback.json (default auditions/)")
    parser.add_argument("--rendered", type=Path, default=ROOT / ".shots" / "auditions", help="their audio (default .shots/auditions/)")
    args = parser.parse_args()
    library = Library(args.auditions.resolve(), args.rendered.resolve())
    if args.self_test:
        return self_test()
    if args.page_test:
        return page_test()
    if args.render:
        if not shutil.which("ffmpeg"):
            print("ffmpeg is needed to make MP3s and spectrograms", file=sys.stderr)
            return 1
        return render(library, args.render.strip("/").removeprefix("auditions/"), args.only, args.jobs, args.stats, args.keep_wav)
    if args.check is not None:
        return check(library, [name.strip("/").removeprefix("auditions/") for name in args.check])
    return serve(library, args.host, args.port)


if __name__ == "__main__":
    sys.exit(main())
