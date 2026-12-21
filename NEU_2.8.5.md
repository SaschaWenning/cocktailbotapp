# CocktailBot 2.8.5

- Der Scrollbalken ist im Web-Kiosk doppelt so breit: 16 statt 8 Pixel,
  beim Darüberfahren/Ziehen 24 statt 12 Pixel.
- Der Mauszeiger wird innerhalb der lokalen Kiosk-Webseite ausgeblendet.
  Tablet-/PC-Zugriff über die normale Netzwerkadresse behält den Zeiger.
  Ein ausgeblendeter Zeiger korrigiert keine fehlerhaften Touch-Koordinaten.
- Zusätzliche Maus-Klicks nach Touch-Eingaben und Berührungen direkt nach
  einer Wischbewegung werden jetzt auch auf normalen Schaltflächen abgefangen.
- Die automatische labwc-Touch-Konfiguration unterstützt zusätzlich den von
  Raspberry Pi OS verwendeten Openbox-Kompatibilitätsknoten `openbox_config`.
  Die Sicherung und andere bestehende Einstellungen bleiben erhalten.
- Im Rezepteditor öffnet „Bild vom Pi / USB auswählen“ die neue Bildauswahl
  innerhalb der App. Sie zeigt Bilder aus Pictures/Bilder, Downloads, Desktop
  und USB-Medien, mit Suche, Vorschauen und breitem Scrollbalken. Eine Datei
  wird zunächst nur markiert und erst mit „Bild übernehmen“ ausgewählt.
  „Datei vom Tablet / PC auswählen“ bleibt als separater Datei-Upload erhalten.
- Der neue Bildzugriff bleibt auf die genannten Ordner und Bildtypen begrenzt;
  symbolische Dateilinks außerhalb dieser Ordner werden ausgeschlossen.

Dateien mit Ordnerstruktur auf GitHub hochladen, „Build Flutter Web“ erfolgreich
abschließen lassen und dann aktualisieren. Nach dem automatischen Neustart am
echten Touchscreen prüfen. Für weiter springende Eingaben bitte die Ausgabe
von `bash /opt/cocktailbot/source/tools/touch-diagnose.sh` bereitstellen. Dieses
Skript liest nur Konfiguration und Gerätenamen; es verändert keine Einstellungen.
