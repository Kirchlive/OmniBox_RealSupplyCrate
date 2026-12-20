# OmniBox RealSupplyCrate

WoW Forever · Interface 16001 · Version 0.1.0-beta.1 · Deutsch und Englisch

Die Erweiterung protokolliert Beute aus Damaged Undermine Supply Crates, zählt jede bestätigte Öffnung und vergleicht eigene Ergebnisse mit freiwillig geteilten Summen. Die persönliche Messreihe startet bei null. Alle 26 Referenzgegenstände sind bereits im Beutepool einsehbar.

## In zwei Minuten starten

1. WoW schließen. Den Ordner `OmniBox_RealSupplyCrate` aus dem ZIP in den Ordner `Interface\AddOns` der Forever-Installation entpacken. Die Datei `OmniBox_RealSupplyCrate.toc` muss direkt im gleichnamigen Add-on-Ordner liegen. Den bestehenden AccountLink-Ordner unverändert lassen.
2. Im Charakterbildschirm das Add-on aktivieren. Mit `/orsc` das Fenster öffnen. Unter **Beutepool** die Referenz ansehen. Über **Statistik** die eigenen Daten prüfen.
3. Eine Kiste im Gepäck öffnen und vollständig plündern. Die private Meldung und der Eintrag unter **Öffnungen** sollten denselben Inhalt zeigen. Eine Zeile anklicken, um alle Funde zu sehen.
4. Über den Knopf **Account** die Datenbasis wechseln. Rechts daneben lassen sich beide Kisten-IDs oder eine einzelne ID wählen. Die Suche nimmt Item-ID, lokalisierten Namen oder englischen Referenznamen an. Die Sortierung wechselt zwischen Treffern, Stückzahl, Name und aufsteigender Trefferzahl.
5. Mit `/orsc test` die lokale Konsistenz prüfen. Für den ersten echten Test steht eine [Anleitung mit Bridge](BRIDGE.md) bereit.

Das Add-on läuft eigenständig. Das optionale Toolbox-UI wird bei vorhandener kompatibler Schnittstelle verwendet. Das Raster und Teile der Darstellung stammen aus der bereitgestellten AccountLink-Version 0.2.0-beta.1. Auctionator liefert, sofern installiert und mit Preisdaten versorgt, lokale Preisindikationen. Der berechnete Gegenwert beträgt fünf Reals je Kiste. Er weist keine tatsächlichen Käufe nach.

## Die Ansichten verstehen

| Auswahl | Enthaltene Daten |
| --- | --- |
| Account | Alle eigenen Charaktere mit denselben SavedVariables, auch nach erneutem Login |
| Charakter | Persönlicher Verlauf des aktuell angemeldeten Charakters |
| Sitzung | Seit dem aktuellen Login oder Neuladen der Benutzeroberfläche |
| AccountLink | Eigene Werte und freigegebene, in AccountLink gespeicherte Partnerstände |
| Community | Eigene Daten, aktive AccountLink-Freigaben, aktivierter Gildenbestand und manuell importierte Quellen |

**Öffnungen** bietet die drei persönlichen Ansichten. Der Wechsel aus einer gemeinsamen Ansicht in den Verlauf setzt die Auswahl auf Account. Bei allen anderen Spielern bleiben die Einzelprotokolle lokal. **Statistik** zeigt tatsächlich gemessene Gegenstände. Unter **Beutepool** erscheinen zusätzlich noch nicht gefundene Referenzgegenstände. Der Balken misst den Anteil der Kisten, die das Item enthalten haben. Die Spanne erfasst die kleinste und größte positive Menge aus jeweils einer Kiste. Details und Wilson-Intervall öffnen sich per Klick. Die Itempreise im Fenster beziehen sich auf den aktuellen lokalen Auctionator-Cache. Fehlende Preise erscheinen als Strich. Die Fußzeile nennt die bewertete Stückzahl, Teilsummen können den tatsächlichen Wert unterschätzen.

Die Referenzmarkierungen unterscheiden die im Hotfix genannten Ergänzungen, Funde der veröffentlichten Serie von 21 Kisten, weitere Hinweise, entfernte Materialien und neue Funde. Ein bislang unbekanntes Item wird bei einer bestätigten Öffnung automatisch aufgenommen. Die [Recherche](FORSCHUNG.md) und die [interaktive Offline-Auswertung](Tools/OmniBox-RealSupplyCrate-Research.html) liegen im Paket.

## Gemeinsam Daten sammeln

Alle Übertragungswege dieses Add-ons sind zu Beginn ausgeschaltet. Über **Freigaben** lassen sich die Verbindungen und die lokale Meldung umschalten. Unabhängig vom aktuellen Anzeigefilter umfassen Freigaben und OR1-Export immer die eigenen vollständigen Summen beider Kisten-IDs für die aktuelle Datenperiode.

### Eigene Accounts

Auf jedem Client die bereitgestellte Version von OmniBox AccountLink oder eine kompatible Version mit der Provider-API installieren. Die Verbindung wie in AccountLink einrichten. `/oal status` muss eine bestehende Verbindung zeigen. Auf beiden Seiten `/orsc link on` verwenden. Die Freigabe gilt für alle bestätigten AccountLink-Verbindungen. Bei Bedarf einmal `/oal sync` ausführen und die Ansicht AccountLink wählen. Alternativ steht die AccountLink-Freigabe `/oal share RealSupplyCrate.Stats on` bereit. Mit `/orsc link off` entziehen. Die Verarbeitung einer Rücknahme auf einem anderen Client setzt erneuten Kontakt voraus.

### Gilde

Teilnehmende Gildenmitglieder aktivieren `/orsc guild on` und wählen die Ansicht Community. `/orsc sync` fragt anwesende Teilnehmer ab. Zeitversetzte Antworten können ungefähr zwei Minuten dauern. Der Sender muss die Erweiterung installiert, die Freigabe aktiviert und bereits eigene Messwerte haben. Ohne Teilnehmer bleibt die Ansicht lokal. Die Übertragung läuft über den Add-on-Kanal der aktuellen Gilde. Technisch sind der Absender und die Daten für andere Empfänger dieses Kanals lesbar. Keine gewöhnlichen Chatnachrichten und keine automatischen Uploads.

Die Freigabe gilt für die beim Aktivieren erkannte Kombination aus Realm und Gildenname. Ein Charakter in einer anderen Gilde sendet damit nicht. Die Aktivierung in einer neuen Gilde ersetzt den bisherigen Gildenspeicher dieser Periode. Beim Wechsel derselben Gilde über unterschiedliche Realms kann eine erneute Aktivierung nötig sein. `/orsc guild off` stoppt den Austausch und blendet die gespeicherten Gildenwerte aus. Bei Bedarf anschließend `/orsc clear guild confirm` verwenden, um lokale Gildenkopien zu löschen.

### Andere Spieler und größere Sammlungen

1. Jeder Teilnehmer kopiert über `/orsc export` mit Strg+C seinen eigenen OR1-Code. Die Kennung ermöglicht den Abgleich späterer Stände. Empfangene Fremddaten sind ausgeschlossen.
2. In WoW einen einzelnen Code mit `/orsc import` und Strg+V einlesen. Über **Community** kontrollieren. Mit `/orsc clear imports confirm` können alle manuellen Importe der laufenden Periode entfernt werden.
3. Für viele freiwillige Beiträge die HTML-Datei im Ordner Tools lokal im Browser öffnen. **OR1-Codes einlesen** wählen und pro Zeile einen vollständigen Code einfügen. Alternativ eine Textdatei laden. **Bestand sichern** schreibt eine private Textdatei mit den vollständigen empfangenen Ständen. Vor dem Schließen sichern und beim nächsten Mal als Erstes wieder laden. Die HTML-Datei speichert keine Eingaben dauerhaft im Browser.
4. Zur Veröffentlichung einer Auswertung das CSV mit aggregierten Daten verwenden. Das CSV enthält keine Quellenkennungen und eignet sich nicht für einen erneuten Import. Im Add-on exportiert die CSV-Schaltfläche alle Items der aktiven Datenbasis und Kisten-ID. Der Suchtext schränkt nur die Anzeige ein. `/orsc csv` wählt immer den eigenen Account mit beiden IDs.

## Datenschutz und Grenzen

- Die WoW-Speicherdatei heißt `OmniBox_RealSupplyCrate.lua` im accountweiten SavedVariables-Ordner. Sie enthält eigene Charakternamen, lokale GUIDs, Zeiten, Item-IDs, Mengen, die Quellenkennung und gespeicherte Fremdsummen. WoW schreibt sie beim regulären Ausloggen oder bei `/reload`. Vor Aktualisierungen eine Sicherung bei geschlossenem Client anlegen. Mehrere gleichzeitig schreibende Clients desselben Accounts können Änderungen überschreiben.
- Für den Austausch wird eine dauerhafte pseudonyme Quellenkennung erzeugt. Eine Quelle ist ein eigener Datenbestand. Das ist keine eindeutige Personenzahl. Die Datei keinesfalls als Startbestand auf andere Accounts kopieren. Eine Neuinstallation mit gelöschten SavedVariables erzeugt eine neue Kennung. Exportcodes enthalten die Kennung und Summen. Empfänger können Kopien behalten.
- Jede Quelle zählt einmal. Ein neuer Stand muss mit den alten Summen vereinbar sein. Veraltete oder ungültige Daten ersetzen keinen gültigen Stand. Bei widersprüchlichen parallelen Ständen wird die Quelle aus der gemeinsamen Ansicht ausgeschlossen. Technische Prüfungen können erfundene, aber plausible Funde nicht erkennen. Nur vertrauenswürdige Exporte einlesen.
- Aktuelle Datenperiode ist 20261211. Es gibt keine automatische Erkennung neuer Beutetabellen und keine aus alten Prozentangaben importierten Öffnungen. Die lokale Historie wächst ohne feste Zeilenbegrenzung. Die Austauschformate sind begrenzt. Ein zu großer Stand bleibt lokal erhalten und wird im Selbsttest gemeldet.
- In der Gilde werden nur aktive Teilnehmer erreicht. Es gibt keinen Vollzugriff auf einen Realm und keine zentrale Serverdatenbank. Die Gilde sendet keine Fremdstände weiter. Für mehrere Gilden die freiwilligen Einzelcodes sammeln.
- Unvollständige oder gemischte Beutequellen können eine Öffnung auslassen. Beim Test Kisten einzeln vollständig plündern. Eine Kiste möglichst nicht unmittelbar nach Abbruch zur Bank verschieben, aufteilen oder vernichten. Ein Bestandsschwund während einer offenen Zuordnung kann dadurch missverständlich sein.

## Technische Schnittstelle

`OmniBoxRealSupplyCrate.GetStats(scope, crateID)` gibt eine neu berechnete Kopie zurück. Die Werte 1 bis 5 entsprechen der obigen Reihenfolge. Die zweite Angabe ist optional und akzeptiert 272151 oder 293714. `n` zählt Öffnungen, `sources` beitragende Datenbestände, `qty` alle Stücke. Unter `items[itemID]` stehen `h`, `q`, `lo`, `hi` und optional `price` in Kupfer. `Check()` und `Diagnostics()` sind lesende Hilfen für Bridge.

Der Anbieter `RealSupplyCrate.Stats` verwendet Schema 1 und eine flache Zahlenkarte. A und B sind Kistenzähler, E ist die Periode und S mit 24 Hexzeichen ist die Quelle. Je ID stehen Item-ID, Treffer, Menge und Minimum im Schlüssel, das Maximum im Wert. OR1 verwendet die sortierte Zahlenkarte und eine Prüfsumme gegen Übertragungsfehler. Sie belegt keine Echtheit. Der Gildenkanal `OBRSC1` sendet höchstens 67 Teilstücke je Stand und wartet mindestens 60 Sekunden zwischen vollständigen Ständen. Eine aktive Abfrage ist höchstens alle drei Minuten möglich. Unvollständige Teilstücke werden nach 50 Sekunden verworfen. Lokale Grenzen sind 1.500 Gildenquellen, 3.000 Direktimporte, 512 Felder und rund 12 kB je Stand. Die separate Auswertung nimmt bis zu 10.000 Quellen auf.

## Entwicklung

Lua 5.1 aus dem Add-on-Ordner ausführen. Für den Integrationstest kann der Pfad zur bereitgestellten AccountLink-Version als erstes Argument angegeben werden.

```sh
lua5.1 Tests/Run.lua
lua5.1 Tests/Run.lua ../OmniBox_AccountLink
```

Der zweite Lauf lädt Core, Wire und Domains der angegebenen Kopie in getrennten Testumgebungen. WoW lädt die Tests und Tools nicht. Es sind keine Fremd-Add-ons im ZIP enthalten.
