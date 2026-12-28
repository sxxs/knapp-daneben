# Knapp daneben: Spielregeln und Entscheidungen

Stand: Version 0.8.1. Der frühere Name war Würfelradar. Seit 0.8.1 heißen auch Xcode-Projekt, Bundle-ID und Speicherschlüssel nach „Knapp daneben“, denn nach dem ersten Hochladen zu Apple ließe sich die Bundle-ID nicht mehr ändern. Auf einem iPhone mit einer älteren Fassung ist die neue deshalb eine zweite App, ohne die alten Einstellungen und Protokolle.

## Gebaut

### Nachbauen

- 1 bis 4 Spieler. Spieler 1 legt, Spieler 2 baut auswendig nach, danach legt Spieler 2 für den nächsten. Die App kennt nur Nummern und fragt nie nach Namen.
- **Wer legt, muss es selbst können.** Tippt der Nachbauer auf „Aufgeben“, wird das Feld geräumt, und der Leger baut das eigene Muster nach. Das bremst Muster, die niemand schaffen kann.
- Punkte: nachgebaut 1 für den Nachbauer, selbst gekonnt 1 für den Leger, selbst nicht gekonnt 2 für den Nachbauer.
- Mindestanforderungen, nur zu mehreren: zwei Teile, 3 cm Abstand voneinander, die äußersten 8 cm auseinander (auf kleinen Feldern weniger), nicht das Muster der letzten Runde. Sonst: „Das ist ja peinlich leicht.“
- „Neues Muster“ im Menü bricht eine Runde ohne Punkte ab. Allein gibt es weder Punkte noch Mindestanforderungen.

### Finger weg!

- 2 bis 4 Spieler. Alle legen zusammen mindestens drei Teile. Tippen, Augen zu, der Dieb verschiebt genau ein Teil, mindestens Toleranz + 1,5 cm weit. Zu zweit nennt die App den, der wegschauen muss. Sie sagt „Augen auf!“, zu zweit „Du kannst wieder herschauen“, wenn sie genau eine Änderung sieht.
- Wegnehmen, Dazulegen, Austauschen, zwei Teile und zu kleine Verschiebungen lehnt sie ab. Gestreifte Teile (bis 2 cm) zählen nicht.
- Die anderen schieben das Teil zurück. Ein berührtes Teil klingt wie beim Nachbauen. Lag es richtig, ist das ein Fehlgriff.
- Punkte für den Dieb: 1 je Fehlgriff, höchstens 2, und 3 fürs Aufgeben. Beim Aufgeben nennt die App die Farbe.
- **Bevor jemand ein Teil bewegt, darf nichts verraten, welches es war**: kein Ton, kein Text, kein Ring. Auch danach nennt die App nur berührte Teile.

### Farben

- Gelernt wird, was da liegt: eine bis vier bunte Farben, beliebig viele Teile. Vier Farben erkennt die App von selbst, bei weniger tippt jemand, denn es könnten noch Teile kommen.
- **Weiß und Schwarz** gehen ohne Lernen, auch wenn die Hütchen die bunten Farben schon verraten haben. Weiße Teile sieht die App nur auf dem bloßen Tisch, nicht auf Papier. Auch als Ecken gehen sie, einzeln oder alle vier. Dann muss man die bunten Farben einmal zeigen, denn ohne vier bunte Ecken kennt die App sie nicht.
- Liegt im Muster nichts Weißes oder Schwarzes, übergeht die App solche Flecken beim Nachbauen: Es sind eher Spiegelungen.
- Teile mit weniger als 20° Abstand im Farbton gelten als gleiche Farbe. Lila kennt die App nicht.
- Mehrere gleiche Teile klingen gleich, von links nach rechts. Beim Verschieben klingt nur das bewegte, der Ring im Bild zeigt es.

### Stimme und Sprachbefehle

- Alle Ansagen sind vorab mit Qwen3-TTS gesprochen und liegen als ganze Sätze in `App/Stimme`. Eine Ansage besteht aus einem oder mehreren davon. Fehlt einer, spricht die Stimme des iPhones die ganze Ansage: Zwei Stimmen in einer Ansage klängen nach zwei Personen. Das betrifft nur eine von Hand eingestellte Genauigkeit.
- **Die Stimme spricht Bairisch**, Bildschirm und Protokoll bleiben hochdeutsch. Wie ein Satz klingt, steht in `Bavarian.swift`. Für Sätze mit Ausrufen wie „Oh mei!“, „Geh weida!“ oder „Wos is des jetz?“ gibt es oft zwei oder drei Fassungen, die App wählt zufällig. Rufe nennt die Stimme immer so, wie man sie sagen soll.
- „Gemerkt“ zählt bis fünf Teile die Farben auf, darüber nennt es nur die Zahl. Sekunden sagt die App bis 60 genau, danach „über zwei Minuten“.
- Rufe: „Merken“, „Neues Muster“, „Noch mal“ und „Hilfe“. „Hilfe“ (auch „Hilf mir“ und „Huilf ma“) nennt die Rufe, die gerade gehen. Die App reagiert etwa zwei Sekunden nach dem Ruf. Die Sprache des iPhones ist egal, Deutsch muss nur auf dem Gerät sein.
- **Die Stimme erklärt die Rufe selbst**, jeden einmal je Spiel und erst, wenn er etwas bewirkt. Sie tut das nur, wenn Sprachbefehle und Ansagen eingeschaltet sind. Im Bild steht neben dem Mikrofon, was man sagen kann.

## Als Nächstes, in dieser Reihenfolge

1. Tipps und Auftragskarten. Tipps müssen stimmen („Drei liegen in einer Linie“, „Hinten links ist leer“) und kosten einen Punkt. Karten schreiben Spieler 1 etwas vor („Bau ein Dreieck, aber ein Teil gehört nicht dazu“).
2. Stille Post ab 3 Spielern: Jeder baut nach, was der Vorgänger gebaut hat, ohne Töne. Am Ende zeigt die App, wie das Muster gewandert ist.
3. Allein: Muster kurz auf dem Bildschirm, Aufgabe des Tages, Schatzsuche nach Gehör.
4. Wetten: Wer sagt die kleinste Abweichung an?
5. Beleidigter Schiedsrichter („Knapp. Also falsch.“), Störgeräusch einmal je Partie.

## Offen

- Schafft die Erkennung sechs bis acht Teile auf dem Tisch, ohne dass sie einander verdecken?
- Sind 3 Punkte fürs Aufgeben zu viel, und werden 3 und 8 cm beim Legen als gerecht empfunden? Beides sind Startwerte ohne Spieltest.
- Die App sieht nicht, ob jemand blinzelt.
- Der Name „Knapp daneben“ ist im App Store nicht geprüft, eine kurze Websuche fand keine App dieses Namens.
