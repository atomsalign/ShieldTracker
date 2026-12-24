# ShieldTracker

## 1.14.2 support is experimental

This addon now loads on the 1.14.2 client. The author has not tested it in game on that client yet. Expect bugs. Report them on GitHub or Discord, with the error text or a screenshot. Type `/console scriptErrors 1` to show errors.

## Changes in this fork

- The frame stays where you put it after login. It used to jump to the bottom right corner.
- Durability updates faster. The addon rescans 0.15, 0.5 and 1.2 seconds after each proc, listens to more combat log events and checks once per second in combat.
- Low durability warning, 15 percent by default. The border and bar pulse red, with one chat line and one sound. Set it with `/st warn 15%` or `/st warn 10`, toggle the sound with `/st sound`.
- `/st help` lists every command.


Tracks the durability of your **Force Reactive Disk** (1.12.1) and warns you before it breaks.

The frame appears automatically when the disk is equipped. Type `/st help` in game for this list.

## Frame
| Command | What it does |
|---|---|
| `/st show` | Show or hide the frame |
| `/st unlock` | Allow dragging the frame |
| `/st lock` | Lock the frame in place |
| `/st reset` | Move the frame back to the centre |
| `/st scale <0.5-2.0>` | Frame size, e.g. `/st scale 1.2` |

## Low durability warning
| Command | What it does |
|---|---|
| `/st warn <n>%` | Warn at a percentage, e.g. `/st warn 15%` (default) |
| `/st warn <n>` | Warn at durability points, e.g. `/st warn 10` |
| `/st sound` | Turn the warning sound on/off |

When durability is low, the border and bar pulse red, and you get one chat message and one sound.

## Info & testing
| Command | What it does |
|---|---|
| `/st status` | Show current settings and durability |
| `/st test` | Toggle test mode (fake 47/50 durability) |
| `/st testproc` | Simulate one shield proc |
| `/st testsim` | Start/stop simulated procs (1 per second) |
| `/st testreset` | Refill test durability |

`/shieldtracker` works as an alias for `/st`. Position, scale and warning settings are saved per character.
