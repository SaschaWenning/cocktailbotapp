# CocktailBot 2.8.9 – Ueberlappende Touchkontakte verwerfen

Eine Aufzeichnung am QDtech MPI7003 zeigte bei einer beabsichtigten
Ein-Finger-Beruehrung zuerst einen Kontakt links und 11 ms spaeter einen
zweiten Kontakt weit rechts auf gleicher Hoehe. Dieser zweite Kontakt war
bereits im libinput-Protokoll vorhanden, bevor die App ihn verarbeitet.

Die App verwirft jetzt Tippaktionen, wenn sich zwei oder mehr Touchkontakte
ueberlappen. Das gilt fuer virtuelle Tastatur und normale Flutter-Menues.
Beide Kontakte werden verworfen; die App versucht nicht zu erraten, welcher
Kontakt beabsichtigt war. Nach Loslassen/Abbruch aller Kontakte kann sofort
erneut mit einem Finger getippt werden. Eine betroffene Eingabe kann deshalb
ausbleiben und muss wiederholt werden. Die Bedienung ist fuer einen Finger
ausgelegt, ueberlappende Zwei-Finger-Eingaben werden bewusst nicht angenommen.

Keine neue X11-Geraetezuweisung und keine Treiberumstellung. Scroll- und
Zubereitungsschutz aus 2.8.7/2.8.8 bleiben erhalten.

Dieser Schutz behebt nicht die Ursache zusaetzlich gemeldeter Kontakte im
Touchsystem. Ein einzelner falsch positionierter Kontakt ohne Ueberlappung
laesst sich damit nicht erkennen. Die Wirksamkeit muss am Display geprueft
werden. Beim ersten Funktionstest die 12-V-Pumpenversorgung trennen.

Dateien mit Ordnerstruktur inklusive VERSION auf GitHub hochladen, den
erfolgreichen Build Flutter Web abwarten und dann in der App aktualisieren.
