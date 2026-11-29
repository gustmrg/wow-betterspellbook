# BetterSpellbook

A retail-style spellbook for **World of Warcraft: Forever** (1.60.x).

Forever's default spellbook shows one icon tab per skill line. BetterSpellbook replaces it with the
layout of the current retail spellbook: a class tab with a header per school, a General tab, a Pet
tab, three columns per page and two pages side by side, using Blizzard's own retail artwork.

## Features

- **Retail layout**: Class / General / Pet tabs, one header per skill line, ribbon bookmark, two-page
  spread with paging (buttons or mouse wheel).
- **Click to cast**: clicking a spell casts it. With *Show All Spell Ranks* on, each rank casts
  exactly that rank. Flyouts open, and right click toggles autocast on pet spells.
- **Search** across every tab.
- **Hide Passives** and **Show All Spell Ranks** in the cog menu. They use the same CVars as
  Blizzard's spellbook, so both books share the preference.
- **Action bar glow**: active spells that are on no action bar pulse, with a note in the tooltip,
  as in retail. In Forever only the highest rank is flagged.
- **Cooldowns** on spell icons and **autocast** overlay on pet spells.
- **Drag to action bars** (out of combat) and **Shift+click** to link a spell in chat.
- Passive spells use round icons; spells not learned yet or from an inactive spec are greyed out.
- **What's Training tab** when that addon is installed: see below.

## What's Training tab

When What's Training is installed, a **What's Training** tab lists what is left to learn, read through its
public `WT_API`. BetterSpellbook doesn't copy any of its data, and works the same without it (the
tab simply doesn't appear).

- Groups follow What's Training's order: Available Now, Missing Requirements, Coming Soon, Not Yet
  Available, weapon skills, pet abilities, Missing Talents and Ignored. Already known spells are
  left out, since the other tabs show them.
- Each entry shows its rank, the required level when it's above yours, and its cost (or *Quest*).
  The tooltip adds missing prerequisites. Shift+click links the spell in chat.
- Search includes this tab.
- Ignoring spells is done in What's Training's own window; the tab follows its choices.

## Opening the book

- The key bound to Blizzard's spellbook (default `P`) opens BetterSpellbook instead. This is an
  override binding: your saved key bindings are not changed, and the key goes back to Blizzard's
  book if the option is turned off or the addon is disabled.
- *Key Bindings → AddOns → Toggle BetterSpellbook* lets you bind a different key.
- `/bsb` toggles the book, and the *Open* button in the options panel opens it (out of combat only).

## Options

*Options → AddOns → BetterSpellbook*, or `/bsb config`:

| Option | Default |
|---|---|
| Spellbook: *Open* button | — |
| Open with the spellbook key | On |
| Scale | 1.00 |
| Highlight spells missing from action bars | On |
| Show What's Training tab (only with What's Training) | On |

The window can be dragged; its position is saved.

## In combat

Spell buttons are secure action buttons, which is what allows casting from the book. The client
does not let addons change secure buttons in combat, so while in combat:

- opening/closing (spellbook key, close button, Esc) and casting work normally;
- paging, switching tabs, searching and changing options are locked until combat ends;
- spellbook changes that happen in combat are shown when it ends;
- `/bsb` cannot open the book; use the key.

## Notes

- BetterSpellbook never modifies Blizzard's spellbook or any other Blizzard frame, so it cannot
  spread taint to the default UI.
- The spellbook micro menu button still opens Blizzard's spellbook.

## Files

| File | Purpose |
|---|---|
| `Core.lua` | Event dispatch, saved variables, `/bsb` |
| `Data.lua` | Reads `C_SpellBook` and `WT_API` into tabs and groups, filters and paginates (no frames) |
| `SpellItem.lua` | One spell entry: secure button, art, cooldown, glow, autocast |
| `TrainerItem.lua` | One What's Training tab entry: plain button with the same art |
| `Book.lua` | The window: background, tabs, search, pages, secure open/close |
| `Keybinding.lua` | Redirects the spellbook key to the book |
| `Config.lua` | Options panel |
| `Bindings.xml` | *Toggle BetterSpellbook* key binding entry |

Layout values and atlases follow Blizzard's retail spellbook (`Blizzard_PlayerSpells`, Mainline).
