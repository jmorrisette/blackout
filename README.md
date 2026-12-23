# Blackout

Desktop first-person survival game. The power goes out. This repository holds the first playable build: one house, one street, a few supplies, hunger, thirst, warmth, night, and save/load.

## Requirements

- Godot **4.8-stable** (standard build, GDScript)
- Desktop: Windows first, Linux second

## Run

1. Open Godot 4.8.
2. Import this folder (`project.godot`).
3. Press Play. The main scene is the title screen.

From a terminal:

```bash
godot --path .
```

Headless smoke check:

```bash
godot --headless --path . --quit-after 30
godot --headless --path . -s res://scripts/dev/smoke_test.gd
```

## Controls

| Action | Key |
| --- | --- |
| Move | WASD |
| Look | Mouse |
| Sprint | Shift |
| Crouch | Ctrl |
| Interact | E |
| Flashlight | F |
| Inventory | Tab or I |
| Use inventory item | 1–5, or Enter while inventory is open |
| Pause / save / load | Esc |

## First session

You wake in a dark bedroom. Walk the house, open the front door, search the street, pick up water, food, a flashlight, a spare battery, and a warm layer. Eat, drink, stay inside to keep warm, and use the flashlight after sunset. The gate at the end of the street stays closed. Save from the pause menu.

Seasons, story, crafting, shelter building, tools, weapons, and map growth past the gate are later work.
