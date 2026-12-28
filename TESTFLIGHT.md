# TestFlight

Texte und Angaben für App Store Connect, dazu der Weg vom Commit zum Tester. Kontaktdaten und die Adresse für Rückmeldungen stehen nur in App Store Connect, nicht hier.

## Einmal anlegen

App Store Connect > Apps > „+“ > Neue App. Der Eintrag muss da sein, bevor der erste Bau hochgeladen wird.

| Feld | Wert |
|---|---|
| Plattform | iOS |
| Name | Knapp daneben. Ist er vergeben: „Knapp daneben – Würfelspiel“ |
| Primäre Sprache | Deutsch |
| Bundle-ID | `io.github.sxxs.knapp-daneben`. Nach dem ersten Hochladen lässt sie sich nicht mehr ändern |
| SKU | `knapp-daneben`. Sieht niemand, lässt sich nicht ändern |

Fehlt die Bundle-ID in der Auswahl, muss sie unter developer.apple.com > Certificates, Identifiers & Profiles > Identifiers erst eingetragen werden, ohne zusätzliche Fähigkeiten. Der Name unter dem Icon bleibt „Knapp daneben“, auch wenn der Name im Store anders heißt.

## Jede Fassung

1. `CURRENT_PROJECT_VERSION` in `Config/Base.xcconfig` erhöhen, wenn diese Nummer schon einmal hochgeladen wurde. Apple nimmt jede nur einmal.
2. Tests laufen lassen, einchecken.
3. `werkzeug/testflight.sh` baut das Archiv und prüft es. Nichts verlässt dabei den Mac. Beim ersten Mal mit einer neuen Bundle-ID `--profil` anhängen: Dann darf Xcode sie bei Apple eintragen und das Profil zum Signieren holen.
4. Hochladen mit dem Befehl, den das Skript am Ende nennt. Es wartet, bis Apple den Bau verarbeitet hat, trägt „Zu testen“ von unten ein und gibt den Bau der internen Gruppe „Intern“, die es beim ersten Mal anlegt. Dafür braucht es einen Schlüssel für App Store Connect unter `~/.appstoreconnect`, siehe Kopf von `testflight.sh`. Ändert sich `MARKETING_VERSION`, muss auch die Überschrift „Zu testen (…)“ stimmen.
5. Tester der Gruppe „Intern“ in App Store Connect hinzufügen, einmalig. Externe Gruppen und die Prüfung durch Apple gehen nur von Hand.

Wer zum Team in App Store Connect gehört, testet intern: ohne Prüfung durch Apple. Alle anderen sind externe Tester, dafür prüft Apple den ersten Bau und braucht die Texte unten.

## Beschreibung der Beta-App

> Knapp daneben ist ein Spiel mit echten Würfeln und Spielfiguren auf deinem Tisch. Das iPhone schaut zu und urteilt per Ton: Je schneller es piept, desto näher liegt ein Teil an seinem Platz.
>
> Nachbauen: Einer legt ein Muster, der Nächste baut es aus dem Gedächtnis nach.
> Finger weg!: Alle prägen sich das Feld ein, einer verschiebt heimlich ein Teil. Die anderen suchen es.
>
> Du brauchst vier Hütchen oder Würfel als Ecken, am besten in Rot, Gelb, Grün und Blau, dazu ein paar Teile zum Legen und ein Glas, an dem das iPhone lehnt. Die Stimme spricht Bairisch.
>
> Die App hat keinen Zugang zum Netz. Kamerabilder bleiben auf deinem iPhone, bis du sie selbst teilst.

## Zu testen (0.8.1)

> Spielt ein paar Runden und achtet auf Folgendes:
>
> - Findet die App die vier Ecken von selbst? Auch weiße und schwarze?
> - Übersieht sie Teile, oder sieht sie welche, wo keine sind? Schreib dazu, wie das Licht war und was für ein Tisch es ist.
> - Versteht ihr die bairische Stimme? Welcher Satz klingt falsch?
> - Sprachbefehle (in den Einstellungen einschalten): Hört die App „Merken“, „Neues Muster“, „Noch mal“ und „Hilfe“?
> - Ist „Finger weg!“ zu leicht oder zu schwer?
>
> Ging etwas schief: im Spiel das Menü öffnen, „Problem melden“ antippen, danach auf der Startseite unter „Protokolle“ das Protokoll teilen. Mit „Bilder mitschreiben“ in den Einstellungen sind auch Bilder vom Tisch darin. Schick sie nur mit, wenn du das möchtest. Auch ein Bildschirmfoto über TestFlight zeigt deinen Tisch.

## Hinweise für die Prüfung (Review Notes)

Nur für externe Tester nötig. Eine Anmeldung gibt es nicht, „Sign-in required“ bleibt aus.

> The app is a tabletop game in German. It watches real dice and game pieces on a table through the camera (ARKit) and judges their positions by sound.
>
> No dice at hand? Tap "Demo" on the start page. The app then plays a complete round by itself with a simulated table and needs neither camera nor pieces.
>
> To play for real: put four coloured dice or cones (red, yellow, green, blue) on a table as the corners of a field of roughly 30 by 20 cm, lean the iPhone against a glass so that it sees all four, and tap "Spielen". Place two pieces inside the field, tap "Merken" (remember), clear the field and rebuild the pattern from memory.
>
> Microphone and speech recognition are optional and off by default ("Sprachbefehle" in "Einstellungen"). Recognition runs on the device only. The app has no account, no network access, no ads and no purchases. The voice is synthetic.

## Adressen

Die Seite liegt in `docs/`, veröffentlicht unter `https://sxxs.github.io/knapp-daneben/`.

| Feld | Adresse |
|---|---|
| Datenschutzerklärung (Privacy Policy URL) | `https://sxxs.github.io/knapp-daneben/datenschutz.html` |
| Marketing-URL | `https://sxxs.github.io/knapp-daneben/` |
| Support-URL, erst für den App Store | `https://sxxs.github.io/knapp-daneben/datenschutz.html#kontakt` |

## Datenschutz und Export

- Datenschutzangaben: „Daten werden nicht erfasst“. Dasselbe steht in `App/PrivacyInfo.xcprivacy`. Protokolle verlassen das iPhone nur, wenn jemand sie teilt. TestFlight selbst schickt Abstürze und Rückmeldungen an den Entwickler, das ist Sache von Apple.
- Verschlüsselung: keine. `ITSAppUsesNonExemptEncryption = NO` steht in `Config/Base.xcconfig`, darum fragt App Store Connect nicht nach.
- Für den App Store fehlen noch Bildschirmfotos und Altersfreigabe. TestFlight braucht das nicht für interne Tester.
