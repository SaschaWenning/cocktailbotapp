# CocktailBot 2.8.4

- Cocktailkarten unterscheiden kurze Berührungen strenger von Wischbewegungen.
  Während des Scrollens und für 300 ms danach werden Karten nicht geöffnet.
- Die Popup-Tastatur prüft, dass die Berührung auf derselben Taste beginnt und
  endet. Eine Bewegung von mehr als 10 logischen Pixeln oder ein abgebrochener
  Kontakt erzeugt keinen Tastendruck.
- Nach einer echten Touch-Eingabe werden auf den geschützten Bedienelementen
  für 600 ms zusätzliche Maus-Klicks ignoriert. So erzeugt eine nachgelagerte
  Mausemulation an einer alten Zeigerposition keine zweite Aktion. Reine
  Mausbedienung bleibt möglich.
- Alle bisherigen Dropdown-Auswahllisten nutzen das feste, durchsuchbare
  Auswahlfenster, das sich in der Pumpenkalibrierung bereits bewährt hat. Das
  gilt auch für Zutaten und Kategorien in Rezepten sowie weitere Einstellungen.
- Die bestehende Touch-Einrichtung beim Update aus 2.8.3 bleibt enthalten.

Die Eingabeprüfungen sind softwareseitig getestet. Falsch gemeldete Koordinaten
des Touch-Treibers können sie nicht korrigieren. Nach dem Update am realen
Touchdisplay Scrollen, Rezeptauswahl und Tastatur prüfen.

Dateien mit Ordnerstruktur auf GitHub hochladen, den erfolgreichen Workflow
„Build Flutter Web“ abwarten und anschließend in der App aktualisieren.
