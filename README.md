# Doppelpuls 0.3

Kooperatives Horrorspiel für zwei Personen unter Windows x64. Der Host steuert mit WASD, der Gast schaut mit der Maus. Beide drücken die Leertaste für einen Sprung, halten Shift zum Rutschen und bestätigen Handaktionen mit derselben Maustaste. Eine Partie führt vom verunglückten Transporter durch das Werk 07 bis zum Werkschutz.

## Spielen

Die Windows-ZIP komplett entpacken und `Doppelpuls.exe` starten. Für Steam auf zwei Rechnern dieselbe Spielversion verwenden, mit zwei befreundeten Konten anmelden und im Spiel eine Lobby erstellen. Die Testversion verwendet App-ID 480. Sie kann in Steam als Spacewar erscheinen. Die Anleitung für Lobby, Rollen und lokalen Koop steht in [SPIELEN.txt](SPIELEN.txt).

## Aus einem Git-Checkout starten

1. Godot 4.5.2 Standard für Windows x64 öffnen und die Datei `project.godot` aus diesem Ordner importieren.
2. Den ersten Import abwarten. Die Windows-Erweiterungen für GodotSteam und zwei Tastaturen liegen unter `addons`. Bei einem ersten Import ohne geladene Erweiterungen das Projekt einmal neu öffnen.
3. Steam vor dem Spiel starten und in Godot F5 drücken. Auch ein Mitspieler kann so starten. Die Lobby-ID funktioniert unabhängig vom Steam-Overlay.

Das Exportprofil »Windows Desktop« erwartet die Windows-Exportvorlagen von Godot 4.5.2 in `../Vorlagen452/`. Wer eigene Builds mit den im Editor installierten Vorlagen exportiert, kann die beiden benutzerdefinierten Vorlagenpfade im Profil leeren. Für F5 sind keine Exportvorlagen nötig.

## Tests

In PowerShell im Projektordner ausführen. `godot` steht für die Godot-4.5.2-Konsolenanwendung.

```powershell
godot --headless --import
godot -s tests/launch.gd -- --test --offline
godot --headless -s tests/game_test.gd -- --test --offline
godot --headless -s tests/playthrough.gd -- --test --offline
```

Der Starttest lädt das Hauptmenü und zeichnet alle Abschnitte mit der Grafikkarte. Der vollständige Durchlauf simuliert Bewegung, Blick und zwei getrennte Eingaben bis zum Sieg. Er prüft eine simulierte Spielzeit von mindestens 30 Minuten. Die 19 Abschnitte stehen in `scripts/itinerary.gd`. Für Sprünge, Abwehr, Shotgun und Handaktionen gibt es eigene Zeitfenster. Shift benötigt zwei überlappende Tastendrücke. Für den Netzwerktest zuerst den Host und kurz darauf den Gast in einem weiteren Terminal starten.

```powershell
godot --headless -s tests/network_test.gd -- --test --offline --host
godot --headless -s tests/network_test.gd -- --test --offline --guest
```

Dieser Test nutzt zwei Prozesse und ENet auf 127.0.0.1, Port 29871. Er prüft unter anderem die Rollentrennung, Klickkonflikte, Sprünge, zeitversetztes Halten und Loslassen von Shift, Pausen, Checkpoints, Schwierigkeit, Abschnittswechsel und das Shotgun-Finale. Für eine Prüfung des Steam-Transports sind zwei Steam-Konten erforderlich.
