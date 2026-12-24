# BarVault

Action bar profiles and automatic highest spell ranks for **World of Warcraft: Forever** (`v1.0.0`).

> **Using ReadyToWork?** ReadyToWork already includes Bar Profiles and Spell Ranks built in. If you only want action bar management on its own, install **BarVault** standalone. If both addons are enabled together, ReadyToWork automatically stands down its built-in modules—and BarVault imports your existing profiles and spell rank settings on first login.

---

## Features

### Action Bar Profiles (`/bv bars`)
- **Save and swap named profiles** per character and spec—including spells, macros, items, Equipment Manager sets, and professions like Cooking, Fishing, and First Aid.
- **Auto-saves as you edit** your active profile, recovers cleanly from respecs or wiped bars, and queues swaps safely if triggered in combat.
- **Optional on-screen swap button** and searchable **Bar profiles** manager with one-step Undo.

### Automatic Highest Spell Ranks (`/bv spells`, `/bms`, `/mrb`)
- **Keeps your bars on your highest spell ranks** automatically when you train new ranks, and places newly learned spells into open slots.
- **Form & stance aware:** routes Druid forms, Warrior stances, and Stealth abilities onto their own bars.
- **Protects intentional downranking:** preserves lower ranks when a higher rank is already on your bars, and lets you pin exact ranks to keep.

### Settings, Minimap Button & Controls
- **Minimap button:** Left-click to open Settings, right-click to open Manage profiles, Shift-click to unlock frames, or drag around your minimap (works cleanly with **Minimap Fan**).
- **Smart Undo:** Right-click **Undo** in Settings to revert any specific recent change.
- **Keybindings:** Available under **Options > Keybindings > BarVault**.

---

## Slash Commands (`/barvault`, `/bv`)

- `/bv` or `/bv settings` — open the Settings window
- `/bv bars [save Name|load Name|update|copy Old = New|rename Old = New|delete Name|undo|list|button on|off|reset|guard on|off|chat on|off|on|off]`
- `/bv spells [scan|on|off|place on|off|formbars on|off|multi on|off|keep [id|clear]|unkeep <id>|status]` *(also `/bms`, `/mrb`)*
- `/bv unlock` — move, resize, or reset BarVault's frames
- `/bv minimap [on|off|lock|reset]` — toggle or lock the minimap button
- `/bv copy [character]` — copy per-character Spell ranks settings from another character
- `/bv undo` / `/bv reset <bars|spells>` — undo or restore defaults
- `/bv help` — list all commands

---

## Combat Behavior

- **Works in combat:** Saving profiles, opening Settings, unlocking frames, and dragging the minimap button.
- **Waits until combat ends:** Loading bar profiles, upgrading or placing spells on action bars, and opening Blizzard Keybindings.

---

*Part of the **ReadyToWork** family for World of Warcraft: Forever — also check out **ReadyToWork** (all-in-one QoL toolbox), **RollVault** (modern loot rolls & run history), and **Minimap Fan** (animated minimap button collector).*
