# Diff-Viewer (diffbandit.nvim)

Setup: [`lua/plugins/diffbandit.lua`](../lua/plugins/diffbandit.lua)

Plugin: [`CoreyKaylor/diffbandit.nvim`](https://github.com/CoreyKaylor/diffbandit.nvim). Die vollständige Referenz steht in der README des Plugins.

DiffBandit zeigt Diffs im Stil von IntelliJ. Links steht die Quelle, rechts das Ziel, und beide behalten ihre eigene Form und ihre eigenen Zeilennummern. Eine Verbindungsspalte („Connector-Gutter“) in der Mitte zeigt, welche Stellen hinzugefügt, gelöscht oder geändert wurden. Die rechte Seite ist ein normaler, editierbarer Buffer mit LSP, Completion, Undo und `:w`.

Weitere Funktionen:
- Git-Review
- Hunk-Staging
- Commit-Panel
- 3-Wege-Merge-Resolver
- Ordnervergleich
- Hex-Ansicht für Binärdateien

## Voraussetzungen

- Neovim ≥ 0.10
- Git für alle Git-Funktionen (`:DiffBanditGit…`, Hunk-Aktionen, Commit-Panel)
- Nerd Fonts sind optional, die Standard-Symbole sind reines Unicode.
- **Glatte Bezier-Verbindungen** gibt es nur mit Neovim ≥ 0.12, `termguicolors` und einem Terminal mit Kitty-Graphics-Protokoll (Ghostty, Kitty, …). Die Erkennung läuft automatisch. In allen anderen Terminals (iTerm2, Terminal.app, Zellij) werden dieselben Verbindungen mit Unicode-Zeichen gezeichnet.
- Den Grund, warum keine Bezier-Verbindungen erscheinen, zeigt `:lua print(require("diffbandit.kitty.detect").status())`.

## Quick Start

1. Beim nächsten Start von nvim wird das Plugin automatisch installiert (falls nötig `:Lazy sync`).
2. In einem Git-Repo mit Änderungen `<leader>Gg` drücken. Es öffnet sich der Diff der ersten geänderten Datei.
3. Mit `]c` / `[c` durch die Hunks springen, mit `]f` / `[f` durch die Dateien.
4. In jedem DiffBandit-Fenster zeigt `g?` die aktiven Tasten.
5. `q` schließt die Ansicht.

## Eigene Tastenbelegungen (dieses Repo)

Gruppe `<leader>G` (in which-key als „diffbandit“):

| Taste | Befehl | Aktion |
|---|---|---|
| `<leader>Gg` | `:DiffBanditGit` | Alle Git-Änderungen (staged + unstaged + untracked) |
| `<leader>Gc` | `:DiffBanditGitCurrent` | Aktuelle Datei als Git-Diff |
| `<leader>Gs` | `:DiffBanditGit --staged` | Nur gestagte Änderungen |
| `<leader>Gp` | `:DiffBanditCommitPanel` | Commit-Panel ein/aus |
| `<leader>Gm` | `:DiffBanditGitMenu` | Menü mit Git-Aktionen |
| `<leader>Gl` | `:DiffBanditGitLog` | Commit-Log durchsuchen |
| `<leader>GM` | `:DiffBanditMerge %` | Merge-Konflikt der aktuellen Datei auflösen |
| `<leader>Gq` | `:DiffBanditClose` | DiffBandit-Ansicht im aktuellen Tab schließen |

> LazyVims eigene Git-Belegungen unter `<leader>g…` (lazygit, Blame, …) bleiben unverändert.

## Befehle

### Dateien, Buffer, Ordner

```vim
:DiffBandit pfad/links pfad/rechts             " zwei Dateien vergleichen
:DiffBanditBuffers 3 7                         " zwei geladene Buffer (Buffer-Nummern)
:DiffBanditFolderDiff ordner/links ordner/rechts  " Ordner rekursiv vergleichen
:DiffBanditClose                               " Ansicht schließen (wie q)
```

### Git-Diffs

```vim
:DiffBanditGit                   " alle Änderungen (Standard), inkl. untracked
:DiffBanditGit --staged          " nur gestagte Änderungen (Alias: --cached)
:DiffBanditGit --current         " nur die aktuelle Datei
:DiffBanditGit --base main       " gegen eine Basis-Revision
:DiffBanditGit --rev main..HEAD  " Revisionsbereich
:DiffBanditGit --rev main...HEAD " gegen die Merge-Base von main und HEAD
:DiffBanditGit --no-untracked    " ohne untracked Dateien
:DiffBanditGit -- -- pfad        " auf einen Pathspec beschränken
```

### Git-Review

```vim
:DiffBanditGitMenu                  " Auswahlmenü
:DiffBanditGitLog --all --max-count 50
:DiffBanditGitLog --all -- -- lua   " Historie für einen Pfad
:DiffBanditGitCommit HEAD           " Dateien eines Commits reviewen
:DiffBanditGitCompare main feature  " Branches vergleichen (über Merge-Base)
:DiffBanditGitCompare main feature --direct  " exakter Ref-zu-Ref-Vergleich
:DiffBanditGitCheckout feature      " Branch auschecken (mit Schutzabfrage)
```

Commit- und Branch-Reviews sind schreibgeschützt. Navigation mit `]f`/`[f` und `]c`/`[c` funktioniert, Staging, Discard, Apply und Commit sind dort deaktiviert. Wird ein Commit aus dem Log heraus geöffnet, springt man mit `]r` zum nächsten (älteren) und mit `[r` zum vorherigen (neueren) Commit.

## Tasten in der Diff-Ansicht

| Taste | Aktion |
|---|---|
| `]c` / `[c` | Nächster / vorheriger Hunk. An einer Dateigrenze kommt zuerst ein Hinweis, der zweite Druck wechselt die Datei |
| `]f` / `[f` | Nächste / vorherige geänderte Datei (Git-Queue) |
| `]r` / `[r` | Nächster (älterer) / vorheriger (neuerer) Commit (Review aus dem Log) |
| `[d` / `]d` | Beide Seiten an den Anfang / das Ende ausrichten |
| `]s` | Andere Seite auf die Cursor-Zeile ausrichten |
| `<Space>` | Aktiven Hunk stagen bzw. unstagen |
| `>>` | Linke Seite des Hunks nach rechts übernehmen |
| `<<` | Rechte Seite des Hunks nach links übernehmen |
| `u` | Letzte DiffBandit-Hunk-Aktion rückgängig machen |
| `C` | Commit-Panel öffnen / fokussieren |
| `gzp` | Commit-Panel ein-/ausblenden |
| `g?` | Tasten des aktuellen Fensters anzeigen |
| `q` | Diff-Session schließen |

Gestagte Hunks bekommen neben den Zeilennummern rechts ein Symbol: `▣` = staged, `□` = unstaged.

Scrollen ist standardmäßig gekoppelt. Scrollt man eine Seite, läuft die andere durch den Diff mit (auch horizontal).

## Commit-Panel

Öffnen mit `<leader>Gp` (`:DiffBanditCommitPanel`) oder `C` aus einem Git-Diff.

| Taste | Aktion |
|---|---|
| `j` / `k` | Durch die Dateien bewegen, die Vorschau folgt |
| `<CR>` | In den Diff der Datei wechseln |
| `]c` / `[c` | Hunks in der Vorschau |
| `<Space>` | Datei stagen / unstagen |
| `a` | Datei-Aktionen (stagen, unstagen, verwerfen, löschen, `.gitignore`-Muster) |
| `cc` | In das Commit-Message-Fenster wechseln |
| `<Space>` (im Message-Fenster) | Amend-Modus ein/aus |
| `:w` (im Message-Fenster) | Gestagte Änderungen committen |
| `R` | Aktualisieren |
| `gzp` | Panel ausblenden, Diff bleibt offen |
| `q` | Ganze Ansicht schließen |

Eine angefangene Commit-Message geht beim Schließen nicht verloren. Sie wird pro Repo gespeichert und beim nächsten Öffnen wiederhergestellt.

## Merge-Konflikte

Konfliktdateien stehen im Commit-Panel in der Gruppe `Merge Conflicts`. Alternativ in der Konfliktdatei `<leader>GM` drücken. Der Resolver hat drei Spalten:

- **links:** lokal / `ours` (schreibgeschützt)
- **Mitte:** Ergebnis, editierbar, startet mit dem Stand der Merge-Base
- **rechts:** remote / `theirs` (schreibgeschützt)

| Taste | Aktion |
|---|---|
| `]c` / `[c` | Nächster / vorheriger Konflikt |
| `>>` | Lokale Seite übernehmen |
| `<<` | Remote-Seite übernehmen |
| `gb` | Beide übernehmen (lokal, dann remote) |
| `gA` | Alle konfliktfreien Änderungen beider Seiten übernehmen |
| `]s` | Andere Spalten auf die Cursor-Zeile ausrichten |
| `gzh` / `gzl` | Linke / rechte Spalte ein-/ausblenden |
| `gza` | Alle ausgeblendeten Spalten und das Panel wieder einblenden |
| `gzp` | Commit-Panel ein/aus |
| `:w` (in der Mitte) | Ergebnis speichern und als gelöst markieren (`git add`) |

## Ordnervergleich

`:DiffBanditFolderDiff links rechts` vergleicht zwei Verzeichnisbäume. Dateien gleicher Größe werden per Hash (`md5sum`/`shasum`) verglichen.

| Taste | Aktion |
|---|---|
| `<CR>` / `o` | Dateipaar als Diff öffnen bzw. Ordner auf-/zuklappen |
| `]c` / `[c` | Nächster / vorheriger Unterschied |
| `<Space>` / `za` | Ordner auf-/zuklappen |
| `zR` / `zM` | Alle Ordner auf- / zuklappen |
| `s` | Statusfilter ändern |
| `R` | Neu vergleichen |
| `q` | Schließen (im geöffneten Datei-Diff zurück zur Ordneransicht) |

## Optional: Startskript & externes Merge-/Difftool

Das Plugin enthält das Skript `bin/diffbandit`. Es öffnet DiffBandit ähnlich wie lazygit für das Repo im aktuellen Verzeichnis. `DiffBanditLaunch` ist in diesem Repo bereits als Lazy-Load-Trigger eingetragen. Das Skript muss aber noch verlinkt werden:

```sh
ln -s ~/.local/share/nvim/lazy/diffbandit.nvim/bin/diffbandit ~/.local/bin/diffbandit
ln -s ~/.local/share/nvim/lazy/diffbandit.nvim/bin/diffbandit ~/.local/bin/git-diffbandit  # für `git diffbandit`
```

```sh
diffbandit                 # Working-Tree-Änderungen mit Commit-Panel
diffbandit --cached        # gestagte Änderungen
diffbandit main...feature  # Review gegen die Merge-Base
diffbandit show HEAD       # einzelnen Commit reviewen
diffbandit compare         # ganzer Branch gegen den Default-Branch
diffbandit log -n 50       # Commit-Log, Enter öffnet einen Commit
```

**Git** als Merge-/Difftool:

```sh
git config --global mergetool.diffbandit.cmd 'diffbandit merge "$BASE" "$LOCAL" "$REMOTE" "$MERGED" --path "$MERGED"'
git config --global mergetool.diffbandit.trustExitCode true
git config --global difftool.diffbandit.cmd 'diffbandit diff "$LOCAL" "$REMOTE"'
```

**jj** (`~/.config/jj/config.toml`), für `jj resolve`, `jj split`, `jj squash -i`:

```toml
[merge-tools.diffbandit]
program = "diffbandit"
merge-args = ["merge", "$base", "$left", "$right", "$output", "--path", "$path"]
edit-args = ["edit", "$left", "$right"]
diff-args = ["diff", "$left", "$right"]
merge-tool-edits-conflict-markers = false

[ui]
merge-editor = "diffbandit"
diff-editor = "diffbandit"
```

Ohne Auflösung beenden liefert einen Exit-Code ≠ 0, der Konflikt bleibt also bestehen. `:cq` bricht ab.

## Anpassen

Die Optionen kommen über `opts` in [`lua/plugins/diffbandit.lua`](../lua/plugins/diffbandit.lua). Die vollständige Liste steht in der README des Plugins (Abschnitt *Configuration*). Beispiel:

```lua
{
  "CoreyKaylor/diffbandit.nvim",
  opts = {
    diff = { ignore_whitespace = true }, -- reine Whitespace-Änderungen ausblenden
    ui = {
      scroll_lock = false, -- Seiten unabhängig scrollen
      connector_renderer = "cells", -- "auto" | "kitty" | "cells"
    },
    navigation = { initial_focus = "right" },
  },
}
```
