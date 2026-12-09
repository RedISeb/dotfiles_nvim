# HTTP-Client (rest.nvim)

Setup: [`lua/plugins/rest.lua`](../lua/plugins/rest.lua)

Plugin: [`rest-nvim/rest.nvim`](https://github.com/rest-nvim/rest.nvim) (Open Source, GPL-3.0). Die vollständige Referenz steht in der README des Plugins und unter `:h rest-nvim`. Beispiele für alle Features liegen im Plugin unter `spec/examples/`.

rest.nvim ist ein HTTP-Client direkt in Neovim. Requests stehen als Klartext in `.http`-Dateien, die man ins Projekt einchecken kann. Die Syntax lehnt sich an den HTTP-Client von IntelliJ an. Gesendet wird über die `curl`-Kommandozeile.

> Die Tastenbelegungen unten sind in diesem Repo selbst definiert. Sie gelten nur in Buffern mit Dateityp `http`. Die tatsächlich aktiven Belegungen zeigt `<leader>R` (kurz warten, dann erscheint which-key) oder `:map <leader>R`. Alle verfügbaren Unterbefehle zeigt `:Rest <Tab>`.

## Voraussetzungen

- `curl` (auf macOS vorhanden)
- `fzf` für die Suche in `<leader>Rf` (macOS: `brew install fzf`). Das Plugin `fzf-lua` wird automatisch installiert, LazyVims Picker bleibt Snacks
- `jq` zum Formatieren von JSON-Antworten (macOS: `brew install jq`). Ohne jq erscheinen JSON-Antworten einzeilig, siehe [JSON-Formatierung](#json-formatierung)
- `luarocks` oder alternativ ein C-Compiler, damit lazy.nvim `hererocks` (eine lokale Lua-5.1-Umgebung) bauen kann. Darüber installiert lazy.nvim die Abhängigkeiten von rest.nvim (`nvim-nio`, `mimetypes`, `xml2lua`, `fidget.nvim`, `tree-sitter-http`) automatisch
- Treesitter-Parser `http` (wird automatisch installiert)

Den Status prüfen `:checkhealth rest-nvim` und `:checkhealth lazy` (Abschnitt luarocks).

## Quick Start

1. Beim nächsten Start von nvim wird das Plugin automatisch installiert (falls nötig `:Lazy sync`). Die erste Installation dauert etwas länger, weil die Lua-Abhängigkeiten gebaut werden.
2. Eine Datei `test.http` anlegen:

   ```http
   ### Einfacher GET
   GET https://httpbin.org/get?foo=bar
   Accept: application/json

   ### JSON posten
   POST https://httpbin.org/post
   Content-Type: application/json

   {
     "name": "rest.nvim"
   }
   ```

3. Cursor in einen Request setzen und `<leader>Rs` drücken. Die Antwort erscheint in einem Split-Fenster.
4. Im Ergebnisfenster mit `H` / `L` zwischen den Reitern wechseln, `q` schließt es.

## Tastenbelegungen (dieses Repo)

Gruppe `<leader>R` („rest“), nur in `http`-Buffern aktiv:

| Taste | Befehl | Aktion |
|---|---|---|
| `<leader>Rs` | `:Rest run` | Request unter dem Cursor senden |
| `<leader>Rl` | `:Rest last` | Letzten Request erneut senden |
| `<leader>Ro` | `:Rest open` | Ergebnisfenster öffnen |
| `<leader>Re` | `:Rest env select` | Env-Datei aus dem Projekt (cwd) auswählen |
| `<leader>Rf` | – (eigene Funktion) | Env-Datei irgendwo im Dateisystem wählen, siehe [unten](#env-datei-im-dateisystem-wählen-leaderrf) |
| `<leader>RE` | `:Rest env show` | Aktive Env-Datei anzeigen |
| `<leader>Rc` | – (eigene Funktion) | Request als `curl`-Befehl kopieren (zeigt, was nach dem Einsetzen der Variablen wirklich gesendet wird, inkl. Werten aus der aktiven Env-Datei). Ersetzt `:Rest curl yank`, das die Env-Datei ignoriert |
| `<leader>RC` | `:Rest cookies` | Gespeicherte Cookies anzeigen |
| `<leader>RL` | `:Rest logs` | Logdatei öffnen (bei Fehlern hilfreich) |

Weitere Befehle:
- `:Rest run <name>` sendet den Request mit `# @name <name>`, egal wo der Cursor steht.
- `:Rest env set <pfad>` setzt eine bestimmte Env-Datei (Pfad mit `<Tab>` vervollständigen).

## Tasten im Ergebnisfenster

| Taste | Aktion |
|---|---|
| `H` | Vorheriger Reiter |
| `L` | Nächster Reiter |
| `q` | Fenster schließen |

Reiter: **Response** (Body), **Headers**, **Cookies**, **Statistics** (Timing, Größe).

## HTTP-Dateien

### Was ist eine `.http`-Datei?

Eine `.http`-Datei ist eine Textdatei mit einem oder mehreren HTTP-Requests. Neovim erkennt sie an der Endung `.http` und setzt den Dateityp `http`. Erst dann sind die Tasten unter `<leader>R` aktiv.

Bewährte Aufteilung:
- Eine Datei pro API oder Thema, z. B. `requests/salesforce.http`, `requests/auth.http`
- Gemeinsame Werte (Basis-URL, Zugangsdaten) in eine Env-Datei, nicht in die `.http`-Datei. Die `.http`-Datei kann dann ins Git, die Env-Datei nicht
- Liegt `salesforce.env` neben `salesforce.http`, wird sie automatisch verwendet (siehe [Env-Dateien](#env-dateien))

### Aufbau eines Requests

```http
### Titel des Requests (optional)
# @name getAccount
GET https://api.example.com/accounts/42 HTTP/1.1
Accept: application/json
Authorization: Bearer {{TOKEN}}

{ "optional": "Body nach einer Leerzeile" }
```

1. **Trenner** `###`: trennt Requests. Der Text danach ist der Titel.
2. **Kommentare** beginnen mit `#` oder `//`. Spezielle Kommentare wie `# @name` steuern rest.nvim (siehe unten).
3. **Request-Zeile**: Methode, URL, optional die HTTP-Version. Ohne Methode wird `GET` angenommen.
4. **Header**: direkt darunter, eine Zeile pro Header (`Name: Wert`).
5. **Body**: nach einer **Leerzeile**.

Der Cursor kann irgendwo im Request stehen, `<leader>Rs` sendet den Request unter dem Cursor.

### Spezielle Kommentare

| Kommentar | Wirkung |
|---|---|
| `# @name <name>` | Name des Requests, für `:Rest run <name>` |
| `# @prompt <variable> [Beschreibung]` | Fragt beim Senden nach einem Wert für `{{variable}}` |
| `# @lang=lua` | Direkt über einem Script: Script ist Lua (Pflicht, siehe [Scripts](#scripts-lua)) |

```http
### Account per Id holen, Id wird abgefragt
# @prompt accountId Salesforce Account-Id
GET {{SALESFORCE_API_URL}}/services/data/v61.0/sobjects/Account/{{accountId}}
Authorization: Bearer {{SALESFORCE_TOKEN}}
```

### Variablen

Variablen werden mit `{{name}}` eingesetzt, in der URL, in Headern und im Body. Bindestriche im Namen sind erlaubt.

In der Datei definiert:

```http
@baseUrl = https://api.example.com
@userId = 42

GET {{baseUrl}}/users/{{userId}}
```

Dynamische Variablen:

| Variable | Wert |
|---|---|
| `{{$uuid}}` | zufällige UUID |
| `{{$date}}` | heutiges Datum (`YYYY-MM-DD`) |
| `{{$timestamp}}` | Unix-Zeitstempel in Sekunden |
| `{{$randomInt}}` | Zufallszahl 0 bis 1000 |

**Reihenfolge der Auflösung** (das Erste, was passt, gewinnt):

1. Werte aus einem Pre-Request-Script (`request.variables.set`) oder aus `# @prompt`
2. `@variable = …` in der `.http`-Datei
3. die aktive Env-Datei
4. Umgebungsvariablen der nvim-Sitzung (`vim.env`), dazu zählen auch Werte aus `client.global.set(...)` und Variablen der Shell, aus der nvim gestartet wurde

Wird eine Variable nirgends gefunden, setzt rest.nvim **einen leeren Text** ein, ohne Warnung. Steht sie in der URL, bricht curl mit `cURL error (2): Failed to initialize` ab.

### Header und Authentifizierung

Header stehen direkt unter der Request-Zeile:

```http
### Bearer-Token
GET {{baseUrl}}/me
Accept: application/json
Authorization: Bearer {{TOKEN}}
```

Einen Token automatisch aus einem Login übernehmen: siehe [Scripts](#scripts-lua).

#### Basic Auth

rest.nvim kodiert `user:passwort` **nicht** selbst. Was hinter `Authorization: Basic` steht, wird unverändert gesendet. Der Wert muss also Base64 von `user:passwort` sein. Dafür gibt es zwei Wege.

**Variante 1: Base64 einmal vorher berechnen (empfohlen)**

```bash
printf '%s' 'meinuser:p@$$w0rd!#"' | base64
```

- `printf '%s'` statt `echo`, sonst kodiert man einen Zeilenumbruch mit.
- Die einfachen Anführungszeichen verhindern, dass die Shell `$`, `!` oder `"` verändert. Ein `'` im Passwort schreibt man als `'\''`.

Das Ergebnis kommt in die Env-Datei (ein `=` am Ende ist kein Problem), im Request steht nur die Variable:

```sh
BASIC_AUTH=bWVpbnVzZXI6cEAkJHcwcmQhIyI=
```

```http
GET {{baseUrl}}/geschuetzt
Authorization: Basic {{BASIC_AUTH}}
```

**Variante 2: Base64 im Pre-Request-Script**

Username und Passwort stehen im Klartext in der Env-Datei, ein Lua-Script kodiert sie vor dem Senden:

```http
### Basic Auth
# @lang=lua
< {%
local user = request.variables.get("API_USER")
local pw = request.variables.get("API_PASSWORD")
request.variables.set("basicAuth", vim.base64.encode(user .. ":" .. pw))
%}
GET {{baseUrl}}/geschuetzt
Authorization: Basic {{basicAuth}}
```

```sh
API_USER=meinuser
API_PASSWORD='p@$$w0rd!#"x'
```

Das funktioniert, weil rest.nvim erst die Env-Datei lädt, dann das Pre-Request-Script ausführt und danach die Header auswertet. Für Sonderzeichen in der Env-Datei gelten die Regeln unter [Format](#format): `'…'` oder `"…"` bei Leerzeichen oder `#`, `$` wird nicht ausgewertet. Enthält das Passwort **beide** Anführungszeichen, geht nur Variante 1.

Nachteil: Das Script gilt nur für den Request direkt darunter und müsste in jeden Request kopiert werden.

**Viele `.http`-Dateien mit derselben Basic Auth**

Variante 1 nehmen und `BASIC_AUTH` in **eine** gemeinsame Env-Datei legen. Diese einmal mit `<leader>Rf` wählen, sie gilt dann für alle `.http`-Dateien ohne eigene Env-Datei (siehe [Env-Datei im Dateisystem wählen](#env-datei-im-dateisystem-wählen-leaderrf)). In jedem Request steht nur noch die Zeile `Authorization: Basic {{BASIC_AUTH}}`. Ändert sich das Passwort, wird eine Zeile in der Env-Datei getauscht.

Technisch ließe sich der Header über das Event `RestRequestPre` (`:h rest-nvim`) auch automatisch an jeden Request hängen. Das ist hier bewusst nicht eingebaut: Die Zugangsdaten gingen dann an jeden Server, den man anspricht, und in der `.http`-Datei wäre nicht mehr sichtbar, welche Requests sich anmelden.

Prüfen, was tatsächlich gesendet wird: `<leader>Rc` kopiert den Request als curl-Befehl inklusive fertigem `Authorization`-Header.

### Bodies

Der Body steht nach einer Leerzeile. Alle Bodies werden so gesendet, wie sie dastehen. Fehlt `Content-Type`, setzt rest.nvim ihn bei JSON, XML und Dateien automatisch.

**JSON:**

```http
POST {{baseUrl}}/accounts
Content-Type: application/json

{
  "name": "ACME",
  "id": "{{$uuid}}"
}
```

**Formular (`x-www-form-urlencoded`):** Leerzeichen und Zeilenumbrüche zwischen den Feldern werden entfernt.

```http
POST {{baseUrl}}/oauth2/token
Content-Type: application/x-www-form-urlencoded

grant_type = client_credentials &
client_id = {{CLIENT_ID}} &
client_secret = {{CLIENT_SECRET}}
```

**XML:**

```http
POST {{baseUrl}}/soap
Content-Type: application/xml

<?xml version="1.0" encoding="utf-8"?>
<Request><Login>login</Login></Request>
```

**GraphQL:** Methode `GRAPHQL`, Query als Body, optional danach Variablen als JSON.

```http
GRAPHQL https://api.github.com/graphql
Authorization: Bearer {{GITHUB_TOKEN}}

query ($owner: String!) {
  repositoryOwner(login: $owner) { login }
}

{ "owner": "rest-nvim" }
```

**Body aus Datei:** Der Pfad ist relativ zur `.http`-Datei. Mit `<` werden `{{Variablen}}` in der Datei ersetzt, mit `<@` wird sie unverändert gesendet.

```http
POST {{baseUrl}}/upload
Content-Type: application/json

< ./payload.json
```

### Antwort in Datei speichern

```http
GET {{baseUrl}}/report.pdf

>> ./report.pdf
```

`>>` hängt bei vorhandener Datei eine Nummer an (`report_1.pdf`), `>>!` überschreibt sie.

### Scripts (Lua)

Nach einem Request kann ein Lua-Script laufen, z. B. um einen Token aus der Antwort zu übernehmen:

```http
### Login
# @name login
POST {{baseUrl}}/auth/login
Content-Type: application/json

{ "user": "admin", "password": "{{PASSWORD}}" }

# @lang=lua
> {%
local body = vim.json.decode(response.body)
client.global.set("TOKEN", body.access_token)
%}

### Nutzt die gesetzte Variable
GET {{baseUrl}}/me
Authorization: Bearer {{TOKEN}}
```

- Die Zeile `# @lang=lua` direkt über dem Script ist **Pflicht**. Ohne sie hält rest.nvim das Script für JavaScript, kann es nicht ausführen und schreibt einen Fehler ins Log.
- `client.global.set(name, wert)` speichert den Wert für die ganze nvim-Sitzung. Er gilt also **in allen `.http`-Dateien**, bis nvim beendet wird. Danach muss der Login-Request erneut gesendet werden.
- Achtung: Steht dieselbe Variable in der Env-Datei oder als `@variable` in der Datei, überdeckt das den Wert aus dem Script (siehe Reihenfolge oben).
- Mit `< {% ... %}` **vor** dem Request läuft ein Script vor dem Senden. `request.variables.set(name, wert)` setzt dort einen Wert nur für diesen Request.

## Env-Dateien

Env-Dateien enthalten Werte wie Basis-URLs und Zugangsdaten. Sie gehören nicht ins Git (`.gitignore`).

### Format

`.env`-Format, eine Zuweisung pro Zeile:

```sh
# Kommentar
SALESFORCE_API_URL=https://example.my.salesforce.com
PASSWORD="geheim mit Leerzeichen#und Raute"
export CLIENT_ID=abc123
```

- Ein Wert ohne Anführungszeichen endet am ersten Leerzeichen oder `#`. Solche Werte in `"…"` oder `'…'` setzen.
- `export` am Zeilenanfang ist erlaubt.

Alternativ geht JSON (Dateiendung `.json`, flaches Objekt):

```json
{ "SALESFORCE_API_URL": "https://example.my.salesforce.com", "PASSWORD": "geheim" }
```

### Welche Env-Datei ist aktiv?

Die Env-Datei gilt **pro Buffer**. `<leader>RE` zeigt, welche aktiv ist. Sie wird beim Senden jedes Requests neu eingelesen, Änderungen an der Datei wirken also sofort.

Beim Öffnen einer `.http`-Datei sucht rest.nvim automatisch, vom Ordner der Datei aufwärts bis zum Arbeitsverzeichnis (cwd):
1. eine Datei mit gleichem Namen: `salesforce.http` → `salesforce.env`
2. sonst eine `.env`

Manuell wählen:

| Weg | Sucht wo | Gilt für |
|---|---|---|
| `<leader>Re` | Dateien mit `.env` im Namen unterhalb des cwd | aktuellen Buffer |
| `<leader>Rf` | beliebiger Ort im Dateisystem | aktuellen Buffer **und** andere `.http`-Buffer (siehe unten) |
| `:Rest env set <pfad>` | genau diese Datei | aktuellen Buffer |

### Env-Datei im Dateisystem wählen (`<leader>Rf`)

Öffnet den Snacks Explorer als schwebendes Fenster mit Vorschau, startend im Home-Verzeichnis. Versteckte und per `.gitignore` ausgeschlossene Dateien werden angezeigt. Ein bereits offener Explorer (`<leader>e`) bleibt offen.

Damit Suche und Baum flott bleiben, sind große Ordner ausgeschlossen, in denen keine Env-Dateien liegen, z. B. `Library`, `node_modules`, `.git`, `.cache`, `.local`, `.venv`, `target`. Die vollständige Liste steht unter `exclude` in `pick_env_file()`. Liegt eine Env-Datei doch in einem dieser Ordner, dort den Eintrag entfernen oder `:Rest env set <pfad>` nutzen.

| Taste | Aktion |
|---|---|
| `<CR>` / `l` auf Ordner | auf- oder zuklappen |
| `<CR>` / `l` auf Datei | als Env-Datei setzen und Fenster schließen |
| `<BS>` | in den übergeordneten Ordner wechseln |
| `/` | Fuzzy-Suche mit fzf ab dem aktuellen Explorer-Ordner. `<CR>` setzt die gewählte Datei als Env-Datei |
| `i` / Tippen im Eingabefeld | Einträge im Baum filtern (eingebaute Explorer-Suche, bei großen Ordnern langsam) |
| `H` / `I` | versteckte / ignorierte Dateien ein- und ausblenden |
| `<Esc>` / `q` | abbrechen |

**Merken über Dateien hinweg:** Die zuletzt mit `<leader>Rf` gewählte Datei gilt bis zum Beenden von nvim auch für alle anderen `.http`-Buffer. Sie wird beim Betreten eines Buffers gesetzt, wenn dieser
- noch keine Env-Datei hat oder
- seine Env-Datei ebenfalls von `<leader>Rf` bekommen hat (dann wechselt er auf die neueste Auswahl).

Nicht überschrieben werden automatisch gefundene Dateien (`<name>.env`, `.env`) und Dateien, die per `<leader>Re` oder `:Rest env set` gesetzt wurden. Nach einem Neustart von nvim ist die Auswahl weg.

## Konfiguration

rest.nvim v3 wird nicht über `setup()`, sondern über `vim.g.rest_nvim` konfiguriert. In [`lua/plugins/rest.lua`](../lua/plugins/rest.lua) steht das im `init`-Block. Dieses Repo nutzt die Standardwerte, z. B.:

```lua
vim.g.rest_nvim = {
  request = {
    skip_ssl_verification = false, -- true für selbst signierte Zertifikate
  },
  response = {
    hooks = {
      format = true, -- Antwort mit `gq` formatieren (Standard)
    },
  },
  ui = {
    winbar = true,
    keybinds = { prev = "H", next = "L" },
  },
}
```

Alle Optionen: `:h rest-nvim.config`.

Zusätzlich zu `vim.g.rest_nvim` richtet `lua/plugins/rest.lua` ein:
- `pick_env_file()`: der Picker hinter `<leader>Rf`
- Autocmd `rest_nvim_env_global`: überträgt die `<leader>Rf`-Auswahl auf andere `.http`-Buffer
- Autocmd `rest_nvim_jq` und `rest_nvim_jq_formatexpr()`: JSON-Formatierung mit jq

### JSON-Formatierung

rest.nvim formatiert Antworten, indem es `gq` in einem temporären Buffer mit passendem Dateityp ausführt. Unter LazyVim passiert bei JSON dadurch nichts, die Antwort bliebe einzeilig. Deshalb setzt `lua/plugins/rest.lua` für diese temporären Buffer (Dateityp `json`, ohne Namen, `buftype=nofile`) eine eigene `formatexpr`, die `jq --indent 2 .` aufruft. Normale JSON-Dateien sind davon nicht betroffen. Ist jq nicht installiert oder die Antwort kein gültiges JSON, bleibt sie unverändert. Hat das Formatieren geklappt, steht im Ergebnisfenster „(formatted)“ über dem Body.

## Fehlersuche

- **`cURL error (2): Failed to initialize`:** Meist ist eine Variable in der URL leer, weil keine Env-Datei aktiv ist. Mit `<leader>RE` prüfen, mit `<leader>Rc` den tatsächlich gesendeten Request ansehen.
- **Variable wird nicht ersetzt oder hat einen falschen Wert:** `<leader>RE` prüfen. An die [Reihenfolge der Auflösung](#variablen) denken: Eine leere oder alte Zeile in der Env-Datei überdeckt z. B. einen Token aus `client.global.set`.
- **Wert ist abgeschnitten:** Wert in der Env-Datei enthält ein Leerzeichen oder `#`, in Anführungszeichen setzen.
- **Script läuft nicht:** `# @lang=lua` fehlt direkt über dem Script.
- **Basic Auth liefert 401:** Steht hinter `Basic` wirklich Base64 von `user:passwort`? rest.nvim kodiert nicht selbst. Beim Berechnen `printf '%s'` statt `echo` verwenden (siehe [Basic Auth](#basic-auth)).
- **JSON-Antwort einzeilig:** `which jq` prüfen.
- **Installation schlägt fehl (luarocks):** `:checkhealth lazy` zeigt, ob luarocks bzw. hererocks verfügbar ist. Meist fehlt ein C-Compiler.
- **Sonstige Fehler:** `<leader>RL` öffnet das Log.
