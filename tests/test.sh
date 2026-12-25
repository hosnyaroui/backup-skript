#!/usr/bin/env bash
# Testet beide Skripte in einem temporären Ordner.
set -uo pipefail
skripte=$(cd "$(dirname "$0")/.." && pwd)
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
fehler=0

pruefe() { # pruefe TEXT BEFEHL...
  local text=$1; shift
  if "$@" > "$t/log" 2>&1; then echo "ok      $text"; else echo "FEHLER  $text"; cat "$t/log"; fehler=1; fi
}
meldet() { # meldet TEXT BEFEHL...: Der Befehl muss mit dieser Meldung scheitern
  local text=$1 ausgabe; shift
  ausgabe=$("$@" 2>&1) && return 1
  echo "$ausgabe"
  [[ $ausgabe == *"$text"* ]]
}
anzahl_ist() { [[ $(find "$t/ziel" -name '*.tar.gz' | wc -l) -eq $1 ]]; }
sichere() { bash "$skripte/backup.sh" "$@"; }
hole() { bash "$skripte/wiederherstellen.sh" "$@"; }

mkdir -p "$t/daten/Ordner mit Leerzeichen"
echo "Hallo" > "$t/daten/Ordner mit Leerzeichen/ä.txt"
echo "versteckt" > "$t/daten/.versteckt"
ln -s .versteckt "$t/daten/link"

pruefe "Sichern" sichere "$t/daten" "$t/ziel" 2
archiv=$(find "$t/ziel" -name '*.tar.gz')
pruefe "Wiederherstellen" hole "$archiv" "$t/neu"
pruefe "Inhalt ist gleich" diff -r --no-dereference "$t/daten" "$t/neu"
pruefe "Sicherung ist nur für den Besitzer lesbar" test "$(stat -c %a "$archiv")" = 600
pruefe "Nicht leeres Ziel wird abgelehnt" meldet "nicht leer" hole "$archiv" "$t/neu"

sleep 1; sichere "$t/daten" "$t/ziel" 2 > /dev/null
sleep 1; sichere "$t/daten" "$t/ziel" 2 > /dev/null
pruefe "Nur die letzten 2 bleiben" anzahl_ist 2
pruefe "Die älteste ist weg" test ! -e "$archiv"

archiv=$(find "$t/ziel" -name '*.tar.gz' | head -1)
echo x >> "$archiv"
pruefe "Beschädigtes Archiv wird erkannt" meldet "beschädigt" hole "$archiv" "$t/neu2"
pruefe "Ziel in der Quelle wird abgelehnt" meldet "nicht in der Quelle" sichere "$t/daten" "$t/daten/backup"
pruefe "Dabei entsteht kein Ordner in der Quelle" test ! -e "$t/daten/backup"
pruefe "Fehlende Quelle wird abgelehnt" meldet "nicht gefunden" sichere "$t/gibtsnicht" "$t/ziel"
pruefe "Falsche Anzahl wird abgelehnt" meldet "ab 1" sichere "$t/daten" "$t/ziel" 0

exec 8> "$t/ziel/.sperre"; flock 8
pruefe "Zweite Sicherung gleichzeitig wird abgelehnt" meldet "läuft schon" sichere "$t/daten" "$t/ziel" 2
pruefe "Es bleiben keine Arbeitsordner zurück" test -z "$(find "$t/ziel" -name '.arbeit-*')"
exit $fehler
