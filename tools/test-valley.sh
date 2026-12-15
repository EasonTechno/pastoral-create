#!/bin/sh
# Use a disposable profile so smoke tests never write to the player's slots.
set -eu
cd "$(dirname "$0")/.."
GODOT_BIN=$(command -v "${GODOT:-godot}")
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
export HOME="$root" XDG_DATA_HOME="$root/data" XDG_CACHE_HOME="$root/cache" XDG_CONFIG_HOME="$root/cfg"
mkdir -p "$XDG_DATA_HOME" "$XDG_CACHE_HOME" "$XDG_CONFIG_HOME"
run() {
    "$GODOT_BIN" --headless --path godot "$@" >"$root/godot.log" 2>&1 || { cat "$root/godot.log"; exit 1; }
    if grep -q 'ERROR:' "$root/godot.log"; then cat "$root/godot.log"; exit 1; fi
    tail -n 1 "$root/godot.log"
}
run --import
export PACKS_UI=1
run --fixed-fps 30 --script res://tests/boot.gd
for suite in farm clockwork rail_logic automata blueprints district airship astrarium bench launch5 works works_editor seasons neighbors neighbors_world cosmos rivet chronicle art_dials launch6 campaign story packs storage industry guild kitchen expedition apiary theatre voyage streaming frustum touch survey journey edges network_lobby controls preview garden fauna fauna_trail decor decor_editor social social_world works_atlas art_lighting expansion atlas_play school ribbon pocket porcelain lobby_touch workshop_touch glass editions vantage poppets toyhouses earthworks canopy63 easel studio carillon; do
    run --script "res://tests/$suite.gd"
done
TEST_TOUCH=1 run --script res://tests/controls.gd
run --fixed-fps 30 --script res://tests/gestures.gd
run --fixed-fps 30 --script res://tests/orthographic.gd
if [ "${VALLEY_STRESS:-0}" = 1 ]; then
    run --script res://tests/industrial_scale.gd
    DECOR_ALL_MESHES=1 run --script res://tests/decor.gd
fi
node --test valley-server/server.test.mjs
node valley-server/test-godot.mjs "$GODOT_BIN"
node valley-server/test-godot.mjs "$GODOT_BIN" --session
node valley-server/test-godot.mjs "$GODOT_BIN" --eight
VALLEY_GAME="$GODOT_BIN" VALLEY_PROJECT="$PWD/godot" node --test valley-server/keeper.test.mjs
