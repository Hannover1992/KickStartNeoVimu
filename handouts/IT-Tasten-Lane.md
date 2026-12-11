# Handout: Test- und Docker-Tasten in Neovim (DCSRE-Lanes)

Stand 2026-12-03 · Quelle: `KickStartNeoVim/lua/shared/keybindings/{tests,docker,backend}.lua`
Für die Planer-Sitzung einer Lane. **Du drückst keine Tasten.** Du sagst dem Owner, welche
Taste jetzt sicher ist und welche gerade etwas kaputt macht. `<leader>` = Leertaste.

## 1. Grundregeln (warum es Konflikte gibt)

1. **`riAr` läuft mit `--no-build`.** Die Tests nutzen die DLLs in
   `<Lane>\Sources\Backend\VDEK.DCSP.IntegrationTests\bin\Debug\net8.0`. Code **bearbeiten** ist
   während des Laufs ok. **Bauen in derselben Lane ist es nicht**: gesperrte DLLs, Build-Fehler
   (MSB3027) oder ein Lauf mit gemischten Ständen.
2. **Gemeinsame Dateien für ALLE Lanes** (in `%TEMP%` = `C:\Users\ADMINI~1\AppData\Local\Temp\1`):
   `it-latest.trx` (Ergebnis), `it-db.trx`, `it-live.log` (Monitor), `it-vor-retry.trx` (Sicherung),
   `run-it-all.ps1`, `run-it.ps1`, `run-it-retry.ps1`. Zwei IT-Läufe gleichzeitig (auch aus
   verschiedenen Lanes) überschreiben sich gegenseitig.
3. **Gemeinsames Docker-Abbild** `dic-mock-server:integration-test` (DIC-Simulator der IT-Tests).
   Es wird **nur gebaut, wenn es fehlt**, und zwar aus der Lane, die den Lauf startet
   (`ContainerIntegrationTestBase.EnsureDicImageBuilt`). Stand heute: am 03.12. um 09:14 aus LaneB gebaut
   (Commit `6e80522b0`). Alle anderen Lanes testen bis zum nächsten Löschen gegen diesen Simulator.
4. **Stack `dcsp`** (`rDa`) und IT-Tests sind getrennt (eigene Container, eigene Ports). Beides
   gleichzeitig geht, kostet aber RAM. Ein Stack-Neustart baut `dic-mock-server:integration-test` NICHT neu.
5. **Das Neovim, in dem `riAr` gestartet wurde, nicht schließen.** Terminal 44 mit dem Lauf hängt daran.
6. **`xunit.runner.json` ist eingecheckt** (`maxParallelThreads: 8`). `riE`, `sDti`, `rT3`/`rT4` und `xT`
   schreiben sie um und setzen sie danach auf **1** zurück. Danach ist die Lane „dirty“: vor einem Commit
   `git checkout -- Sources/Backend/VDEK.DCSP.IntegrationTests/xunit.runner.json`.
   `riAr` mit Zähler fasst die Datei **nicht** an.

## 2. Integrationstests (Kern)

| Taste | Was | Baut? | Schreibt | Hinweis |
|---|---|---|---|---|
| `riAr` | Alle IT: Phase 1 Mock, Phase 2 DB, im Hintergrund (Terminal 44) | nein (`--no-build`) | `it-live.log`, `it-latest.trx`, `it-db.trx` | **`12<leader>riAr`** = 12 Threads für beide Phasen; ohne Zahl gilt die json (8) |
| `riAm` | Monitor-Fenster, alle 5 s | – | – | `<CR>` springt zum Fehlschlag, `Q` Quickfix, `t` Terminal, `q` zu. Mitten im Lauf ist `Q` der einzige Weg zu den DB-Fehlschlägen |
| `riAt` | Test-Terminal 44 auf/zu | – | – | |
| `riE` | Picker: nur Fehlschläge aus `it-latest.trx`; `Tab` wählt, `Enter` startet neu | **ja, baut!** | `it-latest.trx` (überschreibt), json-Threads | Testet den **aktuellen** Code der Lane, also nicht den Stand des Hauptlaufs |
| `riR` | Fehlschläge aus `it-latest.trx` bis zu N Runden neu, nur die noch roten (Terminal 45) | nein (`--no-build`) | sichert `it-vor-retry.trx`, dann `it-latest.trx` je Runde | **Richtiges Werkzeug für „ist das nur Flackern?“** Ende: „ALLE GRUEN – flaky“ oder „WIRKLICH KAPUTT“ |
| `rif` / `riF` | Picker über alle Tests / Testdateien | ja | `it-latest.trx`, json | |
| `riD` | löscht nur `dic-mock-server:integration-test` | – | Docker | Nächster Lauf baut den Simulator aus **seiner** Lane neu (betrifft alle Lanes) |
| `riC` | **Docker-NUKE**: Container, Volumes, Abbilder, Cache | – | Docker | Tötet laufende Tests **aller Lanes** und den Stack. Nur, wenn nichts läuft |
| `xT` | Test unter dem Cursor im Debugger | ja | json → 1 | |
| `sDti` / `sDtI` | IT der geänderten Testdateien des Branches (`I` = mit Uncommittetem) | ja | `it-latest.trx`, json | |

Stufen (TRX `rt-latest.trx`, **getrennt** von `it-latest.trx`): `rT1` BE-Unit · `rT2` FE-Jest · `rT3` IT-Mock ·
`rT4` IT-DB · `rT5` E2E · `rTA` alle · `rTF`/`rTR`/`rTS` = Picker/Retry/Suche **nur für rT\***, nicht für `riAr`.

## 3. Bauen / Docker

| Taste | Was | Konflikt mit laufendem `riAr` derselben Lane |
|---|---|---|
| `rbb` | Backend clean + build | **JA**, nicht während des Laufs |
| `rbpb` / `rbpr` | Projekt-Picker build/run | **JA** bei Build |
| `rbw` / `rbs` | WebHost / Setup-Migrationen | baut implizit, besser warten |
| `rDa` | Stack `dcsp` hoch (Profil all) | nein (anderer Stack), RAM |
| `rDi` / `rDp` / `rDP` | Stack dev-backend / Profil-Picker / mit voller Ausgabe | nein |
| `rDI` | Stack runter (`-v`) | nein für IT; Stack-Daten weg |
| `rDs` | einzelner Stack-Service | nein |
| `rDc` | alte `testdatabase_*`-Abbilder löschen (fragt nach) | **JA**, nur wenn in keiner Lane ein IT-Lauf ist |
| `rDt` | lazydocker (`x` = Menü, `d` = löschen) | nur ansehen = ok |

## 4. Gefahrlos während eines laufenden `riAr`

Code bearbeiten und speichern, LSP, `sDo`/`sDO`/`hO`/`hC`/`sDH`/`sDf` (Review, Hunks), `gO`, `hb`,
lesende git-Befehle, `riAm`, `rT2` (Jest), `rDa`/`rDi` (Stack).
Eher nicht: `rT1`, `rT3`, `rT4` (gleiche bin-Ordner und viel Docker-Last).
Nicht: alles, was baut, `riE`, `riR`, ein zweites `riAr` (auch aus anderen Lanes), `riD`, `riC`, `rDc`,
`git checkout`/`switch`/`pull` mit anschließendem Bauen.

## 5. Ablauf „Lauf zu Ende, dann Flackern prüfen, parallel am Problem arbeiten“

1. Lauf läuft. In der Lane Code bearbeiten ist ok, aber **nicht bauen**.
   Zwischenstand der Fehlschläge: `riAm`, dann `Q`.
2. Warten auf die Meldung **„riA fertig | PASSED/FAILED“**. Erst dann ist `it-latest.trx` komplett (Mock + DB).
3. **Immer noch nicht bauen** → `<leader>riR` → Runden `3`. Es nutzt dieselben DLLs wie der Hauptlauf,
   also einen fairen Vergleich. Das volle Ergebnis bleibt in `it-vor-retry.trx`.
   - „ALLE GRUEN – Tests waren flaky“: Flackern.
   - „WIRKLICH KAPUTT“: echte Fehler, Liste mit Meldung.
4. Erst danach bauen (`rbb`) und mit dem neuen Code weiterarbeiten. Einzelne Tests gegen den neuen Code: `riE`.

## 6. Bekannte Grenzen

- `riE`/`rif`/`sDti` setzen die Threads über die json (Lane wird dirty, Reset auf 1 statt 8).
- `it-*.trx`/`it-live.log` gibt es nicht je Lane getrennt. Parallele IT-Läufe in zwei Lanes zerstören die Auswertung.
- `riR` bricht ab, wenn eine Runde genauso viele Fehlschläge hat wie die vorige („wirklich kaputt“).
  Ein Test, der nur selten flackert, kann also durchrutschen.
