# Erster Live-Test mit Bridge

## 1 · Einen einzelnen Client prüfen

1. Im Add-on-Menü **OmniBox RealSupplyCrate** einschalten. Der erste Test funktioniert ohne AccountLink und Auctionator. In einer ruhigen Umgebung mit freien Taschenplätzen beginnen.
2. `/orsc test` sollte **OK** melden. Das prüft nur den gespeicherten Stand und die lokale Berechnung. Mit `/orsc` die bisherige Kistenzahl notieren. Mit `/orsc trace on` das flüchtige Ereignisprotokoll einschalten.
3. Genau eine Kiste öffnen. Alle Gegenstände entnehmen. Nach dem Schließen zwei bis drei Sekunden warten. Unter **Öffnungen** die letzte Zeile anklicken. ID, Gegenstände und Stückzahlen mit der Beute vergleichen.
4. Der Zähler muss genau um eins steigen. Unter **Statistik** die beiden Kisten-IDs einzeln wählen. Nur eine der beiden Reihen darf sich verändert haben. Bei mehrfach vorhandenem Material steigt dessen Trefferzahl genau um eins.
5. Mit `/orsc bridge` den Bericht öffnen. Strg+C kopiert die technischen Werte. Mit `/orsc trace off` das Ereignisprotokoll löschen. Anschließend `/reload` ausführen. Account und Charakter behalten ihre Werte. Sitzung startet wieder bei null.

**Bei fehlender oder doppelter Zählung** zunächst die Diagnose kopieren. Dazu die verwendete Kisten-ID, automatisches oder manuelles Plündern, die Zahl geöffneter Kisten und den beobachteten Unterschied nennen. Persönliche Speicherdateien und OR1-Codes sind dafür nicht erforderlich.

| Feld im Bericht | Bedeutung |
| --- | --- |
| 272151, 293714 | Lokale bestätigte Kisten je ID |
| 3469, cap | Aktueller Währungsstand und gemeldete Obergrenze, sofern verfügbar |
| bag, partial | Zahl der Kisten im Gepäck und vorgemerkte Vorgänge |
| sourceGUID, sourceBag | Zuordnung über Item-GUID oder Benutzung einer Kiste |
| unresolved, mixed | Fehlender Item-Link oder uneindeutige Beutequellen |
| skipped, unconfirmed | Nicht zuordenbare Vorgänge oder ausstehende Bestätigung nach Ablauf der Wartezeit |
| recorded | In der Sitzung aufgenommene Vorgänge |
| packetsOut, packetsIn, expired | Teilstücke im Gildenkanal und abgelaufene unvollständige Übertragungen |
| community, sources, conflicts | Eingerechnete Kisten, beteiligte Quellen und ausgeschlossene Konflikte |
| trace | Höchstens 32 zeitlich relative Ereignisse, nur für die laufende Sitzung |

Ein Zähler ohne Ereignisse kann fehlen. Ein zunächst fehlender Item-Link kann beim nächsten Ereignis aufgelöst werden. Ein abgebrochener Versuch ist keine zusätzliche Öffnung.

## 2 · Abbruch und automatisches Plündern

Bei deaktiviertem automatischem Plündern eine Kiste öffnen, ohne Entnahme schließen und mindestens drei Sekunden warten. Solange die Kiste noch vorhanden ist, soll der Zähler unverändert bleiben. Dieselbe Kiste wieder öffnen und vollständig plündern. Sie zählt genau einmal. Anschließend nach Möglichkeit eine weitere Kiste automatisch plündern. Auch in diesem Fall wird nur eine Öffnung erwartet. Bereits vor der Installation teilweise geplünderte Kisten lassen sich nur mit ihrem verbliebenen Inhalt erfassen.

## 3 · Zwei Teilnehmer

- AccountLink auf beiden Seiten wie gewohnt verbinden. Mit `/oal status` die Verbindung prüfen und beidseitig `/orsc link on` setzen. Bei Bedarf einmal `/oal sync` verwenden. Beide Seiten sollten unter **AccountLink** die Summe ihrer Kisten sehen. Neu einloggen oder neu laden ersetzt keinen erforderlichen Erstkontakt.
- Alternativ auf beiden Seiten in derselben Gilde `/orsc guild on` setzen. Einmal `/orsc sync` aufrufen und bis zu zwei Minuten außerhalb des Kampfes warten. Die Ansicht **Community** kontrollieren. Auf einem Client eine weitere Kiste plündern. Nach dem nächsten vollständigen Datenaustausch erhöht sich der gemeinsame Nenner um eins.
- Zur Prüfung der Doppelerkennung auf Client A `/orsc export` kopieren. Auf B unter `/orsc import` einfügen. Ist A bereits mit dem gleichen Stand über einen aktiven Weg vorhanden, bleibt die Community-Gesamtzahl unverändert. Ein manuell importierter Stand bleibt unabhängig von der Link-Freigabe erhalten.

## 4 · Lesende Lua-Aufrufe

```lua
OmniBoxRealSupplyCrate.Check()
OmniBoxRealSupplyCrate.Diagnostics()
OmniBoxRealSupplyCrate.GetStats(1)
OmniBoxRealSupplyCrate.GetStats(5, 293714)
```

Zum Beispiel zeigt `/dump OmniBoxRealSupplyCrate.GetStats(1).n` den lokalen Nenner. Bridge kann diese Funktionen auslesen, wenn die vorhandene Umgebung entsprechende Lua-Aufrufe unterstützt. Das Add-on enthält keine externe Fernsteuerung und öffnet keine Verbindung zu einem Webdienst.
