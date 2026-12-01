<div align="center">
  <img src="assets/icon.png" alt="BetterSpellbook" width="64" height="64" />
  <h1>BetterSpellbook</h1>
  <p><strong>Retail-style spellbook for World of Warcraft: Forever (1.60.x).</strong></p>
  <p>
    Replaces Forever's skill-line tabs with a two-page retail layout featuring Class, General,
    and Pet tabs, search, action bar highlights, and optional What's Training integration.
  </p>
  <p>
    <a href="#features">Features</a> ·
    <a href="#installation">Installation</a> ·
    <a href="#usage">Usage</a> ·
    <a href="#options">Options</a>
  </p>
</div>

---

## Features

- **Retail layout**: Class, General, and Pet tabs with school headers, ribbon bookmark, and a two-page spread (page buttons or mouse wheel).
- **Full interaction**: Click to cast (supports individual ranks when *Show All Spell Ranks* is on), open flyouts, right-click pet spells to toggle autocast, drag spells to action bars, and **Shift+click** to link in chat.
- **Search & filters**: Search across all tabs, plus **Hide Passives** and **Show All Spell Ranks** in the cog menu (synced with the default spellbook).
- **Visual cues**: Cooldowns, pet autocast overlay, round icons for passives, greyed-out unlearned/inactive-spec spells, and action bar glow for active spells not placed on any bar.
- **Trainer tab** *(optional)*: When **What's Training** is installed, adds a **Trainer** tab listing unlearned spells, ranks, costs, and missing prerequisites (searchable and Shift+clickable).

---

## Installation

1. Download the latest release (or repository ZIP) and extract it.
2. Rename the extracted folder to `BetterSpellbook` (GitHub ZIPs use `wow-betterspellbook-*`, which WoW will not load).
3. Move it to `<WoW Forever>\Interface\AddOns\BetterSpellbook` so `BetterSpellbook.toc` sits directly inside it.
4. *(Optional)* Install **What's Training** to enable the **Trainer** tab.

---

## Usage

- **Open / Close**: Press your spellbook key (default `P`), type `/bsb`, or use *Key Bindings → AddOns → Toggle BetterSpellbook*.
- **Move**: Drag the window to reposition it (saved per account).
- **Default spellbook**: BetterSpellbook never modifies Blizzard's UI frames; the micro menu button still opens the default spellbook.
- **In combat**: Open the book with the spellbook key to browse pages, switch tabs, search, and inspect tooltips. Spell clicks and dragging are disabled until combat ends. Close with the same key, the close button, or `Esc`. The `/bsb` command and window positioning are available outside combat.

---

## Options

Open via **Options → AddOns → BetterSpellbook** or `/bsb config`:

| Option | Default | Notes |
| --- | --- | --- |
| Spellbook *Open* button | — | Opens the book (out of combat only) |
| Open with the spellbook key | On | Overrides the default spellbook key without changing saved keybindings |
| Scale | `1.00` | Window scale (`0.50` – `1.50`) |
| Highlight spells missing from action bars | On | Glows active spells not on any action bar |
| Show Trainer tab | On | Shown only when What's Training is installed |
