# CocktailBot 2.8.10 – Mehrzeilige Hinweise beim Schreiben sehen

Das Hinweisfeld im Rezepteditor war bereits mehrzeilig, die Vorschau der
Bildschirmtastatur zeigte aber nur eine Zeile. Bei mehrzeiligen Feldern
zeigt die Tastatur jetzt eine groessere Vorschau mit Platz fuer mindestens
drei normale Textzeilen. Laengere Texte sind darin vertikal scrollbar;
die Ansicht folgt bei Eingaben am Textende dem unteren Ende.

Enter fuegt in mehrzeiligen Feldern einen Zeilenumbruch ein. Im Hinweisfeld
bleibt die bisherige Speicherung erhalten: ein Hinweis pro Zeile. Normale
einzeilige Felder und Zahlenfelder behalten die kompakte Vorschau.

Enthaelt auch den Schutz gegen ueberlappende Beruehrungen aus 2.8.9.
Keine neue X11-Geraetezuweisung und keine Treiberumstellung.

Dateien mit Ordnerstruktur inklusive VERSION und app/pubspec.yaml auf
GitHub hochladen, den erfolgreichen Build Flutter Web abwarten, dann in der
App aktualisieren.
