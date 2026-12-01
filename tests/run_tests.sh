#!/usr/bin/env bash
# Lanza todas las pruebas sin abrir ventanas.
# Uso:  GODOT=/ruta/a/godot tests/run_tests.sh
# Usa una carpeta de datos temporal: no toca tu partida, tus fotos ni el emparejamiento.
set -u
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
if ! command -v "$GODOT" >/dev/null; then
	echo "No encuentro Godot. Usa: GODOT=/ruta/a/godot tests/run_tests.sh" >&2
	exit 2
fi

DATA="$(mktemp -d)"
export XDG_DATA_HOME="$DATA"
trap 'kill $(jobs -p) 2>/dev/null; rm -rf "$DATA"' EXIT
result=0
run() { timeout 120 "$GODOT" --headless --path . "$@"; }

echo "== Importación"
run --import >"$DATA/import.log" 2>&1
if grep -E "SCRIPT ERROR|Parse Error|Failed to load" "$DATA/import.log"; then result=1; fi

echo "== Datos, mapas, fotos y minijuegos"
run res://tests/test_game.tscn 2>&1 | tee "$DATA/game.log" | grep -vE "^Godot Engine|^$"
[ "${PIPESTATUS[0]}" -eq 0 ] || result=1
if grep -q "SCRIPT ERROR" "$DATA/game.log"; then result=1; fi

echo "== Red local"
lan() { run res://tests/test_lan.tscn -- "$1" >"$DATA/lan_$1.log" 2>&1; }
lan host & host=$!
sleep 1.5
lan discover || result=1
lan wrong_code || result=1
lan client & client=$!
sleep 2
lan third || result=1
wait "$client" || result=1
wait "$host" || result=1
grep -hE "^\[|ERROR" "$DATA"/lan_*.log
if grep -q "SCRIPT ERROR" "$DATA"/lan_*.log; then result=1; fi

[ "$result" -eq 0 ] && echo "== TODO CORRECTO" || echo "== HAY FALLOS"
exit "$result"
