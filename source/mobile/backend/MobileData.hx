package mobile.backend;

import haxe.ds.Map;
import haxe.Json;
import haxe.io.Path;
import flixel.util.FlxSave;

class MobileData
{
	public static var actionModes:Map<String, TouchButtonsData> = new Map();
	public static var dpadModes:Map<String, TouchButtonsData> = new Map();
	public static var extraActions:Map<String, ExtraActions> = new Map();

	public static var save:FlxSave;

	public static function init()
	{
		save = new FlxSave();
		save.bind('MobileControls', CoolUtil.getSavePath());

		readDirectory(Paths.getSharedPath('mobile/DPadModes'), dpadModes);
		readDirectory(Paths.getSharedPath('mobile/ActionModes'), actionModes);
		#if MODS_ALLOWED
		for (folder in Mods.directoriesWithFile(Paths.getSharedPath(), 'mobile/'))
		{
			readDirectory(Path.join([folder, 'DPadModes']), dpadModes);
			readDirectory(Path.join([folder, 'ActionModes']), actionModes);
		}
		#end

		for (data in ExtraActions.createAll())
			extraActions.set(data.getName(), data);
	}

	public static function getButtonsColors():Array<FlxColor>
	{
		var data:Dynamic = ClientPrefs.data;
		if (ClientPrefs.data.dynamicColors)
		{
			var colors:Array<FlxColor> = [];
			for (i in 0...backend.ExtraKeys.keyCount)
				colors.push(backend.ExtraKeys.rgbOf(i)[0]); // Fill color for column i

			// Append extra action colors (SINGLE / DOUBLE)
			colors.push(0xFF0066FF);
			colors.push(0xA6FF00);
			return colors;
		}
		else
		{
			// Fallback static palette up to 9 keys + 2 extra buttons
			return [
				0xFFC24B99, 0xFF00FFFF, 0xFF12FA05, 0xFFF9393F, // 0-3
				0xFFD8D8D8, 0xFFE8C400, 0xFF9B3FE0, 0xFFB31D3A, 0xFF2847D9, // 4-8
				0xFF0066FF, 0xA6FF00 // Extra 1 & 2
			];
		}
	}

	public static function readDirectory(folder:String, map:Dynamic)
	{
		folder = folder.contains(':') ? folder.split(':')[1] : folder;

		#if MODS_ALLOWED if (NativeFileSystem.exists(folder)) #end
		for (file in NativeFileSystem.readDirectory(folder))
		{
			var fileWithNoLib:String = file.contains(':') ? file.split(':')[1] : file;
			if (Path.extension(fileWithNoLib) == 'json')
			{
				file = Path.join([folder, Path.withoutDirectory(file)]);
				var str = NativeFileSystem.getContent(file);//#if MODS_ALLOWED File.getContent(file) #else Assets.getText(file) #end;
				var json:TouchButtonsData = cast Json.parse(str);
				var mapKey:String = Path.withoutDirectory(Path.withoutExtension(fileWithNoLib));
				map.set(mapKey, json);
			}
		}
	}
}

typedef TouchButtonsData =
{
	buttons:Array<ButtonsData>
}

typedef ButtonsData =
{
	button:String, // what TouchButton should be used, must be a valid TouchButton var from TouchPad as a string.
	graphic:String, // the graphic of the button, usually can be located in the TouchPad xml .
	x:Float, // the button's X position on screen.
	y:Float, // the button's Y position on screen.
	color:String // the button color, default color is white.
}

enum ExtraActions
{
	SINGLE;
	DOUBLE;
	ARROWS;
	NONE;
}
