#!/usr/bin/env bash
# =============================================================================
# chess_play.sh — play a full game against the Chess Ex API with Stockfish
# =============================================================================
#
# WHAT IT DOES
#   Creates a game at https://chess.stfx.eu/api, then plays it to the end:
#   Stockfish picks our moves, the API's engine answers via empty-body POSTs.
#   It prints a SAN move log and, on request, downloads the archived PGN.
#
#   The API returns a full FEN after every move, so no board/move parsing is
#   needed on our side: the FEN goes straight into Stockfish's
#   `position fen ...` command, and Stockfish's `bestmove` (UCI, e.g. e2e4)
#   is posted back verbatim — the API accepts both SAN and UCI.
#
# -----------------------------------------------------------------------------
# INSTALLING STOCKFISH
# -----------------------------------------------------------------------------
#
# Option A — prebuilt binary, no root (used to produce the game in this repo)
#   The release "universal" tarball is one self-contained binary.
#
#     mkdir -p ~/bin ~/stockfish
#     curl -L -o /tmp/sf.tar.gz \
#       https://github.com/official-stockfish/Stockfish/releases/download/sf_19/stockfish-linux-arm64-universal.tar.gz
#     tar -xzf /tmp/sf.tar.gz -C ~/stockfish
#     install -m 755 ~/stockfish/stockfish/stockfish-linux-arm64-universal ~/bin/stockfish
#
#   For x86-64 use `stockfish-linux-x86-64-universal.tar.gz` and
#   `stockfish-linux-x86-64-universal` respectively.
#   Verify:
#     printf 'uci\nquit\n' | ~/bin/stockfish | grep 'id name'   # -> Stockfish 19
#
# Option B — distro package (needs root)
#     sudo apt-get update && sudo apt-get install -y stockfish
#     command -v stockfish
#
# Option C — build from source (needs g++/make, takes a few minutes)
#     git clone --depth 1 https://github.com/official-stockfish/Stockfish.git
#     cd Stockfish/src && make -j"$(nproc)" build ARCH=armv8   # or ARCH=x86-64
#     # binary: ./stockfish
#
# -----------------------------------------------------------------------------
# USAGE
# -----------------------------------------------------------------------------
#
#   ./chess_play.sh [white|black] [movetime_ms] [first_move_uci]
#
#   ./chess_play.sh white 800          # play White, 800 ms/move
#   ./chess_play.sh black 1000         # play Black
#   ./chess_play.sh white 800 d2d4     # force 1.d4 (useful: some openings make
#                                      # the server engine time out, see below)
#
#   Environment variables:
#     SF_BIN=/path/to/stockfish   Stockfish binary (auto-detected otherwise)
#     RESUME=<game-id>            Continue an existing game instead of creating
#     PGN_OUT=/path/game.pgn      Download the archived PGN when the game ends
#     THREADS=4  HASH=128         Stockfish Threads / Hash (MB)
#
#   Exit codes: 0 finished, 1 request/API error, 2 server engine stuck (504).
#
# -----------------------------------------------------------------------------
# API NOTES (https://chess.stfx.eu/api)
# -----------------------------------------------------------------------------
#
#   POST /api/games[?color=white|black]  -> 201, body FEN, Location + headers
#   GET  /api/games/{id}                 -> 200, body FEN
#   POST /api/games/{id}/move            -> 200, body FEN
#        body = your move (SAN or UCI) or empty for the engine's move
#   State headers: X-Chess-Your-Turn, X-Chess-Game-Over, X-Chess-Status,
#                  X-Chess-Result, X-Chess-Ply, X-Chess-Last-Move,
#                  X-Chess-Recorded-Game, ...
#
#   Limits: 10 game creations/min, 60 moves/min, 429 + Retry-After.
#   Games expire 1 h after the last request (24 h max from creation).
#
# KNOWN GOTCHAS
#   * The request body is only read when a Content-Type header is present.
#     Sending a body with no Content-Type at all (e.g. `curl --data-binary`)
#     makes the server treat the request as an engine-move request and reply
#     `409 not your turn`. This script always sends
#     `-H 'Content-Type: text/plain'`. The API docs claim no content type is
#     required; in practice it is.
#   * JSON bodies are rejected with 415.
#   * The server engine sometimes returns `504 the engine timed out` after
#     ~10 s (reproducibly in some complex middlegames). A 504 does not advance
#     the game, so that game cannot continue. This script retries a few times,
#     then exits with code 2; restart with a different opening.
#
# =============================================================================

set -u
set -o pipefail

BASE=https://chess.stfx.eu/api
COLOR=${1:-white}
MOVETIME=${2:-800}
FIRST=${3:-}
MAXPLIES=400
THREADS=${THREADS:-4}
HASH=${HASH:-128}
PGN_OUT=${PGN_OUT:-}

# --- locate Stockfish -------------------------------------------------------
SF=${SF_BIN:-}
if [ -z "$SF" ]; then
  for c in \
    "$HOME/bin/stockfish" \
    "$HOME/stockfish/stockfish/stockfish-linux-arm64-universal" \
    "$HOME/stockfish/stockfish/stockfish-linux-x86-64-universal" \
    "$(command -v stockfish 2>/dev/null || true)" \
    /usr/games/stockfish \
    /usr/local/bin/stockfish
  do
    if [ -n "$c" ] && [ -x "$c" ]; then SF=$c; break; fi
  done
fi
if [ -z "$SF" ] || [ ! -x "$SF" ]; then
  echo "ERROR: Stockfish not found. Set SF_BIN=/path/to/stockfish." >&2
  echo "       See the installation notes at the top of this script." >&2
  exit 1
fi

tmp=$(mktemp -d)
hdr=$tmp/hdr; body=$tmp/body; sfout=$tmp/sfout
trap 'rm -rf "$tmp"' EXIT

hdrval() { awk -F': ' -v k="$1" 'tolower($1)==k{gsub(/\r/,"",$2);print $2}' "$hdr" | tail -1; }

get_state() {
  local c
  c=$(curl -sS --max-time 30 -D "$hdr" -o "$body" -w '%{http_code}' "$BASE/games/$id")
  [ "$c" = "200" ] || { echo "GET FAILED ($c)" >&2; return 1; }
  fen=$(cat "$body")
}

# --- create or resume the game ---------------------------------------------
if [ -n "${RESUME:-}" ]; then
  id=$RESUME
  get_state || exit 1
  echo "GAME_ID=$id"
  echo "COLOR=$(hdrval x-chess-player-color)"
  echo "---"
else
  code=$(curl -sS --max-time 60 -D "$hdr" -o "$body" -w '%{http_code}' \
          -X POST -H 'Content-Type: text/plain' "$BASE/games?color=$COLOR")
  [ "$code" = "201" ] || { echo "CREATE FAILED ($code): $(cat "$body")"; exit 1; }
  id=$(hdrval x-chess-game-id)
  fen=$(cat "$body")
  echo "GAME_ID=$id"
  echo "COLOR=$COLOR"
  echo "---"
fi

# --- main game loop ---------------------------------------------------------
mycount=0
while :; do
  [ "$(hdrval x-chess-game-over)" = "true" ] && break
  preply=$(hdrval x-chess-ply)

  if [ "$(hdrval x-chess-your-turn)" = "true" ]; then
    if [ -n "$FIRST" ] && [ "$mycount" -eq 0 ]; then
      mv="$FIRST"; ev="(forced)"
    else
      # Stockfish needs stdin kept open while it searches: feed the setup,
      # wait, then `go movetime`, wait for the search, then `quit`.
      wait=$(awk -v m="$MOVETIME" 'BEGIN{printf "%.2f", m/1000 + 0.7}')
      { printf 'uci\nsetoption name Threads value %s\nsetoption name Hash value %s\nisready\nposition fen %s\n' \
          "$THREADS" "$HASH" "$fen"
        sleep 0.3
        printf 'go movetime %s\n' "$MOVETIME"
        sleep "$wait"
        printf 'quit\n'
      } | "$SF" > "$sfout" 2>/dev/null
      mv=$(awk '/^bestmove/{m=$2} END{print m}' "$sfout")
      ev=$(grep -oE 'score (cp|mate) -?[0-9]+' "$sfout" | tail -1)
    fi
    payload="$mv"; who="ME"; mycount=$((mycount+1))
  else
    mv="-"; ev=""; payload=""; who="ENGINE"
  fi

  attempt=0
  while :; do
    code=$(curl -sS --max-time 120 -D "$hdr" -o "$body" -w '%{http_code}' \
            -X POST -H 'Content-Type: text/plain' --data "$payload" \
            "$BASE/games/$id/move")
    [ "$code" = "200" ] && break

    if [ "$code" = "429" ]; then
      ra=$(hdrval retry-after); ra=${ra:-3}; sleep "$ra"; continue
    fi
    if [ "$code" = "504" ] || [ "$code" = "500" ] || [ "$code" = "502" ] || [ "$code" = "503" ]; then
      attempt=$((attempt+1))
      echo "  [server $code on ply $preply, attempt $attempt]"
      if [ "$attempt" -ge 4 ]; then
        echo "SERVER_ENGINE_STUCK"
        echo "FEN=$fen"
        exit 2
      fi
      sleep 1
      get_state || exit 1
      # If the engine did move despite the error, keep going.
      [ "$(hdrval x-chess-ply)" != "$preply" ] && { echo "  [state advanced, continuing]"; break; }
      continue
    fi
    echo "MOVE FAILED ($code): $(cat "$body")  fen=$fen"; exit 1
  done

  fen=$(cat "$body")
  echo "$(printf '%3s' "$(hdrval x-chess-ply)"). $who  $(hdrval x-chess-last-move)  ${ev}"
done

# --- result ----------------------------------------------------------------
recorded=$(hdrval x-chess-recorded-game)
echo "---"
echo "STATUS=$(hdrval x-chess-status)"
echo "RESULT=$(hdrval x-chess-result)"
echo "PLY=$(hdrval x-chess-ply)"
echo "RECORDED=$recorded"
echo "FINAL_FEN=$fen"

if [ -n "$PGN_OUT" ] && [ -n "$recorded" ]; then
  if curl -sS --max-time 30 "https://chess.stfx.eu/history/$recorded/download" -o "$PGN_OUT"; then
    echo "PGN=$PGN_OUT"
  fi
fi
