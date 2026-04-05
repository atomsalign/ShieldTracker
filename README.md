# ShieldTracker

A Turtle WoW (1.12) addon that tracks the durability of the **Force Reactive Disk**, the engineering shield that loses durability each time it procs damage on attackers.

## How it works

- Uses tooltip scanning to read exact durability values (slot 17 = off-hand/shield)
- Detects FRD procs via the `CHAT_MSG_SPELL_DAMAGESHIELDS_ON_SELF` combat log event
- Detects equip/unequip via `UNIT_INVENTORY_CHANGED`
- Automatically shows when the FRD is equipped, hides when it's not
- Flashes red when durability drops below the warning threshold

## Installation

Copy or symlink the `ShieldTracker` folder into your `Interface/AddOns/` directory:

```
mklink /d "C:\path\to\turtlewow\Interface\AddOns\ShieldTracker" "C:\path\to\ShieldTracker"
```

## Commands

| Command | Description |
|---|---|
| `/st` | Show all commands |
| `/st show` | Toggle frame visibility |
| `/st lock` | Lock frame position |
| `/st unlock` | Unlock frame (drag to move) |
| `/st reset` | Reset frame position to center |
| `/st warn <n>` | Set low durability warning threshold |
| `/st scale <n>` | Set frame scale (0.5 - 2.0) |
| `/st status` | Show current status |

### Test / Debug Commands

These commands let you test the UI without having the FRD equipped.

| Command | Description |
|---|---|
| `/st test` | Toggle test mode (starts at 47/50) |
| `/st testproc` | Simulate a single shield proc (-1 durability) |
| `/st testreset` | Reset test durability back to full |
| `/st testsim` | Start/stop automatic procs (1 per second) |

You can also simulate procs directly via `/script`:

```lua
ShieldTracker_OnEvent("CHAT_MSG_SPELL_DAMAGESHIELDS_ON_SELF", "Your Force Reactive Disk hits Mob for 10 Nature damage.")
```

## Settings

All settings are saved per-character and persist across sessions:

- Frame position
- Lock/unlock state
- Warning threshold (default: 10)
- Frame scale (default: 1.0)

## Technical Notes

- No external libraries required (no Ace, no LibStub)
- Single `.lua` file addon
- Uses a hidden `GameTooltip` for durability scanning since `GetInventoryItemDurability()` is not available in Turtle WoW
- Verifies the equipped item via `GetInventoryItemLink()` before scanning
