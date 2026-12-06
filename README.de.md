# Mac Power Meter

[English](README.md) · [简体中文](README.zh-CN.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Español](README.es.md) · [Français](README.fr.md) · **Deutsch** · [MIT](LICENSE)

Die Menüleiste zeigt die aktuelle Leistungsaufnahme (W) deines Intel-Mac. Die App erfasst den Energieverbrauch (kWh) im Netz- und Akkubetrieb getrennt. Die Oberfläche ist auf Englisch und in vereinfachtem Chinesisch verfügbar.

<img src="panel-en.png" width="350" alt="Mac Power Meter">

## Kompilieren und starten

Du benötigst macOS 15 oder neuer, einen Intel-Mac mit lesbarem AppleSMC-Sensor `PSTR` sowie die Xcode-Kommandozeilenwerkzeuge mit Swift und dem SDK für macOS 15 oder neuer. Die App wurde auf einem Intel MacBook Pro getestet. Macs mit Apple-Chip wurden nicht getestet.

Lade das Repository herunter und führe die folgenden Befehle im Ordner mit `build.sh` aus.

```sh
zsh build.sh
open build/MacPowerMeter.app
```

Das Skript kompiliert die App, signiert sie lokal mit einer Ad-hoc-Signatur und führt die Messtests aus. Beende die App, verschiebe sie in den Ordner „Programme“ und öffne sie dort erneut. Für den automatischen Start kannst du sie unter **Systemeinstellungen → Allgemein → Anmeldeobjekte & Erweiterungen** hinzufügen. Starte immer nur eine Kopie.

## Bedienung

- Ein Klick auf die Wattzahl öffnet oder schließt die Anzeige. Per Rechtsklick kannst du die Sprache wählen oder die App beenden.
- Du siehst Verbrauch und Messdauer je Stromquelle sowie den Gesamtverbrauch. Lüfterdrehzahlen werden nur bei geöffneter Anzeige ausgelesen.
- **New note** startet eine benannte Messung, die auch beim Wechsel der Stromquelle weiterläuft. **End** speichert sie. **Reset totals** setzt die Zähler zurück und behält alle Einzelmessungen, auch eine laufende.

## Messung und Speicherung

Die App liest die Leistung etwa jede Sekunde aus. Sie multipliziert den Mittelwert zweier aufeinanderfolgender Messwerte mit der verstrichenen Zeit. Durchschnittlich 50 W über zwei Stunden ergeben 0,10000 kWh. Das ist eine Schätzung für das Gesamtsystem. Steckdosenverbrauch und Akku-Ladeenergie werden nicht getrennt gemessen.

Ruhezustand, längere Unterbrechungen, fehlende Werte und das Intervall beim Wechsel der Stromquelle werden ausgelassen. Ein Strich steht für einen fehlenden Messwert. Alle Daten bleiben ohne Netzwerkübertragung in `~/Library/Application Support/MacPowerMeter/energy-v1.json`. Nach dem Neustart läuft der Zähler ab dem letzten Speicherstand weiter. Bei erzwungenem Beenden können etwa 15 Sekunden fehlen.

## Test auf dem Mac

Die Tests verwenden temporäre Daten. Lass die Anzeige offen, bis der jeweilige Test beendet ist.

```sh
build/MacPowerMeter.app/Contents/MacOS/MacPowerMeter --ui-check --english
build/MacPowerMeter.app/Contents/MacOS/MacPowerMeter --ui-check --chinese
```
