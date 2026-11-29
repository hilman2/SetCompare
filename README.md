<img src="assets/icon.svg" width="64" height="64" alt="">

# WoW Forever Compare Stats

Ein Addon für World of Warcraft: Forever. Das Spiel vergleicht ein Item nur mit
dem, was gerade angelegt ist. Dieses Addon stellt zusätzlich die Items der
ersten drei Sets aus dem Ausrüstungsmanager daneben, jedes als vollständigen
Item-Tooltip. So sieht man an einem Drop sofort, ob er für das Tank-Set, das
Heil-Set oder das PvP-Set eine Verbesserung ist, ohne die Sets durchzuwechseln.

## Installieren

1. Den Ordner `ForeverCompareStats` aus diesem Repository nach
   `World of Warcraft\_forever_\Interface\AddOns\` kopieren. Der Ordner muss
   dort genau so heißen.
2. Das Spiel neu starten oder `/reload` eingeben.

Wer lieber ein Archiv verschiebt: `just package` baut
`dist/ForeverCompareStats-<Version>-forever.zip`. Das Archiv enthält den Ordner und wird
in `Interface\AddOns` entpackt.

Einzustellen gibt es nichts.

## Den Vergleich aufrufen

Die Tooltips der Sets erscheinen immer zusammen mit dem Vergleich des Spiels:
auf ein anlegbares Item zeigen und die Vergleichstaste halten, im Standard die
Umschalttaste. Wer den Vergleich ohne Taste sehen will, schaltet ihn im Spiel
dauerhaft ein, zum Beispiel mit `/console alwaysCompareItems 1`.

Das gilt überall, wo das Spiel selbst vergleicht: in den Taschen, im
Beutefenster, beim Händler und im Fenster eines angeklickten Chatlinks.

## Den Vergleich lesen

Neben dem Tooltip des Items steht zuerst der Vergleich des Spiels mit dem
angelegten Item. Daran schließen die Tooltips der Sets an, in der Reihenfolge,
in der der Ausrüstungsmanager die Sets auflistet. Verglichen wird mit den
obersten drei.

Über jedem Tooltip steht der Name des Sets. Der Tooltip zeigt das Item, das
dieses Set auf dem Platz führt, und darunter, wie sich die Werte ändern, wenn
das neue Item es ersetzt. Diese Zeilen schreibt das Spiel, genau wie bei seinem
eigenen Vergleich.

- Führen mehrere Sets dasselbe Item auf dem Platz, teilen sie sich einen
  Tooltip. Über ihm stehen dann alle Namen.
- Bei Ringen und Schmuckstücken stehen je Set zwei Tooltips untereinander,
  einer für jeden Platz.
- Bei einer Zweihandwaffe stehen Waffenhand und Schildhand des Sets
  untereinander. Die Änderung der Werte steht am oberen Tooltip und gilt für
  beide zusammen.
- Eine Einhandwaffe wird mit der Schildhand nur verglichen, wenn das Set dort
  ebenfalls eine Waffe führt.

Ein Set hat keinen Tooltip, wenn es den Platz ignoriert oder das Item schon
enthält.

Statt eines Items kann in einem Tooltip auch ein Hinweis stehen:

- **Leerer Platz**: Das Set lässt den Platz leer.
- **Nicht im Inventar. Das sind die Grundwerte des Items.**: Das Item des Sets
  ist weder angelegt noch in den Taschen, zum Beispiel weil es in der Bank
  liegt. Der Tooltip zeigt dann das Item in seiner Grundform.
- **Itemdaten werden geladen.**: Das Spiel kennt das Item des Sets noch nicht.
  Beim nächsten Zeigen auf das Item steht der Tooltip da.
