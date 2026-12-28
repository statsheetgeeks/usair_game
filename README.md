# US Air

A vertical scrolling plane shooter for phones, made with [Godot](https://godotengine.org) 4.8. Android comes first and iPhone later.

Mission 1 (St. Mihiel, September 1918) is playable from start to finish.

## Open the game on your computer

1. Check your Godot version. It is shown in the Project Manager, the first window Godot opens. You need **4.8 or newer**, the standard version rather than the .NET one. [Download it here](https://godotengine.org/download).
2. On this repository's page, click the green **Code** button, then **Download ZIP**, and unzip it.
3. In Godot's Project Manager, click **Import**, choose the `project.godot` file in the unzipped folder, and open it. The first time takes a minute while Godot prepares the pictures and sounds.
4. Press **F5** (**Cmd+B** on a Mac), or the play button at the top right.

Drag with the mouse to fly, or use the arrow keys. **P** pauses.

## Put it on an Android phone from Godot

You do this setup once. After that, one click sends the latest version to your phone.

**On your computer**

1. In Godot, open the **Project** menu and choose **Setup Android Build...**. Say yes when it offers to download the Java and Android tools.
2. If Godot says export templates are missing, open **Editor > Manage Export Templates** and click **Download and Install**.

**On your phone**

3. Open **Settings > About phone** and tap **Build number** seven times. This turns on Developer options.
4. Open **Developer options** (often under **Settings > System**) and turn on **USB debugging**.
5. Connect the phone to the computer with a USB cable, and tap **Allow** when the phone asks.

**Back in Godot**

6. A remote deploy button appears near the play button at the top right. Click it and pick your phone. The game installs and starts.

If Godot says **Could not install to device**, an older copy of US Air made on another computer is still on the phone. Uninstall it and try again. Uninstalling erases your best score.

## Change the game

| To change | Open |
| --- | --- |
| What appears in mission 1, when and where | `missions/01_st_mihiel.gd` |
| How strong each enemy is and what it scores | `scripts/enemies.gd` |
| Plane handling, rate of fire, the 3-hit limit | the top of `scripts/sim.gd` |
| Plane markings | `MARKINGS` in `scripts/art.gd` |

### Plane markings

Planes are drawn plain, and their markings are separate see-through pictures laid on top. Each folder in `art/markings` is one set:

- `generic` has plain coloured stripes. The game uses this one now.
- `historic` has 1918 roundels and crosses.

To switch, change `"generic"` to `"historic"` in `scripts/art.gd`. To make a new set, copy a folder, repaint the pictures at the same size, and use the new folder's name.

## How it fits together

- `scripts/sim.gd` holds the rules. It doesn't draw anything.
- `scripts/view.gd` draws the battlefield, `scripts/screens.gd` the score and menus, and `scripts/sound.gd` plays the sounds.
- `scripts/main.gd` connects them and handles touch, pausing and saving.
- `tools/art-source` has the code that draws every picture and sound. It is only needed to redraw them.

To check that every mission can still be finished and the 3-hit rule holds:

```
godot --headless --path . --script res://tests/check_mission.gd
```

## Before the Play Store

Google Play needs a different file type (AAB) and a private signing key. Keep that key out of this repository: `.gitignore` already skips key files. The app's permanent ID is set to `com.statsheetgeeks.usair` in `export_presets.cfg`, and it can't be changed after the first release.

Fonts: Alfa Slab One and Barlow Semi Condensed, under the SIL Open Font License (in `fonts`).
