# Übergabe: Knapp daneben

Reihenfolge zum Lesen: `CLAUDE.md`, `SPIEL.md` (Regeln, nächste Schritte), `PLAN.md` (Aufbau der App), dann diese Datei. `WEBPLAN.md` enthält Tonsprache und Gründe aus der Web-Fassung.

## Vorgaben des Auftraggebers

- Geräte: iPhone 17 Pro und 14 Pro. Beide haben LiDAR.
- Die App ist aus `sxxs/misc-public`, Ordner `wuerfelradar/ios`, mit ihrer Historie hierher umgezogen. Dort wird sie nicht weitergeführt.
- Gearbeitet wird direkt auf `main`.
- Das Repo ist öffentlich, Lizenz MIT. Keine Team-ID, keine Fotos mit Metadaten und keine Namen einchecken. Wer verantwortlich ist, steht nur in `LICENSE` und `docs/datenschutz.html`.
- GitHub Pages liefert `docs/` aus `main` aus: Jeder Push, der dort etwas ändert, ist eine Veröffentlichung.
- Kommentare und Commits englisch, Texte in der App deutsch.

## Bauen und prüfen

Gebaut mit Xcode 27.3 und iOS SDK 27.3. Im Wurzelordner, mit einem Ordner außerhalb des Repos als `$OUT`:

```sh
swift test --package-path RadarKit --scratch-path $OUT/swift

xcodebuild -project KnappDaneben.xcodeproj -scheme KnappDaneben \
  -destination 'generic/platform=iOS' -derivedDataPath $OUT/ios CODE_SIGNING_ALLOWED=NO build

# Demo auf dem Mac, ohne Kamera: spielt eine Runde, legt Bilder ab und schreibt ein Protokoll
xcodebuild -project KnappDaneben.xcodeproj -scheme KnappDaneben \
  -destination 'platform=macOS,variant=Mac Catalyst' -derivedDataPath $OUT/mac CODE_SIGN_IDENTITY=- build
$OUT/mac/Build/Products/Debug-maccatalyst/KnappDaneben.app/Contents/MacOS/KnappDaneben \
  -demo -snapshots $OUT/bilder -protokolle $OUT/prot -window 402x874        # Hütchen auf Holz
# dasselbe mit einem Blatt Papier: zusätzlich -papier

# Rechnet die Bilder der Demo nach, überall muss „= identisch“ stehen
swift run -c release --package-path werkzeug/nachspiel --scratch-path $OUT/nachspiel nachspiel $OUT/prot/Protokolle/0001-*
```

Die Demo endet mit Code 0 nur, wenn die Runde gewonnen ist und alle Proben unterwegs stimmen: Ein echter Klick auf den Menüknopf öffnet das Menü, es hält das Spiel an und ist still, ein abgeschnittenes Urteil kommt noch einmal, „Noch mal“ prüft nicht neu, die Runde überlebt das neue Ausrichten, auch wenn ARKit dabei neu beginnt. Eine anfangs 3 cm zu hoch gemessene Tischfläche korrigiert die Größe des Felds von selbst, gefunden wie von Hand gesetzt. War die App bei offenem Menü im Hintergrund, ist danach wieder Ton da. „Alles zurücksetzen“ im ersten Schritt sucht die richtige Art von Ecken. Mit Hütchen: Zu eng gestellte werden erklärt. Ein vergessenes Teil wird nicht als Tisch gelernt, eine wandernde Spiegelung und ein umgefallenes Hütchen stören nicht, ein verschobenes Feld wird still nachgeführt. Mit Papier: Ein verrutschtes Blatt fällt auf, und nach einem Neubeginn von ARKit fragt die App nach der vorderen Kante. Eine andere Genauigkeit führt zu einem neuen Urteil. Ein Bild vom Festhängen beim Farbenlernen und das Bild zu einer Meldung landen im Protokoll. Sonst steht hinter `PROBLEM`, was fehlt. Weitere Schalter: `-manual` (Ecken von Hand), `-calm` (weniger Bewegung), `-rounds 2`. Ohne `-protokolle` landen die Protokolle unter `~/Library/Application Support`. Ohne `-snapshots` ist die Demo zu hören. Nach jeder Änderung an Ansichten die Bilder ansehen, mindestens 402x874, 874x402, 320x568 und 750x421: So viel bleibt etwa auf einem quer gehaltenen iPhone zwischen den Rändern übrig, die Titelleiste des Mac-Fensters abgezogen. Demos nacheinander laufen lassen: Ein verdecktes Fenster zeichnet macOS nicht zuverlässig, die Bilder hinken dann hinterher.

## Signieren und starten

1. `Config/Local.xcconfig.example` nach `Config/Local.xcconfig` kopieren und die eigene Team-ID eintragen. Git ignoriert die Kopie. Das Team nicht in Xcode unter „Signing & Capabilities“ wählen: Dann schreibt Xcode es in die Projektdatei.
2. Weist Apple die Bundle-ID ab, was bei kostenlosen Konten vorkommen kann, in derselben Datei eine eigene eintragen.
3. iPhone verbinden, dem Mac vertrauen und unter Einstellungen > Datenschutz & Sicherheit den Entwicklermodus einschalten.
4. `KnappDaneben.xcodeproj` öffnen, Schema „KnappDaneben“ und das iPhone wählen, starten. Meldet das iPhone einen nicht vertrauenswürdigen Entwickler: Einstellungen > Allgemein > VPN & Geräteverwaltung.
5. Vor jedem Commit: `git diff` auf `DEVELOPMENT_TEAM` prüfen.

## TestFlight

Ablauf und Texte stehen in `TESTFLIGHT.md`. `werkzeug/testflight.sh` baut und prüft das Archiv, hochgeladen wird erst mit `--hochladen`.

- Auf das iPhone kam bisher immer der Debug-Bau. Die Fassung aus TestFlight ist die erste im Release-Bau: mit Optimierung übersetzt, „Bilder mitschreiben“ von selbst aus. Zahlen zu Tempo und Wärme gelten nur für den Bau, in dem sie gemessen sind.
- Seit 0.8.1 ist die Bundle-ID `io.github.sxxs.knapp-daneben`. Fassungen bis 0.8.0 (`io.github.sxxs.wuerfelradar`) bleiben daneben stehen und heißen auf dem iPhone genauso. Ihre Protokolle holt `KNAPP_ID=io.github.sxxs.wuerfelradar werkzeug/protokolle-holen.sh`.
- Sie ersetzt die Fassung aus Xcode und umgekehrt, Einstellungen und Protokolle bleiben. `protokolle-holen.sh` geht nur mit der Fassung aus Xcode.

## Geklärte Annahmen

| Annahme | Ergebnis | Beleg |
|---|---|---|
| World Tracking nutzt nur das Hauptobjektiv | stimmt. A4 quer passt hochkant aus 30 cm nicht ins Bild. Die App läuft deshalb auch quer und nimmt 4:3, wenn es das gibt | Apple-Mitarbeiter im Entwicklerforum, Beitrag 831657 |
| Belichtung und Weißabgleich lassen sich festhalten | vorgesehen, ab iOS 16. Ohne Ultraweitwinkel liefert ARKit das Kameragerät nicht, dann bleibt alles automatisch | SDK-Header zu `configurableCaptureDeviceForPrimaryCamera`. Wirkung nur am Gerät prüfbar |
| Vision findet ein leeres Blatt bei etwa 20° Blickwinkel | ja, aber 2 bis 6 px daneben. Danach richtet `CornerFinder` das Bild nach der Schwerkraft auf, sucht ein zweites Mal und zieht die Kanten nach: 224 von 224 innerhalb von 3 px, höchstens 0,42 px | künstliche Bilder, kein echter Tisch |
| Ton kommt trotz Stummschalter | ja, mit Kategorie `playback` | Apple-Dokumentation |
| ARKit kennt die Tischfläche | Ebenen werden gesucht, auch ohne LiDAR. Der Anker ist genau waagerecht, die Ausdehnung hat seit iOS 16 eine eigene Drehung (`rotationOnYAxis`) | SDK-Header zu `ARPlaneAnchor`. Wie genau die Höhe stimmt, zeigt nur das Gerät |
| Deutsch wird ohne Netz erkannt | nur wenn `supportsOnDeviceRecognition` es sagt, sonst bleiben Sprachbefehle aus | SDK-Header zu `SFSpeechRecognizer`. Am Gerät nicht geprüft |

Nicht brauchbar war `VNDetectDocumentSegmentationRequest`: Es versagt bei gedrehtem Sensorbild.

## Was geprüft ist

- `swift test` in `RadarKit`: 236 Tests, darunter fünfzehn ganze Abläufe, die meisten auf Papier, zwei auf Holz: eine Runde zwischen Hütchen und alle Hütchen zugleich verschoben. Spiegelung, umgefallenes Hütchen, stilles Nachführen und vergessenes Teil prüft im Zusammenspiel nur die Demo. Zwei Tests brauchen ein echtes Foto und werden ohne `KNAPP_FOTO` übersprungen, mit Foto bestehen sie. In `werkzeug/nachspiel`: 12 Tests
- Positionsfehler über 60 Aufbauten mit je drei Teilen: Median 0,18 cm, höchstens 0,88 cm bei Eckfehlern bis 3 px. Mit nachgezogenen Kanten 0,15 und 0,40 cm. Die Web-Fassung lag bei etwa 0,2 und 1,1 cm
- Dunkles, lackiertes Holz (zwei Nussbaumtöne und Kirsche, je bei Tag, abends und bei tiefer Sonne, berechnet): Ecken und Teile höchstens 0,3 cm daneben. Vorher waren es bis zu 6 cm an den Ecken, weil das Spiegelbild vor dem Fuß mitzählte
- Grenzen in den berechneten Bildern: Blassgelb auf hellem Holz und überbelichtetes Blassgelb am Abend übersieht die App oft (15 von 72 auf Teak). Ein Würfel, der auf der Blicklinie bis etwa 2,5 cm vor einem gleichfarbigen Hütchen oder Würfel an der Ecke liegt, gilt manchmal als dieses
- Weiß und Schwarz auf berechnetem, lackiertem Holz: In 100 Bildern findet die App 274 von 299 Teilen. 15 der 25 übersehenen stehen in der Spiegelung eines Fensters. Licht hält sie mit LiDAR nie für ein weißes Teil, ohne LiDAR zweimal in 100 Bildern. In 48 echten Bildern ohne weiße Teile kommt das nicht vor. Vier schwarze Ecken findet sie dort auf 37 von 40 Tischen, vier weiße wegen der Spiegelungen auf 22, gemischte dazwischen
- iOS-Build in Debug und Release ohne Fehler und ohne Warnung im eigenen Code
- Demo mit Hütchen und mit Papier in je vier Fenstergrößen gewonnen, dazu mit von Hand gesetzten Ecken und mit weniger Bewegung. Die Bilder von Spiel, Menü, Einstellungen und Protokollen angesehen
- Protokolle der Demo mit `nachspiel` nachgerechnet, Hütchen und Papier: jedes ausgewertete Bild identisch. Sitzungen der Version 0.2 bleiben lesbar, das prüft ein Test

Aus Version 0.2, seither nicht wiederholt:

- Eckensuche mit Teilen auf dem Blatt, 144 berechnete Bilder: ohne Teile in den Ecken 117 von 120 innerhalb von 1 px, mit Teilen in den Ecken oft 15 bis 60 px daneben. Darum dürfen beim neuen Ausrichten Teile liegen bleiben, nur nicht in den Ecken
- Demo mitten in der Runde hart beendet: Protokoll lesbar, der nächste Start meldet den Abbruch
- Kosten des Mitschreibens auf dem Mac, Release, je drei Läufe zu 60 s: 20,0 Bilder/s mit und ohne, 2,4 ms je Bild mit und ohne. Bei 240 Bildern/s 1,30 statt 1,29 ms. Vom iPhone gibt es keine Zahlen
- Kopien zum Teilen verschwinden nach dem Teilen und beim Löschen der Protokolle, auf dem Mac ohne Teilen-Dialog geprüft
- Ton auf dem Mac mit nachgestellten Meldungen: Unterbrechung, verfallener Klang, Hintergrund und ein neues Urteil ohne gemeldetes Ende. Ein echter Anruf war nicht dabei

Bis auf das eine Foto sind alle Bilder berechnet. Holzmaserung und eine Spiegelung sind nachgebildet, Mischlicht und Verzeichnung nicht. Ein Teil hat einen Bildhauptpunkt neben der Mitte und fx ungleich fy, wie echte Kameras. Seit 0.4.0 baut `RadarKit` auch unter Linux.

## Prüfliste fürs Gerät

Neu in 0.8.0. Die Stimme spricht Bairisch, 989 Aufnahmen. Whisper hat sie gegengelesen, angehört sind nur einzelne Proben:

- [ ] Klingt ein Wort falsch? Dann in `Bavarian.swift` anders schreiben und mit `sprechen.py --neu` neu aufnehmen
- [ ] Versteht auch jemand die Ansagen, der kein Bairisch kann?
- [ ] „Huilf ma“ und „Hilf mir“: Hört die App das als „Hilfe“?

Neu in 0.7.0. Zwei Partien mit 0.6.0, Nachrechnung mit 0.7.0: In allen 38 Bildern mit bekanntem Inhalt stimmen Zahl und Farbe der Teile, mit 0.6.0 waren es 27. Für Ecken in Weiß und Schwarz gibt es noch kein echtes Bild:

- [ ] Vier weiße, vier schwarze und gemischte Ecken: Findet die App sie von selbst, und bleibt das Feld in der Runde stehen?
- [ ] Weiße und schwarze Ecken und gleichfarbige Teile im Feld
- [ ] Weiße und schwarze Würfel, eine ganze Runde: Fehlt noch einer?

Neu in 0.6.0. In 0.5.0 hörte die App auf dem iPhone keinen einzigen Ruf. Sie nutzt jetzt ab iOS 26 `SpeechAnalyzer`. Auf einem iPhone 17 Pro mit laufender Kamera verstand er vorgespielte Rufe meist nach zwei Sekunden, leise öfter nicht:

- [ ] Selbst rufen, aus einem halben und einem Meter: Wie oft kommt „Merken“, „Neues Muster“, „Noch mal“, „Hilfe“ an?
- [ ] Gespräch am Tisch: Löst es etwas aus?
- [ ] Weiße Würfel auf Holz: eine ganze Runde. Auf einem echten Bild findet die App drei von drei
- [ ] Schwarze Würfel und Hütchen auf Holz und auf Papier. Dafür gibt es bisher kein echtes Bild
- [ ] Ist der tiefe Ton für Schwarz über den Lautsprecher zu hören?
- [ ] Fenster spiegelt sich im Tisch: Übersieht die App dort Weiß, sieht sie Weiß, wo nichts ist?

Neu in 0.5.0. Der Menüknopf reagierte in 0.3.0 und 0.4.0 auf dem iPhone fast nie, auf dem Mac ließ sich das auch unter Last nicht nachstellen. Er ist jetzt ein gewöhnlicher Knopf wie „Aufgeben“, der auf dem iPhone ging:

- [ ] Menüknopf in jedem Schritt: Öffnet er bei jedem Antippen, auch bei einem kurzen? Im ersten Spiel mit 0.5.0 öffnete er zweimal
- [ ] Stimme: Versteht man sie über den Tisch, passt die Lautstärke zu den Tönen, stören die Pausen zwischen zwei Sätzen?
- [ ] Sprachbefehle an: Kommen die Erklärungen im richtigen Moment, und wirkt der genannte Ruf gleich danach? Geht „Hilfe“?

Aus 0.4.0. Der App-Teil dieser Fassung entstand unter Linux ohne Xcode. Inzwischen ist er mit Xcode 27.3 in Debug gebaut und auf einem iPhone 17 Pro installiert, dort aber noch nicht ausprobiert. Die Demo spielt weder „Finger weg!“ noch „Aufgeben“ noch eine Runde mit weniger als vier Farben:

- [x] Baut die App in Xcode ohne Fehler und Warnung? Läuft die Demo durch (Startseite, Farben mit drei Teilen)? Ja: mit Hütchen in allen vier Fenstergrößen, mit Papier in 402x874
- [x] Startseite, Menü und Einstellungen in den vier Fenstergrößen ansehen: Passen Spielart und Spielerzahl, passt „Knapp daneben“ in eine Zeile? Ja. Quer und bei 320x568 muss man auf der Startseite zu „So geht’s“, „Einstellungen“, „Protokolle“ und „Demo“ scrollen
- [ ] „Aufgeben“ beim Nachbauen: Bleibt das Muster unsichtbar, auch beim Abräumen und nach „Feld neu ausrichten“?
- [ ] „Finger weg!“ mit vier, sechs und acht Teilen: Kommt „Augen auf!“ schnell genug? Verrät etwas das Teil?
- [ ] Nur eine Farbe, dann zwei: Kommt „Das sind alle“, gelingt danach eine Runde?
- [ ] Zwei Farbtöne, die einander ähneln: Hält die App sie für eine Farbe?
- [ ] Spielart mitten in der Runde wechseln

Aus 0.3.0, mit Hütchen auf dem bloßen Tisch:

- [ ] Vier Hütchen in vier Farben hinstellen: Findet die App sie von selbst, sitzen die Ringe an den Füßen? Wie lange dauert es?
- [ ] Mit dem Lineal nachmessen: Stimmen Breite und Tiefe des Felds (Diagnose, Zeile „Feld“) auf einen halben Zentimeter? Falls nicht, stimmt die Tischfläche nicht
- [ ] Die Schachtel des Spiels liegt neben dem Feld, das iPhone schaut zuerst auf sie: Stimmen die Maße danach trotzdem?
- [ ] Dunkler, glänzender Tisch: Sitzen die Ringe an den Füßen oder davor im Spiegelbild?
- [ ] Dasselbe auf dem iPhone 14 Pro und einmal mit abgeschaltetem LiDAR in den Einstellungen
- [ ] Würfel statt Hütchen, zwei gleiche Farben, alle in einer Farbe: Kommt dann das Farbenlernen?
- [ ] Ecken antippen: Springt der Punkt an den Fuß des Hütchens? Lässt er sich danach frei ziehen?
- [ ] „Feld leer?“ auf Holz mit Astlöchern, Glanz und Spiegelung: Geht es von selbst weiter? Hilft sonst „Ist leer“?
- [ ] Ein Teil liegen lassen und trotzdem „Passt“ tippen: Merkt die App es?
- [ ] Zehn Runden mit Tageslicht, das sich ändert, und abends mit Lampe: Wie oft sieht die App Teile, wo keine sind, oder übersieht eines?
- [ ] Teile, deren Farbe dem Holz ähnelt (gelb, rot auf rötlichem Holz)
- [ ] Teile dicht neben einem Hütchen: Unter 2 cm sind sie unsichtbar. Stört das?
- [ ] iPhone anstoßen: Wird das Feld still nachgeführt (Zeile „Feld still nachgeführt“)? Springt es je ohne Grund?
- [ ] Ein Hütchen verrücken oder umwerfen: Geht das Spiel ohne Störung weiter, stimmen die Abstände noch?
- [ ] „Neu ausrichten“ mit liegenden Teilen und mit einer Hand vor einem Hütchen: Kommt nie ein falsches Feld?
- [ ] „Neu ausrichten“ von einer anderen Seite des Tischs, mit schief gestellten Hütchen: Stimmen die Abstände danach noch?
- [ ] Zwei Teile aneinander legen und „Merken“: Fragt die App, ob sich Teile berühren, und geht es nach dem Auseinanderschieben weiter?
- [ ] „wärmer/kälter“ und „Richtung“: Versteht ein Kind die zwei Töne und die Ansage?
- [ ] „Noch mal“ und Tippen beim Nachbauen, während und nach dem Urteil
- [ ] Knöpfe oben und unten, mit dem Glas davor
- [ ] Sprachbefehle einschalten: Erlaubnis erteilen und ablehnen, „Merken“, „Noch mal“, „Neues Muster“ aus einem Meter Abstand. Löst Tischgespräch etwas aus? Klingen die Töne mit eingeschaltetem Mikrofon noch laut genug? Bricht der Ton ab, wenn eine Runde gewonnen ist? Hört die App nach einem Anruf bei offenem Menü wieder zu? Steht „Ich höre nicht zu“ da, wenn es nicht geht?

Papier (im ersten Schritt auf „Papier“ stellen):

- [ ] Küchenpapier, A4 und ein halbes Blatt: Stimmt die gemessene Größe?
- [ ] Blatt nach dem Merken um 2 und um 5 cm verschieben: Kommt der neutrale Ton mit „verrutscht“? Und kommt er nie, wenn nichts verrutscht ist?

Alles Übrige:

- [ ] Kamera erlauben, ablehnen und in den Einstellungen nachträglich erlauben
- [ ] Hochkant und quer: Aus welchem Abstand passt das Feld ins Bild? Verdecken Kamerainsel oder Rand etwas?
- [ ] Zehn Runden angelehnt mit je drei Teilen, App und Web-Fassung mit denselben Teilen im selben Licht
- [ ] iPhone frei über das Feld halten: Steht „vorn“ an der Kante des Spielers?
- [ ] Neben das Bild und auf die Schrift tippen: Wird das Muster gemerkt? Lösen die Knöpfe nur sich selbst aus?
- [ ] Freihand: Kommt die Messung zur Ruhe oder ist die Schwelle zu streng?
- [ ] Hand ruht im Feld: Meldet LiDAR sie? Gibt es ohne Hand Fehlalarme über Holz oder weißem Papier?
- [ ] Farben bei Tageslicht und Abendlicht, mit und ohne festgehaltene Belichtung
- [ ] Ton: Lautstärke, Klang, Stummschalter, Bluetooth. Sind die Klänge jetzt kurz genug?
- [ ] Anruf, Wecker, Kopfhörer und App-Wechsel mitten in der Runde und mitten im Urteil: Ist danach Ton da?
- [ ] VoiceOver und große Schrift, auch in Menü und Einstellungen

Menü und Einstellungen:

- [ ] Menü öffnet beim Antippen, aber nicht durch Ärmel oder Ellbogen. Danach geht die Runde weiter, ein abgeschnittenes Urteil kommt noch einmal
- [ ] iPhone verdecken und weglegen, bis ARKit neu beginnt (Zeile „Stelle nicht wiedergefunden“): Geht die Runde mit vier Farben ohne Frage weiter? Fragt die App sonst nach der vorderen Kante?
- [ ] Menü offen liegen lassen: Geht der Bildschirm aus, geht die Runde danach weiter?
- [ ] Genauigkeit nach einem Urteil ändern: Kommt ein neues?
- [ ] Lautstärke in der App, Ansagen nach den Tönen
- [ ] „Belichtung festhalten“ und „Hand mit LiDAR erkennen“ aus und an: Ändert sich etwas an Farben und Fehlalarmen?
- [ ] „Problem melden“ mit offener Tastatur, hochkant und quer, mit und ohne „Bilder mitschreiben“
- [ ] App beenden und neu starten: Sind die Einstellungen noch da?

Protokolle:

- [ ] `protokolle-holen.sh` holt die Sitzungen, `nachspiel` rechnet sie nach. „= gleich bis auf Rundung“ ist auch in Ordnung
- [ ] Ein Protokoll und alle teilen (AirDrop), eines und alle löschen. Kommt auch ein großes Zip ganz an? Es wird 60 s nach dem Schließen des Dialogs gelöscht
- [ ] Zeilen `performance`: Bilder je Sekunde, ausgelassene Bilder und Rechenzeit, mit und ohne „Bilder mitschreiben“
- [ ] Wärme nach längerem Spiel (Zeilen „Wärme“)
- [ ] `look`: Bleiben Belichtung, ISO und Weißabgleich gleich, sobald das leere Feld gelernt ist?
- [ ] App wegwischen, während gespielt wird: Meldet die nächste Sitzung den Abbruch?

Womit das iPhone gestützt war und wie das Licht war, steht in keinem Protokoll: notieren. Gerät, iOS-Version, Werte und Bilder stehen darin. Protokolle und Bilder nicht einchecken.

## Fallen

- **Tischfläche:** Größe und Ort des Felds hängen ganz an ihr. 1 cm zu hoch oder zu tief verschiebt bei 25 bis 45° Blickwinkel jeden Fußpunkt um 1 bis 2 cm. `PlaneKeeper` mittelt LiDAR über viele Bilder und nimmt ARKit nur, solange LiDAR noch nie gemessen hat. Er sucht jedes Mal auch ohne Vorwissen: Liegt acht Messungen lang eine andere Fläche unter mindestens anderthalbmal so vielen Punkten, gilt sie. `CornerDesk` übernimmt ein Feld mit denselben Ecken im Bild deshalb neu, wenn sich die Fläche geändert hat (`Field.lift(over:)`). In einer neuen ARKit-Welt fängt er von vorn an.
- **Alte Bilder nach einem Neubeginn von ARKit** zeigen den richtigen Tisch in falschen Koordinaten. `CornerDesk` nimmt deshalb nur Bilder, die nach Beginn der Suche entstanden sind.
- **`TableLook` darf kein Teil lernen.** `RadarWorker.learn` nimmt nur Bilder, in denen ohne `TableLook` nichts zu sehen ist, oder alle, wenn der Spieler „Ist leer“ getippt hat. Beim neuen Ausrichten mitten in der Runde bleibt das alte, weil dann Teile liegen können.
- **Weiß und Schwarz** haben keinen Farbton und laufen deshalb in einem eigenen Durchgang (`addPlain` in `Plain.swift`), nach dem bunten und ohne ihn zu ändern. Weiß heißt: viel blasser als das Holz an dieser Stelle. Auf blassem Holz oder in einer Spiegelung geht das nicht immer. Eindeutig ist Weiß, das höchstens 0,4-mal so satt und heller als das Holz ist. Nur im Zweifel entscheidet LiDAR (`Relief.rise`). In 0.6.0 hatte es immer das letzte Wort und warf in echten Partien gut sichtbare Würfel weg, weil sie sich oft nur um 0,00 bis 0,05 cm abheben. Der blasse Rand mit Maserung und Spiegelbild zählt nicht zum Würfel (`Plain.own`), sonst liegt der Fuß bis 3 cm daneben. Bläulicher Glanz auf Schwarz ist dunkel und blass, blaue Farbe nicht (`sheen`, `gloom`).
- **Weiß und Schwarz als Ecken** zählen in `findMarks` weniger als bunte Teile, sonst verdrängen helle Flecken echte Hütchen.
- **Spracherkennung:** `SFSpeechRecognizer` antwortet neben ARKit Sekunden zu spät oder nie, und eine neue Anfrage neben einer offenen lässt diese scheitern (Fehler 1110). `SpeechAnalyzer` (`Transcript.swift`) bekommt einen durchgehenden Strom. Vorläufiger Text hat keine Sicherheit, darum verlangt `Listener` den endgültigen, sobald ein Ruf am Ende stehen könnte. Die Zeiten der Wörter haben keine Lücken: Die Stille steckt in der Dauer der Wörter daneben. In Stille hört er manchmal „you“. Fehlt sein Deutsch auf dem Gerät, lädt die App es nicht, sondern nimmt den alten Weg.
- **Spiegelbild im Lack:** Vor dem Fuß eines Teils setzt sich seine Farbe auf dunklem Holz fort. `standing` in `TableSight.swift` schneidet sie vom nahen Ende her ab, solange die Farbe zwischen der des Teils und der des Tischs liegt, aber nur, wenn sie mit einer Stufe endet. Ohne Stufe ist es eine glänzende Seite des Teils.
- **Ein Teil vor einem gleichfarbigen Hütchen** ist kein verrücktes Hütchen. `hidden` in `detectOnTable` prüft, ob das Hütchen dahinter noch stehen kann. Dafür merkt sich `Mark` seine Höhe.
- **Nachführen** (`FieldFollower`) geschieht einmal je Ruhe und nur, wenn zwei Bilder dasselbe sagen. Wird ein Hütchen verrückt, bleibt das Feld. Ein verrücktes Hütchen kann ein Teil daneben verdecken oder selbst als Teil gelten.
- **Ohne LiDAR** sieht eine schnell wandernde Spiegelung aus wie eine Hand. Dann wartet die App.

- **Achsen:** ARKit-Kamera x rechts, y oben, Blick entlang −z, Meter. Bild x rechts, y unten, Pixel. Blatt in cm mit z nach oben.
- **Ausrichtung:** `capturedImage` kommt immer in Sensorlage (quer). „Vorn“ ist die kameranahe Blattkante, nicht die untere Bildkante. Hängt das iPhone über dem Blatt, sagt die nächste Kante nichts: Dann ist vorn, wohin die Unterseite des iPhones zeigt (`quarterTurns` in `placeField` und `placeSheet`). Auch die Prüfung auf verdeckten Fuß schaut in Richtung des Punkts unter der Kamera.
- **Intrinsics** zählen ab der Mitte des linken oberen Pixels, ändern sich von Bild zu Bild und müssen mit dem Arbeitsbild skaliert werden.
- **Bildformat:** zwei Ebenen YCbCr, voller Wertebereich. Die Schwellen erwarten gammakodiertes RGB wie im Web.
- **Warum die Erkennung so rechnet:** Alles, was über den Tisch ragt, liegt vom Punkt unter der Kamera aus auf demselben Strahl, nur weiter hinten. Die Richtung stimmt also, und der nahe Rand der Fläche ist der Fuß. Halbe Breite dazu ergibt die Mitte. Oberhalb von 70° Blickwinkel gilt der Flächenschwerpunkt.
- **Blattkante neben dem Soll** (`drift()`): „nicht gefunden“ heißt, die Kante liegt weiter weg als die Suche reicht (2,5 cm), oder der Tisch ist so hell wie das Papier. War sie beim Merken da und fehlt jetzt oder liegt über 1 cm anders, gibt es kein Urteil, sondern den neutralen Ton. „Nicht prüfbar“ heißt, die Stelle ist nicht im Bild. Dann urteilt die App ohne diese Kontrolle.
- **Ton nach Unterbrechungen:** iOS meldet weder das Einschlafen der App noch jedes Ende einer Unterbrechung. `SoundPlayer` hält die Engine deshalb selbst an, richtet danach alles neu ein und spielt ein ungehörtes Urteil von vorn, wenn es höchstens 30 s alt ist.
- **Stillstehendes iPhone:** ARKit braucht Bewegung, um die Szene zu verstehen. Ecken gelten erst, wenn das Tracking normal ist.
- **Menü offen heißt keine Bilder:** `Gate` in `AppModel` hält sie vom Spiel fern, und `idle` sagt der Kamera, dass sie nichts kopieren und zeichnen soll. ARKit läuft weiter, sonst ginge die Lage verloren. Nachrichten, die der Worker noch schickt, warten in `late`. „Problem melden“ hält deshalb das letzte Bild vor dem Öffnen des Menüs fest und muss über `worker.problem()` gehen: Nur der Worker hat Bild und Spielstand.
- **Neu ausrichten behält das Muster** nur, wenn die Ecken zueinander passen (`Field.fits`, 1,5 cm). `facing(like:)` dreht das neu gefundene Feld so, dass vorn dort bleibt, wo es war: nach den Farben der Hütchen, sonst nach der Lage im Raum. Dafür müssen beide aus derselben ARKit-Welt stammen. Danach bekommt es den Rahmen des alten (`framed(like:)`): Bei einem schiefen Feld hängen die Achsen von der vorderen Kante ab, und das Muster läge sonst woanders. Hat ARKit neu begonnen und fehlen vier verschiedene Farben, fragt die App (`asksForFront`).
- **Soll der Blattkante nach dem Ausrichten** kommt aus den ersten Bildern danach (`settleEdge`), nicht aus der fertigen Kopie: Bis dahin kann das Blatt schon wieder verrutscht sein.
- **Kopien zum Teilen** gehören nach `ShareFolder`, sonst überleben sie das Löschen der Protokolle.
- **Getipptes** steht im Protokoll unter `Entry.typed` und darf nicht in die Konsole von iOS: Dort löscht es niemand.
- **Mitschreiben:** `Witness` vergleicht den Spielstand vor und nach jedem Bild, das Spiel selbst weiß nichts davon. `Recorder` darf nie jemanden warten lassen. Was in den Dateien steht, erklärt `werkzeug/LIESMICH.md`.
- **Nachrechnen gilt nur für gleichen Code:** Eine Änderung an `RadarVision` macht aus „= identisch“ ein „≠“. Dafür ist das Werkzeug da: Es zeigt, was sich an alten Aufnahmen ändert.
- **Tipp auf das Bild** setzt die Ruhezeit zurück, weil er das iPhone erschüttert.
- **Referenz** für Schwellen und Texte bleibt der Block `<script id="core">` in `wuerfelradar/index.html` von `sxxs/misc-public`.
