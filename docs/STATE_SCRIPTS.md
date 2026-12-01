# State Scripts

State scripts are HScript files (`.hx`) in a `haxeScript/states/` folder that change any screen of the game:
title, main menu, story menu, options, credits, the loading screen and the others. They are separate from the song
scripts (`scripts/`, `data/<song>/`, `stages/`), which keep working as before.

Ported from Vortex Engine's state scripts.

## Where the files go

```
assets/haxeScript/states/MainMenuState.hx         ships with the engine (assets/shared/haxeScript/states/ in the build)
mods/My-Mod/haxeScript/states/MainMenuState.hx    runs on the main menu (when My-Mod is the first mod on the list, or is global)
mods/haxeScript/states/TitleState.hx              runs on the title screen, for every mod
mods/My-Mod/haxeScript/states/Global.hx           runs on EVERY screen
```

The song scripts (the `.hx` files directly inside `haxeScript/`) don't load anything from the `states/` subfolder,
so state scripts never run during songs by accident.

- The file name is the screen's **class** name, without the package: `mikolka.vslice.ui.MainMenuState` is `MainMenuState`.
- `Global.hx` runs first, then the screen's own file. Every folder that has the file runs it.
- The menus use the **first enabled mod** on the list (plus the engine's own scripts, global mods and `mods/haxeScript/states/`), even when coming back from a
  song of another mod. The loading screen uses the song's mod.
- **Songs (`PlayState`) are left out**: they already have their own scripts.

### Screen names in Lunar Engine

| Screen | File |
|---|---|
| Title screen | `TitleState.hx` |
| Main menu | `MainMenuState.hx` |
| Story mode | `StoryMenuState.hx` |
| Options | `OptionsState.hx` |
| Credits | `CreditsState.hx` |
| Mods menu | `ModsMenuState.hx` |
| Loading screen | `LoadingState.hx` |

To find the name of any screen, put `function onCreatePost() debugPrint(stateName);` in `mods/haxeScript/states/Global.hx`.

**Freeplay is a substate** in Lunar Engine (it opens on top of the main menu), so `FreeplayState.hx` only runs when
Freeplay is opened as a screen of its own. To change it from the main menu, use `onOpenSubState` in `MainMenuState.hx`:

```haxe
function onOpenSubState(name)
{
	if (name == 'FreeplayState') debugPrint('Freeplay opened: ' + game.subState);
}
```

## What a script has

Everything a normal HScript has, plus:

| Name | What it is |
|---|---|
| `game` / `state` | The screen |
| `stateName` | The screen's name (`"MainMenuState"`) |
| The screen's variables | Used directly by name: `bg`, `magenta`... (same as `game.bg`) |
| `add(obj)` / `insert(pos, obj)` / `remove(obj)` | The screen's own functions |
| `sharedData` | An object that survives screen switches: `sharedData.coins = 10;` |
| `switchState(name, ?args)` | Goes to another screen: `switchState('CreditsState')`, `switchState('options.OptionsState')`. Returns `false` (and prints a warning) if there is no such screen |
| `resetState()` | Restarts the current screen |
| `debugPrint(text, ?color)` | Shows a line on the top-left corner for a few seconds |
| `parseJson(text)` | Parses JSON text (returns `null` if it is invalid) |
| `curStep` / `curBeat` | The current step / beat, on screens that extend `MusicBeatState` |

Script errors show up as red lines on the screen and don't close the game.

## Callbacks

| Callback | When |
|---|---|
| `onCreate()` | Before the screen's `create()` (good for changing variables that `create()` reads) |
| `onCreatePost()` | After the screen's `create()` (good for hiding, moving and replacing what it created) |
| `onUpdate(elapsed)` / `onUpdatePost(elapsed)` | Every frame, before / after the screen updates |
| `onStepHit()` / `onBeatHit()` | On every step / beat of the music (screens that extend `MusicBeatState`) |
| `onOpenSubState(name)` / `onCloseSubState()` | When a substate opens / closes on the screen |
| `onDestroy()` | When the screen is left |

Only on the loading screen (`LoadingState.hx`):

| Name | What it does |
|---|---|
| `onLoadingProgress(loaded, total, percent)` | Called when something finishes loading |
| `onFinishedLoading()` | Everything loaded. Return `Function_Stop` to hold the screen. **It may be called before `onCreatePost`** if everything was already loaded |
| `finishLoading()` | Goes on to the song after the script held the screen |
| `hideLoadingScreen(?hideBar)` | Hides the default sprites (and the bar, with `true`) |

The old `data/LoadingScreen.hx` loading screen script keeps working.

## Example

```haxe
// mods/My-Mod/haxeScript/states/MainMenuState.hx
function onCreatePost()
{
	bg.color = 0xFFFFCCEE;                       // "bg" is a variable of the main menu
	var text = new FlxText(10, 10, 0, 'My Mod v2', 24);
	add(text);                                   // the main menu's add()
}

function onBeatHit()
{
	FlxG.camera.zoom += 0.02;
}

function onUpdate(elapsed:Float)
{
	FlxG.camera.zoom = FlxMath.lerp(1, FlxG.camera.zoom, 0.95);
	if (FlxG.keys.justPressed.F2) switchState('CreditsState');
}
```

A template with every callback is in [`docs/scripts/StateTemplate.hx`](scripts/StateTemplate.hx).

## For engine developers

- The system is `source/psychlua/StateScripts.hx`. It works through Flixel's signals (`preStateSwitch`,
  `preStateCreate`, `postStateSwitch`, `preUpdate`, `postUpdate`), so no screen has to be edited to support it.
- `onStepHit` / `onBeatHit` are called from `MusicBeatState`, and the loading callbacks from `LoadingState`.
- `StateScripts.ignoredStates` lists the screens that never load state scripts, and `StateScripts.statePackages` the
  packages `switchState('Name')` searches.
- Outside of a song, `debugPrint` and HScript errors go to `StateScripts.print` instead of `PlayState.instance.addTextToDebug`.
