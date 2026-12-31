# VSAV_Training Player Manual

English | [日本語](PLAYER_MANUAL.ja.md)

This guide explains how to use VSAV_Training, a Vampire Savior training mode for Fightcade 2 / FBNeo. Practice offense, defense and execution with repeatable dummy actions and detailed timing displays. Menu labels are reproduced as they appear in the tool so you can find the corresponding settings.

This guide uses **PB (Push Block)**, matching the English UI. Menu options are shown by their on-screen names, such as `Show PB Counter`.

For **v11.7.47 / Fightcade 2's FBNeo / Japanese `vsavj` (970519 Japan)**. Installation instructions are for Windows. Unless stated otherwise, you control P1 and the dummy is P2.

[New here? Start with installation](#02-install) · [Practice defense: PB / GC](#sasquatch-pb-tutorial) · [Test offense: wake-up pressure](#wakeup-pressure-drill) · [Scope and verification](#verification-scope)

See the [README](../README.md) for a feature overview. This manual explains how to set up drills and interpret the results.

**New here? Complete [Section 1: Installation](#02-install) and [Section 2: Controls](#03-controls), then go to the [Section 3 tutorial](#sasquatch-pb-tutorial).** The comparison and “Choose what to practice” below can wait until you need them.

<a id="fork-comparison"></a>
<details>
<summary>Tick control and comparison with the original</summary>

This tool controls dummy inputs on internal frames (Ticks; see [11.1](#ticks-and-frames) for how they relate to displayed frames). It improves on the original version's ability to reproduce actions at the earliest possible moment and lets you specify actions on wake-up, after blocking and after landing. Alongside special-move reversals, you can make the dummy use light attacks or throws, jump or dash when it becomes able to act.

Action Steps builds on this control to define actions in internal frames. It supports individual responses, strings and complex combos, including definitions that can complete infinite combos for Bulleta (B.B. Hood) or Bishamon. Repeat these sequences to test your responses against more demanding offense.

Recording and playback operate in displayed frames; use Action Steps for drills that need Tick-level timing ([Section 5](#05-recording)). This tool adds Quick Recording, which records with `P1 Coin` and plays the recording back on the spot, and Recording Wizard, which makes it easy to capture an input sequence from start to finish.

For PB, you can check whether you delayed your input while still fitting six presses inside the window. For GC, you can see which inputs the game accepted and where you were late. For air guarding, you can see whether an interruptible gap existed, whether your press was well timed and who could act first after landing. This tool combines accurate dummy actions with detailed feedback on your response.

### Compared with the original

| Feature | Original | This tool |
|---|---|---|
| Counter actions and reversals | Specified inputs and character-specific move activation, with limitations on earliest timing at turbo speed and delays from entering motions | Input control in internal frames, with improved wake-up, post-block and landing timing; the start and the button press can also be varied at random each time |
| Move data | Frame Data uses displayed frames, giving unstable measurements at turbo speeds | Tick Data measures internal frames, with startup, active time, recovery and advantage conventions aligned with the frame data tables ([11.2](#tick-data)) |
| Building dummy behavior | Recording playback and individual counter actions | Record with Coin and play it back at once (Quick Recording); Recording Wizard simplifies recording; Action Steps defines Tick-based sequences, and Action Patterns saves, selects and shares them |
| PB practice | Input counter and success/failure statistics | Tick-by-Tick window history, simultaneous presses, late inputs and counts that include presses after activation; PB Stats shows averages and the success rate |
| GC practice | GC window in the input viewer | Tracks accepted commands, input intervals, expiry and contact during guard-pose persistence |
| Air-guard analysis | Frame Trap and Jump In readouts, among others | Dedicated Air Guard Gaps for gaps in air chains, actual interrupts, guard timing and landing advantage |

The distinction is **the precision of reproduced actions and the detail available to review your responses**, rather than the mere presence of features the original already had. `Runahead` must be set to `Disabled`. The `After` wait does not enter motions in advance, and the `Landing` wait's advance input depends on certain conditions; not every setting guarantees the earliest possible action in every situation. See [installation](#02-install) and [Action Steps](#06-steps).

</details>

## Contents

- [Start here: choose a drill and learn the displays](#01-purpose)

**Part 1: Get started**

- [1. Installation and first setup](#02-install)
- [2. Controls and position shortcuts](#03-controls)
- [3. Guided practice: PB and GC against Sasquatch](#sasquatch-pb-tutorial)

**Part 2: Set up your training opponent**

- [4. Dummy defense, recovery and counter actions](#04-dummy)
- [5. Record opponent actions](#05-recording)
- [6. Build actions with Action Steps](#06-steps)
- [7. Save, randomize and share Action Patterns](#07-patterns)

**Part 3: Practice**

- [8. Practice PB](#08-pb)
- [9. Practice guard cancels](#09-gc)
- [10. Practice recipes](#11-drills)

**Part 4: Analyze**

- [11. Read move data and gaps](#10-data)
  - [11.2 Tick Data](#tick-data)
  - [11.3 Meaty Timing](#meaty-timing)
  - [11.4 Frame Meter](#frame-meter)
  - [11.5 Action Timeline](#action-timeline)
  - [11.6 Air Guard Gaps](#air-guard-gaps)
  - [11.7 Chain Trainer](#chain-trainer)
  - [11.8 Reversal Trainer](#reversal-trainer)

**Appendix**

- [12. Display and game settings](#12-options)
- [13. Saving, backups and updates](#13-save)
- [14. Troubleshooting](#14-troubleshooting)
- [15. Glossary and reference version](#15-reference)

<a id="01-purpose"></a>
## Start here: choose a drill and learn the displays

**In this chapter, pick the drill you want and find the chapter to read first.** Choose by whether you want to practice defense, offense, command inputs, or move data.

### Choose what to practice

**Practice defense**

| Goal | Feature | Where to start |
|---|---|---|
| Improve PB execution | `Show PB Counter`, `Show PB Stats` | [Section 8](#08-pb) |
| Find out why a GC failed | GC Command Trainer, input history | [Section 9](#09-gc) |
| Track your GC success rate on the 1P and 2P sides | `Show GC Stats` | [Section 9.4](#gc-stats) |
| Defend against offense with varied timing | `Random Start Wait`, `Random Delay` | [4.4](#dummy-button-timing) |
| Examine interrupts and landing after air guarding | Air Guard Gaps | [11.6](#air-guard-gaps) |
| See how many Ticks early or late your reversals are | Reversal Trainer | [11.8](#reversal-trainer) |

**Test your offense**

| Goal | Feature | Where to start |
|---|---|---|
| Test combos and pressure strings | Dummy stance, blocking and health recovery; `Guard = After Hit Guard` to check that a combo connects | `Dummy`, `Gauge`, [4.1](#dummy-guard-mode) |
| Check whether chains and links connected, and their windows | Chain Trainer | [11.7](#chain-trainer) |
| Find out which gap in a string the dummy can break through | `Guards Before Action` | [4.2](#guards-before-action) |
| Find out whether the dummy can break through a jump attack or an air chain | `After Air Guard` | [4.2](#after-air-guard) |
| Check the timing of wake-up pressure | Dummy counter actions, Meaty Timing | [Wake-up pressure drill](#wakeup-pressure-drill) |
| Measure how long a setup takes | Action Timeline | [11.5](#action-timeline) |
| Retry the same situation | Save and restore a state | [5.5](#save-state) |
| Study option selects on a side switch | `Auto-Flip Inputs on Side Switch` | [Section 10.F](#side-switch-os) |
| Check whether an attack hit unblockably | `Show Unblockable` | [11.9](#show-unblockable) |

**Practice command inputs**

| Goal | Feature | Where to start |
|---|---|---|
| Perform sequence supers such as Darkness Illusion consistently | Seq. Command Trainer | [Section 10.G](#command-trainer) |

**Examine moves**

| Goal | Feature | Where to start |
|---|---|---|
| See startup, active time, recovery and advantage as numbers | Tick Data | [11.2](#tick-data) |
| See startup, active frames, invulnerability and recovery as colored bars | Frame Meter | [11.4](#frame-meter) |

**Set up your training opponent** ([how the dummy works](#dummy-model))

| Goal | Feature | Where to start |
|---|---|---|
| Make the dummy challenge on wake-up or after blocking | Individual counter actions, Action Steps | `Dummy > Guard Action Type` |
| Repeat offense seen in matches | Recording and looping | `P1 Coin` ([5.1](#quick-recording)), `Recording > Recording Wizard` |
| Specify a dash into an attack precisely | Action Steps | [Section 6](#06-steps) |
| Randomize several offensive sequences | Recording slots, Action Patterns | [Section 5](#05-recording), [Section 7](#07-patterns) |

<a id="screen-map"></a>
### The screen

Show only the displays for the drill you are practicing; they are easier to read that way. The PB and GC displays can also be shown together.

**Practicing PB** (`Show PB Counter` and `Show PB Stats` on the `Trainer` tab)

![The screen while practicing PB. The numbers match the table below](images/screen_map_pb.png)

| No. | Display | What it shows | More |
|---|---|---|---|
| 1 | PB Count line | Your PB presses and where in the 14-Tick window you pressed | [Section 8](#08-pb) |
| 2 | Pressed-button list | The buttons you pressed in the window; `TECH HIT` marks the press that activated PB | [Section 8](#08-pb) |
| 3 | PB Stats | Your PB success rate and averages | [8.3](#pb-stats) |

**Practicing GC** (`Show GC Command Trainer` and `Show GC Stats` on the `Trainer` tab, `Show Scrolling Input` on the `Display` tab)

![The screen while practicing GC. The numbers match the table below](images/screen_map_gc.png)

| No. | Display | What it shows | More |
|---|---|---|---|
| 4 | GC Command Trainer | The GC directions and buttons the game accepted, their intervals and the result | [Section 9](#09-gc) |
| 5 | GC Stats | Your GC success rate and input time, split into the 1P and 2P sides. Top left while PB Stats and the other top-left displays are off, bottom right otherwise | [9.4](#gc-stats) |
| 6 | Input bar | Your inputs, with the guard and GC marks (`G`, `GC`, `SUCCESS`) | [9.3](#gc-timing) |
| 7 | P2 inputs (`Show P2 Inputs`) | The dummy's inputs | [Section 12](#12-options) |

**Examining your offense** (`Tick Data` on the `Trainer` tab, with `Show Meaty Timing` under it on by default; `Frame Meter` on the `Display` tab)

![The screen while examining offense. From the top: Tick Data, Meaty Timing and Frame Meter](images/meaty_timing.png)

| Position | Display | What it shows | More |
|---|---|---|---|
| Top two rows | Tick Data | Startup, active time, recovery and advantage, in Ticks | [11.2](#tick-data) |
| Third row | Meaty Timing | How many Ticks after the opponent's recovery, and on which active Tick, your attack connected | [11.3](#meaty-timing) |
| Bar at the bottom | Frame Meter | Both players' states, one tile per Tick; P1 on the upper row, P2 on the lower | [11.4](#frame-meter) |

# Part 1: Get started

From installation to your first drill.

<a id="02-install"></a>
## 1. Installation and first setup

**In this chapter, set up a separate FBNeo installation for training and run the first check.** Once setup is done, you can start practicing with the tutorial in chapter 3.

### 1.1 Requirements

- FBNeo included with Fightcade 2.
- This project's `run_vsav_training.bat` and the **entire `scripts` folder**.
- Your own game ROM files. **This project does not include ROMs.**

The launcher starts the Japanese `vsavj` set. First make sure the game runs in FBNeo on its own. If files are missing, check the missing-file list shown by FBNeo.

### 1.2 Create a separate FBNeo installation for training

**Set `Video > Runahead` to `Disabled` in FBNeo itself.** With Runahead enabled, the dummy cannot reproduce reversal timing correctly.

If you also play matches through Fightcade, **copy the entire `emulator/fbneo` folder and install the training mode in that copy** to avoid forgetting to switch settings. Copy everything under the FBNeo folder, not just the executable or scripts. Keep separate executables and settings for matches and training.

1. Close Fightcade and FBNeo.
2. Copy Fightcade's entire `emulator/fbneo` folder to another location, such as `C:/VSAV_Training/fbneo`.
3. Download the latest zip from [Releases](https://github.com/vampiresavior001/VSAV_Training/releases/latest) and extract it.
4. Put `run_vsav_training.bat` and `scripts` in the **copied fbneo folder**. The batch file must sit next to the copied `fcadefbneo.exe`.
5. Double-click `run_vsav_training.bat` **in the copy**.
6. In your training copy of FBNeo, select **`Video > Runahead > Disabled`** from the emulator menu. The original settings were copied too; copying the folder alone does not disable it.
7. Fully close FBNeo, start it again through the copied batch file and confirm that `Disabled` is selected under `Video > Runahead`.
8. Open `Input > Map Game Inputs` and assign game controls and the functions below.

If Runahead is still enabled, this red warning flashes at the top of the screen once the match has been running for a moment. It is inferred from the number of re-run Ticks, so it does not appear right after launch; check the setting in the menu itself. If you see the warning, select `Video > Runahead > Disabled` and restart FBNeo.

![The warning shown while Runahead is enabled: RUN-AHEAD DETECTED and the share of Ticks being re-run](images/runahead_warning.png)

**To play in full screen, check `Video > Blitter options > Windowed Fullscreen`**, then switch with `Video > Toggle fullscreen mode` (`Alt+Enter`). Without the check, FBNeo uses its older full-screen mode, and the Windows dialogs used to name, export and import patterns cannot appear over it.

![FBNeo's Video menu: Blitter options > Windowed Fullscreen checked, and Toggle fullscreen mode (Alt+Enter)](images/fbneo_windowed_fullscreen.png)

Launch matches through your usual Fightcade installation and training through the copied batch file. A shortcut named “VSAV Training” helps distinguish the two.

For a fresh installation, use a short path with no non-ASCII characters (such as Japanese) to avoid problems with Lua file access. Spaces in the path are fine. Before updating, follow the [backup instructions](#13-save).

**Always assign `Lua Hotkey 1` and `P1 Coin`: neither has a menu equivalent.** The other shortcuts can be replaced by the menu operations below.

| FBNeo input entry | Function | Menu alternative |
|---|---|---|
| `Lua Hotkey 1` | Open/close the training menu | No alternative — **required** |
| `Lua Hotkey 2` | Restore positions by holding a direction and pressing the hotkey | In `Dummy > Position`, use Left/Right to choose a layout. LP restores it again; HP also closes the menu |
| `Lua Hotkey 3` | Toggle looping for recorded inputs | In `Recording > Looped Playback`, use Left/Right to switch between `yes` and `no` |
| `Lua Hotkey 4` | Return to character select | Select `Game > Return to Character Select` and press Right or LP |
| `Volume Up` | Save the state (press twice) / restore it (press once) | Save with `Recording > Save State` (Right or LP, then `Yes`). Restore with `Recording > Restore State` (the menu closes first) |
| `Volume Down` | Start/stop playback | Select `Recording > Play Recording` and press Right or LP. Activate it again to stop |
| `P1 Coin` | During a match, start/finish a recording (Quick Recording); with `Quick Recording = no`, switch which character you control. Choose a stage at character select | No alternative — **required** |

Open the menu with `Lua Hotkey 1`. With a tab name selected, use Left/Right to switch tabs, then Up/Down to select an item. LP means light punch. `>` means “tab > item.”

**To record through the menu:** choose a slot in the wizard, release all inputs, then start moving to begin recording. Finish your action and release the controls. Recording ends automatically after about two seconds of no input while the dummy is free to act. On the confirmation screen, select the save option and press LP. Use `P1 Coin` if you want to decide when recording starts and stops ([5.1](#quick-recording)).

Recording's `Looped Playback` and Action Steps' `Loop Steps` are separate settings. See the [recording instructions](#05-recording) for details.

`Volume Up / Down` are **entries in FBNeo's input mapping**, not instructions to change Windows audio volume.

Configure P2's game inputs as well as P1's; check these if input behavior is unusual. You can map the functions to arcade-stick or controller buttons.

### 1.3 First check

Start the copied training installation. Before proceeding, confirm that `Disabled` is selected under `Video > Runahead`.

1. Choose your character and the dummy, then wait for the match to begin. After P1 is selected, P1's controls can also select P2.
2. Open the menu with `Lua Hotkey 1`.
3. Set `Dummy > Guard = All Guard` and `Random Guard % = 100%`.
4. Leave `Guard Action Type = None`.
5. Close the menu and attack to confirm that the dummy blocks.

**Selecting `All Guard` alone is not enough. If `Random Guard %` is `0%`, the dummy will not auto-block.** The row turns orange as a reminder.

<a id="03-controls"></a>
## 2. Controls and position shortcuts

**In this chapter, learn how to open the menus and quickly restore positions while practicing.** Once you know the position shortcuts, you can repeat the same situation as many times as you like.

### 2.1 Menu navigation

| Context | Controls |
|---|---|
| Tab names at the top | Left/right switches tabs; up/down moves to the item list |
| Item list | Up/down selects an item; left/right changes its value; HP returns to the tabs at the top |
| Items with a detail screen | Right or LP opens it; follow the control guide at the bottom |
| Ordinary settings | MP resets that item to its default |
| Open/close menu | `Lua Hotkey 1` |

LP/MP/HP mean light/medium/heavy punch; LK/MK/HK mean light/medium/heavy kick.

Items are listed in one column, with the help text for the selected item on the right. `Display > Language`, the first row of that tab, switches the whole menu to Japanese. To return to English, press left on the same row, shown there as `言語（Language）`. On a tab with more items than fit, the list scrolls with the cursor; the bar beside it shows which part you are looking at.

Moving beyond either end of a list also returns to the tab selection. Holding up or down stops there; let go and press again to move back into the list. On `Dummy > Position`, HP does something else: it reapplies the arrangement and closes the menu. MP has different meanings in different screens: it toggles a pattern's selection in Action Patterns and restarts recording from the recording confirmation screen. Follow the on-screen control guide.

An indented row is a setting of the nearest less-indented row above it, its parent. Most such rows appear or disappear with the parent's value (for example, `Frame Meter = yes` displays three additional settings indented beneath it).

`Reset This Tab` on `Display`, `Trainer` and `Analysis` resets all settings on that tab. A confirmation dialog opens with `Cancel` selected. This also resets any child settings hidden because their parent setting is OFF. `Language` is left as it is.

<a id="menu-pause"></a>
**While the menu is open during a match, the game is paused.** Characters, projectiles, the round timer and stun do not advance; closing the menu resumes game processing. The music keeps playing.

Anything in progress when the menu opens is handled as follows once it closes:

| When the menu opens | After it closes |
|---|---|
| The dummy is waiting to perform a counter action after waking up, being hit or blocking (including waits such as `Random Start Wait`) | Kept: it comes out as usual. Neither the wait nor the chosen action changes |
| Action Steps or Action Patterns have reached their second step or later, or `Loop Steps` or Specified's `Loop` is mid-repeat | Ended: not resumed. They start again on the next trigger |
| Recording (such as Quick Recording, [5.1](#quick-recording)), recording playback (including `Looped Playback`), the `Loop Interval (Frames)` wait and the `Refill Timer (seconds)` life refill | Resume from where they stopped |

- Only the game's own processing is stopped, not FBNeo, so the menu still works from an arcade stick or controller.
- If you change the counter-action settings during a knockdown, that wake-up uses the new settings (if you open the menu just before the wake-up, the old ones may still be used).
- While a position reset (such as `Dummy > Position`) is moving the characters, the game runs until they are in place, then pauses again.
- `Recording > Save State` from the menu saves the paused scene ([5.5](#save-state)).
- If the game fails to stay paused (the Tick counter or a character moves while paused), menu pausing is turned off for the rest of the session. With `Display > Recording GUI = yes`, a notice appears for about two seconds under the box at the top left once the menu closes (the same place as in [5.5](#save-state)).

### 2.2 Controlled side and character select

- During a match, `P1 Coin` hands you the dummy (P2) and starts recording. Press it again to finish: you are back on P1 and the recording plays ([5.1](#quick-recording)).
- With `Quick Recording = no`, `P1 Coin` only switches which character you control. In that case you cannot switch during recording playback; stop playback first.
- Use `Lua Hotkey 4` or `Game > Return to Character Select` to choose characters again.
- Returning to character select stops playback and clears the saved state ([5.5](#save-state)), input history and previous PB/GC readouts.

### 2.3 Quickly restore positions

During a match, hold the following direction and press `Lua Hotkey 2`. Left and right here mean screen directions.

| Direction | Arrangement |
|---|---|
| Neutral | Center, you on the left and dummy on the right |
| Down | Center, you on the right and dummy on the left |
| Left | Left corner, dummy against the wall |
| Down-left | Left corner, you against the wall |
| Right | Right corner, dummy against the wall |
| Down-right | Right corner, you against the wall |

Corner arrangements place the characters next to each other. Center arrangements restore round-start spacing. Wait until repositioning finishes before acting.

You can also use `Dummy > Position`. In its diagram, `1` is you, `2` is the dummy and `|` is a wall.

- Left/right: choose an arrangement.
- LP: reapply the selected arrangement.
- HP: reapply it and close the menu.
- MP: reset to `Off`. `Off` leaves positions unchanged.

<a id="sasquatch-ag-tutorial"></a>
<a id="sasquatch-pb-tutorial"></a>
## 3. Guided practice: PB and GC against Sasquatch

Make Sasquatch perform short-dash LP, then practice PB (Push Block) and GC (Guard Cancel) against it. Complete [installation and input mapping](#02-install) first.

- **Succeed against one fixed attack:** Import the included pattern in steps 1–2, then try [PB (step 3)](#tutorial-pb) or [GC (step 4)](#tutorial-gc). **You can start practicing at this point.**
- **Make your inputs consistent:** Repeat the same attack. For PB, aim to fit six presses within the window even when starting late; for GC, aim for a consistent success indicator. Enable looping in [step 5](#tutorial-loop).
- **Practice on both sides:** Keep the setup the same and practice facing each direction. For GC, compare success rates with [GC Stats](#gc-stats).
- **Mix timing and attacks:** Once consistent, practice with [varied start or attack timing](#tutorial-varied-timing) or [two randomly selected attacks](#tutorial-mixed-patterns).

An imported pattern is saved for next time. If you build your own sequence, save it as a pattern in [step 6](#tutorial-save).

### Step 1: Prepare the counter action

Choose your character for P1 and **Sasquatch** for the P2 dummy. Face each other on the ground, initially close enough for both attacks to reach. Open the menu with `Lua Hotkey 1` and configure `Dummy`:

| Option | Setting |
|---|---|
| `Guard` | `All Guard` |
| `Random Guard %` | `100%` |
| `Guard Action Type` | `Reversal - Action Patterns` |
| `Random Guard Action %` | `100%` |
| `Random Start Wait` | `0` (default: no additional random wait) |
| `Loop Steps` | `no` (start with one response at a time) |

`Random Guard %` controls blocking probability; `Random Guard Action %` controls the response probability. Set both to 100% to keep the drill consistent.

### Step 2: Import short-dash LP

Keep Sasquatch as the dummy, as set in Step 1.

1. Open `Reversal Action Patterns`.
2. Choose `Import from a File` and import `scripts/patterns/Sasquatch_Short_LP.json` from the release.
3. Press MP on `Short LP` in the list to mark it `[x]`. Uncheck any other selected patterns.

   The imported pattern is already saved. You do not need the save procedure in Step 6.

   ![The Dummy tab after the import: Reversal Action Patterns : Sasquatch : 1/1 (1 of 1 saved is ticked)](images/tut_patterns_imported.png)

<a id="tutorial-check"></a>
Close the menu, make Sasquatch block a ground attack from P1, then immediately block his response.

**Check: Setup is complete when the dummy responds with short-dash LP. Try either PB or GC next.**

This response can also trigger after the dummy is hit or wakes up. Start with a blocked attack to keep the situation consistent.

<details>
<summary>Optional: Build the same action in Action Steps</summary>

Switch to `Guard Action Type = Reversal - Action Steps` and follow the steps below. Then continue to the drills; use [Step 6](#tutorial-save) to save your sequence as a pattern.

![The Dummy tab before building the action, with Guard Action Type set to Reversal - Action Steps](images/tut_dummy_setup.png)

This image shows the setup before building the action manually, with `Reversal Action Steps` at `1 step`. It reads `Empty` if nothing has been saved yet.

Open `Reversal Action Steps` with Right or LP and create **only these two steps**. To preserve an existing definition, save it in [Action Patterns](#07-patterns) first.

| Step | Action selection | Wait | Other settings |
|---|---|---|---|
| 1 | `Dash > Forward Cancel` | `Auto (Fastest)` | Cancels the forward dash |
| 2 | `Attack`, with Button `LP` | `Auto (8)` | Direction `Neutral` (no Hold row appears) |

1. For step one, select `Action > Dash > Forward Cancel`. Leave Wait at its default, `Auto (Fastest)`.

   Find `Forward Cancel` under `Action > Dash`.

   ![STEP 1 > Action > Dash with Forward Cancel under the cursor](images/tut_action_dash_cancel.png)

2. Use `+ Add Step` to add step two. Under Wait, **select `Fastest (8)`**. It will appear as `Auto (8)` after editing. This is different from manually entering a fixed `8 Ticks` wait.

   The line below the Wait list describes the selected option. For step one, `Auto (Fastest)` is the lowest value under `Fixed Ticks`.

   ![Step two's Wait screen with Fastest (8) under the cursor](images/tut_wait_fastest8.png)

   `Auto (8)` is the wait from the dash to the LP input. It does not mean LP has eight-Tick startup.

3. Check that both steps have `Random Delay = 0`. When your list matches the one below, select **`Save`**.

   ![The finished list: Auto (Fastest) Dash : Forward Cancel, then Auto (8) Attack : LP](images/tut_steps_list.png)

   After saving, the Dummy tab shows `Reversal Action Steps : Sasquatch : 2 steps`.

   ![After Save, the Dummy tab reads Reversal Action Steps : Sasquatch : 2 steps](images/tut_steps_saved.png)

</details>

<a id="tutorial-ag"></a>
<a id="tutorial-pb"></a>
### Step 3: Practice PB against the LP

Open the menu and configure these readouts and practice settings:

| Location | Setting |
|---|---|
| `Trainer > Show PB Counter` | `yes` |
| `Trainer > Show PB Stats` | `yes` |
| `Game > P1 Min PB Presses` | `Normal` (practice with ordinary activation rules) |

Close the menu, make the dummy block your attack to trigger short-dash LP, then use PB against it. Use PB Counter and PB Stats to check, for example, whether you delayed your first press and still fit six valid presses within the window.

![PB Counter and PB Stats for reviewing PB timing and practice results](images/pb_counter_stats.png)

- First fit **six valid presses inside the window**. Pressing several buttons on the same Tick counts as a single PB input.
- Green means PB activated. Keep pressing to complete six even if it activates earlier. Post-activation presses remain in the counter so you can check that you completed the sequence.
- Once consistent, delay your first press relative to `Guard`. Aim to **start as late as possible while fitting six presses into the 14-Tick window**.

If you fall short of six valid presses, check for simultaneous presses or inputs after the window closes. See [Section 8](#08-pb) for the readouts and counting rules.

**Check: Complete six valid presses inside the window, even if PB activates before the sixth.**

<a id="tutorial-gc"></a>
### Step 4: Practice GC against the same LP

Keep the dummy settings unchanged and practice your character's GC against the same LP. Leave `Loop Steps = no` and enable these readouts:

| Location | Setting |
|---|---|
| `Display > Show Scrolling Input` | `yes` |
| Its child option `Show GC Trainer` | `yes` |
| `Trainer > Show GC Command Trainer` | `yes` |

You can leave PB Counter / PB Stats enabled. GC Command Trainer sits to the right of PB Stats.

1. Make Sasquatch block P1's attack to trigger the short-dash LP response.
2. Block the LP and enter **the GC command for your P1 character**.
3. Check `Success` in the trace or `SUCCESS` in the input history. **Activating GC and hitting the opponent with that move are separate outcomes.** First practice the input using the success indicator as your reference.

   ![Demitri guard-cancels Sasquatch's LP: the trace reads Success 14t and the input bar SUCCESS 14t](images/tut_gc_success.png)

   This example shows a successful GC with Demitri. **Orange highlights alone do not mean failure.** Use the GC command for your own character.

4. If it fails, check whether you blocked, whether the directions were accepted in order and whether the final button was pressed in time. Adjust one part of your input at a time. See [Section 9](#09-gc) for the readouts.

**Once comfortable, practice on both sides:** Set `Trainer > Show GC Stats = yes` and compare your success rate against the same attack on each side. Review failed attempts on your weaker side in the trace, adjust your input and try again ([Section 9.4: GC Stats](#gc-stats)).

<details>
<summary>Read the timing values in this GC example</summary>

The trace shows → 7t, ↓ 4t, ↘ 4t and the buttons 0t (on the same Tick as ↘), then `Success 14t`. The input bar also shows `SUCCESS 14t`. Orange highlights help identify slow inputs. See [Section 9](#09-gc) for the full guide.

</details>

**Check: `Success` / `SUCCESS` means the GC activated.**

### When ready: repeat, save and vary the offense

**The first drill is complete.** Once you have tried either PB or GC, you can keep practicing under the same conditions. Continue below when you want to expand the drill.

<a id="tutorial-loop"></a>
#### Step 5: Repeat short-dash LP and practice PB or GC

After practicing one response at a time, change these `Dummy` settings:

| Option | Setting |
|---|---|
| `Loop Steps` | `yes` |
| `Loop Wait` | `Auto (Landing)` |

![Loop Steps : yes and Loop Wait : Auto (Landing), with the description of both Auto choices](images/tut_loop_landing.png)

`Loop Wait` is indented directly under `Loop Steps`.

Close the menu and make the dummy block another attack to start the first response. **Enabling Loop alone does not start the first pass.**

Landing wait enters the required directions before the dummy lands, timing the final dash input to coincide with landing. Use it to practice against repeated short-dash LPs starting as early as possible on landing. `Auto (After)` starts inputs only once the dummy can act and does not produce the same timing. See [Section 6](#06-steps) for conditions that can prevent landing prediction.

Block the repeated LPs and perform consecutive push blocks. Check whether you can maintain six presses and delayed timing across repeated attempts. After PB pushes the dummy away, it approaches again with short dashes, so keep responding to its offense.

You can practice GC against the same repeated offense. Choose PB or GC for each attempt; when practicing GC, check `Success`. If a GC hit or another interaction changes the situation or spacing, reset the situation and trigger the response again.

To stop looping, open the menu and set `Loop Steps = no`. To disable counter actions too, set `Guard Action Type = None`.

<a id="tutorial-save"></a>
#### Step 6: Save it as `Short LP`

Save the base sequence you built manually as `Short LP`. If you are using the included pattern as-is, skip this procedure and go to [the optional timing drill](#tutorial-varied-timing).

1. Set `Random Delay = 0` on both steps and select `Save` in Action Steps. Also check that `Random Start Wait = 0`.
2. Switch `Dummy > Guard Action Type` to `Reversal - Action Patterns`.
3. Open `Reversal Action Patterns` and choose **`Add from current Steps`**.
4. Enter **`Short LP`** in the separate name window and confirm. This copies your currently saved Steps.
5. Mark only `Short LP` as `[x]` in the list. MP toggles whether a pattern is selected.

   ![The pattern list showing [x] 01 Short LP](images/tut_patterns_ticked.png)

6. Keep `Random Guard Action % = 100%` and make the dummy block your attack to test it. Use `Loop Steps = no` for individual responses, or `yes` with `Auto (Landing)` for repeated practice.

**Check: Select `Short LP` and trigger a response. If the saved short-dash LP plays, you are done.**

This is a copy: editing the pattern later does not change the original Action Steps. Check Loop settings separately from these two steps.

**With random waits set to 0 and only `Short LP` selected, you can practice against fixed timing.** Save other offensive sequences and mark several `[x]` to select one at random for each time the dummy has an opportunity to respond ([optional drill](#tutorial-mixed-patterns)). This takes the drill from PB and GC against a known action to reacting to different attack sequences.

<details>
<summary>Show import screens and help with the name window</summary>

Switch `Guard Action Type`.

![The Dummy tab with Guard Action Type switched to Reversal - Action Patterns](images/tut_patterns_type.png)

Choose `Add from current Steps`.

![The empty pattern list with Add from current Steps under the cursor](images/tut_patterns_add.png)

Enter the name in the separate window. The game pauses until you close it.

![The Pattern Name window with Short LP typed in](images/tut_pattern_name.png)

If the emulator covers the name window, it comes back in front automatically; click it to type. FBNeo's older full-screen mode cannot show it. Enable `Video > Blitter options > Windowed Fullscreen` (see [installation](#02-install)).

</details>

<a id="tutorial-varied-timing"></a>
#### Optional: Practice against varied timing

If you disabled counter actions, restore `Guard Action Type = Reversal - Action Patterns` and mark only `Short LP` as `[x]`. Make the dummy block your attack and check that it responds.

Once consistent against fixed timing, change one of the following at a time.

- **Vary the start:** Use `Short LP` and gradually increase `Random Start Wait`. You do not need to edit the pattern.
- **Vary the LP timing:** Set `Random Start Wait = 0`. Use `Copy` in Action Patterns to duplicate `Short LP`. The copy appears right under the original with the same name and the same `[x]`; use `Rename` to call it something like `Short LP Varied`. Gradually increase `Random Delay` on the copy's attack step only, then save it.

When using the copy, mark only that pattern `[x]` and uncheck the original `Short LP`. Confirm that the intended short-dash LP still comes out before practicing PB or GC. See [Section 4.4](#dummy-button-timing) for the settings.

To return to fixed timing, set `Random Start Wait = 0` and select only the original `Short LP`.

<a id="tutorial-mixed-patterns"></a>
#### Optional: Have the dummy choose between two attacks

Set `Dummy > Guard Action Type = Reversal - Action Patterns` and `Loop Steps = no` to check one response at a time.

`Long LP > MP`, the partner to `Short LP`, is also included. It is a full forward dash (no cancel) into LP, then MP after a gap. The gap is set to make jumping out difficult.

1. Open `Reversal Action Patterns` and use `Import from a File` to import `scripts/patterns/Sasquatch_Long_LP_MP.json` from the release. It appears under `Short LP` in the list.
2. Mark only `Long LP > MP` as `[x]` and check that `Random Start Wait = 0`. Make the dummy block your attack and check that it dashes in with LP into MP.

   ![Action Steps for Long LP > MP: Dash : Forward, Auto (0) Attack : LP, +26t Attack : MP](images/tut_sasquatch_long_lp_mp_steps.png)

   The third step's `+26t` inputs MP 26 Ticks after LP. It is a fixed gap, not `Auto (Chain)`.

3. Mark both `Short LP` and `Long LP > MP` as `[x]`. On each counter opportunity, one of the two is chosen at random. The same one can come up several times in a row.

   ![The pattern list with only Short LP and Long LP > MP marked [x]](images/tut_sasquatch_patterns_mixed.png)

**This moves you from practicing against one fixed sequence to reading which attack is coming and responding to it.**

To return to `Short LP` alone, uncheck `Long LP > MP` and leave only `Short LP` marked `[x]`.

### What to try next

- **Find why PB or GC failed:** [Read PB results and improve your inputs](#08-pb) / [Read GC results and improve your inputs](#09-gc).
- **Practice against another character or offensive sequence:** [Record actions](#05-recording) / [Build a sequence in Steps](#06-steps) / [Manage multiple patterns and run them at random](#07-patterns).
- **Test your own pressure and wake-up setups:** [Practice recipes](#11-drills) / [Read move data and gaps](#10-data).

# Part 2: Set up your training opponent

Set up the dummy's actions for the situation you want to practice.

<a id="dummy-model"></a>
**When something triggers it, the dummy performs the action you set.** The triggers are mainly blocking, being hit and waking up (which ones apply depends on the type; see [4.2](#dummy-guard-action)). There are three main ways to build the action, all chosen under `Dummy > Guard Action Type`:

- **Specify one move:** `Reversal / Counter Attack - Specified` ([4.3](#dummy-normal-response), [4.4](#dummy-button-timing))
- **Play a recording:** `Reversal / Counter Attack - Recording` ([Section 5](#05-recording))
- **Build a sequence:** `Reversal - Action Steps`, `Reversal - Action Patterns` ([Section 6](#06-steps), [Section 7](#07-patterns))

**Not sure where to start? Expand in this order.** First record with `P1 Coin` and play it back at once ([5.1](#quick-recording)). Move to Action Steps when you need Tick-level precision, and to Action Patterns when you want to mix several attacks. To have the dummy perform a single move, Specified is the simplest.

Building an action does not start it; it starts when a trigger comes. To repeat Steps or Patterns continuously, use `Loop Steps`. Recordings alone can also be played right away with `Recording > Play Recording`, without waiting for a trigger, and repeated with `Looped Playback`.

<a id="04-dummy"></a>
## 4. Dummy defense, recovery and counter actions

**In this chapter, set what the dummy does after blocking, after being hit, and on wake-up.** Choose anything from a single counter attack to Action Patterns, depending on the precision you need.

### 4.1 Basic defense settings

| Option | Meaning |
|---|---|
| `Pose` | Direction held normally: `None`, crouching, forward/back or jumping directions |
| `Wakeup` | Movement on recovery from knockdown: `None`, `Towards` (towards you), `Away` (away from you) or random choices. The direction follows where you are, even when the dummy lies facing away from you |
| `Random Throw Tech %` | Throw-tech probability: `0% / 25% / 50% / 75% / 100%` |
| `Auto Mash` | Mashing during grabs (either side) and during hit reactions that mashing shortens: `Off / Normal / Fast / Fastest` |
| `Guard` | Blocking method |
| `Random Guard %` | Probability of blocking with the applicable guard methods: `0% / 25% / 50% / 75% / 100%` |

`Random Throw Tech %` defaults to `100%`. Set it to `0%` when examining throws without automatic techs.

<a id="grab-mashing"></a>
**`Auto Mash` recreates an opponent who mashes.** Use it to check a grab's damage, how long an escape takes, or the duration of a hit reaction that mashing shortens. It works whether the dummy is grabbing, being grabbed or in such a hit reaction.

Select it at `Dummy > Auto Mash` (default `Off`). It works only in situations where the game reads mashing. ROM analysis confirmed three routines that do:

- Grabs: the grabbed character's escape and the grabbing character's extra inputs
- A routine that shortens the remaining time of a hit reaction: special hit reactions, such as those caused by projectiles
- A routine that advances a hit reaction's animation: also special hit reactions

Ordinary throws and ordinary hitstun are not covered. Among special hit reactions, it has been confirmed to work against Demitri's Chaos Flare, Bishamon's Karame Dama, Sasquatch's Big Branch, Aulbath's Water Jail and Q-Bee's `QJ` (developer's recordings). The hit reaction from Aulbath's poison gas is not shortened by mashing: in the developer's recordings, neither routine that reads mashing ran during it, so the dummy does not mash there. Other moves have not been checked yet.

| Value | Input |
|---|---|
| `Normal` | Switches between PPP + up and KKK + down every 7 Ticks |
| `Fast` | Switches between PPP + up and KKK + down every 4 Ticks |
| `Fastest` | Switches between PPP + up and KKK + down every Tick |

- `Display > Show Mash Meter` shows the remaining count over the character's head: `Mash Escape` over a grabbed character and `Mash Recovery` over one in a hit reaction that mashing shortens. It is drawn as a cyan bar with the game's own remaining count, not seconds or Ticks. It also works with `Auto Mash = Off`. The old `Analysis > Show Mash Timer` setting carries over.
- A grab's count is what the grabbed character has left to break free; some moves end the grab with count left. A hit reaction whose remaining amount cannot be read shows only `Mash Recovery -`, with no bar.
- If the display is turned on partway through, the bar treats the first count it sees as full.
- Auto Mash does not input while you control P2, while a recording plays or is being made, during the Recording Wizard, or while the menu is open. `Show Mash Meter` still observes and displays those states.
- When the dummy is grabbed, previously queued counter actions (Action Steps, Specified and so on) are canceled, so that a stale one does not come out after the dummy is released.
- When the dummy grabs, its own action keeps running; only its input during the grab is replaced.
- In a special hit reaction, queued counter actions are kept. While a counter action's inputs are being sent after the dummy recovers, or while Action Steps remain to be run, mashing pauses and the counter action takes priority.
- The throw-tech input from `Random Throw Tech %` is also replaced by the mashing during the grab.
- Mashing starts once the grab or hit is detected, so it misses the game's first check.

<details>
<summary>How the inputs are chosen</summary>

- `Fastest` gives the most presses the game counts. The grab's remaining time goes down by random amounts, so it is not always the fastest escape.
- The directions are up and down only. Forward or back pressed with a medium or heavy button can tech the grab.
- Each time the game checks, it counts one new direction press and one new button press. Three buttons at once count the same as one.
- The amount removed each time is random, taken from tables in the ROM. For grabs it averages 1.66 for both directions and buttons. For the time left in a special hit reaction it averages 4.25 per direction and 7.09 per button, so buttons remove more.

</details>

<a id="dummy-guard-mode"></a>

| `Guard` value | Behavior and use |
|---|---|
| `None` | No automatic guard. A backward `Pose` can still cause blocking through that held input |
| `Stand Block` | Holds back when an attack approaches; does not automatically choose low blocking |
| `All Guard` | Crouches for lows, stands for overheads/jump attacks and follows `Pose` for attacks blockable either way. Against Bishamon's Enma Seki it crouches from the move's start (the stone that hits shows up only just before it hits) |
| `Auto Guard` | Directly uses the game's guard flag. It blocks without holding back, and standing or crouching does not matter, so do not use it to validate unblockables |
| `Push Block (All Light / Medium / Heavy)` | Blocks like `All Guard` and performs a push block of the selected strength |
| `After Hit Guard` | Takes the first hit, then blocks like `All Guard`. A gap in a combo gets blocked, so you can check whether it really connects |
| `First Guard Only` | Blocks only the first attack like `All Guard`, then takes the rest |

For consistent testing with `Stand Block`, `All Guard` or `Push Block (All …)`, set `Random Guard % = 100%`. PB selected under `Guard` can be combined with the counter-action settings below.

**Command specials do not come out right after a push block.** For 16 Ticks after a push block succeeds, the game does not accept special moves. To have the dummy answer with a special after `Push Block (All …)`, set `Button Wait` (Specified) or the first step's Wait (Action Steps) to `5` or more; at `0` nothing comes out, and at `4` it is sometimes a normal. Normals, jumps and dashes need no wait. `Reversal - Char. Specific` and `Counter - Char. Specific` activate the move through internal state changes, so it comes out even right after the push block, which cannot happen in a real match.

`Random Guard %` is rolled once when an attack comes in reach. The next attack gets a new roll once the guard has ended, or once the dummy has been able to act with nothing in reach for 12 Ticks.

`After Hit Guard` and `First Guard Only` count every attack that connects, whether it hits or is blocked. The count resets 12 Ticks after the dummy can act again, and the next attack is treated as the first one (attacks that connect while the dummy itself is attacking are not counted, and the reset waits while the attacker is still in an attack). While either is selected, the `Random Guard %` row is hidden.

**A probability setting turns orange when 0% prevents the selected action from running.** While `Guard` is `Stand Block`, `All Guard` or `Push Block (All …)` and `Random Guard %` is `0%`, the `Random Guard %` row turns orange. With the cursor on `Guard` or `Random Guard %`, the right side of the bottom line reads `Random Guard % is 0%: the dummy never blocks.` The value is not changed for you, because 0% can be intentional.

<a id="dummy-guard-action"></a>
### 4.2 Actions after blocking, being hit or waking up

Selecting `Guard Action Type` reveals the settings for that type. Start with **`Random Guard Action % = 100%`** to verify behavior, then lower it to 25–75% to practice against a dummy that sometimes responds and sometimes does not. At `0%` the action never runs: the `Random Guard Action %` row turns orange, and with the cursor on `Guard Action Type` or that row the right side of the bottom line reads `Random Guard Action % is 0%: it never runs.`

![Random Guard Action % at 0% while a Guard Action Type is set](images/zero_rate_warning.png)

Here the cursor is on `Guard Action Type`: the `Random Guard Action %` row below it is orange, and the reason is on the right of the bottom line. With the cursor on the orange row itself, the row shows the cursor color instead.

<a id="guards-before-action"></a>
**`Guards Before Action` sets how many hits in a row the dummy guards before it responds.** It is directly under `Random Guard Action %`, 1–20. The default, `1`, responds to every guard. At `3`, the dummy only guards the first two hits, then responds as fast as possible after guarding the third. Change the value one at a time to find out which gap in your string the dummy can break through.

- It counts hits guarded in a row. A multi-hit move adds one for each hit guarded.
- The next guard counts as the first again after the dummy has been hit or thrown, after it has responded, and once it has been able to act for 12 Ticks (if the attacker is still in an attack, once that attack is over).
- If the dummy guards that many and does not respond (for example because the `Random Guard Action %` roll failed), the guards that follow are rolled as well.
- Responses after being hit and on wake-up come out whatever this is set to.
- `Guard Cancel`, `Push Block` and the push block of `PB Recording` are entered during the guard that reaches the number.

**For a Reversal or Counter Attack, set it to the last hit before a gap.** With no gap there, the next hit arrives while the dummy is still entering its input: the dummy can be hit, or the motion can come out as a guard cancel.

With some `Guard` settings the count rarely gets to 2: `First Guard Only` takes the second hit, and with `Push Block (All …)` the push block on the first hit tends to end the string.

<a id="after-air-guard"></a>
**`After Air Guard` lets the dummy respond after a guard in the air as well.** It is directly under `Guards Before Action`. What the dummy does is chosen with `Guard Action Type`, as on the ground.

| Setting | What the dummy does |
|---|---|
| `No Action` (the default) | Does not respond after guarding in the air, not even once it has landed |
| `In the Air` | Responds on the first Tick it can act in the air |
| `On Landing` | Responds on the first Tick back on the ground |

- With `In the Air`, air specials come out too. Choose them by motion and button in the two `Specified` types, or by name in `Reversal - Action Steps`. A motion that does not fit into the blockstun (such as `720`) comes out that much later.
- What the character cannot do in the air does not come out with `In the Air` (a dash, for a character with no air dash). Right after a guard close to the ground, the game also refuses air normals and some air specials (such as Demitri's Chaos Flare and Zabel's Death Hurricane).
- A recording starts in the next frame. Both `Char. Specific` types wait until the dummy has landed and stands, whichever setting you choose.
- `Random Start Wait` and `Button Wait` count from the first Tick of the response. Hits guarded in the air also count toward `Guards Before Action`.
- `Guard Cancel`, `Push Block` and `PB Recording` respond only to guards on the ground. With these three, and with `None`, the row is hidden.

**To find out whether the dummy can break through a jump attack or an air chain**, set `Pose = Up` and `Guard = All Guard`, so that the dummy jumps and guards in the air.

**`Random Start Wait` varies when the response starts.** It is in Ticks, 0–60, below `Guards Before Action`. Each execution draws an integer from 0 up to the setting; the same value can occur consecutively. `0` adds no wait from this setting and preserves the timing set elsewhere. Button Wait and each step's Wait or Random Delay still apply.

It applies to every Reversal and Counter Attack type (Specified, Char. Specific, Recording, Action Steps, Action Patterns) and to each `Loop Steps` pass. Guarding, Push Block, guard cancel and throw tech never wait. **A response whose initial draw is above 0 begins its input once the dummy can act.** Even with a small draw, the motion takes time to enter, so the move does not necessarily activate exactly that many Ticks later than it would without the random wait.

The row is hidden for `None`, `Guard Cancel` and `Push Block`. It shares its setting with `Random Start Wait` on the Recording tab.

| Type | Purpose |
|---|---|
| `None` | No counter action |
| `Guard Cancel` | Inputs a GC command; choose a button and `GC Input Delay (Ticks)` |
| `Push Block` | Enters the inputs for a push block; choose `Push Block Type`. While that row is `None` (the default), nothing happens |
| `Reversal - Specified` | Specifies a motion and button after blocking, being hit or waking up |
| `Counter Attack - Specified` | Specifies an action after blocking or being hit, excluding wake-up |
| `Reversal - Recording` | Plays a recording after blocking, being hit or waking up |
| `Counter Attack - Recording` | Plays a recording after blocking or being hit on the ground, but not after an air hit, a knockdown or a throw. [`After Air Guard`](#after-air-guard) decides what happens after a guard in the air |
| `PB Recording` | After blocking, performs the push block chosen in `Push Block Type (PB Recording)`, then plays a recording. While that row is `None` (the default), no push block is performed. Also plays the recording after being hit or waking up, without a push block |
| `Reversal - Action Steps` | Runs the edited sequence of steps |
| `Reversal - Action Patterns` | Selects and runs a checked saved pattern |
| `Reversal - Char. Specific` | Activates a character-specific move through internal state changes, rather than normal command input |
| `Counter - Char. Specific` | Legacy character-specific response with an on-screen crash warning; prefer Specified or Steps for ordinary practice |

**`Push Block Type` turns orange while it is `None`.** This applies to the `Push Block Type` row of both `Push Block` and `PB Recording`. With the cursor on `Guard Action Type` or that row, the right side of the bottom line reads `Push Block Type is None: no push block.` The row does not turn orange while `Guard` is `Push Block (All …)`, because that setting does the push block itself.

**Move and strength for Char. Specific (character-specific moves).** Both `Char. Specific` types use `P2 Reversal List` for the move and `Reversal Strength` (`Light` / `Medium` / `Heavy` / `ES`) for its strength. Throws cannot be done with `Light`. Use `ES` for EX moves. With `ES`, Morrigan's `Valkyrie Turn` is the same as `Light`.

An orange move row means nothing will come out as things stand. Put the cursor on the row to see why at the bottom of the screen (for example, Anakaris's `Spell of Turn - OUT` only comes out while he holds an absorbed projectile). On Q-Bee's wake-up no move comes out, whichever you choose: she has no reversal there.

<a id="beast-cannon-turn"></a>
**Turning Gallon's Beast Cannon.** When the dummy is Gallon (Dark Gallon included) and `Guard Action Type = Guard Cancel`, the rows `Beast Cannon Turn 1` to `Turn 4` appear under `GC Input Delay (Ticks)`. They steer the Beast Cannon performed as the guard cancel by entering the chosen direction (any of eight) plus LP.

| Row | Setting |
|---|---|
| `Beast Cannon Turn 1` to `Turn 4` | The direction of each turn. The sequence ends at the first `None`. Forward is the direction Gallon is facing at that moment |
| `Turn n Delay (Ticks)` | Ticks counted from the Tick the cannon came out (turn 1), or from the Tick the previous turn came out (later turns); 1 to 60 |

- With `Guard Cancel Button = Punch` there is one turn; with `Three Punch` (the ES cannon), four. `Kick` and `Three Kick` offer none.
- Inputs are sent only while the cannon is out. Once the delay has passed, LP is pressed again on a Tick when the game accepts it, and the direction is held while Gallon pauses. Whether the cannon actually turns is decided by the game.

`Reversal` is also the name of a response mode in this tool. It does not mean the game will show `REVERSAL` for every normal attack performed at the earliest possible moment.

<a id="dummy-normal-response"></a>
### 4.3 Make the dummy challenge with a normal

1. Set `Guard = All Guard` and `Random Guard % = 100%`.
2. Set `Guard Action Type = Reversal - Specified`.
3. Set `Random Guard Action % = 100%` and `Random Start Wait = 0`.
4. Set `Input Motion = None`.
5. Set `Button = LP`.
6. Set `Button Lever = Neutral`, `Button Wait = 0` and `Random Delay = 0`.
7. Have the dummy block an attack, then test whether your pressure beats its LP after blockstun.

For a crouching normal, select the appropriate downward direction. For a special, match `Input Motion` and the button to the move. To press the button later, or at a different point each time, see [4.4](#dummy-button-timing).

<a id="dummy-button-timing"></a>
### 4.4 Delay the button press or vary it

With `Reversal - Specified` and `Counter Attack - Specified`, three rows, in addition to the motion and the button, decide when the button is pressed.

| Option | What it does |
|---|---|
| `Button Lever` | The lever direction at the moment of the press. `As Is` keeps the motion's final direction (after a dash, this gives the dash attack); `Neutral` releases it. With `Button = None`, the chosen direction replaces the motion's final direction instead (`Up` makes the dummy jump, for example); `Neutral` is ignored in that case, and the motion is entered unchanged |
| `Button Wait` | The wait between the motion and the button press, in Ticks, up to 60. `Auto` is offered only for a dash and uses character-specific attack timing |
| `Random Delay` | The indented row under `Button Wait`. Every reversal or counter draws a fresh number from 0 up to the setting and adds it to `Button Wait` (0–60; 0 is off) |

`Button Wait` and `Random Delay` delay only the button press: for a dash into an attack, the dash itself is not delayed. A dash with `Button = None` always comes out at the earliest Tick, whatever the two rows say. A jump or a plain direction with `Button = None` is itself delayed by the two rows, which gives you a delayed jump. `Random Start Wait` ([4.2](#dummy-guard-action)) delays the whole response instead, and the two can be combined.

- Dash attack: `Forward Dash` + `HP` with `Button Wait = Auto` and `Random Delay` at `0-5` adds a newly drawn 0–5 Ticks to the Auto timing.
- Jump attack: with `Up Forward` + a button, set `Button Wait` to the Tick on which the press may begin and `Random Delay` to the spread, to vary the height at which the jump attack comes out.
- Short dash: `Forward Dash Cancel` or `Back Dash Cancel` with `Button = None` stops the dash partway. Some characters' dashes do not stop, such as Demitri's, Morrigan's and Jedah's.

What happens when the press comes too late is up to the game. A special's command is retained for only 14–19 Ticks; after that, a normal comes out instead. Once a dash or jump has ended, the press no longer produces a dash attack or jump attack. The direction stays held while the button waits, so the character may jump again after landing.

A timing measured after blocking may not also work after being hit. Changing the `Button Lever` direction on a dash cancel can overwrite the reverse direction needed for the cancel.

With `Guard Action Type` set to `Push Block` or `PB Recording`, the same setting acts as the wait before the presses start. It was formerly named `Guard Action Delay (Ticks)`, and saved values carry over.

**Choose which part of the timing to vary.**

| Practice goal | Setting |
|---|---|
| Make the start of the offense less predictable | `Random Start Wait` |
| Vary when an attack comes out during the same dash or jump | Specified's `Button Wait` and the `Random Delay` beneath it |
| Delay one particular attack within a sequence | That Action Step's `Random Delay` ([6.2](#steps-fields)) |

Change one setting at a time at first, and check that the intended attack still comes out.

<a id="dummy-specified-loop"></a>
### 4.5 Repeat the Specified action (Loop)

`Reversal - Specified` and `Counter Attack - Specified` have a `Loop` row (below `Random Delay`). Set it to `yes` and the dummy performs the same action again each time it ends. Use it to repeat offense such as a dash and attack for PB and GC practice without rebuilding it in Action Steps.

- The first action still starts on the usual trigger (after blocking, being hit or waking up). Turning the row on or closing the menu does not start it.
- After that, airborne actions repeat on landing (the same as Action Steps' `Auto (Landing)`), and ground actions repeat once the dummy can act again. A move with a recovery after it lands repeats as that recovery ends.
- `Button Wait`, `Random Delay` and `Random Start Wait` apply to every repeat, drawn again each time.
- Set `Loop = no` to stop repeating the action. Opening the menu partway through the repeats stops them too; they start again on the next trigger (see [2.1](#03-controls)).
- It is separate from Action Steps' `Loop Steps` and `Loop Wait`.

If the move does not come out and the dummy stays free, the next repeat waits until the dummy has done something and can act again, instead of entering the same input over and over. For an airborne action whose landing cannot be predicted, such as a float, the input starts after the landing, so it can come later than the fastest timing.

<a id="05-recording"></a>
## 5. Record opponent actions

Choose how to prepare and manage the dummy's actions based on your goal.

| Goal | What to use |
|---|---|
| Start practicing with a ready-made sequence | [Import an included Action Pattern](#sasquatch-pb-tutorial) |
| Have the dummy do something you just did, right away | Record with `P1 Coin` ([5.1](#quick-recording)) |
| Keep a Quick Recording in a slot | Use `Copy to Slot` under Quick Recording ([5.1](#quick-recording)) |
| Put every Coin recording straight into a slot as well | Set `Coin Saves To = Playback Slot` under Quick Recording ([5.1](#quick-recording)) |
| Automatically detect when recording starts and stops, then review and save | Use Recording Wizard ([5.2](#recording-wizard)) |
| Build a sequence by specifying actions and timing | [Action Steps](#06-steps) |
| Save and manage multiple sequences, then run them at random | [Action Patterns](#07-patterns) |

**Build a sequence in Steps, then save it with a name in Patterns. Select several patterns to have the dummy choose between different offensive sequences at random.**

A recording stores gameplay inputs for replay, not video.

Recording and playback operate in displayed frames, so they do not reproduce input timing with Tick-level precision. Use Action Steps for drills that require precise internal-frame timing, especially at turbo speeds.

<a id="quick-recording"></a>
### 5.1 Record with Coin (Quick Recording)

**Press `P1 Coin` to record what you want the dummy to do, and practice against it right away.** It is on by default (`Recording > Quick Recording = yes`).

1. During a match, press `P1 Coin`. Any dummy playback or pending counter action stops, control moves to P2 (the dummy) and recording begins.
2. Perform the action you want the dummy to do.
3. Press `P1 Coin` again. Recording ends, control returns to P1 and playback begins from the current game state.

- `Looped Playback`, `Random Start Wait` and `Reset Distance Each Loop` apply as they do to normal playback.
- Pressing `P1 Coin` during playback stops it and starts a new recording. `Volume Down` during playback stops it (when nothing is playing, `Volume Down` plays the slot selected in `Playback Slot`).
- The recording is saved in a dedicated recording slot for each dummy character. By default (`Coin Saves To = Own Slot`) it does not overwrite `Slot 1`–`Slot 5`.
- With `Coin Saves To = Playback Slot`, finishing a recording also writes it to the slot chosen in `Playback Slot`. **That slot's recording is replaced without asking.** Use it to keep each recording in a slot without `Copy to Slot`.
- With `Auto Trim = yes` (default), the time before the first input and after the last input is cut. `Reset Distance Each Loop` returns to the spacing at the moment of the first input. Waits and holds in the middle are kept.
- The `P1 Coin` presses that start and finish a recording are not recorded. A recording with no input is not saved, and the previous one stays.
- A recording in progress is discarded, and control returns to P1, if you set `Quick Recording = no`, change the dummy character or start Recording Wizard, or if the match ends or an emulator savestate is loaded.
- While recording, the dummy's automatic actions such as guarding and counters are off.
- With `Recording > Recording P1 Guard = Auto Guard`, P1 (the side you are not controlling) guards with the game's Auto Guard while you record (default `Off`). Use it to record strings against a blocking opponent. It sends no input, so P1's inputs stay out of the recording. It also works with Recording Wizard, and P1 stops guarding when the recording ends. Auto Guard blocks without holding back, and standing or crouching does not matter. It does not block throws.

| Under `Quick Recording` | What it does |
|---|---|
| `Auto Trim` | Cuts the idle time before and after (default `yes`) |
| `Coin Saves To` | Where a recording goes. `Own Slot` (default): the dedicated slot only. `Playback Slot`: also the slot selected in `Playback Slot`, overwritten without asking |
| `Play Quick Recording` | Plays the recording. Activate again to stop |
| `Copy to Slot` | Copies the recording to `Slot 1`–`Slot 5`. In the window that opens, choose a slot with Up/Down and confirm with Right or LP (that slot's recording is replaced); Left goes back |

With `Quick Recording = no`, `P1 Coin` only switches which character you control. Recording and playback are in displayed frames.

<a id="recording-wizard"></a>
### 5.2 Record with Recording Wizard

Recording Wizard, which this tool adds to the original, captures an input sequence from start to finish automatically. It saves you from starting and stopping the recording yourself; the recording itself is in displayed frames, as with Quick Recording.

1. Choose the desired dummy character as P2 and arrange the starting position.
2. Open `Recording > Recording Wizard` with Right or LP.
3. Choose `Slot 1`–`Slot 5`. Pick another slot if you want to preserve an existing recording.
4. When control moves to P2, **release all inputs once**.
5. Wait for `START MOVING TO RECORD!`, then act. Your first input starts recording.
6. Finish the sequence and release the controls. Recording automatically ends after about two seconds of no input once the dummy has finished its action and is free to act.
7. The characters return to the starting positions and the recording plays once for review.
8. Select save at the confirmation screen and confirm with LP or Right. MP records again; LK replays for another check.

Saving returns to the slot list so you can record another action. `Lua Hotkey 1` cancels the wizard and discards the current unsaved recording. On the confirmation screen, LP activates the selected option; if you moved the cursor, check the label before pressing it.

### 5.3 Playback and looping

1. Set `Use Random Recording Slot = no`.
2. Select the slot to play under `Playback Slot`.
3. Activate `Play Recording` with Right or LP, or use `Volume Down`.
4. To loop the recording, set `Looped Playback = yes`.
5. Stop by activating `Play Recording` or pressing `Volume Down` again.

Use `Before / After` in `Loop Interval (Frames)` to adjust pauses. `After` waits after the previous playback and recovery, before positions are restored. `Before` waits after that restoration and before the next playback. These values use **displayed frames**, unlike the Ticks used by Action Steps.

`Random Start Wait` (Ticks, 0–60) delays the start of playback by a fresh random number from 0 up to the setting each time. It applies to `Play Recording`, `Volume Down`, each `Looped Playback` pass (after `Loop Interval`) and the Recording counter actions. Pressing again during the wait cancels the playback. The Recording Wizard's review playback is not delayed. It is the same setting as `Random Start Wait` on the Dummy tab.

`Reset Distance Each Loop = yes` restores recorded spacing each pass. It works with recordings made from v11.4.1 onward that contain distance information. Playback directions are also mirrored when sides switch, but this alone does not guarantee identical spacing or game state. With `Auto-Flip Inputs on Side Switch = no`, a switch during a playback is not mirrored ([10.F](#side-switch-os)).

**During a playback you started, the dummy does not perform its Guard Action.** This includes the gaps between loops and any start wait. Stopping the playback brings it back. The dummy still guards (`Guard`) between loops as before. A playback you started means one started with `Volume Down`, `Play Recording` or `Play Quick Recording`, right after a Coin recording, or by `Play After Restore`.

**A Recording counter (`Reversal - Recording`, `Counter Attack - Recording`, `PB Recording`) stops when the dummy goes into hitstun or blockstun during it.** On the next trigger (when that stun ends), the recording restarts from the beginning, as Action Steps do.

### 5.4 Randomize recordings

1. Save different actions in multiple slots.
2. Set `Use Random Recording Slot = yes`.
3. Set the desired `Enable Slot 1`–`Enable Slot 5` entries to `yes`.
4. Enable `Looped Playback` and start playback.

Enable at least one slot and make sure it contains a recording. With `Use Character Specific Slots = yes`, the slots are separate for each dummy character. This is why different recordings appear after changing characters.

<a id="save-state"></a>
### 5.5 Save and restore a state (Volume Up)

**Press `Volume Up` twice in a row to save the current state. Press it once to return to the saved state a moment later (about 0.25 seconds).** Use it to practice from the same situation again and again.

You can also save and restore states from the Recording menu. During a match, opening the menu pauses the game so you can save the paused state. You can save during recording playback and during Action Steps too (see below).

| Item | Controls |
|---|---|
| `Recording > Save State` | Right or LP opens a confirmation. Right or LP on `Yes` (selected first) saves; `No` or Left cancels |
| `Recording > Restore State` | Right or LP closes the menu, then returns to the saved state |
| `Recording > Play After Restore` | With `yes`, restoring also plays the recording you played last, from the beginning (default `no`) |

- Only one state is kept. Choosing characters again makes the previous one unusable (even if you pick the same pair). A state saved with other characters or at another game speed is not restored either.
- You can save during recording playback, partway through Action Steps or Specified actions, and while Auto Mash holds a grab. Whatever is running keeps running. Only the game state at that moment is saved, not how far the playback or the steps had progressed. A dummy in the middle of a move is saved in that pose.
- Restoring first stops whatever is running, such as playback or Action Steps. Action Steps start again from the beginning on the next trigger after the restore.
- Wherever you restore from, the dummy starts from the conditions the state was saved in. Random settings such as `Random Guard %`, `Random Guard Action %` and `Random Start Wait` are rolled again on every restore.
- With `Play After Restore = yes`, what plays is what you played last: the `Playback Slot` slot or the Coin recording. That covers `Volume Down`, `Play Recording`, `Play Quick Recording` and the playback after a Coin recording, not the dummy's Recording counters. After choosing characters again, nothing starts until you play something. `Random Start Wait` and `Looped Playback` apply as usual, and loops do not restore the state.
- Saving and restoring are unavailable while recording, during Recording Wizard, while the Action Steps editor is open, during a position reset or outside a match.
- Pressing `Volume Up` once with the menu open also closes the menu, then restores. With nothing saved, the menu stays open.
- With `Display > Recording GUI = yes`, the result of a save or restore (or why it did not happen) appears for about two seconds just under the recording status box at the top left. Quick Recording results appear there too. Set it to `no` once you no longer need them.

`Use Savestate Upon Recording` (save at the start of recording and restore on every playback), available up to v11.7.27, has been removed. `Volume Up` no longer starts recording. Record with `P1 Coin` ([5.1](#quick-recording)) or Recording Wizard ([5.2](#recording-wizard)).

<a id="06-steps"></a>
## 6. Build actions with Action Steps

**Build precise sequences without having to perform them yourself.** Action Steps lets you specify each action and its timing in Ticks. Reproduce expert-level execution, such as the earliest possible dash followed by the earliest possible attack, or crouching medium kick canceled into Tenraiha, to practice PB, GC and interrupts.

Adjust the timing without having to record the sequence again. The sequence starts at a trigger, such as recovery from blocking, being hit or knockdown.

### 6.1 Open, edit and save

1. Set `Dummy > Guard Action Type = Reversal - Action Steps`.
2. Set `Random Guard Action % = 100%`.
3. Open `Reversal Action Steps` with Right or LP.
4. Open a step and set its `Action`, direction/button as needed, and `Wait`.
5. Add another action with `+ Add Step`.
6. Return to the list and select **`Save`**.
7. Close the menu and create a trigger, for example by making the dummy block an attack.

To reliably trigger from a block, also set `Guard = All Guard` and `Random Guard % = 100%`.

Edits do not take effect until `Save`. `Back Without Saving` discards changes. If you close the menu while editing, check whether you are saving or discarding. Step lists are stored per dummy character.

<a id="steps-fields"></a>
### 6.2 Fields

| Field | Meaning |
|---|---|
| `Action` | Attack, standing/crouching, dash, jump, special, Custom and other actions |
| `Direction / Motion` | Direction held with the button or the command motion; depends on the Action |
| `Button` | Attack button to press; `None` means no button |
| `Wait` | Delay **before this step starts**; measured from the response timing for step one and from the previous step thereafter |
| `Random Delay` | The row under Wait. Adds a random number of Ticks, from 0 up to the setting, to the timing the Wait gives (0–60; 0 is off), drawn again each time the step runs. The list shows it as `+6t +0-5t` |
| `Hold` | Keeps the direction held until the next step; does not repeatedly press the button. The reverse direction used for a dash cancel is held automatically |
| `Move Step` | Changes the step's position in the list |
| `Remove This Step` | Deletes the step after confirmation |

`Clear All Steps` returns the list to one empty step and asks for confirmation.

Use `Random Delay` to simulate variation in human input timing. For an attack after a dash, setting it to `0-5` adds a newly drawn 0–5 Ticks to the displayed `Auto (N)` timing. N depends on the character and action sequence. The same random value can occur consecutively.

The extra wait is counted from the moment the Wait condition is met, whether it is a number, After, Auto, Landing or Chain/Cancel. On Chain or Cancel, a large value can miss the window, and the step then comes out on its own. For step one, its draw is added to the `Random Start Wait` draw. If the sum is above 0, input begins once the dummy can act, so even a small value is subject to the time needed to enter the motion ([4.2](#dummy-guard-action)). The actual wait is included in the Wait value shown by `Show Step Wait Ticks`.

<a id="steps-wait"></a>
### 6.3 Read Wait settings

| Display | Meaning |
|---|---|
| `Auto (Fastest)` | Earliest setting for step one |
| `Auto (After)` | Starts command input once the dummy can act. A ground dash after the dummy's own move on the ground is the exception: its input starts as the move ends and the dash comes out on the first actionable Tick (from the second time on: the tool has to see how the move ends once, and remembers it only for the current session). Other dashes (after being hit, in the air and so on) get no advance input, so they are not the earliest possible |
| `Auto (N)` | Uses the measured timing for this combination; N is that value |
| `Auto (Landing)` | Can enter the motion before landing so the action comes out on the landing Tick |
| `Auto (Rapid Fire)` | Rapid-fire cancels an applicable light attack; no hit required |
| `Auto (Chain)` | Uses the first legal chain timing |
| `Auto (Cancel)` | Uses the first legal cancel timing, such as into a special |
| `Auto (Late Cancel)` | Uses the known late cancel timing |
| `Auto (Not Measured)` | Timing for this combination has not been measured; switch to a numerical wait and adjust |
| `+30t` | List notation for 30 Ticks after the previous step; shown as `30 Ticks` in the detail screen |

The Wait selector offers `After / Landing / Rapid / Chain / Cancel / Late Cancel / Fixed Ticks`, as applicable. After a dash, a choice may read `Fastest (N)`. For step one, the minimum value inside `Fixed Ticks` appears as `Auto (Fastest)`. With the cursor on a choice, a one-line description of it appears below the list.

**After starts inputs once the dummy can act; Landing aims to complete inputs on landing.** A dash needs multiple directional inputs, so After adds the time required to finish the command after the dummy becomes actionable. Landing predicts touchdown and can start the motion in the air, placing its final input on the landing Tick. Actions that need no advance input, such as a single button press, are entered on the landing Tick.

If landing cannot be predicted, or hitstop causes the advance-input opportunity to be missed, input starts after touchdown. Landing therefore does not always guarantee the earliest action.

Some special moves go into a recovery of their own after they land (a weak `Rolling Buckler`, for one). The game takes no input during it, so Landing times the input for the end of that recovery. Where its length cannot be read, the action can come a few Ticks late.

Available choices depend on the step's position and the preceding action. Auto cannot add a cancel option to a move or make the game accept an action that is not allowed.

### 6.4 Distinguish waiting from holding

To crouch as soon as possible, then stand 60 Ticks later, use:

| Step | Wait | Action | Hold |
|---|---|---|---|
| 1 | `Auto (Fastest)` | `Crouch : Neutral` | `Yes` |
| 2 | `60 Ticks` | `Stand : Neutral` | `No` |

The list shows `Crouch : Neutral (Hold 60t)` for step one and `+60t` for step two.

**Setting step one's Wait to 30 instead means waiting 30 Ticks before crouching.** The first step's numeric Wait is capped at 30. Hold duration is generally determined by the next step's Wait.

For charge moves, establish the required direction and duration in earlier steps. Selecting a special move by name does not automatically add the required charge time. Check Hold on intervening steps if the charge must be maintained across them.

### 6.5 Example: dash into an attack

1. Set step one's Action to `Dash > Forward` and Wait to `Auto (Fastest)`.
2. Set step two to `Attack` with the desired button.
3. Use Direction `Forward` for an attack with the dash direction held, or `Neutral` for a move requiring that direction to be released.
4. Set step two's Wait to Auto and check its displayed value or `Not Measured` status.
5. Save, then use `Tick Data Side = P2` or P2's input display to verify which move comes out.

This example shows how to build the sequence. Valid timing depends on the character, move and whether the dummy is recovering from a block or a hit.

### 6.6 Loop a sequence

Set `Dummy > Loop Steps = yes` and configure `Loop Wait`.

- `Auto (After)`: starts the next pass's command once the dummy can act. It does not enter the command in advance, so a dash is delayed by the input lead-in.
- `Auto (Landing)`: can enter the command before touchdown so the next pass's first action comes out on the landing Tick. Useful for repeating jumps or air attacks after dashing as soon as the dummy lands. See the conditions in [6.3](#steps-wait).
- A number: Ticks from the final step to the first step of the next pass.

With `Random Start Wait` above 0, each pass also starts that many Ticks later after `Loop Wait`, drawn again for every pass. Each step's `Random Delay` is drawn again on every pass too.

The first pass still requires a response trigger. Subsequent passes use `Loop Wait` at the boundary rather than simply reusing step one's Wait.

If a dash stops coming out from the second pass onward, check whether the preceding Hold keeps the same direction held. Setting an unnecessary Hold to `No` can resolve this.

<a id="07-patterns"></a>
## 7. Save, randomize and share Action Patterns

**Action Steps defines a sequence of actions. Action Patterns saves and manages multiple named sequences and lets you run them at random.** Save your Steps as a pattern so you can select that sequence again after building another one. With several patterns selected, the tool randomly chooses a whole sequence to run. Patterns are stored separately from the five recording slots.

### 7.1 Create and use a pattern

1. Set `Guard Action Type = Reversal - Action Patterns`.
2. Open `Reversal Action Patterns`.
3. Create one with `New` or import the current Steps with `Add from current Steps`.
4. Edit the contents and Save.
5. Press MP on the list to mark a pattern `[x]`.

   ![The Action Patterns list](images/action_patterns.png)

   `[x]` marks the patterns in use; MP checks or unchecks the pattern under the cursor. If several are checked, as in this example, one is chosen at random each time.

   You can also set `Use in Random = Yes` in a pattern's individual screen.

   ![A pattern's own screen with Use in Random : Yes](images/patterns_use_in_random.png)

6. Set `Random Guard Action % = 100%` and create a response opportunity.

With one pattern checked, that pattern runs. With several checked, one is chosen at random. **Whole sequences are selected**, not individual steps mixed between patterns. With `Loop Steps`, another selection is made on the next pass.

Use `Edit / Rename / Copy / Move / Delete` to manage the list. Naming opens a separate Windows dialog. This window cannot appear over FBNeo's older full-screen mode; to play in full screen, check `Video > Blitter options > Windowed Fullscreen` (see [installation](#02-install)). Use ASCII names because of the in-game text display's limitations.

### 7.2 Exchange pattern files

| Option | Purpose |
|---|---|
| `Export to a File` on the list | Exports the pattern list |
| `Export this Pattern` on an individual pattern | Exports that pattern |
| `Import from a File` | Adds patterns from a file |

The game pauses until you close the file dialog. If the emulator covers it, it comes back in front on its own; click it to use it.

Import adds to the existing list without replacing it. Imported patterns start unchecked; review them before enabling them. A pattern that contains something unusable, such as a move that does not exist or a Wait outside the range, is not added; the result shows how many were `skipped`. A file identifying a different dummy character is rejected.

Exported files include each step's `Random Delay`. Importing into v11.7.21 or earlier ignores that value alone.

Naming and file dialogs are implemented for Windows. These operations have not been verified on Linux or macOS for this manual.

# Part 3: Practice

Try PB and GC against the opponent you set up, read the results and adjust your input. Section 10 collects step-by-step recipes for both defense and offense.

<a id="08-pb"></a>
## 8. Practice PB

PB activation involves randomness, so one successful attempt does not tell you whether your inputs are consistent. Use PB Counter to review the number and timing of valid presses alongside the result.

**First fit six valid presses inside the window. Once consistent, delay the start of your inputs.**

### 8.1 Set up the drill

1. Prepare a repeatable attack using the [Sasquatch setup](#sasquatch-pb-tutorial) or a recording.
2. Set `Trainer > Show PB Counter = yes`.
3. Optionally set `Show PB Stats = yes`.
4. Block and use PB yourself.

Against the same attack, first make six valid presses consistently. If you fall short, check for simultaneous presses (`MultiPush`) or inputs after the window closes (`LateMash`). Once consistent, start a little later and see whether you can still fit all six presses. Keep the attack and other conditions the same when comparing success rate and input timing in PB Stats.

Then use random offense to distinguish execution problems from reactions.

### 8.2 Read PB Counter

![PB Counter line at the top, the press list on the left and PB Stats](images/pb_counter_stats.png)

In this example you pressed on six Ticks of the window: the bar shows 3, 1, 1, 1, 2 and 1 buttons on Ticks 5, 6, 9, 10, 11 and 13 (`at:5-13t`). Two of those Ticks had several buttons (`MultiPush: 2`). The green count means PB activated, and the list on the left shows it activated on the 6th press (`TECH HIT`). PB Stats is the box to the right; see [8.3](#pb-stats).

| Display | Meaning |
|---|---|
| Count | Game-counted PB inputs plus presses after activation; carries through a blocked string |
| Green | PB has activated |
| Timeline from `Guard` to `\|` | History of the latest window in Ticks; `\|` marks its end |
| Digits on the timeline | Number of buttons pressed that Tick; two or more are red simultaneous presses |
| `MultiPush` | Number of Ticks on which multiple buttons were pressed simultaneously |
| `LateMash` | Buttons pressed during the 14 Ticks after the 14-Tick window closes; `(+Nt)` shows lateness |
| `P2` | The dummy's result |

The PB window is 14 Ticks. **Six valid presses inside the window give a 100% activation rate, so make six presses your consistent practice target.** If PB activates on an earlier press, you do not need to react to that activation and stop pressing buttons.

The game checks for activation on each press: presses 1–2 never activate PB, the 3rd, 4th and 5th activate it at 25%, 50% and 75%, and the 6th always does. This was confirmed by reading the game's probability table while it ran.

**Presses after activation are counted so you can check whether you completed all six.** Green confirms activation; the final count shows the full input sequence. Read the delay from `Guard` to your first press.

`LateMash` means **inputs after the window closes, not inputs after PB activates**. Post-activation presses inside the window count toward the training total, not LateMash. If LateMash grows, check for excessive delay or extra presses. Inputs beyond the window can cause an unwanted normal when blockstun ends.

**What to try next**

| What you see | Try this |
|---|---|
| The count stays under six and `MultiPush` is 1 or more | Simultaneous presses on one Tick count once. Press one button at a time, on different Ticks |
| The count stays under six and `LateMash` is 1 or more | You pressed after the window closed. Start a little earlier or press faster |
| The count stays under six and `at` ends near 14 | Check where your first press landed and how far apart your presses are. Start a little earlier or press faster, and check whether simultaneous presses reduced the valid count |
| Six presses fit inside the window | Delay your first press after `Guard` a little at a time and see whether you can keep all six |

<a id="pb-stats"></a>
### 8.3 Statistics and practice conditions

`Show PB Stats` keeps the values of the PB Counter line and averages them. It appears in a dark box. Turn on `Show GC Command Trainer` as well and the trace sits to its right, so you can practice PB and GC together.

```
Count Total 20
      Pass 14  Fail 6
      Success 70.00%
Avg   PB 4.22  at 5.89-11.50t
      Multi 1.44  Late 0.33
```

- `Total` counts ground contacts in which you pressed a button. A continuous blockstring counts as one contact. Contacts without a press, and those you guard-canceled out of, are not counted.
- `Pass`: you pressed and PB activated. `Fail`: it did not, or you were hit. `Success` is Pass divided by Total, to two decimals.
- `Avg`: the press count (`PB`), the timing of the first and last presses (`at`), `MultiPush` (`Multi`) and `LateMash` (`Late`), averaged over contacts during which you pressed buttons and continued blocking.
- To the left of the box, each press in the latest window is listed with its buttons. The press that activated PB is marked `TECH HIT` in green.
- Counts stop at 99999. Toggle it OFF then ON to reset the statistics. Returning to character select also clears the previous match's totals.

The `4 / 5 / 6` choices under `Game > P1 Min PB Presses` **modify game behavior for practice** by preventing PB from activating below the selected press count. Use `Normal` when practicing or comparing ordinary game behavior. This setting applies to P1; it does not change the dummy's required press count.

<a id="09-gc"></a>
## 9. Practice guard cancels

The time allowed to complete GC command inputs involves randomness, so attempts that feel the same can produce different results. GC Command Trainer shows the directions and button presses the game accepted, the intervals between them and where a window expired. Use it to identify what to adjust rather than judging by success or failure alone.

**First check `Success` to see whether the GC activated. Then review the accepted directions and button presses, along with the input intervals, to decide what to adjust next.**

### 9.1 Set up the drill

1. Prepare a repeatable attack using the [Sasquatch setup](#sasquatch-pb-tutorial) or a recording.
2. Set `Display > Show Scrolling Input = yes`.
3. Enable its child option, `Show GC Trainer`.
4. Set `Trainer > Show GC Command Trainer = yes`.
5. To track your success rate as well, set `Trainer > Show GC Stats = yes` ([9.4](#gc-stats)).
6. Block and enter your character's GC command.

First make GC consistent against the same single attack. Then practice on both sides and compare success rates in GC Stats. Review failed attempts on your weaker side in the trace, adjust one part of your input and repeat under the same conditions.

**A GC is better the earlier it comes out, as long as it succeeds.** If rushing lowers your success rate, review the failed attempts in the trace. Once comfortable, move on to strings that keep you blocking.

**Getting a GC out faster after a single block**

1. **Start the dragon-punch motion as soon as you block.** The earlier you start, the better. After you release back to neutral, the guard pose holds for a short time (guard persistence, shown as `G-Persist n` in the trace and `GP n` on the input bar). Once you have confirmed that you can block in neutral, return to neutral early and start the motion from there. Holding forward (→) during persistence makes you walk and drops your guard, so enter → after contact.
2. **Press the button together with the last down-forward.** Press it at the same time as down-forward and release it right away. Even if the button lands first, aim to complete the command on the release; this makes the fastest timing easier to hit.

**If your 1P-side inputs are slow on an arcade stick, try adjusting its position**

On the 1P side (left side of the screen, facing right), if the transition from → to ↓ is especially slow, try repositioning the arcade stick so the lever sits slightly farther to the right relative to your body. In the author's experience, this can make the downward movement easier and improve input speed. The effect depends on your grip and posture; compare the per-direction averages and success rate before and after the adjustment, using the same attack for practice.

### 9.2 Input history versus command trace

- **Input history** shows your inputs over time. Newer inputs appear on the right of the bottom bar.

- **GC Command Trainer** shows the directions the game accepted toward a GC, the finishing button and the result. It also follows motions begun before the block. It appears without a title in a dark box, placed to the right of PB Stats so the two can be shown together.

  ![GC Command Trainer of a guard cancel that succeeded](images/gc_trace.png)

  In this example the game accepted → 3 Ticks after the attack was blocked, ↓ 4 Ticks later, ↘ 6 Ticks later and the button 1 Tick after that. The dots represent buttons: punches on the top row and kicks below. In this example, all three punches were pressed. `Success 13t` is counted from the opening of the GC window (see [9.3](#gc-timing)).

The raw direction history and the sequence accepted by the game's command parser need not match exactly.

| Display | Meaning |
|---|---|
| `Guard` | Contact occurred while you held the guard direction |
| `G-Persist n` | Contact occurred during guard-pose persistence after releasing back; n is the Tick within that persistence |
| `Nt` beside directions/buttons | Interval from the previous input, or an intervening guard/expiry marker |
| `Success` | GC activated; the number measures from the opening of the GC window |
| `GC Expired` | The GC window ended |
| `Cmd Expired` | The command in progress expired |
| Orange numbers, arrows and related marks | An input interval of at least 12 Ticks, highlighting a delay |

An orange highlight does not necessarily mean the attempt failed. Successful results are gold. On a button row, the unpressed dots turn orange, while pressed dots keep their light/medium/heavy colors.

**What to try next**

| What the trace shows | Try this |
|---|---|
| The trace does not update | You may not have blocked. Check the input bar for the `G` and `GC` marks ([9.3](#gc-timing)) |
| `Cmd Expired` partway through the directions | The command broke at the red interval. Enter the next direction sooner after the last accepted one |
| `GC Expired` after all directions were accepted | The button missed the window. Press it together with down-forward (tip 2 above) |
| `GC Expired` with directions missing | You did not finish the command within the window. Start the motion as soon as you block (tip 1 above) |
| `Success` with orange numbers | It worked. Orange marks an interval of 12 Ticks or more, which does not always get through. If failures increase, check this interval first |
| One side's per-step average in GC Stats is large | That step is where the time goes; speeding it up speeds up the whole GC. The averages describe successful attempts, so look for the cause of failures in the trace of a failed attempt ([9.4](#gc-stats)) |

<a id="gc-timing"></a>
### 9.3 `G / GP / GC` and the one-Tick difference

The input bar places `G` or `GP n` on the contact column and `GC` on the window-opening column **one Tick later**.

![The input bar with G, GC and SUCCESS 13t](images/gc_input_bar.png)

- `G`: blocked while holding the direction.
- `GP n`: blocked on Tick n of guard-pose persistence.
- The Tick on which back is released counts as persistence Tick 1.

The trace's Guard row refers to contact; the Success number refers to the window opening. Adding the intervals after Guard can therefore differ from Success by one Tick. In the example above, the intervals from the guard add up to 3 + 4 + 6 + 1 = 14, and Success reads 13t from the window opening.

After a failure, check whether you blocked, whether the necessary directions were accepted, whether the command expired and whether the button arrived in time. Do not always read the number beside `GC Expired` as the full window length from the block. Some result intervals are measured from the last input.

<a id="gc-stats"></a>
### 9.4 Track your success rate with GC Stats

`Trainer > Show GC Stats = yes` shows your GC attempts and success rate, split into the 1P side and the 2P side.

Compare `Success` on both sides against the same attack to find your weaker side. Work on reducing `GC t` and `Input t` while keeping your success rate up; use the per-step averages and trace to find where you spend time.

<details>
<summary>Where the display appears</summary>

It appears without a title in a dark box. When `PB Stats`, `Tick Data`, `Air Guard Gaps` and `Recording GUI` are all OFF, it sits at the top left, left of the GC Command Trainer; when any of them is ON, it sits at the bottom right, just above the input bar. The settings decide the position, so the box does not move during practice.

</details>

![GC Stats at the top left, shown while PB Stats and the other top-left displays are off, beside the GC Command Trainer](images/gc_stats.png)

In this example PB Stats and the other top-left displays are off, so GC Stats appears at the top left. Demitri is on the right side of the screen, the 2P side. The `2P` row shows that 42 of the 51 attempts on the 2P side succeeded (82.35%). Below the table, the step averages for the 2P side are 3.81 Ticks from ← to ↓, 3.38 from ↓ to ↙ and 0.38 from ↙ to the buttons; together they make the 7.57 shown as `Input t`. The trace on the right is the latest attempt: the GC window closed on the Tick the game accepted ↙ (`GC Expired 0t`), so no GC came out.

The notation is the same as PB Stats: `Total`, `Pass`, `Fail` and `Success`, two decimals, and `-` where there is no value yet.

| Column | Meaning |
|---|---|
| `GC Side` | The side your character was on when the attempt began: `1P` on the left (facing right), `2P` on the right (facing left) |
| `Total` | The number of attempts (`Pass` + `Fail`) |
| `Pass` | Blocked strings in which a GC came out |
| `Fail` | Blocked strings that ended without a GC |
| `Success` | Pass divided by Total |
| `GC t` | Ticks from the opening of the GC window to the GC. The same number as `SUCCESS Nt` in the input bar and `Success` in the trace |
| `Input t` | Ticks from the first direction the game accepted, in the command that produced the GC, to the GC |

The two rows under the table average each step of the command over `Pass` attempts. They use the GC Command Trainer's arrows: → ↓ ↘ on the 1P side and ← ↓ ↙ on the 2P side. Beside the second and third directions and the buttons is the average number of Ticks since the previous input. These values are averages of the input intervals shown in the trace. The first direction has no number because `Input t` starts there. The three together correspond to `Input t`, but because each is rounded to two decimals for display, their sum may differ slightly. Use them to see where the time goes.

- **One attempt is one blocked string.** It becomes an attempt once the game accepts a direction of your GC command during the string. A command you began before blocking counts if the game was still accepting it when you blocked. Blocking alone, or being hit, does not count.
- `Cmd Expired` and `GC Expired` do not finalize the result while the blocked string continues. If you enter the command again and GC a later attack, that string is one `Pass`.
- **Time averages cover `Pass` attempts only.** Smaller means a faster GC. Read them together with the success rate.
- Only P1 is measured. Nothing is counted while `P1 Coin` has switched your control to P2, or while a recording is controlling P1. Counting resumes when you control P1 again.

**A blocked string you walked forward into also counts as an attempt.** While you hold forward, the game keeps accepting the first direction of the GC command again. If you then block, the string starts with the GC command one step in, so it ends as `Fail` unless you GC. This can count as an attempt even if you did not intend to GC. To compare your progress, keep the practice conditions consistent, including whether you walk forward before blocking.

<details>
<summary>Average eligibility, interruptions and resets</summary>

- `Input t` and the per-step averages come from the successful attempts whose whole input was measured; both use the same attempts. A success whose input started before it could be measured, such as right after the script starts or a state loads, still counts as a `Pass` but is left out of these averages.
- `GC t` comes from the successful attempts whose GC window opening was measured, so it can cover a different number of attempts than `Input t`.
- If you enter the command again after it expires and then succeed, timing starts from the command that produced the GC.
- Nothing is counted while `Show GC Stats = no`. Switching the side you control, including while recording with Recording Wizard, does not clear the counts. Loading a state, resetting positions and the end of a round discard the string in progress without counting it as `Fail`. Nothing is saved to the settings file.
- Counts stop at 99999. Toggle it OFF then ON to reset the statistics. Returning to character select also clears them. Both work as in PB Stats.

</details>

<a id="11-drills"></a>
## 10. Practice recipes

**This chapter collects recipes for specific goals, each written from setup through checking.** Pick the drill you want and follow the steps as written.

### A. Hit confirms and stopping on block

**Practice continuing a combo only on hit and stopping when it is blocked.**

1. Set `Guard = All Guard` and `Random Guard % = 50%`.
2. Set `Guard Action Type = None`.
3. Repeat the same starter, continue the combo on hit and stop on block.
4. Then set a light normal under `Reversal - Specified` to check the gaps you leave after being blocked.

<a id="wakeup-pressure-drill"></a>
### B. Can your wake-up pressure beat the opponent's fastest response?

**Find the timing at which your wake-up pressure beats the opponent's fastest response.**

1. Select `Guard Action Type = Reversal - Specified`, with `Random Guard Action % = 100%` and `Random Start Wait = 0`.
2. Configure the desired normal or special. Set `Button Wait = 0` and the `Random Delay` directly below it to `0`. See [4.3](#dummy-normal-response) for a normal example.
3. Start with `Wakeup = None` to keep conditions fixed.
4. Knock the dummy down and test your setup.
5. Enable `Trainer > Tick Data` and `Show Meaty Timing`. Use [Meaty Timing](#meaty-timing) to check how many Ticks after the reversal Tick your attack connected and which active Tick made contact. Test whether the setup works against the dummy's response, then use the readout to review the timing.
6. Keep the knockdown, spacing, attack and dummy response the same, and change only when you start the attack. Compare Meaty Timing with the outcome—your attack hits, is blocked, or loses to the response—to find the timing that produces the result you want.
7. Once you understand the conditions, switch the dummy to another response and test the same timing. Then vary wake-up movement and response probability. Spreading the response with `Random Start Wait` or `Random Delay` checks that the setup does not rely on one fixed timing.

<a id="safe-jump-example"></a>
**Example: Demitri's safe jump**

![After Demitri's heavy Demon Cradle, a jumping LP from a forward jump meets Morrigan's in-place wake-up. Meaty Timing reads Wake-up Reversal +0t Active 2t](images/meaty_safe_jump.png)

The screenshot shows a forward-jump LP after Demitri hits Morrigan with a heavy Demon Cradle, timed for her in-place wake-up. `Wake-up  Reversal +0t  Active 2t` means the LP connected on Morrigan's reversal Tick, on its second active Tick. Demitri lands shortly after this jump attack, so even if Morrigan answers with a reversal Shadow Blade, Demitri can block it on the ground: a safe jump. Because it is timed for an in-place wake-up, Morrigan needs `Wakeup = None`. **The first screenshot and its readout show only the meaty timing; the second one, in step 3, shows the landing block. To check it yourself, try both with these steps.**

1. **Check the meaty timing.** Set Morrigan's `Wakeup = None` (in-place wake-up) and `Guard Action Type = None`. Hit her with a heavy Demon Cradle, hold up-forward to jump as soon as possible, and press LP while descending. Adjust the LP timing toward the screenshot's `Reversal +0t / Active 2t`. These values describe contact, not when to press LP.

2. **Set up light Shadow Blade.** Select `Guard Action Type = Reversal - Action Steps` and open `Reversal Action Steps`. Use only one step, with `Wait = Auto (Fastest)`, `Special : Shadow Blade + LP` and that step's `Random Delay = 0`, then select `Save`. Set `Random Guard Action % = 100%`, `Random Start Wait = 0` and `Loop Steps = no`. Leave `Wakeup = None` as it is.

   For single responses configured with `Reversal - Specified`, see [4.3](#dummy-normal-response). This example uses the Action Steps setup shown in the screenshot in step 3.

3. **Check that you can land and block.** Repeat the setup. After pressing jumping LP, switch to a blocking direction for landing. Confirm that the dummy performs its reversal and that you land and block it.

   ![Demitri lands and blocks Morrigan's reversal Shadow Blade. REVERSAL on the right, G on the input bar](images/safe_jump_guard.png)

   This screenshot was captured on the developer's machine with Morrigan set to perform a light Shadow Blade reversal (Action Steps, step 1: `Auto (Fastest)` `Special : Shadow Blade + LP`). `REVERSAL` shows on the right, and Demitri has landed and blocked (`G` on the input bar). Her attack reached first, so Meaty Timing reads `Reversal +4t  P2 Hit First`. The Tick you landed on shows as `Landed Rev+Nt` in Meaty Timing ([11.3](#meaty-landed)).

The screenshots do not identify the exact LP input Tick. Keep the starting position, knockdown and reversal strength fixed when comparing attempts.

Do not judge whether a normal came out as early as possible solely by whether the game displays REVERSAL.

### C. What reaches after your attack is pushblocked?

**After your string is pushed back with PB, check whether your attacks still reach and whether they beat the dummy's response.**

1. Set `Guard = Push Block (All Light)` and `Random Guard % = 100%`.
2. Start with `Guard Action Type = None` and examine spacing and reach after pushback.
3. Try the same sequence against medium and heavy PB.
4. Add a counter action and check whether your follow-up beats the dummy's response.

Selecting PB under `Guard` leaves `Guard Action Type` available for the response.

### D. Examine air-guard interrupts and landing situations

**After air guarding, find out whether there is a gap to interrupt and who can act first after landing.**

1. Use a recording or Action Steps to prepare the dummy's air string.
2. Enable `Show Air Guard Gaps`.
3. Jump and block; first observe the Gap without pressing buttons.
4. Choose one move and practice interrupting with it.
5. `In Blockstun` means you pressed too early; `LATE` means too late; `NO GAP` suggests reconsidering the move or response.
6. Vary your jump timing and compare when you air-blocked and how the gap changed.
7. Also try landing without interrupting and read `Landing Advantage`. Compare jump attacks and air-dash attacks.

To have the dummy guard your own air string and try to break through it, use `After Air Guard` ([4.2](#after-air-guard)).

### E. Defend against mixed offense

**Practice reacting when you do not know which attack is coming.**

1. Save different offensive sequences in recording slots or Action Patterns.
2. Play each one individually and verify the intended moves.
3. Enable several candidates and randomize playback.
4. For repeatable spacing in recordings, use `Reset Distance Each Loop`. For Steps, check positioning and the situation after each pass separately.

<a id="side-switch-os"></a>
### F. Study option selects on a side switch

**See how the same input is interpreted after a cross-up switches the characters' positions.** Does the dragon-punch input still produce the intended move after a cross-up? Does holding the same direction still result in a block? Recreate an option select, one input that becomes different actions depending on the situation, on the dummy and study it.

Normally, the dummy automatically swaps left and right when the sides switch. With `Auto-Flip Inputs on Side Switch = no`, **the entire sequence uses the orientation at its first input, without automatically swapping left and right after a side switch.** Direction changes within the recording or Steps still occur as defined; this setting does not hold one direction throughout the sequence.

1. Set `Auto-Flip Inputs on Side Switch = no` on the Dummy or Recording tab (both rows are the same setting).
2. Prepare the input you want to test as a recording or as Action Steps (`Reversal - Action Steps`, for example).
3. Partway through that input, cross up or jump over the dummy with P1, and watch what comes out.
4. Set it back to `yes`, try the same thing and compare.

The result depends on how the game reads the input, so `no` does not guarantee an option select.

**Use `yes` for Steps that jump over the opponent and do a special move right after landing** (for example Gallon's Wild Circular on `Auto (Landing)` after a jump). With `no` the whole input keeps the left and right of the jump, so after landing and turning round its direction is the wrong way and the move does not come out. On the Tick the game turns the dummy round after landing, the special move's button alone waits one or two Ticks and is pressed after the turn, so the move comes out that much later than when the dummy lands in front.

<details>
<summary>When the orientation is locked, and which inputs are affected</summary>

- Each playback, response or loop pass locks its orientation **at the first direction or button input**, including buffered inputs. A side switch before that affects the initial orientation. Later switches do not change it; the next playback, response or pass locks its own orientation.
- For Action Steps, Action Patterns and `Reversal / Counter Attack - Specified`, an input that starts while the dummy is still turning around (on a wake-up, for example) locks the orientation once the turn is over.
- Applies to: recording playback (including the Recording guard actions), Action Steps, Action Patterns and `Reversal / Counter Attack - Specified`. The Recording Wizard's check playback, Guard Cancel, Push Block and the dummy's guard still follow the switch.
- A change to the setting applies from the next playback or reversal.

</details>

<a id="command-trainer"></a>
### G. Perform sequence supers consistently (Seq. Command Trainer)

**See which inputs the game accepted and where the sequence stopped.** Sequence commands such as Darkness Illusion are buttons and directions entered in a fixed order. Seq. Command Trainer shows which inputs the game's command recognizer accepted, the time in Ticks between accepted inputs, and where the command expired.

1. Choose the character whose move you want to practice as P1.

2. Under `Trainer > Seq. Command Trainer`, press Left or Right to select a move. Only moves for your character are listed. Select `Off` to turn the trainer off.

3. Enter the command and check the result in the upper-right corner.

   ![Darkness Illusion came out. The second LP at 17t in orange, then 13t, 6t and 8t, Success 44t](images/command_trainer_success.png)

   The move came out, but the 17-Tick gap before the second LP depended on the random input window (orange). **Aim to shorten that gap to 13 Ticks or less.**

   ![The Darkness Illusion command expired. An orange F on row 2, a red x and HP on row 3, Expired 17t](images/command_trainer_expired.png)

   In this example, the input window expired. Forward was pressed while the game was waiting for the second LP (the `F` on row 2) and held from then on, so the third step, forward, was never accepted and the command expired after 17 Ticks (the red `x` on row 3). The red `HP` beside it is the last input that was not accepted while the game waited for forward. **On your next attempt, press forward again after the second LP.**

| What you see | Meaning |
|---|---|
| First line | The move you picked |
| Buttons and arrows | One step of the command per row. Steps after the next required input are dimmed |
| Number on a row | Ticks from accepting the previous input to accepting this one |
| Orange number, arrow or buttons | Accepted, but only because the random window allowed it (see "window" below) |
| Text beside a row (such as `LK+F`) | The last input that was not accepted while waiting for that step. `F` is forward and `B` is back. Orange on a step that was then accepted, red on the step where the command expired |
| Red `x` | The step the command expired on (`Expired`) or was cleared on (`Interrupted`). For `Expired`, the last line shows the Ticks since the last accepted input |
| `Success` and a number | The move came out. The number is Ticks from the first input to the last |
| `Expired` and a number | The command expired. The number is Ticks since the last accepted input |
| `Not started` | The command was complete but the move did not come out (for example, entered again while the super was still running) |
| `Interrupted` | The command was cleared partway, for example by getting hit |

**Orange has two meanings depending on where it appears.** Orange timing numbers and input icons indicate a late input accepted thanks to the random window. Orange text beside a step indicates an incorrect input followed by an accepted input. The orange `F` in the second image does not mean that `11t` was late.

**Practice goal:** First complete the command. Then keep the gap between each pair of inputs to 13 Ticks or less and eliminate unintended simultaneous inputs.

The result stays until the first input of the next attempt is accepted. P1 only.

**How the game accepts the inputs (confirmed by ROM analysis)**

- **Press only the required input on that Tick.** If another button or direction is also pressed on the same Tick, the step is not accepted. For example, pressing forward and LK together while the game is waiting for forward does not count as forward (shown as `LK+F`). The command keeps waiting, so entering forward again afterward still works.
- **A held input does not count.** Only the moment an input starts is accepted. Pressing forward before the second LP and holding it does not count as the third step (the second image above). Start pressing forward after the second LP.
- **The window is random.** Each time an input is accepted, the game rolls the window for the next one. Within 13 Ticks of the previous input always works, 14 to 18 Ticks depends on the roll, and 19 or more never does. Steps accepted 14 or more Ticks after the previous one are shown in orange.
- This tool keeps the super meter stock at 99, so a move never fails for lack of meter.

**Supported moves**

| Move | Character | Command |
|---|---|---|
| `Darkness Illusion` | Morrigan | LP LP forward LK HP |
| `Finishing Shower` | Morrigan | MP LP back LK MK |
| `Cryptic Needle` | Morrigan | forward HP MP LP forward |
| `Luminous Illusion` | Lilith | LP LP forward LK HP |
| `Midnight Pleasure` | Demitri | LP MP forward MK MK |
| `Moment Slice` | Gallon | LP MP forward LK MK |
| `Pharaoh Magic` | Anakaris | MK LP down LK MP |
| `Pharaoh Salvation` | Anakaris | HK MP down MK HP |
| `Pharaoh Decoration` | Anakaris | HK MP LK down LP MK HP |
| `Tenraiha` | Lei-Lei | LK HK MP MP up |

**When you change characters:** If the trainer is on, it switches to a move for the new character: the last move you selected for that character during the current FBNeo session, or the first listed move. Nothing is displayed for unsupported characters; the panel returns when you choose a supported character. If you select `Off`, the trainer stays off when you change characters.

GC Command Trainer is hidden only while Seq. Command Trainer is displayed for a supported character.

# Part 4: Analyze

Measure moves and gaps.

<a id="10-data"></a>
## 11. Read move data and gaps

**In this chapter, learn how Ticks relate to displayed frames, how to read move data, and how to measure gaps with Frame Meter and Meaty Timing.** You can check whether you can interrupt the opponent's offense, and on which Tick your wake-up attack connects.

<a id="ticks-and-frames"></a>
### 11.1 Ticks versus displayed frames

**A Tick (`t`) is an internal game frame.** Distinguish it from a displayed frame.

| Speed | Relationship |
|---|---|
| Normal (`Game Speed = 0`) | One displayed frame = one Tick |
| Turbo 3 (`Game Speed = 3`) | Three displayed frames = four Ticks |

At Turbo 3, some displayed frames contain two Ticks of game processing. You cannot compare move startup or input intervals by assuming one displayed frame always equals one Tick. Check each feature's unit.

| Measured in Ticks | Measured in displayed frames |
|---|---|
| Tick Data, Action Timeline, Frame Meter | Recording/playback and recording `Loop Interval (Frames)` |
| Action Steps Wait, Loop Wait, Random Start Wait, Button Wait, Random Delay | Show Jump In Trainer |
| PB/GC windows and histories | Show Dashes Interval, Show Dash Time |
| Air Guard Gaps, Frame Trap Trainer, Chain Trainer, Reversal Trainer | Dash Attack Cancel / Attack Dash Gap Trainer |

Match the measured side, game speed and units before comparing numbers.

<a id="tick-data"></a>
### 11.2 Tick Data

**Tick Data measures startup, active time, recovery and frame advantage in internal frames.** The original Frame Data measured displayed frames, which made its results unstable at turbo speeds. Tick Data avoids the variation caused by turbo frames, and its **counting conventions are aligned with [published frame data tables](http://darkstalkers.web.fc2.com/savior/savior.html)**.

Enable `Trainer > Tick Data` and select P1 or P2 under `Tick Data Side`. P2 is useful for checking a move performed by a recording or Action Steps.

![Tick Data after Demitri's dash, then Demon Cradle, was blocked](images/tick_data.png)

This example shows Jedah blocking Demitri's Demon Cradle after a dash. Start with these three values:

- **Startup 4t:** the attack hitbox appears on the move's fourth Tick.
- **Recovery 19t:** recovery after the attack hitbox ends.
- **Advantage −18t:** Demitri is at a disadvantage of 18 Ticks after the move is blocked.

<details>
<summary>Read active periods and calculate Total</summary>

`Active 3 / 20t` shows two active periods lasting 3 and 20 Ticks. Multi-hit moves show one number per active period.

Here, `Total 45t` is 4 + 3 + 20 + 19 − 1. Startup and active time both include the first Tick with an attack hitbox, so subtract one.

</details>

Below the move data come [Meaty Timing](#meaty-timing) (11.3), when it has a result, and the green history, [Action Timeline](#action-timeline) (11.5). Each has its own section on how to read it.

| Field | Meaning |
|---|---|
| `Startup` | Startup until the attack hitbox appears |
| `Active` | Duration of the attack hitbox |
| `Recovery` | Recovery portion of the move |
| `Total` | Measured duration of the whole action, including gaps between the hits of a multi-hit move; the attacker's own hitstop is excluded |
| `Advantage` | Advantage for the measured side; positive means that side can act first |
| `Hitstun / Wakeup` | Measurements relating to the opponent's stun or wake-up |
| `Hitfreeze` | Contact freeze; `*` means the attacker was not frozen |

Startup, active and recovery use the attack hitbox; startup is not simply the moment the move contacts the opponent. The attacker's own hitstop is excluded from these values.

However, Tick Data is not guaranteed to match every value in the tables. Open "Comparison with frame data tables and measurement limits" below for the conditions to match.

<details>
<summary>Comparison with frame data tables and measurement limits</summary>

**The tables it follows:** [Darkstalkers Frame Data (Vampire Savior)](http://darkstalkers.web.fc2.com/savior/savior.html), in Japanese. There, startup (発生) is the frame the attack box appears, active (持続) the frames it stays out, recovery (硬直) the move's follow-through frames, and advantage (硬直差) the difference from the frame the first side can act to the frame the other can. The tables were measured on the same 1997/05/19 version as this tool, at Normal game speed, where one displayed frame is one Tick. This lets you compare the values in the same units. Tick Data also counts internal frames at Turbo 3. Measurement conditions and ranges can differ; see the limits below.

Keep these limits in mind:

- The tables measure advantage mostly point-blank in the corner, a multi-hit move from its last hit, and leave out values that vary a lot with the situation, such as jump attacks. When comparing Advantage, match the spacing, the corner and the hit you landed.
- A chain may be measured as one continuous sequence. Do not copy its result directly into a single-move data table.
- Moves with a super flash may produce large Total or Recovery values.
- For a jump normal that lasts until landing, the landing Tick counts as the final recovery Tick in Recovery and Total. The landing animation that follows can be canceled into a grounded normal, so it adds no recovery, and Advantage is measured without waiting for that animation to end. The tables do not treat landing as a vulnerable window either, since you can block right after landing. If the move's state ends in the air, it ends there, and an air special's landing recovery is counted.
- The tables give jump attacks as whiffed in the air and played out. Startup and active match Tick Data (checked on Demitri's jumping LP, MP, HP, MK and HK), but recovery differs: the tables count only the follow-through frames after the box (3 for the jumping LP), while Tick Data counts until landing, as long as the move's state (`$105`) lasts (14 for the same whiff). Landed low, a jump attack is cut short by the landing, so its active and recovery read shorter than the tables.
- Projectile active time does not represent all the time the projectile continues flying after the character's measurement ends.
- Startup and active share the first hitbox Tick. For a basic single move, read `Total = Startup + Active + Recovery − 1`: startup 4, active 3 and recovery 7 give Total 13.

</details>

<a id="meaty-timing"></a>
### 11.3 Meaty Timing: check when your attack connects

**See when your attack connected as the opponent recovered, and which active Tick made contact.** It covers wake-up, recovery from blockstun or hitstun, and air recovery. Test your setup against the dummy's response, then use this readout to review its timing.

![Meaty Timing: under the Tick Data rows, Wake-up  Reversal +0t  Active 2t. On the Frame Meter below, P2's magenta bar sits under the second of P1's three red tiles](images/meaty_timing.png)

In this example, Demitri's jumping LP connects on Morrigan's wake-up, on the second of its three active Ticks (the same scene as the safe jump in [10.B](#safe-jump-example)).

| Readout and field | What it means in this example |
|---|---|
| Tick Data: `Active 3t` | The attack has three active Ticks in total |
| Meaty Timing: `Wake-up` | The attack connects on wake-up |
| Meaty Timing: `Reversal +0t` | Contact occurs on the opponent's reversal Tick |
| Meaty Timing: `Active 2t` | Contact occurs on the second active Tick |

Frame Meter shows the same timing: P2's magenta bar sits directly below P1's second red tile. The tile under the bar is yellow because the hit landed on that Tick. The yellow before the bar is the knockdown and the yellow after it is the hitstun from the meaty; it is one color, so the number on the run (113) counts both.

<a id="meaty-landed"></a>
**Where your jump landed: `Landed Rev+2t`**

On a wake-up, the row also shows how many Ticks after the opponent's reversal Tick your jump landed. Compare it with the startup of their reversal to check a safe jump.

| Readout | Meaning |
|---|---|
| `Wake-up  Reversal +0t  Active 3t  Landed Rev+2t` | Contact on the reversal Tick, landing 2 Ticks after it |
| `Wake-up  Landed Rev-3t  No Contact` | You landed 3 Ticks before their reversal Tick; the jump attack did not touch them |
| `Wake-up  Landed Rev+1t  No Contact` | No contact; you landed 1 Tick after their reversal Tick |
| `Wake-up  Reversal +3t  P2 Hit First  Landed Rev+1t` | Their attack reached you after you landed (also when you blocked it) |

- When the jump attack touched them, the landing is counted without the hitstop. Against an invulnerable reversal the jump attack touches nothing and causes no hitstop, so the row gives the Tick you would land on then.
- You can block from the Tick you land. On the developer's machine, against Demitri's heavy Demon Cradle (Tick Data Startup 4, attack box 3 Ticks after the reversal Tick), all 22 landings from `Landed Rev+0t` to `+3t` with back held were blocked. As a guide, if N in `Landed Rev+N` is smaller than the Startup of their reversal, you block in time.
- This was checked only with you as P1. As P2, the result when your landing and their attack box come on the same Tick is unconfirmed.
- Air specials (their landing has recovery) and a jump that was in the air when you knocked the opponent down are not counted. Landings more than 30 Ticks before or after the reversal Tick are not shown.
- It says nothing about a guard cancel against a jump attack they blocked.

The readout appears between the basic Tick Data and Action Timeline. `Show Meaty Timing` (on by default) appears as an indented setting beneath `Tick Data` on the `Trainer` tab when Tick Data is on. The help text on the right of the menu sums up how to read the row.

![On the Trainer tab, Show Meaty Timing is indented under Tick Data, with its help text on the right](images/meaty_timing_menu.png)

<a id="meaty-timing-strategy"></a>
#### Choose your attack and timing based on the opponent's response

**Hitting as early as possible is not always the best choice.** Choose the attack and its timing based on what you expect the opponent to do.

| Expected response | Timing and attack to aim for | Goal |
|---|---|---|
| Dark Force activation or jump | **A low at `+0t`** | Hit before the opponent starts the action. Holding up-back will not block a low |
| Jump or a light normal while holding a guard direction | **A non-low attack around `+2t`** | Catch the transition from guarding to acting. This also helps cover certain actions that avoid lows |

Against a jump, `+0t` targets the opponent **before the jump starts**, while `+2t` targets **the start of the jump**. Results depend on spacing and the attack's hitbox, so set the dummy to the response you want to test.

<details>
<summary>Timing reference: +0t through +6t</summary>

`Reversal +0t` means contact on the opponent's reversal Tick; `+2t` means two Ticks later. The following assumes the opponent acts as early as possible. Move-specific properties, such as invulnerability, still apply.

| Readout | What to expect |
|---|---|
| **`+0t`** | Only blocking and reversal specials are available. An opponent pressing a light normal while holding a guard direction blocks because the normal cannot start yet. Against up-back, a low hits; an attack that can be blocked standing is blocked |
| **`+1t–+3t`** | Can catch a light normal or the start of a jump. However, Zabel's jump, Sasquatch's wake-up dash and Anakaris's float can avoid lows. The opponent can also activate Dark Force |
| **`+4t`** | Can trade with a normal that starts in four Ticks. Watch especially for Bulleta's and Lilith's crouching normals. A jump started at the earliest opportunity can avoid lows |
| **`+5t`** | The boundary where throw invulnerability expires. At the same timing, a throw may succeed or fail depending on character processing order |
| **`+6t`** | Can target the end of throw invulnerability without depending on processing order. The opponent must still be in throw range and must not be avoiding the throw by jumping or through another form of invulnerability |

</details>

**Start by fixing the opponent's response.** Vary when the same attack connects, and compare the Meaty Timing readout with the actual outcome. Once you understand the conditions, mix the opponent's responses to practice making reads.

Meaty Timing reports contact timing; it does not judge whether a setup worked or a jump was stopped. Whiffs and contacts outside its measurement window leave the previous result on screen, so check that the readout updated for the exchange you just tested.

<a id="meaty-timing-qbee"></a>
**Q-Bee's wake-up uses `Actionable`, measured from the first Tick she can start any action, specials and normals alike.** See below for her head-shake invulnerability and timing targets.

<details>
<summary>Against Q-Bee: Actionable timing and the head shake</summary>

**Q-Bee's wake-up is counted differently.** She has no reversal Tick, and the row reads `Wake-up  Actionable +0t`. `Actionable +0t` is the first Tick she can start anything, specials and normals alike (other characters start specials on the reversal Tick and normals a Tick later).

- If she does nothing, the last part of her wake-up (the head shake) lasts until `+1t` or `+2t`, and ordinary strikes do not connect during it (per the game's strike test in the ROM; in the developer's in-game logs, no strike connected during it either). A strike can reach an idle Q-Bee from `+2t` or `+3t`, depending on the turbo cycle. Frame Meter shows the head shake with a white lower half from `+0t` (the Tick she gets back up shows neither white nor stripes: nothing she does comes out on it yet, so in effect she is still down).
- An action at `+0t` ends the head shake there. Dark Force carries straight on with its own invulnerability.
- A jump at `+0t` is airborne by `+3t`. To cover both an idle Q-Bee and a jump, a non-low around `+3t` is a reasonable target.
- Her throw invulnerability lasts until `+3t` (the stripes on Frame Meter).

</details>

<details>
<summary>Measurement conditions and special readouts</summary>

- The first word is the situation: `Wake-up` (after a knockdown), `After Guard` (blockstun), `After Hit` (hitstun) or `Air Recovery` (recovering in the air from a hit).
- `Reversal +0t` is the contact Tick minus the opponent's reversal Tick. The reversal Tick is the first Tick the opponent can act again, when only blocking and special moves are available: the Tick Frame Meter marks with a magenta bar ([11.4](#frame-meter)). It is not the Tick an input was sent, nor the first Tick a normal can come out. Contact on that same Tick is `+0t`.
- `Active 4t` means contact on the fourth active Tick, counted from 1 the way Tick Data counts `Active`: Ticks frozen in hitstop are not counted, and moves that keep animating through hitstop are. For a move with several active periods, `Active 2:3t` is the third Tick of the second one. `Active -` means a projectile or a throw made contact; which Tick of the move that was cannot be told. A projectile's contact reads `-` even while your own attack box is out.
- For each recovery, the first hit or block from `+0t` to `+30t` is recorded; later hits of the same string do not change it. A contact before the reversal Tick, while the opponent is still in stun, is not recorded. If the opponent's attack struck you first (an invulnerable reversal, for example), the row ends with their side and `Hit First`, such as `P2 Hit First`, instead of `Active`.
- The opponent is the side opposite `Tick Data Side`. Q-Bee's wake-up is counted as `Actionable` ([above](#meaty-timing-qbee)). Changing characters, the end of a round, loading a state, changing `Tick Data Side` or turning it off clears the row, and a recovery already under way when measuring starts is not measured.

</details>

<a id="frame-meter"></a>
### 11.4 Frame Meter

**Frame Meter shows the properties of normal and special moves as colored bars.** They show how startup, active frames, recovery, invulnerability and other states unfold. Use it alongside the numbers if colors and lengths make move properties easier to understand.

Set `Frame Meter = yes` at the bottom of the `Display` tab to show both players' states along the bottom of the screen, one tile per Tick. Enabling it displays three additional settings beneath it, described in the table below. The upper row is P1 and the lower row is P2. P1's `Startup / Total / Recovery / Advantage` sits above the meter and P2's below it.

![Frame Meter: the upper row is P1 (Demitri) with 3 green, 3 red and 7 blue tiles. The lower row is P2 (Morrigan): 14 yellow tiles, the first with a gray top (numbered 13), then 5 tiles striped on the lower half, the first with a magenta bar along the top](images/frame_meter.png)

In this example, P2 (Morrigan) blocks P1's (Demitri's) attack. The upper row shows startup, active time and recovery; the lower row shows blockstun, followed by the reversal Tick and throw invulnerability. Compare both players' states on the same Tick.

![On the Display tab, Frame Meter : yes displays three additional settings beneath it](images/frame_meter_menu.png)

| Tile color | State |
|---|---|
| Green | Startup; also Dark Force activation |
| Red | Attack box out, or a throw: a throw has no attack box, so the Ticks the game tries the grab (whiffs included) and the Tick the opponent is grabbed are shown |
| Blue | Recovery, up to and including the Tick the move ends. For a jump normal that lasts until landing, the landing Tick is the last blue tile |
| Yellow | Hitstun or blockstun, or being thrown |
| Orange | Projectile out |
| Solid white on the lower half | Invulnerable: neither strikes nor throws can touch the character. The tile keeps its own color, so you can see where invulnerability ends during startup. Not shown while hit, knocked down or getting up |
| Red and white stripes on the lower half | Throw invulnerable (with `Show Throw Invulnerability` ON). Display only; the numbers do not change. Not shown while hit, knocked down or getting up |
| Light blue | Jump or dash (with `Include Jumps / Dashes` ON) |
| Dark gray | Idle, or the landing animation after a jump normal's landing Tick. That animation adds no recovery (as in Tick Data) |
| Magenta bar along the top | Reversal-only Tick: only blocking and special moves are available (see below) |
| Gray bar along the top | A Tick the character spent frozen in hitstop; left out of the numbers and run counts (see below) |
| Tile borders joined in yellow | PB window open (only with `Show P1 Inputs` ON) |
| Tile borders in yellow-green | PB succeeded |

**The number on a run counts Ticks in that state, excluding frozen Ticks marked with a gray top.** The screenshot has 14 yellow tiles, but the first has a gray top and is excluded, so the number is 13. A number is shown only when the counted duration is at least five Ticks.

**The gap between the attacker's last blue tile and the defender's tile with a magenta top is the Advantage.** In this screenshot, the attacker's last blue tile is 5 Ticks earlier, so the readout shows `5` for the attacker and `-5` for the defender. The last blue tile is the Tick the move ends; the magenta one is the Tick the defender comes out of stun (recovery is drawn up to and including the Tick the move ends, as in frame data time charts).

When neither player has done anything for five Ticks, the meter stops. While it is stopped, hold down-back or down-forward to scroll the log back and forth. The next action starts a new log.

| Related setting | What it does |
|---|---|
| `Show Throw Invulnerability` | Marks throw-invulnerable Ticks with stripes on the lower half of the tile (on by default). Display only; the numbers do not change |
| `Include Jumps / Dashes` | Shows jumps and dashes too (on by default). Off: attacks and hitstun or blockstun only. Walking is not shown either way |
| `Show P1 Inputs` | Draws P1's inputs above the meter on each Tick they change. While on, hitstop Ticks and the PB window are shown too: inputs are accepted during hitstop, and this is for seeing when yours went in |

Frame Meter counts differently from [Tick Data](#tick-data). Switching the throw-invulnerability or P1-input display does not change the numbers. The developer checked the values using Demitri's 12 standing and crouching normals ([release notes](RELEASE_NOTES.md#v117223)). This does not cover every character or move.

<details>
<summary>Details of the marks and measurement rules</summary>

The figures in the text rows count differently. `Startup` includes the first active Tick, so it is one more than the green tiles (3 green tiles read `Startup 4`). `Recovery` is the blue count (7 blue tiles read `Recovery 7`). The last blue tile is the Tick the move ends; frame data tables count up to that frame as recovery and draw it in their time charts too.

**Black dots mark a pair of Ticks processed within the same displayed frame.** At Turbo 3, four Ticks pass in three displayed frames. The dots sit on either side of the shared border between the two tiles. Idle tiles get no dot. At Normal speed (`Game Speed = 0`), there are none.

**A magenta bar along the top of a tile marks a reversal-only Tick: only blocking and special moves are available.** It appears on the first Tick a character can act after a wake-up, blockstun, hitstun or an air recovery. A special move can start on that Tick; normals, dashes and jumps only from the next one. The tile keeps its own color under the bar (green if a special starts there). It shows for both P1 and P2, whatever the guard action settings and whether or not a move comes out. Q-Bee's wake-up has none: her specials start a Tick later, like everything else.

**Invulnerability marks use hurtbox data and the game's invulnerability and strike-acceptance flags.** They do not exactly match the hitbox display: a character can have a visible hurtbox while rejecting ordinary strikes. Some moves are invulnerable only because their hurtboxes disappear, such as Bishamon's Kirisute Gomen (fully invulnerable on frames 1 to 13 in the frame data tables); these are shown too. `Show Invuln Timer` on the Analysis tab covers only some forms of invulnerability, so its coverage differs. Invulnerability keeps running out during hitstop, and with `Show P1 Inputs` OFF, hitstop Ticks in which neither attacking character advanced are omitted, so a move that hits can show fewer invulnerable Ticks than the same move whiffed (Morrigan's Shadow Blade: 7 on a whiff, 5 on a hit, the other 2 inside the hitstop). Turn `Show P1 Inputs` ON to see every Tick.

**To make invulnerability during actionable periods easier to see, the meter omits white marks and throw-invulnerability stripes during hitstun, blockstun, knockdown and wake-up.** This display rule applies on the ground and in the air; it does not mean those states are always invulnerable. Q-Bee's head shake at the end of her wake-up is shown white from `Actionable +0t`, the first Tick she can act: the hitbox display draws her hurtbox, but ordinary strikes do not connect and she is throw invulnerable.

**Being in hitstop does not always mean an attack has stopped advancing.** Some moves keep animating through hitstop; excluding those Ticks would make their measured active duration too short.

- `Show P1 Inputs` ON: every hitstop Tick is displayed.
- OFF: a hitstop Tick is kept if either attacking character advanced. It is omitted if neither did.
- **Among the displayed tiles, a gray top means that character was frozen, so the Tick is excluded from its numbers.** Ticks in which the attack advanced are counted. A column can be kept because the opponent's attack advanced while your character's tile has a gray top.

Switching the input display can therefore change the number of visible tiles, but not the measured values.

**PB (Push Block):** on the defender's row, the tile borders join in yellow while the PB window is open. Most of the window falls in hitstop, so it is shown only with `Show P1 Inputs` ON. When a PB succeeds, the borders on the pushing side's row turn yellow-green; that is always shown.

</details>

The Frame Meter comes from tirsod's [VSAV_FrameMeter](https://github.com/tirsod/VSAV_FrameMeter).

<a id="action-timeline"></a>
### 11.5 Action Timeline and Step Wait Ticks

**Action Timeline in Tick Data** displays a sequence of actions so you can examine the total time a setup takes in Ticks, as well as individual move data.

For example, you can test **how many Ticks to spend setting up an attack timed to the opponent's wake-up**, or **how far away you can start a walk-up throw and still perform it within 15 displayed frames (20 Ticks at Turbo 3)**. Check the elapsed time in Action Timeline, vary the starting distance and compare the actual results to develop practical setups.

Enable `Trainer > Tick Data` to show the green history below the move data. Timestamps start at 1t; subtract them to find the interval between events. In the screenshot, `20t Demon Cradle` to `23t Guard` is a three-Tick interval, or the fourth Tick when counting the move's starting Tick. `Total 45t` measures the move, while `65t Free` marks when you could act again on the history's clock; they cover different spans.

To hide only the green history, set `Show Action Timeline = no` under `Tick Data`. The Tick Data rows stay.

The history is finalized when you remain actionable and neutral for ten Ticks after entering that state. `Timeline Cut (Free Ticks)`, indented under `Show Action Timeline`, changes that length from 0 to 60 Ticks (0 finalizes it on the first actionable Tick). Its ending `Free` timestamp marks the first actionable Tick, not the end of that wait. A long neutral pause splits a setup into separate histories; to keep it in one, set `Timeline Cut (Free Ticks)` longer than the pause. Continuing to walk does not meet this ending condition.

The green `ACTION TIMELINE` in Tick Data shows the stages of an action on a shared clock. For example, `1t PreJump > 4t Air > 10t MP` identifies the Ticks when prejump, airborne state and MP occurred. Do not add these timestamps together.

`Show Step Wait Ticks` displays the actual wait between Action Steps. `Step.2 Wait:13` is the measured interval from the preceding step. `Act` is the Ticks spent entering that step's own inputs. `Loop Wait` measures the boundary between passes. This lets you distinguish a configured timing from its measured result.

<a id="air-guard-gaps"></a>
### 11.6 Air Guard Gaps

**This feature visualizes where you could act after air guarding, whether your actual interrupt was well timed and who can act first after landing.** Use it against jump attacks and air-dash attacks as well as air chains.

**Check `Gap` for time in which you could act. A gap alone does not mean your chosen attack is fast enough.**

Enable `Trainer > Show Air Guard Gaps` and air-block the dummy's offense.

![Air Guard Gaps after air-blocking Jedah's air chain](images/air_guard_gaps.png)

In this example you air-blocked Jedah's air chain. The first row shows that Jedah started J.LP on the 7th Tick of his jump; the move had 6 Ticks of startup. Each subsequent row shows a hit, the following attack and the gap between them: 2, 6, 4, 6 and 0 Ticks. On the last row the orange `L` is Jedah landing and the blue `L` is your own landing, 18 Ticks into the gap. `Landing Advantage P2 +14t`: Jedah could act 14 Ticks before you. You pressed nothing, so the right column shows only your jump: 3 Ticks of prejump, then your first guard on Tick 14 after leaving the ground.

| Question | What to inspect |
|---|---|
| Can I interrupt an air chain that looks like continuous blockstun? | Gap between hits and the startup of your chosen response |
| Was my actual interrupt timed well? | Press time, contact time and WIN/LATE/blockstun-input results |
| Who has advantage after I air-block a jump or air-dash attack and land? | Side and Tick value in Landing Advantage |
| When did I air-block? | Opponent's Jump/Dash-to-attack timing and your PreJump-to-Guard display |

Change the timing of your air guard against the same attack to compare gaps and landing advantage.

| Example or symbol | Meaning |
|---|---|
| `Jump > 6t J.LP(5t)` | Opponent started J.LP on jump Tick 6; the move has 5-Tick startup |
| `PreJump … > Guard …` | Your prejump and guard timing; compare it with the opponent's opening action |
| `Gap` | Time you could act before the next contact or landing |
| `\|` | Next contact |
| `L` | Landing; blue for P1, orange for P2 |
| `LP 2t>6t (5t) WIN` | LP pressed on gap Tick 2 and hit on Tick 6, with 5-Tick startup |
| `LATE 4t` | Four Ticks later than the latest input that could have won |
| `NO GAP` | Even the earliest press of that move would not be fast enough |
| `In Blockstun 14t at 9,13t` | Presses occurred on Ticks 9 and 13 of 14-Tick blockstun; normal inputs during stun are discarded |
| `Landing Advantage P2 +15t` | After the last contact, P2 could act 15 Ticks earlier |

`NO GAP` applies to the move being examined. It does not mean every possible response is impossible.

An Action Steps setting of `Auto (10)` can appear here as `Dash > 12t`. The script and the game count from different starting points. Do not compare those values as if they started from the same Tick.

<a id="chain-trainer"></a>
### 11.7 Chains and links: Chain Trainer

**After a normal attack hits, this feature shows, Tick by Tick, whether the next move chained and whether a link was in time.** It reads the game's own cancel check (the check was confirmed through ROM analysis).

**Look at the result's color first: green connected; red did not, or the press was too late or too early. Then compare where you pressed with the window drawn on the line.**

Set `Trainer > Chain Trainer` to the attacking side, `P1` or `P2`, and land a combo on the dummy.

![Chain Trainer for an Anakaris combo with two links and chains](images/chain_trainer.png)

In this example P1's Anakaris hit Morrigan with a dash LK (`D.LK`), linked into LP, chained into LK, linked into LP again, and chained into LK and HK.

- `LINK 3t/3t` on the first line: the LP was pressed on the 3rd Tick after D.LK ended and you could act, and it linked; a press up to Tick 3 would have linked. That was the last possible Tick. `=` marks the window.
- `CHAIN 4t` on the second line: the LK pressed on the 4th Tick after the LP hit was taken as a chain. `-` is hitstop; a press there is held and judged on the Tick hitstop ends. `|` is the Tick the next move came out.
- `CHAIN 9t` on the last line: the HK pressed on Tick 9.

| Example or symbol | Meaning |
|---|---|
| A chain line, e.g. `LP > LK` | The move that hit and the next button pressed. Tick 1 is the Tick after the hit |
| A link line, e.g. `D.LK > LP` | The move that ended and the next move. Tick 1 is the first Tick you could act after the first move ended |
| `-` | Hit stop. A press is held and judged on the Tick it ends |
| `=` | On a chain line, a press on this Tick is judged on this Tick. On a link line, a press here would have linked |
| `.` | Outside the window |
| `P`, `K` | Your presses, colored by strength (light blue for light, yellow for medium, red for heavy) |
| `\|` | The cancel came out: the next move started on this Tick |

| Result | Meaning |
|---|---|
| `CHAIN 4t` | The press on Tick 4 was taken as a chain |
| `RAPID` | A rapid cancel came out |
| `LATE 2t` | Two Ticks after the chain window's last Tick |
| `EARLY 3t` (chain line) | Pressed before the move hit, 3 Ticks before Tick 1 |
| `MULTI` | Two or more different buttons were waiting to be judged, so nothing chained. They need not be pressed together: pressing them on different Ticks of hitstop does it too |
| `NO CHAIN` | The move does not chain into that button |
| `?` | Inside the window, refused for another reason |
| `HIT` | You were hit |
| `LINK 3t/5t` | The link connected: pressed on Tick 3, and a press up to Tick 5 would have linked |
| `GAP 7t/5t` | It hit after the opponent could act, so no combo. A press up to Tick 5 would have linked |
| `GUARD 3t` | The opponent was blocking: a block string, not a combo |
| `EARLY 3t/1t` (link line) | Pressed 3 Ticks before the first move ended, so the next move never came out. A press on Tick 1 would have linked |
| `SP 8t/10t` | Canceled into a special with the press on Tick 8; a press up to Tick 10 would have combo'd. Red means it did not combo. `ES`, `EX` and `DF` (Dark Force) read the same way |

- One line per hit or per link. Up to six lines are kept; the oldest is removed first.
- A hit that lands 10 Ticks or more after the opponent could act starts a new combo from the top line.
- A chain into the same button (HK into HK, say) makes no line. Rapid cancels (`RAPID`) and link lines are shown for the same button.
- A pursuit (an attack on a knocked-down opponent) makes no line.
- A press after the chain window, while the first move is still running, is classified as follows: if that button could still have linked, it is a link line's `EARLY`; if not, the chain's `LATE`. Whether it could have linked comes from that move's startup, learned when you pressed it and it hit (standing and crouching versions are learned separately). Until that move has hit at least once since the script started, the press reads as `LATE`. The same applies after you change the opponent's character, until the move hits again.
- It is drawn at the same height as Air Guard Gaps, shifted slightly to the right so that it does not cover the hit count on the P1 side. With Air Guard Gaps also on, it goes below it. While Chain Trainer is on, GC Command Trainer and Seq. Command Trainer, which share that space, are not drawn.

<details>
<summary>Supported cases and limitations</summary>

- A link's `/Mt` is the last press that lands before the opponent's reversal Tick (the Tick from which they can guard or act). A hit on that Tick or later is not counted as a combo. The number of Ticks to the reversal Tick comes from 77 hits of Anakaris's normals on Morrigan. Other matchups have not been checked yet. When the reversal Tick is not known (for example, the opponent was not in ground hitstun), or the display disagrees with the game's actual result, `/Mt` is not shown.
- Links in the air are not judged.
- A link into a special is judged when the character's body hits. When a projectile hits first, whether that hit linked is not checked.
- How late a special can cancel a normal (the special's cancel window) has not been measured. A special's `/Mt` is the deadline for the combo.

</details>

<a id="reversal-trainer"></a>
### 11.8 Reversal timing: Reversal Trainer

**This feature shows how many Ticks early or late your reversal was, against the first Tick the move can come out on.** It covers wake-ups, and recovering from a block, a hit, an air hit or a throw escape.

Set `Trainer > Reversal Trainer` to the side whose timing you want to see, `P1` or `P2`. Press a button or enter a dash around the end of a recovery and a line appears at the top left of the screen.

```
Reversal P1    early|late
Wake-up SP   ....P..|.......  -3t
Guard   LP   .......|.P.....  +2t
Hit     SP   .......P.......   0t
```

In this example the special on wake-up was 3 Ticks early and did not come out, the LP after a block was 2 Ticks late, and the special after a hit came out on the first possible Tick.

**`0t` is the first Tick the move can come out on.** Minus is early, plus is late. `0t` is green, up to 2 Ticks away yellow, anything further red.

| Move | The press that reads `0t` |
|---|---|
| Specials, ES and EX moves (`SP`) | The command's button on the reversal Tick, the one with the magenta top edge on Frame Meter ([11.4](#frame-meter)) |
| Normals and throws (`LP` to `HK`), Dark Force (`DF`), dashes (`Dash`) | One Tick later. They cannot come out on the reversal Tick |

There are two exceptions. On Q-Bee's wake-up, specials share the same `0t` Tick as every other action. Bishamon's Kienzan does not come out on the reversal Tick, so its `0t` is one Tick later.

| Display | Meaning |
|---|---|
| `Wake-up` / `Guard` / `Hit` / `Air` / `Throw` | Wake-up / after a block / after a hit / recovering from an air hit / after a throw escape |
| The bar | One character per Tick, with `0t` in the middle. Left is early, right is late |
| `P`, `K` | Your presses. The one the number is for is colored by strength (light blue for light, yellow for medium, red for heavy); the others are gray |
| `D` | A dash input |
| `S` | A special that came out without a press (such as the dummy's `Reversal - Char. Specific`) |
| `<`, `>` | A press outside the bar, 8 Ticks or more away |
| `?` after the number | The command was completed but no move came out (not enough meter, for example) |

- **If you meant to do a special and the line reads `LP` to `HK`, the command was not completed.** A direction was missed or its time ran out.
- A special pressed too early to come out still counts as `SP`, as long as its command was completed.
- With several presses, a completed special is judged first; otherwise the button or dash nearest to `0t`.
- Presses up to 12 Ticks before and after are considered. If there were none, no line appears.
- Presses during the push block and guard cancel windows are not counted. Blockstun that ended in a guard cancel, and air guards, make no line.
- Up to six lines are kept; the oldest is removed first. The lines stay after you restore a state ([5.5](#save-state)).
- With other displays at the top left, it goes below them.

The Tick used for `0t` was measured on 373 of the dummy's wake-ups. With a player's own presses on wake-up, it has been verified in-game that a special comes out on `0t` and never before it. Other recoveries have not been verified with a player's own presses yet. Set it to `P2` to watch the dummy: with every wait at 0, its reversals read `0t`.

### 11.9 Other trainers

| Option | What it measures |
|---|---|
| `Show Frame Trap Trainer` | Gap from P2 leaving hitstun/blockstun to the next contact |
| `Show IAD Trainer` | Air-dash height, not time |
| `Show Dashes Interval` | Displayed frames between dashes |
| `Show Dash Time` | Dash duration in displayed frames |
| `Show Dash Attack Cancel Trainer` | Displayed frames from dash start to attack start |
| `Show Attack Dash Gap Trainer` | Displayed frames from attack recovery to dash start |
| `Show Unblockable` | Whether the attack that hit was unblockable ([below](#show-unblockable)) |
| `Show Short Hop Counter (Sas)` | Consecutive Sasquatch short hops |
| `Show Bishamon UBK Trainer` | Standing/crouching unblockable-range aid on P2 for the supported Bishamon moves, with a line on the ground for learning it from the shadows ([below](#bishamon-ubk)) |

<a id="show-unblockable"></a>
#### Check whether an attack hit unblockably

**`Show Unblockable`** puts a green `Unblockable` over the side an attack has hit, but only when the game did not let it guard that attack. It works for every character and move, on P1 and P2. It does not look the move up in a list; it applies the game's own guard rules to every hit, so an attack that could be guarded this time, because the spacing or the timing was off, shows nothing.

The moves on the [Japanese strategy wiki's list of unblockables](https://seesaawiki.jp/vswiki/d/%A1%DA%B6%A6%C4%CC%A1%DB%A5%AC%A1%BC%A5%C9%C9%D4%C7%BD%B9%B6%B7%E2) are expected to show up as follows.

| When it appears | Moves on the wiki's list |
|---|---|
| **Hit before a guard pose could be taken.** The game never allowed the pose since that side could act (or for 10 Ticks or more, if it could act all along) | Gallon's Mirage Body (the clone's first attack) and ES Beast Cannon turned straight down. Bulleta's Cheer & Fire (normal version, every hit after the first). Bishamon's ES Karame Dama, air Karame Dama and Enma Seki. The end of Zabel's jumping LK (the last 3 of its 6 active frames). Lilith's Gloomy Puppet Show (against Q-Bee and Zabel). Anakaris's jumping kicks and Pharaoh moves |
| **Hit when the pose was dropped with back still held** | Lei-Lei's Tenraiha (the last iron ball). Also the end of Zabel's jumping LK against an opponent who was already in the pose |
| **The attack is of a kind that cannot be guarded** | Aulbath's Water Jail |
| **Hit while guarding at the right height** | Sasquatch's Big Trap |

- An attack that could have been guarded and simply was not shows nothing. The same goes for a low against a standing guard and an overhead against a crouching one.
- Throws, the later hits of a combo and a ground attack that hits an opponent in the air show nothing. In the air, Water Jail aside, the word appears only if that side could never have guarded since it could act.
- The word stays until that side is next hit, guards or is thrown. Restoring a state clears it.
- The game decides at random on every Tick whether P1 or P2 is processed first. On the one Tick at the edge, the same spacing and timing can therefore be guardable one time and not the next. `Unblockable` follows what happened that time.

Zabel's jumping LK (against an opponent already in the pose) and ES Karame Dama have been verified in-game to show up as the table says. Which row the other moves fall under is inferred from the ROM and the wiki's descriptions, and has not been verified in-game yet. Why Big Trap cannot be guarded is not known, so it may show nothing against an opponent who was not guarding.

**To check that it is right:** with `Dummy > Guard = None` and `Dummy > Pose = Back`, the dummy holds back all the time (use `Down Back` for lows). If every hit shows `Unblockable` and nothing it guards does, it is right. The dummy walks backwards, so try it in the corner. Do not use `Guard = Auto Guard`: it blocks without holding back, and standing or crouching does not matter ([4.1](#dummy-guard-mode)).

<a id="bishamon-ubk"></a>
#### Learn Bishamon's unblockable spacing from the shadows

**`Show Bishamon UBK Trainer`** (while you play Bishamon) shows above P2 whether the spacing is unblockable for Karame Dama or Bricks: `Both` against standing and crouching, `Standing` (blue) against a standing opponent, `Crouching` (yellow) against a crouching one, `No UBK` (red) for neither. The spacing is the distance between the facing edges of the two push boxes; the ranges come from a per-opponent table.

A line is also drawn on the ground at the height of your own shadow, marking where the edge of your shadow nearest the opponent needs to be. It is visible even from far away, so it shows how close you need to get. The colors match the text: blue for standing, yellow for crouching and green for both. While the tip of your shadow is on the line, the line's ends turn white. Walking does not move the line; your shadow moves toward it. The line's position is set from your shadow and push box while you are standing, and it stays there while you walk or attack. It moves when the opponent moves.

1. Put the tip of your shadow on the line and memorize the gap between the two shadows.
2. Set `Show Bishamon UBK Trainer` to `no` (the text and the line disappear) and recreate the same gap using the shadows alone.
3. Set it back to `yes` and check your result against the text and the line.

- The line does not draw an extra shadow; it overlaps only the tip of your shadow once you are in range. What you memorize is the two characters' shadows, which remain when the aid is off.
- It shows whether the spacing is within the table's range. It does not check whether the unblockable actually worked; [`Show Unblockable`](#show-unblockable) does.
- Morrigan and Lilith have no range in the table, so there is no line. Q-Bee's standing and crouching ranges are for different moves, so they are not merged into green: blue (upper) and yellow (lower) are drawn as two lines.
- No line is drawn while either character is in the air, has no shadow or has no push box. The text and the white ends follow the push box distance on each frame, so during a move they can disagree with the line.

# Appendix

Display and game settings, saving and updates, troubleshooting and the glossary.

<a id="12-options"></a>
## 12. Display and game settings

**In this chapter, adjust the on-screen displays and game settings for practice.** Show only the information you need and practice on a clean screen.

### 12.1 Keep the screen readable

Enable only the readouts you need under `Display`.

| Option | Purpose |
|---|---|
| `Language` | The language of the menu: `English` (default) or `Japanese`. It changes the option names and values, the help texts, the button hints at the bottom, the warnings, the Action Steps and Action Patterns screens, the Recording Wizard, and the windows for pattern names and files. The readouts shown during practice stay in English. `Reset This Tab` leaves it as it is |
| `HUD (Life / Meter)` | Life, meter and related readouts |
| `Show Tech Hit Mash` | Under the characters while the push block window is open: the Ticks left (Timer) and the presses counted (Mash). The same values as `Show PB Counter`, without the history. Requires the HUD |
| `Show Character Specific` | Two character-specific readouts: the projectile Anakaris has swallowed, and the command input for Aulbath's Direct Scissors. Requires the HUD |
| `Movelist` | Character move list |
| `Display Hitboxes` | Hitbox display |
| `Display Pushbox X Center` | Pushbox center; available when Hitboxes is enabled |
| `Pushbox Distance` | Character spacing: horizontal only, or horizontal/vertical/triangle |
| `Show Damage Calc (on P2)` | Damage taken by P2 |
| `Recording GUI` | Recording and playback status at the top left. Under it, for about two seconds, the result of a state save or restore and of Quick Recording ([5.5](#save-state)) |
| `Show Scrolling Input` | Your input history at the bottom |
| `Scrolling Input History` | How far back to view; 0 is newest. Does not pause the game |
| `Show Button Releases` | Marks button releases |
| `Hide Negative Edge Inputs` | Omits columns with no new input; does not remove dedicated release markers |
| `Show P2 Inputs` | Dummy inputs on the right |
| `Frame Meter` | Both players' states, one tile per Tick, along the bottom. Enabling it displays three additional settings beneath it ([11.4](#frame-meter)) |
| `Show Blocking Direction` | The lever direction a player held when they blocked, as an arrow over that player's head (P1 or P2). A new arrow stacks on top when the direction changes; each disappears after about two seconds. `Auto Guard` holds no lever and shows none, and neither does a guard with the lever in neutral (such as during guard-pose persistence after you let go of back) |
| `Show Mash Meter` | The remaining mash count over a grabbed character, or one in a hit that mashing shortens ([4.1](#grab-mashing)) |

Child options are hidden when their parent is OFF. The GC input bar requires `Show Scrolling Input`; some other readouts require `HUD (Life / Meter)`.

### 12.2 Life, Dark Force and speed

- `Gauge`: separate P1/P2 `Max Life`, `Refill Timer (seconds)` and `Infinite Dark Force`. `Refill Timer (seconds)` is how many seconds after a hit or a block ends the life comes back. If the character is being hit, blocking, knocked down or held in a throw at that moment, it comes back once that is over. Turn infinite DF OFF to let it end.
- `Game > Game Speed`: 0 is Normal; 1–3 are Turbo. Default is 3.
- `Game > BGM On`: after changing it, return through character select for it to take effect.
- `Game > Mute Idle Sounds`: stops the voice and sound effects a character repeats while idle, such as Gallon's growl and Jedah's dripping. The idle animation still plays, and attack, guard and hit sounds and BGM stay. Applies to both P1 and P2; off by default. It covers the idle sounds of Gallon, Dark Gallon, Jedah, Victor and Bulleta (crouching idle).

Character-specific options include `Anak Projectile`, `Gloomy Puppet Show` and `Lei-Lei Always Stun Item`. Some depend on the P1 character; settings under Dummy are not limited to P2.

With Anakaris as the dummy, `Pit of Blame` offers `None / Normal / ES / Random`. Random chooses no move, normal or ES once per knockdown. Its purpose is separate from an ordinary wake-up reversal, but `Random Guard Action %` also affects whether it runs.

### 12.3 Use Analysis when needed

`Analysis` provides internal timers for invulnerability, throw invulnerability, PB and other states. Leave these OFF for ordinary practice unless you need them.

These options show values straight from the game.

| Option | Value shown |
|---|---|
| `Show Throw Invuln Timer` | Throw invulnerability left, over the head as `Throw Inv` |
| `Show Curse Timer` | Curse time left, over the head as `Curse` |
| `Show PB Timer` | Push block window left, over the head as `PB`. A blocked hit sets it to 14; presses count until it reaches 0 |
| `Show PB PushBack Timer` | Push block pushback left, over the head as `PB PushBack` |
| `Show Hit Strength + PB PushBack` | At the top left, for each player: the strength of the last attack received and the push block pushback left |
| `Show Projectile Allocation` | The game's own allocation for what can be on screen at once, in hex. A readout only; it does not change the value |

`Random Guard Action % Check` checks how often `Random Guard Action %` allows the dummy to act. It shows the setting, the number of opportunities (`opp`) and how many passed the probability check (`roll+`). A guard that has not reached `Guards Before Action` is not an opportunity. After eight chances it turns green when the measured rate is within five percentage points of the setting, and red otherwise.

`Knockdown Logger` writes diagnostic logs under `scripts/reversal_logs`, including air-guard situations. `Show Pursuit Indicator` is explicitly marked incomplete; do not rely on it as a definitive OTG eligibility indicator.

`Show Jump In Trainer` shows the displayed frames from contact with P2 to your landing (on the Trainer tab up to v11.7.33.1). A landing that touched nothing is not recorded. For a jump on a wake-up, Meaty Timing's [`Landed`](#meaty-landed) gives the landing in Ticks.

<a id="13-save"></a>
## 13. Saving, backups and updates

**In this chapter, save and back up your settings and actions, and check the update procedure.** With a backup, you can return to the same practice setup after an update.

| Content to preserve | Location or method |
|---|---|
| Settings, Action Steps and Action Patterns | `training_data/training_settings.json` |
| Character-specific recordings | `training_data/macro/<character name>/slot_1.mis` through `slot_5.mis` |
| Shared recordings | `training_data/macro/slot_1.mis` through `slot_5.mis` |
| Takes recorded with Coin ([5.1](#quick-recording)) | `training_data/macro/<character name>/quick_recording.mis` (one per character) |
| Patterns to share | Files created with Action Patterns Export |

General settings are saved when you close the menu. Action Steps edits are separate: **you must select Save for them to be included**.

**Your settings and recordings are both in `training_data`, outside `scripts`.** It is the only folder you need to back up.

When you first start a version that uses `training_data`, an existing `scripts/training_settings.json` is copied there automatically. If both exist, the one in `training_data` is used. The old file stays where it was as a copy and is no longer updated.

<a id="recordings-move"></a>
Up to v11.7.37, recordings were in `scripts/macro`. When you first start v11.7.38 or later, the recordings in `scripts/macro` are copied to `training_data/macro`, once. The old files stay where they were and are no longer updated. For a recording that is not in `training_data/macro`, the sample from the download in `scripts/macro` is used. Only `slot_1.mis` to `slot_5.mis` and `quick_recording.mis` are copied; back up files you saved under other names yourself.

If a settings file cannot be read, a red message at the top of the screen shows its path. Nothing is saved until FBNeo is restarted, and the file is not overwritten. Fix or move that file, then restart.

To update:

1. Save any Action Steps edits, then close the training menu.
2. Close FBNeo.
3. Copy the `training_data` folder elsewhere. When updating from v11.7.37 or earlier, copy the entire `scripts/macro` folder too. When updating from a version that kept the settings in `scripts/training_settings.json`, copy that file too.
4. Install the update in the separate training copy.
5. **Only when updating from v11.7.37 or earlier:** before starting FBNeo, copy the `scripts/macro` folder you saved in step 3 back over the new `scripts/macro`. The download includes its own `slot_1.mis` to `slot_5.mis`, which replaced your recordings in step 4.
6. Restart from the copied batch file and confirm that `Disabled` is selected under `Video > Runahead` and that your settings and recordings remain.

If you started FBNeo before step 5, the samples from the download were copied to `training_data/macro`. Close FBNeo and copy the contents of the `scripts/macro` folder you saved in step 3 over `training_data/macro`.

When resetting settings for diagnosis, move the JSON aside instead of deleting it. It contains your Steps and Patterns too. To share patterns, use Export so you can send the patterns without sharing your entire settings file.

<a id="14-troubleshooting"></a>
## 14. Troubleshooting

**In this chapter, find what to check first when something does not start or does not work.** Find the row that matches your symptom and try its checks.

| Symptom | Check first |
|---|---|
| Does not start | Whether FBNeo alone runs `vsavj`; batch/EXE placement; complete `scripts` folder; non-ASCII characters (such as Japanese) in the path; whether antivirus software is blocking `fcadefbneo.exe` |
| `gd.dll` error | Check that the entire FBNeo folder was copied. If the error persists, report the full message and the action that triggered it, such as launching the game or loading the script |
| Dummy actions or readouts behave incorrectly | Whether you launched the separate training copy and selected `Video > Runahead > Disabled`. The absence of a warning does not confirm that Runahead is disabled. If a red warning appears, recheck the setting and installation, then restart |
| Menu will not open | Whether the match has started and `Lua Hotkey 1` is assigned; do not rely on Start to open the menu |
| Dummy will not block | Check `Random Guard %` as well as `Guard`; an orange row means it is 0%. Set it to 100% |
| Dummy will not respond | `Random Guard Action %` (an orange row means 0%), `Guards Before Action` (above 1, no response until that many hits are guarded in a row), after a guard in the air whether `After Air Guard` is `No Action`, whether the required button is None, whether `Push Block Type` is None (the row is orange if it is), whether a trigger occurred ([how the dummy works](#dummy-model)), and whether a special is meant to come out right after a push block ([4.1](#dummy-guard-mode)) |
| Response or step timing changes every time, or is never the fastest | Whether `Random Start Wait` (one setting shared by Dummy and Recording), the Specified `Random Delay` and each step's `Random Delay` are 0. For the earliest normal or special under Specified, also set `Button Wait = 0`; for Action Steps, check the Wait condition |
| Steps will not run | `Guard Action Type`, `Random Guard Action %`, `Guards Before Action`, whether you saved, and whether this is the current dummy's list |
| Patterns will not run | At least one `[x]`, the correct dummy character, `Random Guard Action %` above 0%, and `Guards Before Action` reached |
| Crouch duration is wrong | This step's Wait is the delay before it; Hold and the next Wait determine duration |
| Dash fails from the second loop | Whether the preceding Hold keeps the same direction held |
| Auto does not produce the expected move | `Not Measured`, direction/button, charge and air-action restrictions. Steps cannot force the game to accept an input it rejects |
| Recording will not start | Release all inputs once in the wizard; check `Ready`, `Held` and P2 mappings |
| Recording will not finish | It needs about two seconds with no input after the dummy's action has finished |
| Recordings went back to the samples after an update | Whether FBNeo was started before your recordings were copied back. Restore them as described after the steps in [Section 13](#recordings-move) |
| Recording cannot be found | Character-specific slots, selected character, Playback Slot and random candidates. Play a Coin recording with `Play Quick Recording`; put it in a slot with `Copy to Slot` |
| You want Coin only to switch control to P2 | `Recording > Quick Recording = no`. With `no`, stop recording playback first |
| `Volume Up` does not start recording | From v11.7.28, `Volume Up` saves and restores the state. Record with `P1 Coin` or Recording Wizard ([Section 5](#05-recording)) |
| A recording does not play, and the Lua console shows `brackets were left open` | The recording file (`.mis`) is damaged. Record it again or restore it from a backup |
| An option is missing | Parent settings, Guard Action Type and character selection can hide it |
| GC Command Trainer or Seq. Command Trainer does not appear | Whether `Trainer > Chain Trainer` is Off; neither is drawn while it is on ([11.7](#chain-trainer)) |
| Numbers differ from a guide | Ticks versus displayed frames, speed, single move versus chain, measured side, super flash and projectile measurement limits |
| File operation appears frozen | A Windows dialog is waiting for you. If the emulator covers it, it comes back in front on its own; click it. It cannot appear over the older full-screen mode: check `Video > Blitter options > Windowed Fullscreen` |
| Behavior did not change after updating | Fully close FBNeo and restart using the updated copy's batch file |

For reports, include version, P1/P2 characters, which character is on each side, screenshots of your settings and steps to reproduce the problem.

<a id="15-reference"></a>
## 15. Glossary and reference version

**In this chapter, look up the terms used in this manual and the version used for verification.** When a word is unfamiliar, check its meaning here.

| Term | Meaning here |
|---|---|
| PB / Push Block | The defensive mechanic that pushes the opponent away while blocking |
| GC / Guard Cancel | Guard cancel |
| Tick / t | Internal frame; see [11.1](#ticks-and-frames) for how it relates to displayed frames |
| Startup / Active / Recovery | Based on the frame data tables. Recovery is the move's follow-through, counted up to and including the Tick the move ends. See [11.2](#tick-data) for differences in measurement ranges, including jump attack recovery |
| Advantage | The difference from the Tick the first side can act to the Tick the other can ([11.2](#tick-data)) |
| Frame | Displayed/emulator frame in this guide; check the option's label and description |
| Forward / Back | Relative to the character's facing, unlike screen-left/right position shortcuts |
| 1P side / 2P side | Screen left / right. Your character is on the 1P side on the left (facing right) and on the 2P side on the right (facing left). Not the same as players P1 / P2 |
| QCF / QCB | Quarter-circle forward / back |
| DPF / DPB | Dragon-punch motion forward / back |
| HCF / HCB | Half-circle forward / back |
| 360 | One full-circle stick motion, 360 degrees |
| 720 | Two full-circle stick motions, 720 degrees |
| Hold | Maintain the direction until the next step |
| Trigger | An event that starts a sequence ([how the dummy works](#dummy-model)) |
| Character names | This guide and the tool's menus use the Japanese version's names: Gallon (J. Talbain), Aulbath (Rikuo), Zabel (Lord Raptor), Lei-Lei (Hsien-Ko) and Bulleta (B.B. Hood) |

<a id="verification-scope"></a>
### Reference version and sources

> This manual was checked against the target version's source code and release notes. The procedures in it were not run through in an emulator as a whole. What was confirmed in the game is noted in each release-notes entry. Example drills do not guarantee success with every character or setup.

- Documentation updated: 2026-12-29. This does not include running the procedures in an emulator.
- Upstream comparison: [`fc2`, 92980a5](https://github.com/NBeing/VSAV_Training/tree/92980a561a10f81fdaf7c8e8b4e4b956bd1316c6). Earliest-input limitations and existing trainers were checked in [upstream menu.lua](https://github.com/NBeing/VSAV_Training/blob/92980a561a10f81fdaf7c8e8b4e4b956bd1316c6/scripts/menu.lua), and input delivery in [upstream controller.lua](https://github.com/NBeing/VSAV_Training/blob/92980a561a10f81fdaf7c8e8b4e4b956bd1316c6/scripts/controller.lua).
- The comparison covers source-level features and control methods. An emulator A/B comparison and execution of the infinite-combo definitions were not performed while preparing this manual. The infinite-combo examples reflect use cases supplied by the developer.
- Fork version: v11.7.47. On 2026-12-31 the labels used in this manual were checked against the target version's scripts. First checked at [351e310 (v11.7.16)](https://github.com/vampiresavior001/VSAV_Training/tree/351e31034a3e4eb067e60c4f74f17ec59277ca20).
- [English README](../README.md) / [English release notes](RELEASE_NOTES.md).
- Menus/settings: [menu.lua](../scripts/menu.lua), [config.lua](../scripts/config.lua).
- Controls: [controller.lua](../scripts/controller.lua), [position.lua](../scripts/position.lua).
- Recording: [recordingWizard.lua](../scripts/recordingWizard.lua), [macro.lua](../scripts/macro.lua).
- Steps/patterns: [actionSequenceEditor.lua](../scripts/actionSequenceEditor.lua), [actionSequenceRunner.lua](../scripts/actionSequenceRunner.lua).
- PB/GC displays: [hud.lua](../scripts/hud.lua), [guardCancel.lua](../scripts/guardCancel.lua), [inputHistory.lua](../scripts/inputHistory.lua), [gcStats.lua](../scripts/gcStats.lua).
- Measurements: [tickData.lua](../scripts/tickData.lua), [meatyTiming.lua](../scripts/meatyTiming.lua), [framemeter.lua](../scripts/framemeter.lua), [airGuardGap.lua](../scripts/airGuardGap.lua), [reversalTrainer.lua](../scripts/reversalTrainer.lua), [unblockable.lua](../scripts/unblockable.lua).
- Side switches (10.F): [inputOrientation.lua](../scripts/inputOrientation.lua).

When labels or behavior change in a later version, update the affected sections and reference version.
