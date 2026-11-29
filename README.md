<img src="assets/icon.svg" width="64" height="64" alt="">

# Set Compare

An addon for World of Warcraft: Forever. The game compares an item only with
what you have equipped. Set Compare adds the items from your equipment sets
next to that comparison, each one as a full item tooltip. You see at a glance
whether a drop is an upgrade for your tank set, your healing set or your PvP
set, without swapping sets.

## Installing

With [WowUp](https://wowup.io): select your Forever installation, open
"Get Addons", choose "Install from URL" and paste the address of this
repository.

By hand: download the zip from the
[latest release](https://github.com/hilman2/SetCompare/releases/latest) and
extract it into `World of Warcraft\_forever_\Interface\AddOns\`. Then restart
the game or type `/reload`.

## Showing the comparison

The set tooltips appear together with the game's own comparison: hover an item
you can equip and hold the compare key, Shift by default. To see the comparison
without a key, turn it on permanently, for example with
`/console alwaysCompareItems 1`.

This works wherever the game itself compares: in your bags, in the loot window,
at a vendor and in the window of a chat link you clicked.

The comparison is a row of tooltips in the lower third of the screen, centered.
The game puts its comparison next to the item's tooltip. With several sets, the
row would cover the window you are looking at there, such as the auction house
or a vendor. If the item's tooltip is in the lower third itself, the row moves
beside it.

## Choosing the sets

Type `/setcompare`, or open the game's settings and pick "Set Compare" under
AddOns. The page lists the equipment sets of your character. Items are compared
with the sets you check. Until you change something, the top three sets in the
equipment manager are checked.

The choice is saved per character.

## Hiding the equipped item

Your equipped item is usually part of one of your sets, so the row shows it
twice. To drop the game's own tooltip from the row, check
**Hide the game's "Equipped" tooltip while set tooltips are shown** at the top
of the settings page.

If no set has a tooltip for an item, the game's tooltip stays. Otherwise you
would see no comparison at all.

This setting applies to all your characters.

## Reading the comparison

The row starts with the game's comparison with the equipped item. The tooltips
of your sets follow, in the order of the equipment manager.

The name of the set is above each tooltip. The tooltip shows the item that the
set holds in that slot, and below it how your stats change if the new item
replaces it. The game writes these lines, exactly as in its own comparison.

- Sets that hold the same item in the slot share one tooltip. All their names
  are above it.
- Rings and trinkets get two tooltips per set, one below the other, one for
  each slot.
- For a two-handed weapon, the set's main hand and off hand are shown one below
  the other. The stat changes are on the upper tooltip and cover both.
- A one-handed weapon is compared with the off hand only if the set holds a
  weapon there as well.

A set has no tooltip if it ignores the slot or already contains the item.

Instead of an item, a tooltip can show a note:

- **Empty slot**: The set leaves the slot empty.
- **Not in your bags. These are the base stats of the item.**: The set's item
  is neither equipped nor in your bags, for example because it is in the bank.
  The tooltip then shows the item in its base form.
- **Loading item data.**: The game does not know the set's item yet. Hover the
  item again and the tooltip is there.

## Building from source

`just fast` runs the linter and the smoke test. `just package` builds
`dist/SetCompare-<version>-forever.zip`. Both need `lua5.1`, `luacheck`, `zip`
and [just](https://github.com/casey/just).
