# Modellquelle des Verfolgers

Die fertigen Godot-Meshes `assets/stalker_hull.res` und `assets/stalker_skull.res` sind Teil des Spiels. Zum Spielen reicht Godot. Die folgenden Schritte werden nur zum Bearbeiten der Geometrie benötigt.

## Neu erzeugen

Getestet mit Python 3.14.7 und Godot 4.5.2 auf Windows. In PowerShell im Projektordner ausführen und den Pfad zur eigenen Godot-Konsole anpassen.

```powershell
$godot = 'C:\Godot\Godot_v4.5.2-stable_win64_console.exe'
$envDir = Join-Path $env:TEMP 'doppelpuls-anatomy'
python -m venv $envDir
$python = Join-Path $envDir 'Scripts\python.exe'
& $python -m pip install -r art/anatomy/requirements.txt
& $python art/anatomy/sculpt.py $godot
```

Der letzte Befehl ersetzt beide Meshes. Das Python-Skript erstellt die Oberflächen aus einem Distanzfeld. Es berechnet Normalen, Umgebungsverdeckung und Gelenkgewichte. `pack.gd` kodiert die Arrays als komprimierte Godot-Ressourcen. Temporäre Zwischenstände verbleiben außerhalb des Projekts und werden nach Abschluss entfernt.

## Rig

Einheiten sind Meter, die Blickrichtung ist +Z. Der Körper steht im lokalen Koordinatensystem des Verfolgers. Der Ursprung des separaten Schädels sitzt bei (0, 1.851, 0.14). Die Reihenfolge der 17 Gelenke in `scripts/actors.gd` muss zu den Gewichten in `sculpt.py` passen. Nach Becken, Wirbelsäule, Hals, Schädel und Unterkiefer folgen je Seite Oberarm, Unterarm, Hand, Oberschenkel, Unterschenkel und Fuß.

`assets/dermis.gdshader` nutzt UV und UV2 für die Position auf der unverformten Oberfläche. Die Textur bleibt dadurch auch bei geöffnetem Kiefer und gebeugten Gliedmaßen an derselben Stelle. Zähne, Augen, Haar, Fesseln und Klauen entstehen in `scripts/actors.gd`.
