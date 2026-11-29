<img src="assets/icon.svg" width="64" height="64" alt="">

# Set Compare

An addon for World of Warcraft: Forever. The game compares an item only with
what you have equipped. Set Compare adds a small table below the item's
tooltip. It shows how your stats change against the items in your equipment
sets. You see at a glance whether a drop is an upgrade for your tank set, your
healing set or your PvP set, without swapping sets.

## Installing

With [WowUp](https://wowup.io): select your Forever installation, open
"Get Addons", choose "Install from URL" and paste the address of this
repository.

By hand: download the zip from the
[latest release](https://github.com/hilman2/SetCompare/releases/latest) and
extract it into `World of Warcraft\_forever_\Interface\AddOns\`. Then restart
the game or type `/reload`.

## Showing the comparison

The comparison window appears together with the game's own comparison: hover an
item you can equip and hold the compare key, Shift by default. To see the
comparison without a key, turn it on permanently, for example with
`/console alwaysCompareItems 1`.

This works wherever the game itself compares: in your bags, in the loot window,
at a vendor and in the window of a chat link you clicked.

The window hangs below the item's tooltip. Near the bottom of the screen it
moves above the tooltip.

## Reading the comparison

```
              Equipped
              Tank
              PvP           Heal
              [Old Helm]    [Healer Helm]
Armor            +20           -15
Stamina          +12            +3
Strength          +8
Intellect         -5           -20
```

Each column stands for one item that the new item would replace. Above the item
are the sets that hold it. "Equipped" stands for what your character is wearing
right now. Sets that hold the same item share a column.

Each row is a stat. The number says how the stat changes if the new item
replaces the item of that column: green for a gain, red for a loss. An empty
cell means the stat stays the same. The game calculates these numbers, exactly
as in its own comparison.

- Rings and trinkets get one column per slot.
- For a two-handed weapon, a column shows main hand and off hand together. The
  numbers cover both.
- A one-handed weapon is compared with the off hand only if a weapon is held
  there as well.

A set is missing from the table if it ignores the slot or already contains the
item.

Instead of an item, a column can show a note:

- **Empty slot**: The slot is left empty.
- **Loading...**: The game does not know the set's item yet. Hover the item
  again and the column is filled.

An item marked with `*` is neither equipped nor in your bags, for example
because it is in the bank. The numbers then refer to the item in its base form.

## Choosing the sets

Type `/setcompare`, or open the game's settings and pick "Set Compare" under
AddOns. The page lists the equipment sets of your character. Items are compared
with the sets you check. Until you change something, the top three sets in the
equipment manager are checked.

The choice is saved per character.

## Hiding the game's tooltip

The table already has a column for your equipped item. To hide the game's own
"Equipped" tooltip, check **Hide the game's "Equipped" tooltip while the
comparison window is shown** at the top of the settings page.

If the table has no column for an item, there is no window, and the game's
tooltip stays. Otherwise you would see no comparison at all.

This setting applies to all your characters.

## Building from source

`just fast` runs the linter and the smoke test. `just package` builds
`dist/SetCompare-<version>-forever.zip`. Both need `lua5.1`, `luacheck`, `zip`
and [just](https://github.com/casey/just).
