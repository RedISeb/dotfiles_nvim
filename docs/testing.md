# Tests ausführen und debuggen (neotest)

Setup:
- [`lua/config/lazy.lua`](../lua/config/lazy.lua): LazyVim-Extra `test.core` (Grundkonfiguration, Standard-Tasten `<leader>t…`)
- [`lua/plugins/neotest.lua`](../lua/plugins/neotest.lua): eigene Ergänzungen. Dazu gehören die ▶-Buttons im Gutter, das Klick-Menü, zusätzliche Tasten und das Laden beim Öffnen von Python- und Rust-Dateien

Plugins:
- [`nvim-neotest/neotest`](https://github.com/nvim-neotest/neotest): Test-Framework. Findet Tests, führt sie aus und zeigt Ergebnisse, Output und Fehler an
- [`nvim-neotest/neotest-python`](https://github.com/nvim-neotest/neotest-python): Adapter für `pytest` und `unittest` (kommt über das Extra `lang.python`)
- [`mrcjkb/rustaceanvim`](https://github.com/mrcjkb/rustaceanvim): bringt den Adapter `rustaceanvim.neotest` für `cargo test` bzw. `cargo nextest` mit (kommt über das Extra `lang.rust`)
- Debuggen läuft über `nvim-dap`, siehe [debugger.md](debugger.md)

> Die meisten Tasten unten sind LazyVim-Defaults. Die mit **(eigene)** markierten stehen in `lua/plugins/neotest.lua`. Die tatsächlich aktiven Belegungen zeigt `<leader>t` (kurz warten, dann erscheint which-key) oder `:map <leader>t`.

## Quick Start

1. Beim nächsten Start von nvim werden die Plugins automatisch installiert (falls nötig `:Lazy sync`).
2. Eine Testdatei öffnen, z. B. `tests/test_foo.py` oder eine Rust-Datei mit `#[test]`.
3. Neben jeder Testfunktion erscheint im Gutter ein grünes ▶ (Nerd-Font-Icon `nf-fa-play`), neben Testklassen bzw. `mod tests` ein ⏩ (`nf-fa-forward`).
4. Auf das Symbol klicken (oder Cursor in die Zeile setzen und `<leader>tm` drücken). Es erscheint ein Menü:

   | Eintrag | Wirkung |
   |---|---|
   | Run | Test bzw. Klasse/Modul in dieser Zeile ausführen |
   | Debug | dasselbe im Debugger (Breakpoints mit `<leader>db` setzen) |
   | Run file / Debug file | alle Tests der Datei |
   | Run last / Debug last | letzten Testlauf wiederholen |
   | Show output | Output des Tests in einem Popup |
   | Toggle watch (file) | Datei beobachten und Tests bei jeder Änderung neu ausführen |

5. Nach dem Lauf wird das Symbol zum Ergebnis: Häkchen = bestanden, Kreuz = fehlgeschlagen, durchgestrichen = übersprungen, Kreis = läuft. Fehlermeldungen erscheinen als Diagnostics direkt an der fehlerhaften Zeile.

Ein Klick auf das Ergebnis-Symbol öffnet ebenfalls das Menü. So lässt sich ein fehlgeschlagener Test direkt im Debugger neu starten.

## Tastenbelegungen

### Ausführen

| Taste | Aktion |
|---|---|
| Klick auf ▶ im Gutter | Menü Run/Debug für diesen Test **(eigene)** |
| `<leader>tm` | Dasselbe Menü für den Test unter dem Cursor **(eigene)** |
| `<leader>tr` | Nächstgelegenen Test ausführen (Test, in dem der Cursor steht) |
| `<leader>tt` | Alle Tests der aktuellen Datei ausführen |
| `<leader>tT` | Alle Tests im Projekt (aktuelles Arbeitsverzeichnis) ausführen |
| `<leader>tl` | Letzten Testlauf wiederholen |
| `<leader>tS` | Laufende Tests stoppen |
| `<leader>ta` | An laufenden Test anhängen (interaktiver Output, z. B. für `input()` oder `breakpoint()`) |
| `<leader>tw` | Watch-Modus für die aktuelle Datei an/aus |

### Debuggen

| Taste | Aktion |
|---|---|
| `<leader>td` | Nächstgelegenen Test im Debugger starten |
| `<leader>tD` | Alle Tests der aktuellen Datei im Debugger starten **(eigene)** |
| `<leader>tL` | Letzten Testlauf im Debugger wiederholen **(eigene)** |

Während der Debug-Session gelten die normalen Debugger-Tasten (`<leader>dc`, `<leader>dO`, …), siehe [debugger.md](debugger.md).

### Ergebnisse ansehen

| Taste | Aktion |
|---|---|
| `<leader>ts` | Summary-Fenster an/aus (Baum aller Tests mit Status) |
| `<leader>to` | Output des Tests unter dem Cursor in einem Popup |
| `<leader>tO` | Output-Panel an/aus (gesamter Output aller Läufe) |
| `]T` / `[T` | Zum nächsten / vorherigen fehlgeschlagenen Test springen **(eigene)** |

Bei Fehlschlägen öffnet LazyVim die Quickfix-Liste in Trouble. Sie schließt sich automatisch, sobald alle Tests grün sind.

> `]t` / `[t` sind in LazyVim bereits für TODO-Kommentare belegt, deshalb springen nur die großen Varianten zu fehlgeschlagenen Tests.

### Im Summary-Fenster (`<leader>ts`)

| Taste | Aktion |
|---|---|
| `r` | Test/Gruppe unter dem Cursor ausführen |
| `d` | Test/Gruppe unter dem Cursor debuggen |
| `o` | Output anzeigen |
| `O` | Kurzen Output anzeigen |
| `i` | Zur Position im Code springen |
| `a` | An laufenden Test anhängen |
| `u` | Laufenden Test stoppen |
| `m` | Test markieren, `R` führt alle markierten aus, `D` debuggt sie, `M` hebt alle Markierungen auf |
| `t` / `T` | Nur diesen Teilbaum anzeigen / wieder alles anzeigen |
| `<CR>` | Aufklappen/zuklappen, `e` klappt alles auf |
| `w` | Watch an/aus |
| `J` / `K` | Zum nächsten / vorherigen fehlgeschlagenen Test |
| `?` | Hilfe mit allen Tasten |

Alle Tasten des Summary-Fensters stehen unter `:h neotest.Config.summary`.

## Python

Adapter: `neotest-python`. Unterstützt `pytest` (Standard, falls installiert) und `unittest`.

Voraussetzungen:
- `pytest` muss im Python-Environment des Projekts installiert sein (z. B. `uv add --dev pytest`).
- Zum Debuggen wird `debugpy` aus Mason genutzt (über `nvim-dap-python`). Im Projekt muss es nicht installiert sein.

Welches Python benutzt wird, bestimmt eine eigene Suche in `lua/plugins/neotest.lua`. Sie ersetzt die eingebaute Suche des Adapters, weil die teils Pfade liefert, die es nicht gibt (Fehler `ENOENT` beim Start eines Tests, keine ▶-Buttons). Reihenfolge, jeweils nur wenn `bin/python` tatsächlich existiert:
1. ein aktiviertes Environment (`$VIRTUAL_ENV`)
2. `.venv`, `venv`, `env` oder `.env` im Projekt-Root (Ordner mit `pyproject.toml`, `setup.py`, `pytest.ini` …) oder im Arbeitsverzeichnis
3. bei einem uv-Projekt (`uv.lock`) ohne venv: `uv run` legt das `.venv` an und liefert den Interpreter
4. sonst `python3` bzw. `python` aus dem `PATH`

Das Ergebnis wird pro Projekt-Root gemerkt. Wer danach ein venv anlegt, muss nvim neu starten.

Als Testdateien gelten `test_*.py` und `*_test.py`. Erkannt werden Funktionen `test_*`, Klassen `Test*` und deren Methoden, auch parametrisierte Tests (`@pytest.mark.parametrize`). Diese erscheinen im Summary nach dem ersten Lauf als einzelne Einträge.

Der Adapter lässt sich in `lua/plugins/neotest.lua` anpassen, z. B. fest auf pytest mit eigenen Argumenten:

```lua
{
  "nvim-neotest/neotest",
  opts = {
    adapters = {
      ["neotest-python"] = {
        runner = "pytest",
        args = { "-vv", "--no-header" },
        python = ".venv/bin/python",
        dap = { justMyCode = false },
      },
    },
  },
}
```

## Rust

Adapter: `rustaceanvim.neotest` (Teil von rustaceanvim). Tests werden über rust-analyzer gefunden. Neotest erkennt also alles, was auch rust-analyzer als Test sieht: `#[test]`, `#[tokio::test]`, Tests in `mod tests` und in `tests/`.

- Ausgeführt wird mit `cargo nextest`, falls installiert (`cargo install cargo-nextest`), sonst mit `cargo test`.
- Debuggen läuft über `codelldb` (Mason). rustaceanvim baut dazu das Test-Binary und startet es im Debugger.
- Die ▶-Buttons erscheinen erst, wenn rust-analyzer fertig geladen hat. In großen Projekten kann das beim ersten Öffnen einige Sekunden dauern. Neotest selbst lädt meist früher und bekäme dann eine leere Testliste. `lua/plugins/neotest.lua` liest deshalb alle offenen Rust-Dateien neu ein, sobald rust-analyzer sich verbindet oder mit dem Laden fertig ist. Notfalls hilft Speichern (`:w`), das löst ebenfalls ein Neueinlesen aus.
- Debuggen klappt am zuverlässigsten für einzelne Tests (Klick → Debug, `<leader>td`). Für ganze Dateien bzw. Module ist es nur möglich, wenn rust-analyzer dafür ein Runnable liefert.
- Alternativ zu neotest gibt es weiterhin die rustaceanvim-Befehle `:RustLsp testables` und `:RustLsp debuggables` (`<leader>dr`).

> Den separaten Adapter `neotest-rust` **nicht** zusätzlich installieren. Er kollidiert mit `rustaceanvim.neotest`.

## Funktionsweise und Hinweise

- **Laden:** neotest lädt beim Öffnen der ersten Python- oder Rust-Datei. Dabei durchsucht es das aktuelle Arbeitsverzeichnis nach Testdateien, deshalb nvim am besten aus dem Projekt-Root starten. Aus dem Home-Verzeichnis gestartet, kann die Suche spürbar dauern.
- **Gutter-Symbole:** Die Symbole sind normale Signs des neotest-Status-Consumers (Sign-Gruppe `neotest-status`). Die Icons stehen unter `opts.icons.test` und `opts.icons.namespace`, die Farbe kommt aus den Highlight-Gruppen `NeotestTest` und `NeotestNamespace` (grün, abgeleitet von `DiagnosticOk`). Dafür wird ein Nerd Font benötigt.
- **Mausklick:** `<LeftMouse>` ist in Normal- und Insert-Modus so gemappt, dass ein Klick in den Gutter einer Zeile mit Test-Symbol nach dem normalen Klick das Menü öffnet. Alle anderen Klicks verhalten sich wie gewohnt. Voraussetzung ist `mouse` aktiviert (LazyVim-Default `mouse=a`). Im Terminal muss die Maus an nvim durchgereicht werden (Standard in iTerm2, WezTerm, Kitty, Ghostty).
- **Virtual Text:** LazyVim zeigt den Status standardmäßig zusätzlich am Zeilenende an. Das ist hier abgeschaltet (`status.virtual_text = false`), sodass nur der Gutter genutzt wird wie bei JetBrains.

## Fehlersuche

- `:checkhealth neotest`
- Logs: `:lua vim.cmd.edit(vim.fn.stdpath("log") .. "/neotest.log")`. Mehr Details liefert `log_level = vim.log.levels.DEBUG` in den neotest-opts.
- Keine ▶-Buttons in Python: Heißt die Datei `test_*.py` bzw. `*_test.py`? Ist `pytest` im erkannten Environment installiert? Ohne pytest fällt der Adapter auf `unittest` zurück und findet pytest-Stil-Tests (Funktionen ohne Klasse) nicht
- Welches Python benutzt wird, steht in `neotest.log` (Befehlszeile des Laufs)
- Keine ▶-Buttons in Rust: Läuft rust-analyzer (`:LspInfo`)? Ist die Datei Teil eines Cargo-Workspaces?
- Debugger startet nicht: `:Mason` öffnen und prüfen, ob `debugpy` bzw. `codelldb` installiert sind.
