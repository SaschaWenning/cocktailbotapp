# CocktailBot 2.8.6

## Cocktailübersicht

- Alle 61 mitgelieferten Vorschauen sind auf maximal 320 × 320 Pixel reduziert
  (zusammen ca. 0,86 MB). Detailbilder bleiben unverändert.
- Selbst importierte, eingebettete Bilder erhalten echte, serverseitig
  verkleinerte 320-Pixel-Vorschauen. Die Originaldaten bleiben im Rezept und
  im Backup erhalten. Der Browser muss diese Bilder in der Übersicht nicht
  mehr in voller Größe als Textur vorhalten. Bei nicht erreichbarer
  Vorschau-API bleibt das Original als Rückfall erhalten.
- Gleiche Vorschauanfragen werden zusammengefasst. Ein Client verarbeitet
  immer nur eine Konvertierung gleichzeitig; Browser und Server begrenzen
  ihren komprimierten Vorschau-Cache auf jeweils 8 MiB / 96 Einträge.
- Kartenwerte werden pro aktualisierter Übersicht zwischengespeichert,
  statt beim Wiederaufbau nach Zurückscrollen erneut berechnet zu werden.
  Änderungen an Vorräten und Einstellungen aktualisieren die Werte weiterhin.
- Die Liste bleibt virtualisiert. Auch bei „Alle“ werden nur die Karten
  nahe dem sichtbaren Bereich aufgebaut. Mit 500 Rezepten geprüft.
- Der Web-Kiosk lädt bis zu 48 verschiedene Vorschauen im Leerlauf vor und
  unterbricht das Vorladen beim Scrollen. Vereinfachte Kartenkanten, weniger
  Schatten und ein eigener Zeichenbereich für den Hintergrund reduzieren
  zusätzliche Zeichenarbeit.
- Die Touch-Verarbeitung legt nicht mehr bei jeder Fingerbewegung einen neuen
  Timer an; der Schutz vor nachgelagerten Maus-Klicks bleibt erhalten.

Die Änderungen reduzieren konkrete Arbeit und Bildgrößen. Eine bestimmte
Bildrate auf dem Raspberry Pi ist damit nicht nachgewiesen; die reale
Grafikbeschleunigung, Displayauflösung, Temperatur und Versorgung beeinflussen
die Bedienung ebenfalls. Springende Touch-Koordinaten können daneben ein
eigenständiges Treiber- oder Geräteproblem sein.

Dateien mit Ordnerstruktur auf GitHub hochladen, den erfolgreichen Workflow
„Build Flutter Web“ abwarten und anschließend in der App aktualisieren.
