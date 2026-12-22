package psychlua;

#if HSCRIPT_ALLOWED
import crowplexus.iris.Iris;
import crowplexus.hscript.Expr.Error as IrisError;
import crowplexus.hscript.Printer;
import psychlua.HScript.HScriptInfos;
#end
import flixel.FlxState;
import flixel.FlxSubState;

/**
 * HScript files that run on the game's screens ("states"), separate from the song scripts.
 *
 * The files go in a "haxeScript/states" folder, named after the screen's class:
 * assets/haxeScript/states/ (ships with the engine), mods/My-Mod/haxeScript/states/ or mods/haxeScript/states/.
 * "MainMenuState.hx", "TitleState.hx", "StoryMenuState.hx", "LoadingState.hx"...
 * and "Global.hx" for every screen.
 *
 * It works through Flixel's state signals, so no screen has to be edited to support it,
 * including screens added later or created by mods.
 *
 * Ported from Vortex Engine's state scripts.
 */
class StateScripts
{
	public static final FOLDER:String = 'haxeScript/states/';
	public static final GLOBAL_NAME:String = 'Global';

	/**
	 * Screens that never load state scripts:
	 * - PlayState already has its own script system (scripts/, data/<song>/, stages/), running both would duplicate callbacks.
	 * - states.FreeplayState only redirects to mikolka.vslice.freeplay.FreeplayState, which has the same name.
	 */
	public static var ignoredStates:Array<String> = ['states.PlayState', 'states.FreeplayState'];

	/**
	 * Packages searched by `switchState('Name')` when the name has no package.
	 */
	public static var statePackages:Array<String> = [
		'states.',
		'options.',
		'states.editors.',
		'mikolka.vslice.ui.',
		'mikolka.vslice.ui.title.',
		'mikolka.vslice.ui.mainmenu.',
		'mikolka.vslice.ui.disclaimer.',
		'mikolka.vslice.freeplay.',
		'mikolka.editors.',
		'winmario.',
		'camellia.',
		//'birthday.'
	];

	#if HSCRIPT_ALLOWED
	public static var scripts(default, null):Array<HScript> = [];
	#end
	static var state:FlxState = null;
	static var started:Bool = false;
	static var createPostCalled:Bool = false;

	/**
	 * Data the scripts keep from one screen to the next (and for the song scripts):
	 * `sharedData.myThing = 1;` in HScript, getPropertyFromClass('psychlua.StateScripts', 'sharedData.myThing') in Lua.
	 */
	public static var sharedData:Dynamic = {};

	/**
	 * Starts listening to state switches. Call it ONCE, when the game starts (Main.hx).
	 */
	public static function init():Void
	{
		#if HSCRIPT_ALLOWED
		if(started) return;
		started = true;

		FlxG.signals.preStateSwitch.add(unload);
		FlxG.signals.preStateSwitch.add(clearPrinted);
		FlxG.signals.preStateCreate.add(load);
		FlxG.signals.postStateSwitch.add(function()
		{
			creating = false;
			for (line in pending) print(line.text, line.color); // messages sent while the screen was being created
			pending = [];
			// Only once per screen: postStateSwitch can be dispatched by hand without a real switch
			// (P-Slice does it when leaving Freeplay, see FreeplayHelpers.exitFreeplay), which would run onCreatePost again
			if(!createPostCalled)
			{
				createPostCalled = true;
				call('onCreatePost');
			}
		});
		// (only for the screen that loaded the scripts: a substate doesn't count as another screen)
		FlxG.signals.preUpdate.add(function() if(state != null && state == FlxG.state) call('onUpdate', [FlxG.elapsed]));
		FlxG.signals.postUpdate.add(function() if(state != null && state == FlxG.state) call('onUpdatePost', [FlxG.elapsed]));
		#end
	}

	/**
	 * The name the scripts use for a screen: its class name without the package ("MainMenuState").
	 */
	public static function nameOf(state:FlxState):String
	{
		if(state == null) return '';
		var name:String = Type.getClassName(Type.getClass(state));
		return name.substr(name.lastIndexOf('.') + 1);
	}

	static function load(newState:FlxState):Void
	{
		#if HSCRIPT_ALLOWED
		unload();
		state = newState;
		createPostCalled = false;
		creating = true; // (anything printed now only shows up after the screen is created: it resets the cameras)
		if(newState == null || ignoredStates.contains(Type.getClassName(Type.getClass(newState)))) return;

		var name:String = nameOf(newState);
		var folders:Array<String> = Mods.directoriesWithFile(Paths.getSharedPath(), FOLDER);
		#if MODS_ALLOWED
		// The menus belong to the FIRST mod on the list (they go back to it with Mods.loadTopMod(), but inside create(),
		// AFTER this point). The previous screen (credits, a song...) may have left another mod as the current one,
		// and the first mod's custom menu would disappear when coming back from it.
		// The loading screen stays with the song's mod only.
		if(name != 'LoadingState')
		{
			var top:String = Mods.parseList().enabled[0];
			var folder:String = (top != null && top.length > 0) ? Paths.mods(top + '/' + FOLDER) : null;
			if(folder != null && !folders.contains(folder) && NativeFileSystem.exists(folder)) folders.push(folder);
		}
		#end
		for (fileName in [GLOBAL_NAME, name])
		{
			for (folder in folders)
			{
				var path:String = folder + fileName + '.hx';
				if(!NativeFileSystem.exists(path)) continue;

				try
				{
					var script:HScript = new HScript(null, path);
					preset(script);
					scripts.push(script);
				}
				catch(e:IrisError)
				{
					var pos:HScriptInfos = cast {fileName: path, showLine: false};
					Iris.error(Printer.errorToString(e, false), pos);
				}
			}
		}
		if(scripts.length < 1) return;

		newState.subStateOpened.add(function(sub:FlxSubState) if(state == newState) call('onOpenSubState', [nameOf(sub)]));
		newState.subStateClosed.add(function(_) if(state == newState) call('onCloseSubState'));
		call('onCreate');
		#end
	}

	static function unload():Void
	{
		#if HSCRIPT_ALLOWED
		if(scripts.length > 0)
		{
			call('onDestroy');
			for (script in scripts)
				if(script != null) script.destroy();
			scripts = [];
		}
		state = null;
		#end
	}

	#if HSCRIPT_ALLOWED
	// What every state script gets on top of what any HScript already has
	static function preset(script:HScript):Void
	{
		script.set('game', state);
		script.set('state', state);
		script.set('stateName', nameOf(state));
		script.set('sharedData', sharedData);
		// (scripts can't import haxe.Json)
		script.set('parseJson', function(text:String):Dynamic {
			try { return tjson.TJSON.parse(text); }
			catch(e:Dynamic) { return null; }
		});
		script.set('debugPrint', function(text:Dynamic, ?color:FlxColor = null) print(Std.string(text), (color != null) ? color : FlxColor.WHITE));

		// goes to another screen, by name ("MainMenuState", "options.OptionsState") or a screen made by the script itself
		script.set('switchState', function(target:Dynamic, ?args:Array<Dynamic>) {
			var next:FlxState = Std.isOfType(target, FlxState) ? target : makeState(Std.string(target), args);
			if(next == null)
			{
				print('switchState: there is no screen named "$target"', FlxColor.RED);
				return false;
			}
			MusicBeatState.switchState(next);
			return true;
		});
		script.set('resetState', function() MusicBeatState.resetState());

		// the loading screen
		// (looked up by name at runtime, so this file still compiles if LoadingState.hx wasn't updated with these functions)
		if(Std.isOfType(state, states.LoadingState))
		{
			var loading:FlxState = state;
			script.set('finishLoading', function() callLoadingFunction(loading, 'finishLoading', []));
			script.set('hideLoadingScreen', function(?bar:Bool = false) callLoadingFunction(loading, 'hideDefaultScreen', [bar]));
		}
	}

	static function callLoadingFunction(loading:FlxState, name:String, args:Array<Dynamic>):Void
	{
		var func:Dynamic = Reflect.field(loading, name);
		if(func == null || !Reflect.isFunction(func))
		{
			print('$name: LoadingState has no "$name" function (LoadingState.hx is missing the state scripts changes)', FlxColor.RED);
			return;
		}
		Reflect.callMethod(loading, func, args);
	}
	#end

	/**
	 * Creates a screen by name: the full class name, or just the name, searched in `statePackages`.
	 */
	public static function makeState(name:String, ?args:Array<Dynamic>):FlxState
	{
		if(name == null || name.length < 1) return null;
		var cls:Class<Dynamic> = Type.resolveClass(name);
		var i:Int = 0;
		while(cls == null && i < statePackages.length)
			cls = Type.resolveClass(statePackages[i++] + name);
		if(cls == null) return null;
		try
		{
			var made:Dynamic = Type.createInstance(cls, (args != null) ? args : []);
			return Std.isOfType(made, FlxState) ? made : null;
		}
		catch(e:Dynamic) {}
		return null;
	}

	/**
	 * Calls a function on the screen's scripts and returns what they returned (Function_Continue if none returned anything).
	 */
	public static function call(func:String, ?args:Array<Dynamic>):Dynamic
	{
		var result:Dynamic = LuaUtils.Function_Continue;
		#if HSCRIPT_ALLOWED
		if(scripts.length < 1) return result;

		for (script in scripts.copy()) // (copy: a script may switch screens midway, which clears the list)
		{
			if(script == null || !script.exists(func)) continue;
			try
			{
				var called = script.call(func, args);
				if(called != null && called.returnValue != null && called.returnValue != LuaUtils.Function_Continue)
					result = called.returnValue;
			}
			catch(e:Dynamic)
			{
				print('ERROR: ($func) ${script.filePath}: $e', FlxColor.RED);
			}
		}
		#end
		return result;
	}

	/**
	 * Sets a variable on every script of the screen.
	 */
	public static function set(name:String, value:Dynamic):Void
	{
		#if HSCRIPT_ALLOWED
		for (script in scripts)
			if(script != null) script.set(name, value);
		#end
	}

	public static var hasScripts(get, never):Bool;
	static function get_hasScripts():Bool
		return #if HSCRIPT_ALLOWED scripts.length > 0 #else false #end;

	// ------------------------------------------------------------------------------------------
	// Script messages on screen (debugPrint and errors), outside of songs
	// ------------------------------------------------------------------------------------------

	static var printed:Array<FlxText> = [];
	static var printCamera:FlxCamera = null;
	static var creating:Bool = false;
	static var pending:Array<{text:String, color:FlxColor}> = [];

	/**
	 * Shows a line on screen for a few seconds, above everything: debugPrint and script errors, on the menus.
	 */
	public static function print(text:String, color:FlxColor = FlxColor.WHITE):Void
	{
		var current:FlxState = FlxG.state;
		if(creating || current == null)
		{
			pending.push({text: text, color: color});
			return;
		}
		trace(text);

		// a camera of its own, above the screen's cameras (the screen may have replaced them)
		if(printCamera == null || !FlxG.cameras.list.contains(printCamera))
		{
			printCamera = new FlxCamera();
			printCamera.bgColor = FlxColor.TRANSPARENT;
			FlxG.cameras.add(printCamera, false);
			printed = [];
		}

		for (line in printed) line.y += 20;
		var line:FlxText = new FlxText(10, 10, FlxG.width - 20, text, 16);
		line.setFormat(Paths.font('vcr.ttf'), 16, color, LEFT, OUTLINE, FlxColor.BLACK);
		line.scrollFactor.set();
		line.cameras = [printCamera];
		current.add(line);
		printed.push(line);
		FlxTween.tween(line, {alpha: 0}, 1, {startDelay: 5, onComplete: function(_)
		{
			printed.remove(line);
			if(line.exists) current.remove(line, true);
			line.destroy();
		}});
	}

	// The lines are destroyed together with the old screen, so their fade tweens must not outlive it
	static function clearPrinted():Void
	{
		for (line in printed) FlxTween.cancelTweensOf(line);
		printed = [];
	}
}
