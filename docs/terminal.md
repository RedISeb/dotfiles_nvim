# Terminal

Terminals laufen über [Snacks Terminal](https://github.com/folke/snacks.nvim/blob/main/docs/terminal.md).

| Taste | Funktion |
|---|---|
| `<leader>ft` | Terminal unten, im Projekt-Root (LazyVim-Standard) |
| `<leader>fT` | Terminal unten, im cwd von nvim (LazyVim-Standard) |
| `<C-/>` | Terminal im Projekt-Root fokussieren bzw. ausblenden (LazyVim-Standard, auf deutschem Layout Ctrl + Shift + 7) |
| `<leader>fo` | Terminal im Floating Window ein-/ausblenden (eigenes Mapping, `lua/config/keymaps.lua`) |
| `<C-t>` | wie `<leader>fo`, funktioniert aber auch direkt im Terminal-Modus |

Im Terminal wechselt zweimal `<Esc>` in den Normal Mode. Dort blendet `q` das Terminal aus, der Prozess läuft weiter.

## Floating Terminal

`<leader>fo` öffnet beim ersten Aufruf ein Terminal im Projekt-Root als Floating Window. Danach blendet dieselbe Taste genau dieses Terminal aus und wieder ein, auch wenn man gerade im Terminal selbst ist (vorher zweimal `<Esc>`). Schneller geht es mit `<C-t>`: Das blendet das Terminal direkt aus dem Terminal-Modus aus, ohne vorher in den Normal Mode zu wechseln. Beendet man die Shell (`exit`), öffnet der nächste Aufruf ein neues.

`<C-t>` wird von nvim abgefangen und kommt nicht mehr bei der Shell an. Nutzt man in der zsh die fzf-Integration (Ctrl + t = Dateisuche), muss das Mapping auf eine andere Taste. Im Normal Mode ersetzt es Vims `<C-t>` (zurück im Tag-Stack).

## Bekanntes Verhalten von `<leader>ft`

Snacks erkennt ein Terminal an `cmd`, `cwd`, `env` und count. `<leader>ft` setzt `cwd = LazyVim.root()`, und das wird für den aktuellen Buffer berechnet: In einer Datei ist es das LSP- bzw. `.git`-Root, in einem Terminal-Buffer der cwd von nvim. Weichen beide voneinander ab (nvim im übergeordneten Ordner gestartet, Monorepo, Cargo-Workspace), öffnet `<leader>ft` aus dem Terminal heraus ein zweites Terminal statt das erste zu schließen. Weil Split-Terminals gestapelt werden, erscheint es als vertikaler Split daneben. Das erste schließt man dann mit `<Esc><Esc>` und `q` oder mit `<C-w>c`.

`<leader>fo` hat dieses Problem nicht, weil es sich das Terminal direkt merkt.
