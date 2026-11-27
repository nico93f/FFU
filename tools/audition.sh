#!/usr/bin/env bash
# The listening page: proposals agents made overnight (sounds, kits,
# instruments...), each to keep, improve or throw away, with a note.
#
#   tools/audition.sh                     serve the page and print its address
#                                         (http://localhost:8765/); open it in
#                                         a browser yourself. Ctrl+C stops it.
#   tools/audition.sh --port 9000         another port
#   tools/audition.sh --render BATCH      make a batch's audio (MP3s and
#                                         spectrograms in .shots/auditions/)
#                                         from the sources committed with it
#   tools/audition.sh --render BATCH --only bass --stats
#                                         only some of it, with every track's
#                                         numbers in .shots/auditions/BATCH/*.txt
#   tools/audition.sh --check [BATCH]     check batches against the format
#   tools/audition.sh --self-test         try the server on a scratch folder
#   tools/audition.sh --page-test         drive the page in headless, muted
#                                         Chromium on a made-up batch
#
# Verdicts and notes are written to auditions/feedback.json as they are
# clicked. A batch is a folder auditions/<date>-<what>/ with a batch.json;
# the format is in docs/specs/07-night-work.md, package N4.
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1

exec python3 tools/audition.py "$@"
