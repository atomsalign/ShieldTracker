# ShieldTracker

ShieldTracker shows the durability of your Force Reactive Disk and warns you before it breaks. Built for the 1.12.1 client.

## Changes in this fork

- The frame stays where you put it after login. It used to jump to the bottom right corner.
- Durability updates faster. The addon rescans 0.15, 0.5 and 1.2 seconds after each proc and checks once per second in combat.
- A low durability warning, at 15 percent by default.

## What it does

- Shows the frame when you equip the disk.
- At low durability, the border and bar pulse red. You get one chat line and one sound.

## Commands

| Command | What it does |
|---|---|
| `/st help` | List all commands |
| `/st show` | Show or hide the frame |
| `/st unlock` | Drag the frame |
| `/st lock` | Lock the frame in place |
| `/st reset` | Move the frame back to the centre |
| `/st scale <0.5-2.0>` | Frame size, default 1 |
| `/st warn <n>%` | Warn at a percentage, default 15% |
| `/st warn <n>` | Warn at durability points |
| `/st sound` | Warning sound on or off |
| `/st status` | Show your settings and durability |
| `/st test` | Test mode with a fake 47/50 durability |
| `/st testproc` | Simulate one proc |
| `/st testsim` | Simulate one proc per second. Type it again to stop |
| `/st testreset` | Refill the test durability |

## Good to know

- `/shieldtracker` works too.
- The addon saves position, scale and warning settings per character.

## 1.14.2 support is experimental

The addon loads on the 1.14.2 client. The author has not tested it in game there yet, so expect bugs. Type `/console scriptErrors 1` to show errors. Report them on GitHub or Discord with the error text or a screenshot.

## Credits

- Original addon by Chrvasq
