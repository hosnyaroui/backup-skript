# Backup-Skript

Zwei Bash-Skripte für Linux: Ordner sichern und wiederherstellen. Jede Sicherung wird sofort zur Probe entpackt und mit dem Original verglichen.

## Benutzen

```
./backup.sh /srv/daten /var/backups/daten 14
./wiederherstellen.sh /var/backups/daten/daten-20270104-020000.tar.gz /tmp/daten
```

Die letzte Zahl sagt, wie viele Sicherungen bleiben (Standard: 7).

## Was passiert beim Sichern?

1. Eine Sperre verhindert zwei Sicherungen gleichzeitig.
2. `tar` packt den Ordner.
3. Das Archiv wird zur Probe entpackt und mit `diff` verglichen.
4. Eine Prüfsumme (SHA-256) wird gespeichert.
5. Erst jetzt werden alte Sicherungen gelöscht.

Wenn ein Schritt davor scheitert, bleiben die alten Sicherungen erhalten.

## Jede Nacht ausführen

```
sudo install -m 755 backup.sh wiederherstellen.sh /usr/local/bin/
sudo cp systemd/* /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now backup.timer
```

Die Pfade stehen in `systemd/backup.service`.

## Grenzen

- Wenn sich Dateien während der Sicherung ändern, meldet die Probe einen Fehler. Für laufende Datenbanken braucht man einen Dump.
- Für die Probe wird im Ziel kurz Platz für eine entpackte Kopie gebraucht.
- Eine Kopie an einem anderen Ort ist noch nicht eingebaut.

## Tests

```
bash tests/test.sh
```

Entwickelt mit Unterstützung von KI (Claude).
