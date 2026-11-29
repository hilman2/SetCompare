# WoW Forever Compare Stats

Addon für World of Warcraft: Forever (Client 1.60.1, Interface 16001). Es hängt an den Tooltip jedes anlegbaren Items den Vergleich mit allen Sets aus dem Ausrüstungsmanager an.

## Status
Alpha (vor 1.0): nur Smoke-Tests (Sekunden), keine Rückwärtskompatibilität. Regeln siehe globale CLAUDE.md.

## Befehle
- Schnell: `just fast` (luacheck, dann `tests/smoke.lua`; unter 1 s)
- Paket: `just package` baut `dist/ForeverCompareStats-<Version>.zip`
- Voraussetzungen: `lua5.1`, `luacheck` (apt: `lua5.1`, `lua-check`), `zip`

## Struktur
- `ForeverCompareStats/`: das Addon, so wie es nach `Interface/AddOns` kommt. Der Ordner heißt wie die `.toc`, sonst lädt der Client es nicht.
  - `Compare.lua`: liest die Sets aus und rechnet die Änderung der Werte aus. Kennt keinen Tooltip.
  - `Tooltip.lua`: hängt sich an die Item-Tooltips und schreibt die Zeilen.
  - `Locales.lua`: die eigenen Texte, Englisch und Deutsch.
- `tests/smoke.lua`: baut die Spiel-API nach, lädt das Addon und prüft die Tooltipzeilen.

## Konventionen
- Auf dieser Maschine läuft kein WoW-Client. Im Spiel testet nur Manuel. Jede Spiel-API deshalb vor der Verwendung im Quelltext des Clients nachschlagen, nicht aus Wissen über Retail oder Classic ableiten: https://github.com/Gethe/wow-ui-source, Branch `forever`. Die Signaturen stehen in `Interface/AddOns/Blizzard_APIDocumentationGenerated/`. Ob eine Datei auf Forever lädt, steht in der `.toc` daneben.
- Forever heißt im Client "Camelot" und gehört zur Familie "Mainline". Es hat die moderne API (`C_Item`, `C_EquipmentSet`, `TooltipDataProcessor`) und keine alten Globals wie `GetItemInfo`. Die Ausrüstungsplätze sind die von Classic, mit Fernkampfplatz 18.
- Das Addon läuft unter Lua 5.1 ohne `require`, `io` und `os`. Die Dateien teilen sich die Tabelle `ns` aus `local _, ns = ...`. Die Ladereihenfolge steht in der `.toc`.
- Ein neues Spiel-Global kommt in `.luacheckrc` und wird in `tests/smoke.lua` nachgebaut.
- Die Version steht nur in der `.toc`. `just package` liest sie dort.
- Kommentare und Dokumentation auf Deutsch, Bezeichner auf Englisch.
