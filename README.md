# US Air

A vertical scrolling plane shooter for phones, made with [Godot](https://godotengine.org) 4.8. Android comes first and iPhone later.

Chapters 1 to 3 are playable from start to finish.

**Chapter 1: World War I, 1918**

| Mission | What's new |
| --- | --- |
| 1. St. Mihiel | Fly, dodge and shoot |
| 2. Balloon line | Fire bullets only work up close, and the guns get worse the longer you stay |
| 3. The Lost Battalion | Hold **DROP** to fly low, let go to drop supplies |
| 4. Meuse-Argonne | Tap an enemy to send your wingman after it, and keep three bombers safe |

**Chapter 2: World War II, 1941 to 1942**

| Mission | What's new |
| --- | --- |
| 1. Pearl Harbor | Ammunition runs out. Hold **LAND** over a grass strip to rearm |
| 2. Midway | Hold **TORPEDO** and keep still until the lines meet, then let go |
| 3. Guadalcanal | Hold **FIRE** to shoot, and never with Marines in the way |

**Chapter 3: World War II, 1943 to 1945**

| Mission | What's new |
| --- | --- |
| 1. Black Thursday | Push the **AIM** stick to point your turrets in any direction |
| 2. Escort to Berlin | The bombers move. Stop attackers before they get inside the white ring |
| 3. Normandy | Tap for rockets, hold and let go for a bomb. Bullets bounce off strongpoints and bridges |
| 4. Leyte | Shoot down diving planes before they reach the ships |
| 5. Enola Gay | Practice drops with wind and height, then a last flight with no enemies, score or medals. It ends before the release |

Every mission is open from the start while the game is being tested. A Mission Objective page comes before each one, with the story, what to do, how to fly it, and whether your bullets can hurt your own side.

**Difficulty** is picked on that page. Finishing a mission on one level unlocks the next level for that mission. Enola Gay has no difficulty levels.

| | Easy | Medium | Hard |
| --- | --- | --- | --- |
| Enemy rate of fire | normal | +15% | +30% |
| Enemy hit points | normal | +15% | +30% |
| Crates and repairs dropped | always | 50% | 25% |
| Checkpoints repair the plane | yes | no | no |

After being shot down, you restart at the last checkpoint with full health on every level.

## Open the game on your computer

1. Check your Godot version. It is shown in the Project Manager, the first window Godot opens. You need **4.8 or newer**, the standard version rather than the .NET one. [Download it here](https://godotengine.org/download).
2. On this repository's page, click the green **Code** button, then **Download ZIP**, and unzip it.
3. In Godot's Project Manager, click **Import**, choose the `project.godot` file in the unzipped folder, and open it. The first time takes a minute while Godot prepares the pictures and sounds.
4. Press **F5** (**Cmd+B** on a Mac), or the play button at the top right.

Drag with the mouse to fly, or use the arrow keys. **P** pauses. **Space** is the extra button: it works the red button in missions that have one, sends your wingman in Meuse-Argonne, and aims at the nearest enemy in Black Thursday.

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
| What appears in a mission, when and where, and how hard it is | the files in `missions` |
| A mission's story, objectives and how-to-play advice | `intro`, `objectives` and `guide` in its file in `missions` |
| How much harder Medium and Hard are | `LEVELS` in `scripts/sim.gd` |
| The list of missions | `MISSIONS` in `scripts/main.gd` |
| How strong each enemy is and what it scores | `scripts/enemies.gd` |
| Plane handling, rate of fire, the 3-hit limit | the top of `scripts/sim.gd` |
| Plane markings | `MARKINGS` in `scripts/art.gd` |

### Plane markings

Planes are drawn plain, and their markings are separate see-through pictures laid on top. Each folder in `art/markings` is one set:

- `generic` has plain colored stripes. The game uses this one now.
- `historic` has the roundels, crosses, stars and discs of each era.

To switch, change `"generic"` to `"historic"` in `scripts/art.gd`. To make a new set, copy a folder, repaint the pictures at the same size, and use the new folder's name.

## How it fits together

- `scripts/sim.gd` holds the rules. It doesn't draw anything.
- `scripts/view.gd` draws the battlefield, `scripts/screens.gd` the score and menus, and `scripts/sound.gd` plays the sounds.
- `scripts/main.gd` connects them and handles touch, pausing and saving.
- `tools/art-source` has the code that draws every picture and sound. It is only needed to redraw them.

To check that every mission can still be finished on every difficulty and the 3-hit rule holds (add `-- 05` to check only mission file 05):

```
godot --headless --path . --script res://tests/check_mission.gd
```

## Before the Play Store

Google Play needs a different file type (AAB) and a private signing key. Keep that key out of this repository: `.gitignore` already skips key files. The app's permanent ID is set to `com.statsheetgeeks.usair` in `export_presets.cfg`, and it can't be changed after the first release.

Fonts: Alfa Slab One and Barlow Semi Condensed, under the SIL Open Font License (in `fonts`).
