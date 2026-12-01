// State script template (see docs/STATE_SCRIPTS.md)
//
// Save it as mods/My-Mod/haxeScript/states/<ScreenName>.hx (or mods/haxeScript/states/<ScreenName>.hx for every mod,
// or assets/haxeScript/states/<ScreenName>.hx to ship it with the engine).
// <ScreenName> is the screen's class name: MainMenuState, TitleState, StoryMenuState, OptionsState, CreditsState,
// LoadingState... Use Global.hx to run on every screen.
//
// Extra variables: game / state (the screen), stateName, sharedData, curStep, curBeat
// Extra functions: switchState(name), resetState(), debugPrint(text, color), parseJson(text)
// The screen's own variables and add() / insert() / remove() can be used directly by name.

function onCreate()
{
	// Before the screen creates its things (good for changing variables that create() reads)
}

function onCreatePost()
{
	// After the screen created its things (good for hiding, moving and replacing them)
}

function onUpdate(elapsed:Float)
{
	// Every frame, before the screen updates
}

function onUpdatePost(elapsed:Float)
{
	// Every frame, after the screen updates
}

function onStepHit()
{
	// Only on screens that extend MusicBeatState (curStep has the current step)
}

function onBeatHit()
{
	// Only on screens that extend MusicBeatState (curBeat has the current beat)
}

function onOpenSubState(name:String)
{
	// A substate was opened on this screen ("FreeplayState", "CustomFadeTransition", "StickerSubState"...)
}

function onCloseSubState()
{
	// The substate was closed
}

function onDestroy()
{
	// The screen is being left
}


// ---------------------------------------------------------------------
// Only in haxeScript/states/LoadingState.hx
// ---------------------------------------------------------------------

function onLoadingProgress(loaded:Int, total:Int, percent:Float)
{
	// Something was loaded
}

function onFinishedLoading()
{
	// Everything was loaded. It may be called BEFORE onCreatePost if everything was already loaded.
	// Return Function_Stop to hold the screen, then call finishLoading() to go on to the song.
	// hideLoadingScreen(true) hides the default sprites (and the bar, with true).
	return Function_Continue;
}
