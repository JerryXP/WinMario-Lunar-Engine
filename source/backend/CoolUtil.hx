package backend;


#if cpp
@:cppFileCode('#include <thread>')
#end
class CoolUtil
{
	public static function checkForUpdates(url:String = null):String {
		if (url == null || url.length == 0)
			url = "https://raw.githubusercontent.com/JerryXP/WinMario-Lunar-Engine/main/gitVersion.txt";
		var version:String = MainMenuState.lunarVersion.trim();
		if(ClientPrefs.data.checkForUpdates) {
			trace('checking for updates...');
			try {
				var http = new haxe.Http(url);
				http.onData = function (data:String)
				{
					var newVersion:String = data.split('\n')[0].trim();
					trace('version online: $newVersion, your version: $version');
					if(newVersion != version) {
						trace('versions arent matching! please update');
						version = newVersion;
						http.onData = null;
						http.onError = null;
						http = null;
					}
				}
				http.onError = function (error) {
					trace('error: $error');
				}
				http.request();
			} catch (e:Dynamic) {
				trace('Update check failed: $e');
			}
		}
		return version;
	}

	/**
	 * Cover-fits a full-screen background sprite: uniformly scales it so it always fills the whole
	 * screen (cropping the overflow) at any aspect ratio, then re-centers it. Use for menu/UI
	 * backgrounds that would otherwise leave gaps at wide resolutions. Not for gameplay (PlayState).
	 * @param spr the loaded background sprite
	 * @return the same sprite, for chaining
	 */
	public static function fillScreen(spr:flixel.FlxSprite):flixel.FlxSprite {
		if (spr == null || spr.frameWidth <= 0 || spr.frameHeight <= 0)
			return spr;
		var cover:Float = Math.max(flixel.FlxG.width / spr.frameWidth, flixel.FlxG.height / spr.frameHeight);
		spr.scale.set(cover, cover);
		spr.updateHitbox();
		spr.screenCenter();
		return spr;
	}

	/**
	 * Parses JSON with the strict parser, falling back to TJSON.
	 *
	 * `haxe.Json` is substantially faster, but TJSON tolerates the hand-written sloppiness mods rely
	 * on (comments, trailing commas, unquoted keys). Valid JSON is the overwhelming majority, so it
	 * shouldn't pay for leniency only malformed files need. Nothing that parsed before stops parsing,
	 * and if both fail it throws TJSON's error, so callers' try/catch behave as they did.
	 */
	public static function parseJson(raw:String):Dynamic {
		try {
			return haxe.Json.parse(raw);
		} catch (error:Dynamic) {
			return tjson.TJSON.parse(raw);
		}
	}
	
	inline public static function quantize(f:Float, snap:Float){
		// changed so this actually works lol
		var m:Float = Math.fround(f * snap);
		//trace(snap);
		return (m / snap);
	}

	inline public static function capitalize(text:String)
		return text.charAt(0).toUpperCase() + text.substr(1).toLowerCase();

	inline public static function coolTextFile(path:String):Array<String>
	{
		var daList:String = null;
		if(NativeFileSystem.exists(path)) daList = NativeFileSystem.getContent(path);
		return daList != null ? listFromString(daList) : [];
	}

	/**
	 * Return string with first character uppercase'd, rest lowercase'd
	 * @param	str
	 * @return
	 */
	 inline public static function FUL(str:String):String
		{
			return str.substr(0, 1).toUpperCase() + str.substr(1, str.length - 1).toLowerCase();
		}

	inline public static function colorFromString(color:String):FlxColor
	{
		var hideChars = ~/[\t\n\r]/;
		var color:String = hideChars.split(color).join('').trim();
		if(color.startsWith('0x')) color = color.substring(color.length - 6);

		var colorNum:Null<FlxColor> = FlxColor.fromString(color);
		if(colorNum == null) colorNum = FlxColor.fromString('#$color');
		return colorNum != null ? colorNum : FlxColor.WHITE;
	}

	inline public static function listFromString(string:String):Array<String>
	{
		var daList:Array<String> = [];
		daList = string.trim().split('\n');

		for (i in 0...daList.length)
			daList[i] = daList[i].trim();

		return daList;
	}

	public static function floorDecimal(value:Float, decimals:Int):Float
	{
		if(decimals < 1)
			return Math.floor(value);

		return Math.floor(value * Math.pow(10, decimals)) / Math.pow(10, decimals);
	}
	#if linux
	public static function sortAlphabetically(list:Array<String>):Array<String> {
		if (list == null) return [];

		list.sort((a, b) -> {
			var upperA = a.toUpperCase();
			var upperB = b.toUpperCase();
			
			return upperA < upperB ? -1 : upperA > upperB ? 1 : 0;
		});
		return list;
	}
	#end
	
	inline public static function dominantColor(sprite:flixel.FlxSprite):Int
	{
		if (sprite == null || sprite.pixels == null || !sprite.pixels.readable)
			return FlxColor.WHITE;
		
		var countByColor:Map<Int, Int> = [];
		for(col in 0...sprite.frameWidth)
		{
			for(row in 0...sprite.frameHeight)
			{
				var colorOfThisPixel:FlxColor = sprite.pixels.getPixel32(col, row);
				if(colorOfThisPixel.alphaFloat > 0.05)
				{
					colorOfThisPixel = FlxColor.fromRGB(colorOfThisPixel.red, colorOfThisPixel.green, colorOfThisPixel.blue, 255);
					var count:Int = countByColor.exists(colorOfThisPixel) ? countByColor[colorOfThisPixel] : 0;
					countByColor[colorOfThisPixel] = count + 1;
				}
			}
		}

		var maxCount = 0;
		var maxKey:Int = 0; //after the loop this will store the max color
		countByColor[FlxColor.BLACK] = 0;
		for(key => count in countByColor)
		{
			if(count >= maxCount)
			{
				maxCount = count;
				maxKey = key;
			}
		}
		countByColor = [];
		return maxKey;
	}

	inline public static function numberArray(max:Int, ?min = 0):Array<Int>
	{
		var dumbArray:Array<Int> = [];
		for (i in min...max) dumbArray.push(i);

		return dumbArray;
	}

	inline public static function browserLoad(site:String) {
		#if linux
		Sys.command('/usr/bin/xdg-open', [site]);
		#else
		FlxG.openURL(site);
		#end
	}

	inline public static function openFolder(folder:String, absolute:Bool = false) {
		#if sys
			if(!absolute) folder =  Sys.getCwd() + '$folder';

			folder = folder.replace('/', '\\');
			if(folder.endsWith('/')) folder.substr(0, folder.length - 1);

			#if linux
			var command:String = '/usr/bin/xdg-open';
			#else
			var command:String = 'explorer.exe';
			#end
			Sys.command(command, [folder]);
			trace('$command $folder');
		#else
			FlxG.log.error("Platform is not supported for CoolUtil.openFolder");
		#end
	}

	/**
		Helper Function to Fix Save Files for Flixel 5

		-- EDIT: [November 29, 2023] --

		this function is used to get the save path, period.
		since newer flixel versions are being enforced anyways.
		@crowplexus
	**/
	@:access(flixel.util.FlxSave.validate)
	inline public static function getSavePath():String {
		final company:String = FlxG.stage.application.meta.get('company');
		// #if (flixel < "5.0.0") return company; #else
		return '${company}/${flixel.util.FlxSave.validate("LunarEngine")}'; //! hardcoding for backwards compatibility
		// #end
	}

	public static function setTextBorderFromString(text:FlxText, border:String)
	{
		switch(border.toLowerCase().trim())
		{
			case 'shadow':
				text.borderStyle = SHADOW;
			case 'outline':
				text.borderStyle = OUTLINE;
			case 'outline_fast', 'outlinefast':
				text.borderStyle = OUTLINE_FAST;
			default:
				text.borderStyle = NONE;
		}
	}

	public static function showPopUp(message:String, title:String):Void
	{
		#if android
		AndroidTools.showAlertDialog(title, message, {name: "OK", func: null}, null);
		#else
		FlxG.stage.window.alert(message, title);
		#end
	}

	#if cpp
    @:functionCode('
        return std::thread::hardware_concurrency();
    ')
	#end
    public static function getCPUThreadsCount():Int
    {
        return 1;
    }
}