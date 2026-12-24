# CoCo Racer

A racing game for the TRS-80 Color Computer, written in 6809 assembly. You drive into the screen on a winding road with mountains in the distance, dodging traffic and hazards while you race the clock.

## Features

- Three tracks: **Speedway**, **Hairpins** and **Sweepers**
- Races of 1, 3 or 5 laps
- Keyboard or joystick control
- Other cars on the road, plus rocks and oil slicks to avoid
- Cars that lose grip if you take bends too fast
- Warning arrows before sharp curves
- Engine, crash and off-road sounds
- A rating when you finish: Gold, Silver, Bronze or You Lost

## What you need

A Color Computer with at least 32K of memory and a disk system, or an emulator such as [XRoar](https://www.6809.org.uk/xroar/). It also runs on a CoCo 3.

## How to play

Download the disk image from `build/race.dsk`. Mount it in your drive or emulator, then type:

```
LOADM"RACE":EXEC
```

### Menu

| Action | Control |
| --- | --- |
| Choose a setting | Up / Down |
| Change it | Left / Right |
| Start the race | Enter or joystick fire button |

### Driving

| Action | Keyboard | Right joystick |
| --- | --- | --- |
| Accelerate | Up arrow or I | Push up, or button 1 |
| Brake | Down arrow or K | Pull down, or button 2 |
| Steer | Left / Right arrows, or J / L | Push left or right |
| Back to the menu | Break | |

### Tips

- Slow down before sharp bends. The faster you go, the harder it is to hold the road.
- Hitting a car or a rock costs you speed.
- Oil takes away your steering for a moment.

## Building it yourself

You only need this if you want to change the game. Install Python 3, [LWTOOLS](http://www.lwtools.ca/) and [ToolShed](https://github.com/nitros9project/toolshed), then run:

```
./build.sh
```

This creates a fresh `build/race.dsk`.

The cars, rocks, signs and other graphics are plain text files in the `assets` folder, so you can redraw them in any text editor. See [assets/README.txt](assets/README.txt) for how they work.
