# CocktailBot 2.8.7 – X11-Touch und Schutz beim Scrollen

- Das Update installiert xinput und den Xorg-libinput-Treiber. Eine eigene,
  eng begrenzte X11-Regel wählt libinput für den QDtech MPI7003-Touchscreen.
  Bestehende Kalibrierung, Ausrichtung und normale Mäuse bleiben erhalten.
- Der Kiosk ermittelt unter X11 die aktuelle XInput-ID des QDtech-Panels bei
  jedem Browserstart und übergibt sie Chromium als Touch-Gerät. Keine feste
  Geräte-ID; keine Änderung der Desktop-Sitzung. Wayland bleibt unterstützt.
- Der bisherige globale Scrollschutz hat neue Fingerberührungen während des
  Nachlaufs vollständig abgebrochen. Jetzt verhindert er nur das Antippen;
  eine Gegenbewegung zum Weiterscrollen darf direkt beginnen.
- Rezeptkarten und Startaktionen verwerfen Bewegungen über 10 logische Pixel,
  auch bei Rückkehr zum Ausgangspunkt. Nach dem Scrollen gibt es eine kurze
  Sperre für Aktionen; zusätzliche Mausereignisse nach Touch werden verworfen.
- Nach Öffnen der Rezeptdetails wird der Start erst nach 700 ms für eine neue
  Berührung freigegeben. Vor Zubereitung/Zahlung folgt eine zusätzliche
  Bestätigung mit Rezeptname und Menge. Auch diese verlangt eine neue
  Berührung nach 700 ms; Abbrechen startet keine Zubereitung.

## Installieren

Den Inhalt des Update-ZIPs mit Ordnerstruktur in das bestehende GitHub-
Repository hochladen, einschließlich VERSION und app/pubspec.yaml. Den grünen
Workflow „Build Flutter Web“ für diesen Upload abwarten, dann in der App
aktualisieren und den Raspberry Pi neu starten. So wird auch der X11-Treiber
neu geladen.

Zuerst ohne 12-V-Pumpenversorgung testen: nach unten und sofort wieder nach
oben scrollen, auch am Listenende und in den Einstellungen. Kein Rezept darf
durch eine Wischbewegung geöffnet werden. Ein bewusst gewähltes Rezept darf
erst nach eigener Bestätigung die Zubereitung starten.

Validierung: 47 Flutter-Tests, 57 Python-Tests und der Release-Web-Build
bestanden; Shell-Syntax von Installer, Kioskstart und Diagnose geprüft. Eine
Prüfung am tatsächlichen QDtech-Display ist damit nicht ersetzt; physisch
erzeugte zusätzliche Berührungen oder falsche Koordinaten bleiben eine
mögliche getrennte Fehlerursache.
