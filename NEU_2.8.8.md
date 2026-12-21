# CocktailBot 2.8.8 – X11-Geraetezuweisung zurueckgenommen

Die in 2.8.7 neu eingefuehrte Chromium-Option --touch-devices und die eigene
X11-Treiberregel werden zurueckgenommen. Das Update deaktiviert nur die von
CocktailBot erzeugte Regel und stellt eine zuvor gesicherte eigene Datei
wieder her. Chromium verwendet wieder seine automatische Geraeteerkennung.

Der Scrollschutz mit erlaubter Gegenbewegung und die separate Bestaetigung
vor Zubereitung/Zahlung aus 2.8.7 bleiben erhalten.

Nach Update neu starten. Zuerst ohne 12-V-Pumpenversorgung pruefen.
Das ist eine Ruecknahme der neuen X11-Eingriffe, keine bestaetigte Diagnose
am physischen Display.

Bei nicht bedienbarer App kann tools/repair-x11-touch.py per SSH mit sudo
ausgefuehrt werden, gefolgt von sudo reboot. Das Skript korrigiert nur
Kioskstart und die eigene X11-Regel; es ersetzt keinen Flutter-Web-Build.
