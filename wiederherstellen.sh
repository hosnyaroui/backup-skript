#!/usr/bin/env bash
# Spielt eine Sicherung in einen leeren Ordner zurück.
# Aufruf: wiederherstellen.sh ARCHIV ZIEL
set -euo pipefail

fehler() { echo "FEHLER: $*" >&2; exit 1; }

[[ $# -eq 2 ]] || fehler "Aufruf: wiederherstellen.sh ARCHIV ZIEL"
[[ -f $1 && -f $1.sha256 ]] || fehler "Archiv oder Prüfsumme fehlt: $1"

(cd -- "$(dirname -- "$1")" && sha256sum --quiet -c -- "$(basename -- "$1").sha256") \
  || fehler "Die Prüfsumme stimmt nicht, das Archiv ist beschädigt"

mkdir -p -- "$2"
[[ -z $(ls -A -- "$2") ]] || fehler "Das Ziel ist nicht leer: $2"
tar -xzf "$1" -C "$2"
echo "OK: wiederhergestellt nach $2"
