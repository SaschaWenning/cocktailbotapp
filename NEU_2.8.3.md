# CocktailBot 2.8.3

- Installation und Update richten unter Raspberry Pi OS mit labwc native
  Touchbedienung ein (`mouseEmulation="no"`). Bestehende Gerätezuordnungen,
  Display-Zuordnungen und sonstige XML-Einstellungen bleiben erhalten.
- Wenn keine Benutzerkonfiguration existiert, wird zuerst die bisher verwendete
  Systemkonfiguration übernommen. Eine Sicherung des vorherigen Standes liegt
  neben `rc.xml` als `rc.xml.cocktailbot-touch.bak`.
- Chromium startet innerhalb der grafischen Sitzung ausdrücklich mit Wayland
  oder X11. Dadurch nutzt ein Wayland-Kiosk den nativen Touch-Eingabepfad.
- Die Änderung wird mit dem Neustart nach einem erfolgreichen Update wirksam.
- Fremde Compositoren, defekte Touch-Treiber, falsche Display-Zuordnung oder
  Hardware-Kalibrierung werden dadurch nicht automatisch repariert. Auf dem
  tatsächlichen Touchdisplay mehrere Positionen und Scrollgesten testen.

Das Paket enthält auch die scrollbare Zutatenwahl aus 2.8.2.
Dateien mit Ordnerstruktur auf GitHub hochladen, auf den erfolgreichen
„Build Flutter Web“-Workflow warten und anschließend in der App aktualisieren.
