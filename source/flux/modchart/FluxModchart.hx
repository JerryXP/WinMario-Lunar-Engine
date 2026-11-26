package flux.modchart;

#if MODCHARTS_ALLOWED
import modchart.Config;
import modchart.Manager;
import modchart.engine.events.Event;
import states.PlayState;

/**
 * Modcharts with FunkinModchart 1.2.5 (TheoDevelops, Apache 2.0 license,
 * included in source/flux/vendor/funkinmodchart): NotITG style effects in the
 * arrows (drunk, tipsy, rotate, reverse...), with events per beat.
 *
 * From Flux scripts (.hxs, .luau, .ss...): `startModchart()` returns the
 * FunkinModchart Manager (`modchart.Manager`) and is used directly.
 * From Lua: the `implement` functions (see the README table).
 */
class FluxModchart
{
	/** El modchart de la canción actual, o null si todavía no se creó. */
	public static function current():Manager
	{
		var game:PlayState = PlayState.instance;
		var manager:Manager = Manager.instance;
		if (game == null || manager == null || !game.members.contains(manager))
			return null;
		return manager;
	}

	/** Create the song modchart (only once), in the notes layer. */
	public static function start():Manager
	{
		var manager:Manager = current();
		if (manager != null)
			return manager;
		var game:PlayState = PlayState.instance;
		if (game == null)
			throw 'Modcharts only work on one song';
		// FunkinModchart needs the arrows: they are created when the countdown begins.
		if (game.strumLineNotes == null || game.strumLineNotes.length == 0)
			throw 'The arrows don\'t exist yet: use the modchart in onCreatePost (or in onCountdownStarted if the song starts with dialogue)';
		manager = new Manager();
		var index:Int = game.noteGroup != null ? game.members.indexOf(game.noteGroup) : -1;
		if (index >= 0) game.insert(index + 1, manager); // justo arriba de las notas, debajo de lo que agreguen los scripts
		else game.add(manager);
		return manager;
	}

	/** Change an option in modchart.config (for example RENDER_ARROW_PATHS or HOLDS_BEHIND_STRUM). */
	public static function setConfig(name:String, value:Dynamic):Void
	{
		if (!Reflect.hasField(Config, name) && Reflect.getProperty(Config, name) == null)
			throw 'There is no modchart option "$name"';
		Reflect.setProperty(Config, name, value);
	}

	#if LUA_ALLOWED
	/** Lua functions (FunkinLua calls them when creating each script). */
	public static function implement(funk:psychlua.FunkinLua):Void
	{
		funk.addLocalCallback('startModchart', function() {
			start();
			return true;
		});
		funk.addLocalCallback('addModifier', function(name:String, ?field:Int = -1) {
			start().addModifier(name, field);
		});
		funk.addLocalCallback('setPercent', function(name:String, value:Float, ?player:Int = -1, ?field:Int = -1) {
			start().setPercent(name, value, player, field);
		});
		funk.addLocalCallback('getPercent', function(name:String, ?player:Int = 0, ?field:Int = 0) {
			return start().getPercent(name, player, field);
		});
		funk.addLocalCallback('setModifier', function(name:String, beat:Float, value:Float, ?player:Int = -1, ?field:Int = -1) {
			start().set(name, beat, value, player, field);
		});
		funk.addLocalCallback('easeModifier', function(name:String, beat:Float, length:Float, value:Float, ?ease:String = 'linear', ?player:Int = -1, ?field:Int = -1) {
			start().ease(name, beat, length, value, psychlua.LuaUtils.getTweenEaseByString(ease), player, field);
		});
		funk.addLocalCallback('addEaseModifier', function(name:String, beat:Float, length:Float, value:Float, ?ease:String = 'linear', ?player:Int = -1, ?field:Int = -1) {
			start().add(name, beat, length, value, psychlua.LuaUtils.getTweenEaseByString(ease), player, field);
		});
		funk.addLocalCallback('setAddModifier', function(name:String, beat:Float, value:Float, ?player:Int = -1, ?field:Int = -1) {
			start().setAdd(name, beat, value, player, field);
		});
		// Lua functions by name, like Psych tweens callbacks
		funk.addLocalCallback('modchartCallback', function(beat:Float, funcName:String, ?field:Int = -1) {
			start().callback(beat, function(event:Event) callLua(funk, funcName, event), field);
		});
		funk.addLocalCallback('modchartRepeater', function(beat:Float, length:Float, funcName:String, ?field:Int = -1) {
			start().repeater(beat, length, function(event:Event) callLua(funk, funcName, event), field);
		});
		funk.addLocalCallback('aliasModifier', function(name:String, alias:String, ?field:Int = -1) {
			start().alias(name, alias, field);
		});
		funk.addLocalCallback('addPlayfield', function() {
			start().addPlayfield();
			return start().playfields.length - 1;
		});
		funk.addLocalCallback('setModchartConfig', function(name:String, value:Dynamic) {
			setConfig(name, value);
		});
	}

	static function callLua(funk:psychlua.FunkinLua, funcName:String, event:Event):Void
	{
		if (funk == null || funk.closed)
			return;
		var game:PlayState = PlayState.instance;
		@:privateAccess funk.call(funcName, [game != null ? game.curDecBeat : event.beat]);
	}
	#end
}
#end
