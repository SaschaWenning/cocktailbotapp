# CocktailBot 2.8.11 – Kein Warten auf festhaengende Touchkontakte

Der Schutz aus 2.8.9/2.8.10 konnte weitere Tippaktionen blockieren, bis alle
gemeldeten Touchkontakte beendet waren. Ein laenger gemeldeter Phantomkontakt
konnte dadurch wie eine mehrsekundige Eingabesperre wirken. Auch Flutter-
Gestenerkenner koennen nach Ablehnen einer Beruehrung bis zu deren Ende
blockiert bleiben, was erneutes Tippen und Scrollen betrifft.

Bei ueberlappenden Beruehrungen werden weiterhin beide Aktionen verworfen.
Jetzt werden auch die betroffenen Flutter-Zeigergesten abgebrochen, damit
neue, unabhaengige Beruehrungen wieder tippen und scrollen koennen. Die alte
Beruehrung bleibt ungueltig: Spaetes Loslassen darf keine Aktion nachholen.

Kein Timer, der nach zehn Sekunden eine alte Eingabe freigibt. Keine neue
X11-Geraetezuweisung oder Treiberaenderung. Mehrzeilige Vorschau und separate
Zubereitungsbestaetigung bleiben erhalten.

Die Aenderung behebt einen nachgewiesenen Blockadepfad im App-Code. Ob genau
dieser Pfad die beobachteten Pausen am realen Display ausgeloest hat, muss
dort geprueft werden. Zusaetzliche Hardwarekontakte werden nicht repariert;
bei fortlaufend neuen Fehlkontakten koennen Eingaben weiter verworfen werden.

Dateien mit Ordnerstruktur inklusive VERSION und app/pubspec.yaml auf GitHub
hochladen, Build Flutter Web abwarten, dann aktualisieren. Zuerst bei
getrennter 12-V-Pumpenversorgung pruefen.
