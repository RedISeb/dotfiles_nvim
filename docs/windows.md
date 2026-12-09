# Fenster, Splits und Tabs

Fensterverwaltung ist in Vim/Neovim eingebaut. LazyVim legt ein paar zusätzliche Tasten darüber, eine eigene Konfiguration gibt es in diesem Repo nicht.

> Die Tastenbelegungen unten sind Neovim- bzw. LazyVim-Defaults (Quelle: [`lua/lazyvim/config/keymaps.lua`](https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua)). Alle Fenster-Befehle zeigt `<C-w>` (kurz warten, dann erscheint which-key), die vollständige Referenz steht unter `:h windows`.

## Begriffe

| Begriff | Bedeutung |
|---|---|
| **Buffer** | eine geöffnete Datei im Speicher. Bleibt offen, auch wenn kein Fenster sie zeigt |
| **Window** (Fenster) | ein Ausschnitt auf dem Bildschirm, der einen Buffer zeigt. Ein **Split** ist einfach ein weiteres Fenster |
| **Tab** | eine Sammlung von Fenstern, also ein eigenes Layout. Nicht dasselbe wie die „Tabs“ oben in der Bufferline, die zeigen Buffer |

Daraus folgt: Mehrere Fenster können **denselben Buffer** zeigen, z. B. zwei Stellen derselben Datei. Änderungen sind sofort in beiden sichtbar. Schließt du ein Fenster, bleibt die Datei offen.

## Splits öffnen

| Taste / Befehl | Aktion |
|---|---|
| `<leader>-` oder `<C-w>s` | Aktuelles Fenster horizontal teilen (neues Fenster darunter) |
| `<leader>\|` oder `<C-w>v` | Aktuelles Fenster vertikal teilen (neues Fenster rechts) |
| `:sp <datei>` / `:vs <datei>` | Andere Datei in einem horizontalen / vertikalen Split öffnen |
| `<C-w>n` | Neues leeres Fenster |

Neue Fenster erscheinen in dieser Konfiguration immer **unten bzw. rechts** (`splitbelow`, `splitright`).

Aus einem Picker (z. B. `<leader><space>`, `<leader>ff`) heraus öffnet man eine Datei direkt in einem Split:

| Taste im Picker | Aktion |
|---|---|
| `<C-s>` | im horizontalen Split öffnen |
| `<C-v>` | im vertikalen Split öffnen |
| `<C-t>` | in neuem Tab öffnen (gilt nicht im Explorer, dort öffnet `<C-t>` ein Terminal) |

## Zwischen Fenstern wechseln

| Taste | Aktion |
|---|---|
| `<C-h>` / `<C-j>` / `<C-k>` / `<C-l>` | Zum Fenster links / unten / oben / rechts |
| `<C-w>w` | Zum nächsten Fenster (reihum) |
| `<C-w>p` | Zum zuletzt benutzten Fenster |

## Fenster schließen

| Taste / Befehl | Aktion |
|---|---|
| `<leader>wd`, `<C-w>c` oder `:close` | Aktuelles Fenster schließen. Ist es das letzte, passiert nichts |
| `<C-w>q` oder `:q` | Wie oben, beendet aber nvim, wenn es das letzte Fenster ist |
| `<C-w>o` oder `:only` | Alle **anderen** Fenster schließen |

Nicht verwechseln: `<leader>bd` schließt den **Buffer** (die Datei), nicht das Fenster.

## Größe ändern

| Taste / Befehl | Aktion |
|---|---|
| `<C-Up>` / `<C-Down>` | Höhe um 2 Zeilen vergrößern / verkleinern |
| `<C-Left>` / `<C-Right>` | Breite um 2 Spalten verkleinern / vergrößern |
| `<C-w>=` | Alle Fenster gleich groß machen |
| `<C-w>_` / `<C-w>\|` | Aktuelles Fenster maximal hoch / breit |
| `:resize 20` / `:vertical resize 80` | Feste Höhe / Breite setzen |
| `<leader>wm` (oder `<leader>uZ`) | **Zoom** ein/aus: Fenster vorübergehend bildschirmfüllend, die anderen bleiben erhalten |

Hinweis für macOS: `<C-Up>`/`<C-Down>`/`<C-Left>`/`<C-Right>` sind dort oft für Mission Control und Spaces belegt und kommen dann nicht in nvim an. Abhilfe: in den Systemeinstellungen unter Tastatur → Tastaturkurzbefehle → Mission Control abschalten, oder die `<C-w>`-Befehle bzw. Zoom verwenden.

## Fenster verschieben und tauschen

| Taste | Aktion |
|---|---|
| `<C-w>x` | Mit dem nächsten Fenster tauschen |
| `<C-w>r` | Fenster in der Reihe rotieren |
| `<C-w>H` / `<C-w>J` / `<C-w>K` / `<C-w>L` | Aktuelles Fenster ganz nach links / unten / oben / rechts schieben (macht z. B. aus einem horizontalen einen vertikalen Split) |
| `<C-w>T` | Aktuelles Fenster in einen eigenen Tab verschieben |

## `<leader>w`: Fenster-Gruppe

`<leader>w` ist in LazyVim ein Alias für `<C-w>`. Alle `<C-w>`-Befehle gehen also auch mit `<leader>w` davor, z. B. `<leader>wv` (vertikal teilen), `<leader>wo` (nur dieses Fenster) oder `<leader>w=` (gleich groß).

**Hydra-Modus:** `<C-w><Space>` öffnet das which-key-Menü für Fenster und lässt es offen. Man kann dann mehrere Fenster-Befehle hintereinander drücken, z. B. mehrmals `+` zum Vergrößern, ohne jedes Mal `<C-w>` zu tippen. `<Esc>` beendet den Modus.

## Tabs

Tabs sind eigene Fenster-Layouts, z. B. ein Tab zum Programmieren und einer für den Debugger oder einen Diff.

| Taste | Aktion |
|---|---|
| `<leader><tab><tab>` | Neuer Tab |
| `<leader><tab>]` / `<leader><tab>[` | Nächster / vorheriger Tab |
| `<leader><tab>f` / `<leader><tab>l` | Erster / letzter Tab |
| `<leader><tab>d` | Tab schließen |
| `<leader><tab>o` | Alle anderen Tabs schließen |
| `gt` / `gT` | Nächster / vorheriger Tab (Vim-Standard) |

## Typische Abläufe

- **Zwei Stellen derselben Datei gleichzeitig sehen:** `<leader>|`, im neuen Fenster an die andere Stelle springen. Fertig: `<leader>wd`.
- **Zwei Dateien nebeneinander:** `<leader>|`, dann mit `<leader><space>` die zweite Datei öffnen. Oder im Picker direkt `<C-v>`.
- **Kurz ein Fenster groß machen:** `<leader>wm`, danach wieder `<leader>wm`.
- **Durcheinander aufräumen:** `<C-w>o` (nur das aktuelle Fenster behalten) oder `<C-w>=` (alle gleich groß).
