#!/bin/bash

# Helper function to add Windows games to Faugus Launcher

# Usage:
#   faugus-add-game.sh --name "My Game" \
#                      --game_id "my-game"
#                      --exe /path/to/game.exe \
#                      --prefix ~/Faugus/mygame \
#                      --game_args "--some-games-arg" \
#                      --launcher_args "WINEDLLOVERRIDES="winmm.dll=n,b"" \
#                      --pre_launch "~/path/file.sh"
#                      --post_launch "~/path/file.sh"

# Requirements: jq. Run while Faugus Launcher is CLOSED.


set -euo pipefail


usage() {
    grep '^#' "$0" | tail -n +2 | head -n 11 | sed 's/^# \{0,1\}//'
    exit 1
}

error() { 
    echo "Error: $*" >&2; 
    zenity --notification --text="$1"
    exit 1; 
}


SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
JD="$SCRIPT_DIR/jq-linux-amd64"

NAME="" EXE="" PREFIX="" GARGS="" LARGS="" PREL="" POSTL="" GAMEID=""

while [[ $# -gt 0 ]]; do
    case "$1" in
        --name)           [[ $# -ge 2 ]] || { error "--name requires a value"; }; NAME="$2"; shift 2 ;;
        --game_id)        [[ $# -ge 2 ]] || { error "--game_id requires a value"; }; GAMEID="$2"; shift 2 ;;
        --exe)            [[ $# -ge 2 ]] || { error "--exe requires a value"; }; EXE="$2"; shift 2 ;;
        --prefix)         [[ $# -ge 2 ]] || { error "--prefix requires a value" >&2; exit 1; }; PREFIX="$2"; shift 2 ;;
        --game_args)      [[ $# -ge 2 ]] || { error "--game_args requires a value" >&2; exit 1; }; GARGS="$2"; shift 2 ;;
        --launcher_args)  [[ $# -ge 2 ]] || { error "--launcher_args requires a value" >&2; exit 1; }; LARGS="$2"; shift 2 ;;
        --pre_launch)     [[ $# -ge 2 ]] || { error "--pre_launch requires a value" >&2; exit 1; }; PREL="$2"; shift 2 ;;
        --post_launch)    [[ $# -ge 2 ]] || { error "--post_launch requires a value" >&2; exit 1; }; POSTL="$2"; shift 2 ;;
        --help|-h)        usage ;;
        *)                echo "Unknown option: $1" >&2; usage ;;
    esac
done



if [[ -z "$NAME" ]]; then
    error "--name is required." >&2
    exit 1
fi

if [[ -z "$GAMEID" ]]; then
    error "--game_id is required." >&2
    exit 1
fi

if [[ -z "$EXE" ]]; then
    error "--exe is required." >&2
    exit 1
fi

if [[ -z "$PREFIX" ]]; then
    error "--prefix is required." >&2
    exit 1
fi

#check for jq
command -v "$JD" >/dev/null || error "jq is required (install with your package manager)."

#Fuagus Data paths
BASE="${XDG_DATA_HOME:-$HOME/.var/app/io.github.Faugus.faugus-launcher/data}/faugus-launcher"
GAMES_JSON="$BASE/games.json"

[[ -f "$GAMES_JSON" ]] || error "games.json not found at $GAMES_JSON. Open Faugus once and add a game via the GUI first, so the file and its field schema exist."

# back up and verify Faugus is not running 
if flatpak ps | grep -i faugus >/dev/null; then
    error "Faugus Launcher appears to be running. Close it (including the tray icon) so it does not overwrite your changes on exit."
fi

cp "$GAMES_JSON" "$GAMES_JSON.bak.$(date +%s)"


#Inspect the schema of an existing entry so field names match
TEMPLATE=$("$JD" -c '.[0] // empty' "$GAMES_JSON")
if [[ -n "$TEMPLATE" ]]; then
    echo "Using field schema from existing first entry:"
    echo "  $("$JD" -r 'keys | join(", ")' <<<"$TEMPLATE")"
else
    echo "Warning: games.json is empty; using minimal default fields." >&2
fi

#check for dup
"$JD" -e --arg id "$GAMEID" 'map(select(.gameid == $id)) | length == 0' "$GAMES_JSON" \
    || { error "Game $GAMEID already exists"; }

NEW_ENTRY=$("$JD" -n \
    --arg gameid   "$GAMEID" \
    --arg title    "$NAME" \
    --arg exe      "$EXE" \
    --arg prefix   "$PREFIX" \
    --arg gargs    "$GARGS" \
    --arg largs    "$LARGS" \
    --arg pre      "$PREL" \
    --arg post     "$POSTL" \
    '{
        gameid:          $gameid,
        title:           $title,
        path:            $exe,
        prefix:          $prefix,
        game_arguments:  $gargs,
        launch_arguments:$largs,
        gamemode:        true,
        no_sleep:        true,
        gpu:             "",
        pre_launch:      $pre,
        post_launch:     $post,
        cover:           "",
        playtime:        0
    }')


# Insert and write back 
"$JD" --argjson game "$NEW_ENTRY" '. + [$game]' "$GAMES_JSON" > "$GAMES_JSON.tmp"
mv "$GAMES_JSON.tmp" "$GAMES_JSON"