# Doppelpuls 0.8

Kooperatives Horrorspiel für zwei Personen unter Windows x64. Ihr steuert eine Figur. Zu Beginn läuft der Host mit WASD und sprintet mit Strg oder L3. Der Gast schaut mit der Maus. Nach jeder Station tauscht ihr Bewegung und Blick. Die Rollen stehen beim Start der Station und im Pausenmenü. Bei einer Wiederholung bleiben sie gleich. Beide drücken die Leertaste für einen Sprung, halten Shift zum Rutschen und bestätigen Handaktionen mit derselben Maustaste. Bis die zweite Person antwortet, zählt der letzte eigene Klick. Das Zeitfenster läuft ab der ersten Eingabe.

Die Flucht beginnt beim Transporter im Wald und führt durch das Werk 07 bis zum Werkschutz. Auf der Forststraße stürzen drei Bäume über den Weg. An einer von zwei Gabelungen kann das Wesen euch den Weg abschneiden. Dreht um und wechselt den Weg. Die Musik folgt dem Abstand zum Verfolger. Hat das Wesen euch eingeholt, könnt ihr euch nicht mehr befreien.

## Werk 07

An der Werkspforte könnt ihr euch in Ruhe umsehen. Das Wachbuch liegt am Empfang. Geht den Spuren der Nachtschicht nach, um euch Zugang zur Kranhalle zu verschaffen. Dort folgt euch das Wesen um die Ecken. Sprecht euch an den Abzweigungen ab. Im Negativlager müsst ihr den Rückweg durch die Regale finden, während einer von euch den Verfolger im Licht hält.

### Pumpwerk

Im Pumpwerk steuert Spieler 2 mit A und D oder dem linken Stick, während Spieler 1 sich frei umschaut. W verstärkt den Vortrieb. S bremst und setzt das Boot zurück. Jeder hat ein eigenes Ruder. Spieler 1 zieht links mit der linken Maustaste oder LB, Spieler 2 rechts mit der rechten Maustaste oder RB. Die beiden Leisten zeigen, wann das jeweilige Blatt wieder bereit ist. Gleichmäßige Züge halten Kurs. Rudert nur einer, dreht sich das Boot im Kreis. Bei Rot lasst ihr es treiben. Unter niedrigen Leitungen müssen sich beide ducken.

Die Schleuse verbindet zwei Becken mit einem Höhenunterschied von 3,60 Metern. Wenn das Boot festliegt, sucht den Zugring. Mit aktivierten Checkpoints könnt ihr oben an der Schleuse wieder einsetzen.

### Kühlhaus

Die Kühlung übertönt eure Schritte. Bei gelbem Licht laufen die Lüfter aus. Sobald es still wird, bleibt stehen oder haltet beide Shift. Wer das Wesen aufgeschreckt hat, kann es in den Regalreihen noch abschütteln. Mit zwei Rechtsklicks löst ihr die Bremse am Rollregal. Beide wischen das Visier mit links frei. Die beheizte Schleuse ist ein sicherer Zwischenpunkt. Im Versand folgt euch das Wesen auch in der Stille.

### Gemeinsame Eingaben

Der Host misst den Abstand zwischen den Eingaben. Die Zeitfenster sind in Millisekunden angegeben.

| Schwierigkeit | Hände | Sprung | Shotgun |
| --- | ---: | ---: | ---: |
| Entspannt | 1500 | 450 | 750 |
| Normal | 1100 | 230 | 480 |
| Albtraum | 700 | 140 | 300 |

## Spielen

Die Windows-ZIP komplett entpacken und `Doppelpuls.exe` starten. Für Steam auf zwei Rechnern dieselbe Spielversion verwenden, mit zwei befreundeten Konten anmelden und im Spiel eine Lobby erstellen. Die Testversion verwendet App-ID 480. Sie kann in Steam als Spacewar erscheinen. Die Anleitung für Lobby, Rollen und lokalen Koop steht in [SPIELEN.txt](SPIELEN.txt).

## Aus einem Git-Checkout starten

1. Godot 4.5.2 Standard für Windows x64 öffnen und die Datei `project.godot` aus diesem Ordner importieren.
2. Den ersten Import abwarten. Die Windows-Erweiterungen für GodotSteam und zwei Tastaturen liegen unter `addons`. Bei einem ersten Import ohne geladene Erweiterungen das Projekt einmal neu öffnen.
3. Steam vor dem Spiel starten und in Godot F5 drücken. Auch ein Mitspieler kann so starten. Die Lobby-ID funktioniert unabhängig vom Steam-Overlay.

Das Exportprofil »Windows Desktop« erwartet die Windows-Exportvorlagen von Godot 4.5.2 in `../Vorlagen452/`. Wer eigene Builds mit den im Editor installierten Vorlagen exportiert, kann die beiden benutzerdefinierten Vorlagenpfade im Profil leeren. Für F5 sind keine Exportvorlagen nötig.

Die [Modellquellen des Verfolgers](art/anatomy/README.md) enthalten die Werkzeuge zum erneuten Erzeugen der Meshes. Die spielfertigen Modelle liegen bereits unter `assets`.

## Tests

In PowerShell im Projektordner ausführen. `godot` steht für die Godot-4.5.2-Konsolenanwendung.

```powershell
godot --headless --import
godot -s tests/launch.gd -- --test --offline
godot --headless -s tests/game_test.gd -- --test --offline
godot --headless -s tests/playthrough.gd -- --test --offline
```

Der Starttest lädt das Hauptmenü und zeichnet alle Abschnitte mit der Grafikkarte. Der vollständige Durchlauf simuliert Bewegung, Blick und zwei getrennte Eingaben bis zum Sieg. Er prüft eine simulierte Spielzeit von mindestens 30 Minuten. Die 19 Abschnitte stehen in `scripts/itinerary.gd`. Für Sprünge, Shotgun und Handaktionen gibt es eigene Zeitfenster. Shift benötigt zwei überlappende Tastendrücke. Für den Netzwerktest zuerst den Host und kurz darauf den Gast in einem weiteren Terminal starten.

```powershell
godot --headless -s tests/network_test.gd -- --test --offline --host
godot --headless -s tests/network_test.gd -- --test --offline --guest
```

Dieser Test nutzt zwei Prozesse und ENet auf 127.0.0.1, Port 29871. Er prüft unter anderem die Rollentrennung, Sprint und Ausdauer, Klickkorrekturen beider Rollen, Klickkonflikte, Sprünge, zeitversetztes Halten und Loslassen von Shift, Pausen, Checkpoints, Schwierigkeit, den Frontalangriff an der Weggabelung, das gemeinsame Lesen des Wachbuchs, Zustandswechsel in der Kranhalle und im Negativlager, beide Ruder, das Fluten der Schleuse, den Rollenwechsel im Kühlhaus und das Shotgun-Finale. Für eine Prüfung des Steam-Transports sind zwei Steam-Konten erforderlich.
