#!/usr/bin/env bash
# Sichert einen Ordner, prüft die Sicherung und löscht alte Sicherungen.
# Aufruf: backup.sh QUELLE ZIEL [ANZAHL]
set -euo pipefail

fehler() { echo "FEHLER: $*" >&2; exit 1; }

[[ $# -ge 2 && $# -le 3 ]] || fehler "Aufruf: backup.sh QUELLE ZIEL [ANZAHL]"
anzahl=${3:-7}
[[ -d $1 ]] || fehler "Quelle nicht gefunden: $1"
[[ $anzahl =~ ^[1-9][0-9]*$ ]] || fehler "ANZAHL muss eine Zahl ab 1 sein"

umask 077 # Sicherungen darf nur der eigene Benutzer lesen
quelle=$(realpath -- "$1")
ziel=$(realpath -m -- "$2")
[[ $ziel/ != "$quelle"/* ]] || fehler "Das Ziel darf nicht in der Quelle liegen"
mkdir -p -- "$ziel"

# Nur eine Sicherung gleichzeitig
exec 9> "$ziel/.sperre"
flock -n 9 || fehler "Es läuft schon eine Sicherung"

name=$(basename -- "$quelle")
archiv="$name-$(date +%Y%m%d-%H%M%S).tar.gz"
[[ ! -e $ziel/$archiv ]] || fehler "Sicherung existiert schon: $archiv"

arbeit=$(mktemp -d -- "$ziel/.arbeit-XXXXXX")
trap 'rm -rf -- "$arbeit"' EXIT

tar -czf "$arbeit/$archiv" -C "$quelle" .

# Eine Sicherung zählt erst, wenn man sie wirklich zurückspielen kann
mkdir "$arbeit/probe"
tar -xzf "$arbeit/$archiv" -C "$arbeit/probe"
diff -r --no-dereference -- "$quelle" "$arbeit/probe" > /dev/null \
  || fehler "Die Probe-Wiederherstellung ist nicht gleich wie die Quelle"

(cd "$arbeit" && sha256sum -- "$archiv" > "$archiv.sha256")
mv -- "$arbeit/$archiv.sha256" "$arbeit/$archiv" "$ziel/"
echo "OK: $ziel/$archiv"

# Erst nach einer erfolgreichen Sicherung alte löschen. Der Zeitstempel im Namen sortiert sie.
alle=("$ziel/$name"-[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]-[0-9][0-9][0-9][0-9][0-9][0-9].tar.gz)
for ((i = 0; i < ${#alle[@]} - anzahl; i++)); do
  rm -f -- "${alle[i]}" "${alle[i]}.sha256"
  echo "Gelöscht: ${alle[i]}"
done
