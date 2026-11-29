# Set Compare

Addon für World of Warcraft: Forever (Client 1.60.1, Interface 16001). Unter den Tooltip eines Items hängt es ein kleines Vergleichsfenster: eine Tabelle, die zeigt, wie sich die Werte gegenüber dem angelegten Item und den Items ausgewählter Sets aus dem Ausrüstungsmanager ändern. Der Projektordner heißt noch `wow-forever-compare-stats`, das GitHub-Repo `hilman2/SetCompare`.

## Status
Alpha (vor 1.0): nur Smoke-Tests (Sekunden), keine Rückwärtskompatibilität. Regeln siehe globale CLAUDE.md.

## Befehle
- Schnell: `just fast` (luacheck, dann `tests/smoke.lua`; unter 1 s)
- Paket: `just package` baut `dist/SetCompare-<Version>-forever.zip`
- Icon: `just icon` rendert `assets/icon.svg` nach `SetCompare/icon.tga` (braucht `uv`). Nach jeder Änderung am SVG laufen lassen und die TGA mit committen.
- Voraussetzungen: `lua5.1`, `luacheck` (apt: `lua5.1`, `lua-check`), `zip`
- Am PR läuft der Check `Tests` (`.github/workflows/tests.yml`). Er ruft `just fast` auf.
- Release: Version in der `.toc` erhöhen, Tag `v<Version>` setzen, `just package`, das Archiv an das GitHub-Release hängen. WowUp installiert aus dem neuesten Release das Archiv, dessen Name auf `-forever.zip` endet.

## Struktur
- `SetCompare/`: das Addon, so wie es nach `Interface/AddOns` kommt. Der Ordner heißt wie die `.toc`, sonst lädt der Client es nicht.
  - `Compare.lua`: liest die Sets aus, führt die Auswahl der Sets (`SetCompareCharDB`, je Charakter) und die Einstellung, ob der Vergleich des Spiels ausgeblendet wird (`SetCompareDB`, je Account), stellt zusammen, mit welchen Items verglichen wird, und zerlegt die Vergleichszeilen des Spiels in Änderung und Wert. Kennt kein Fenster.
  - `Window.lua`: das Vergleichsfenster. Hängt sich an `TooltipComparisonManager` des Clients, baut die Tabelle auf und setzt sie unter den Tooltip des Items.
  - `Settings.lua`: die Seite in den Einstellungen des Spiels mit der Checkbox zum Ausblenden des Vergleichs des Spiels und einer Checkbox je Set, dazu `/setcompare` und der Eintrag im Addon-Fach.
  - `Locales.lua`: die eigenen Texte, Englisch und Deutsch.
  - `icon.tga`: das Icon für die Addon-Liste, erzeugt aus `assets/icon.svg`.
- `tests/smoke.lua`: baut die Spiel-API nach, lädt das Addon und prüft, was im Vergleichsfenster steht, woran es hängt und was die Einstellungsseite zeigt.

## Konventionen
- Auf dieser Maschine läuft kein WoW-Client. Im Spiel testet nur Manuel. Jede Spiel-API deshalb vor der Verwendung im Quelltext des Clients nachschlagen, nicht aus Wissen über Retail oder Classic ableiten: https://github.com/Gethe/wow-ui-source, Branch `forever`. Die Signaturen stehen in `Interface/AddOns/Blizzard_APIDocumentationGenerated/`. Ob eine Datei auf Forever lädt, steht in der `.toc` daneben.
- Forever heißt im Client "Camelot" und gehört zur Familie "Mainline". Es hat die moderne API (`C_Item`, `C_EquipmentSet`, `C_TooltipInfo`) und keine alten Globals wie `GetItemInfo`. Die Ausrüstungsplätze sind die von Classic, mit Fernkampfplatz 18.
- Das Addon läuft unter Lua 5.1 ohne `require`, `io` und `os`. Die Dateien teilen sich die Tabelle `ns` aus `local _, ns = ...`. Die Ladereihenfolge steht in der `.toc`.
- Ein neues Spiel-Global kommt in `.luacheckrc` und wird in `tests/smoke.lua` nachgebaut.
- Die Version steht nur in der `.toc`. `just package` liest sie dort.
- Alles, was auf der GitHub-Seite steht, ist Englisch: README, Repo-Beschreibung, Release-Texte, PRs, Issues und Commit-Messages. Kommentare im Code und diese Datei sind Deutsch, Bezeichner Englisch.
