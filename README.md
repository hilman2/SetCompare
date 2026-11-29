<img src="assets/icon.svg" width="64" height="64" alt="">

# WoW Forever Compare Stats

Ein Addon für World of Warcraft: Forever. Das Spiel vergleicht ein Item nur mit
dem, was gerade angelegt ist. Dieses Addon vergleicht es zusätzlich mit jedem
Set, das im Ausrüstungsmanager gespeichert ist. So sieht man an einem Drop
sofort, ob er für das Tank-Set, das Heil-Set oder das PvP-Set eine Verbesserung
ist, ohne die Sets durchzuwechseln.

## Installieren

1. Den Ordner `ForeverCompareStats` aus diesem Repository nach
   `World of Warcraft\_forever_\Interface\AddOns\` kopieren. Der Ordner muss
   dort genau so heißen.
2. Das Spiel neu starten oder `/reload` eingeben.

Wer lieber ein Archiv verschiebt: `just package` baut
`dist/ForeverCompareStats-<Version>.zip`. Das Archiv enthält den Ordner und wird
in `Interface\AddOns` entpackt.

Einzustellen gibt es nichts. Ohne gespeicherte Sets zeigt das Addon nichts an.

## Den Vergleich lesen

Der Vergleich steht unten im Tooltip jedes anlegbaren Items, ob in der Tasche,
im Beutefenster, beim Händler oder hinter einem Link im Chat:

```
Ausrüstungssets
Tank, PvP: [Helm der Wacht]
  +10 Ausdauer  +5 Beweglichkeit  -4 Stärke
Heal: bereits im Set
Angeln: leerer Platz
  +20 Ausdauer  +5 Beweglichkeit
```

Jeder Eintrag nennt zuerst die Sets und dann das Item, das diese Sets auf dem
Platz führen. Darunter steht, was sich ändert, wenn das neue Item es ersetzt:
grün ist ein Gewinn, rot ein Verlust. Sets mit demselben Item auf dem Platz
stehen in einer Zeile.

- **bereits im Set**: Das Set enthält genau dieses Item.
- **leerer Platz**: Das Set lässt den Platz leer.
- **gleiche Werte**: Das neue Item ändert an den Werten nichts.
- **(nicht im Inventar, Grundwerte)**: Das Item des Sets ist weder angelegt noch
  in den Taschen, zum Beispiel weil es in der Bank liegt. Verglichen wird dann
  mit den Grundwerten dieses Items.
- **Itemdaten werden geladen**: Das Spiel kennt das Item des Sets noch nicht.
  Beim nächsten Zeigen auf das Item steht der Vergleich da.

Ein Set, das den Platz ignoriert, fehlt in der Liste.

Bei Ringen und Schmuckstücken gibt es je Set zwei Einträge, einen für jeden
Platz. Eine Zweihandwaffe wird mit Waffenhand und Schildhand zusammen
verglichen. Eine Einhandwaffe wird mit der Schildhand nur verglichen, wenn das
Set dort ebenfalls eine Waffe führt.

## Was nicht verglichen wird

Verglichen werden die Werte, die das Spiel zu einem Item als Zahl meldet, etwa
Ausdauer, Rüstung oder Schaden pro Sekunde. Effekte, die im Tooltip als Text
stehen, wie „Benutzen: …“, tauchen im Vergleich nicht auf.
