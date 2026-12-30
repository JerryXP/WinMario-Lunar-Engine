package camellia;

import haxe.io.Path;
import camellia.objects.SwirlBG;
import camellia.objects.Border;
import camellia.shaders.SwirlBGShader;
import camellia.shaders.GradMask;
import camellia.shaders.TileLine;
import flixel.addons.display.FlxBackdrop;
import mikolka.compatibility.VsliceOptions;
// #if !LEGACY_PSYCH
import states.CreditsState;
import mikolka.vslice.ui.StoryMenuState;
import states.editors.MasterEditorMenu;
// #else
// import editors.MasterEditorMenu;
// #end
import mikolka.vslice.freeplay.FreeplayState;
import options.OptionsState;
import mikolka.vslice.ui.title.TitleState;
import converters.ConverterState;
import funkin.vis.dsp.SpectralAnalyzer;
import mikolka.compatibility.ModsHelper;
#if ONLINE_ALLOWED
import online.backend.NetworkManager;
#end
#if TOUCH_CONTROLS_ALLOWED
import mobile.backend.TouchUtil;
import mobile.backend.AssetUtil;
#end
import haxe.Json;

// New MainMenuState Object shii
typedef MainMenuObjectsData =
{
	var storyx:Float;
	var storyy:Float;

	var freeplayx:Float;
	var freeplayy:Float;

	var optionsx:Float;
	var optionsy:Float;

	var extrasx:Float;
	var extrasy:Float;

	var creditsx:Float;
	var creditsy:Float;
}

class MainMenuState extends MusicBeatState {
	public static var lunarVersion:String = '1.5.1'; // This is also used for Discord RPC

	public static var psychEngineVersion:String = '1.0.4'; 
	public static var pSliceVersion:String = '3.4.2';
	public static var funkinVersion:String = '0.7.6'; // Version of funkin' we are emulationg

	var stickerSubState:Bool;
	var visualizerEnabled:Bool = true;

	var _vizBars:FlxTypedGroup<FlxSprite>;
	var _analyzer:SpectralAnalyzer = null;
	var _analyzerLevels:Array<funkin.vis.dsp.SpectralAnalyzer.Bar> = null;
	var _needsAnalyzerInit:Bool = false;
	static inline var VIZ_BAR_COUNT:Int = 256;
	static inline var VIZ_BAR_MAX_H:Int = 240;

	var bg:SwirlBG;
	var lineShader:TileLine;
	var borderBot:Border;
	var textFade:FlxSprite;
	var mainMenuTile:FlxBackdrop;
	
	// ill make this bump later
	var logo:FlxSprite;
	
	var artTwn:FlxTween;
	var sideArt:FlxSprite;
	var gradMask:GradMask;

	var list:Array<String> = ['story', 'freeplay', 'options', 'extras', 'credits'];
	var funnyScroll:Bool = FlxG.random.bool(1);
	var objs:FlxTypedSpriteGroup<MainMenuOption>;
	var curSelected:Int = -1;

	// variables to create a mouse deadzone
	final MOUSE_DEADZONE = 5; // technically 10, but goes in both directions.
	var lastMouseX:Float = 0;
	var lastMouseY:Float = 0;
	public static var showOutdatedWarning:Bool = true;

	public function new(?stickers:Bool = false)
	{
		super();
		stickerSubState = stickers;
	}
	
	override function create():Void {
		super.create();

		FlxTransitionableState.skipNextTransIn = false;
		FlxTransitionableState.skipNextTransOut = false;

		#if CHECK_FOR_UPDATES
		if (showOutdatedWarning && ClientPrefs.data.checkForUpdates && substates.OutdatedSubState.updateVersion != lunarVersion)
		{
			persistentUpdate = false;
			showOutdatedWarning = false;
			openSubState(new substates.OutdatedSubState());
		}
		#end

		if (FlxG.sound.music != null) {
			FlxG.sound.music.volume = 0.7;
		}

		#if !mobile
		FlxG.mouse.visible = true;
		#if FLX_MOUSE
		FlxG.mouse.useSystemCursor = false;
		#end
		#end
		lastMouseX = FlxG.mouse.x;
		lastMouseY = FlxG.mouse.y;

		if (stickerSubState || Std.isOfType(subState, mikolka.vslice.StickerSubState)) {
			ModsHelper.clearStoredWithoutStickers();
		}
		else {
			CacheSystem.clearStoredMemory();
			CacheSystem.clearUnusedMemory();
		}

		#if (debug && !LEGACY_PSYCH)
		FlxG.console.registerFunction("dumpCache",CacheSystem.cacheStatus); 
		FlxG.console.registerFunction("dumpSystem",backend.Native.buildSystemInfo);
		#end
		
		ModsHelper.resetActiveMods();

		#if DISCORD_ALLOWED
		// Updating Discord Rich Presence
		DiscordClient.changePresence("In the Menus", null);
		#end

		persistentUpdate = persistentDraw = true;

		add(bg = new SwirlBG(0xFF500080, 0xFF290040));

		if (!VsliceOptions.LOW_QUALITY) {
			var lineBG = new FlxSprite();
			lineBG.makeGraphic(FlxG.width, FlxG.height, 0xFFFFFFFF);
			lineShader = new TileLine();
			lineShader.color1.value = [0, 0, 0, 0.375];
			lineShader.color2.value = [0, 0, 0, 0.5];
			lineShader.density.value = [200.0];
			lineShader.time.value = [SwirlBG.time / 64];
			lineBG.shader = lineShader;
			add(lineBG);

			_vizBars = new FlxTypedGroup<FlxSprite>();
			var vizBarW:Int = Std.int(FlxG.width / VIZ_BAR_COUNT);
			for(i in 0...VIZ_BAR_COUNT) {
				var vbar = new FlxSprite();
				vbar.makeGraphic(vizBarW - 1, VIZ_BAR_MAX_H, FlxColor.PURPLE);
				vbar.setGraphicSize(vizBarW - 1, 2);
				vbar.updateHitbox();
				vbar.x = i * vizBarW;
				vbar.y = FlxG.height - 2;
				vbar.alpha = 0.0;
				vbar.scrollFactor.set();
				_vizBars.add(vbar);
			}
			add(_vizBars);
			_needsAnalyzerInit = true;
		}

		var possible = [for (file in #if desktop FileSystem.readDirectory("assets/shared/images/menus/MainMenu/sideArt") #else AssetUtil.readDirectory("assets/shared/images/menus/MainMenu/sideArt") #end ) Path.withoutExtension(file)];
		sideArt = new FlxSprite(FlxG.width, 0, Paths.image("menus/MainMenu/sideArt/" + possible[FlxG.random.int(0, possible.length - 1)]));
		sideArt.scale.scale(FlxG.height / sideArt.frameHeight);
		sideArt.updateHitbox();
		gradMask = new GradMask();
		sideArt.shader = gradMask;
		gradMask.from.value = [1.0];
		gradMask.to.value = [1.0];
		add(sideArt);
		sideArt.x -= sideArt.width * 0.2;
		artTwn = FlxTween.num(0, 1, 1, {startDelay: 0.2}, function(num) {
			sideArt.x = FlxG.width - sideArt.width * (0.2 + 0.6 * FlxEase.quintOut(num));
			gradMask.to.value[0] = 1.0 - 0.7 * FlxEase.quintOut(num);
			gradMask.from.value[0] = 1.0 - FlxEase.quintOut(num);
		});

		mainMenuTile = new FlxBackdrop(Paths.image('menus/MainMenu/text'), Y);
		mainMenuTile.velocity.y = 25;
		mainMenuTile.scale.set(0.5, 0.5);
		mainMenuTile.updateHitbox();
		add(mainMenuTile);

		add(logo = new FlxSprite(23, 80.7, Paths.image("menus/MainMenu/twotone_camlogo")));
		logo.scale.set(0.6, 0.6);
		logo.updateHitbox();

		var openData:String = Paths.getTextFromFile('images/menuObjects.json');
		var menuJSON:MainMenuObjectsData = tjson.TJSON.parse(openData);
		
		add(objs = new FlxTypedSpriteGroup<MainMenuOption>());
		for (i => option in list) {
			var select:Void->Void = () -> {};
			var position:FlxPoint = FlxPoint.get(0, 0);
			var art:String = option;

			switch option {
				case 'story':
					select = () -> {
						FlxG.mouse.visible = false;
						MusicBeatState.switchState(new StoryMenuState());
						FlxG.sound.playMusic(Paths.music('playTheme'));
					};
					position.set(menuJSON.storyx, menuJSON.storyy);

				case 'freeplay':
					select = () -> {
						FlxG.mouse.visible = false;
						persistentDraw = true;
						persistentUpdate = false;
						FlxTransitionableState.skipNextTransIn = true;
						FlxTransitionableState.skipNextTransOut = true;
						#if TOUCH_CONTROLS_ALLOWED
						removeTouchPad();
						#end

						openSubState(new FreeplayState());
						subStateClosed.addOnce(state -> {
							FlxTransitionableState.skipNextTransIn = false;
							FlxTransitionableState.skipNextTransOut = false;
							#if TOUCH_CONTROLS_ALLOWED
							addTouchPad('NONE', ClientPrefs.data.debugkeysLunar ? 'B_C' : 'B');
							addTouchPadCamera();
							#end

							persistentUpdate = true;
							#if !mobile FlxG.mouse.visible = true; #end
							curSelected = -1;
							changeSelection(1);

							borderBot.transitionTween(true, 0);
							FlxTween.tween(borderBot.scrollTitle, {y: FlxG.height - borderBot.scrollTitle.height, alpha: 0.05}, 0.5, {ease: FlxEase.quintOut});
							FlxTween.tween(mainMenuTile, {x: 0}, 0.75, {ease: FlxEase.cubeOut});

							for (i => obj in objs.members) {
								FlxTween.cancelTweensOf(obj);
								FlxTween.cancelTweensOf(obj.bg);
								FlxTween.cancelTweensOf(obj.text);

								obj.visible = true;
								obj.x = (i == 0) ? 50 : (i == 1) ? 325 : (i == 2) ? 50 : (i == 3) ? 230 : 410;

								obj.alpha = 1;

								obj.bg.alpha = 0;
								obj.text.alpha = 0;
								FlxTween.tween(obj.bg, {alpha: (i == curSelected) ? 1 : 0.6}, 0.35, {ease: FlxEase.quintOut});
								FlxTween.tween(obj.text, {alpha: 1}, 0.35, {ease: FlxEase.quintOut});
							}

							FlxTween.num(0, 1, 1, {startDelay: 0.2}, function(num) {
								sideArt.x = FlxG.width - sideArt.width * (0.2 + 0.6 * FlxEase.quintOut(num));
								gradMask.to.value[0] = 1.0 - 0.7 * FlxEase.quintOut(num);
								gradMask.from.value[0] = 1.0 - FlxEase.quintOut(num);
							});
						});
					};
					position.set(menuJSON.freeplayx, menuJSON.freeplayy);

				case 'options':
					select = () -> {
						FlxG.mouse.visible = false;
						goToOptions();
					};
					position.set(menuJSON.optionsx, menuJSON.optionsy);

				case 'extras':
					select = () -> {
						ExtrasState.fromMainMenu = true;
						FlxG.switchState(new ExtrasState());
					};
					position.set(menuJSON.extrasx, menuJSON.extrasy);

				case 'credits':
					select = () -> {MusicBeatState.switchState(new CreditsState());};
					position.set(menuJSON.creditsx, menuJSON.creditsy);
			}

			var obj = new MainMenuOption(option, select, art);
			obj.setPosition(position.x, position.y);
			objs.add(obj);
			obj.ID = i;
			position.put();
		}

		borderBot = new Border(false);
		add(borderBot);

		var logoIdx = borderBot.members.indexOf(borderBot.camelliaLogo);
		var scrollTitle = borderBot.makeScrollBackdrop(funnyScroll ? "What the fuck :D " : "LUNAR ENGINE " + lunarVersion + " • ");
		scrollTitle.y = FlxG.height - scrollTitle.height;
		borderBot.insert(logoIdx, borderBot.scrollTitle = scrollTitle);

		borderBot.insert(logoIdx + 1, textFade = new FlxSprite(FlxG.width, FlxG.height, Paths.image("menus/MainMenu/textFade")));
		textFade.x -= textFade.width;
		textFade.y -= textFade.height;

		borderBot.transitionTween(true, 0);

		#if ONLINE_ALLOWED // It uses the Custom Username they choose
		if (FlxG.save.data.multiplayerNickname != null) {
			NetworkManager.myNickname = NetworkManager.cleanNickname(FlxG.save.data.multiplayerNickname);
		}

		var username:String = NetworkManager.myNickname;
		#else // Using the Users based off from the Systems.
		var username:String = #if sys Sys.getEnv("USERNAME") ?? Sys.getEnv("USER") ?? #end "Player";
		#end

		var verY:Float = borderBot.border.y - 24;

		var luaVer:FlxText = new FlxText(0, FlxG.height - 18, FlxG.width, "Lunar Engine " + lunarVersion, 12);
		luaVer.setFormat(Paths.font("score.ttf"), 16, 0xC080FF, RIGHT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		luaVer.scrollFactor.set();
		add(luaVer);

		var userDisplay:FlxText = new FlxText(0, FlxG.height - 720, FlxG.width, "Welcome, " + username + "!", 12);
		userDisplay.setFormat(Paths.font("ArialCEItalic.ttf"), 16, 0xC080FF, RIGHT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		userDisplay.scrollFactor.set();
		add(userDisplay);

		var psychVer:FlxText = new FlxText(0, FlxG.height - 702, FlxG.width, "Psych: " + psychEngineVersion, 12);
		psychVer.setFormat(Paths.font("ArialCEItalic.ttf"), 16, FlxColor.WHITE, RIGHT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		psychVer.scrollFactor.set();
		add(psychVer);

		var psliceVer:FlxText = new FlxText(0, FlxG.height - 684, FlxG.width, "P-Slice: " + pSliceVersion, 12);
		psliceVer.setFormat(Paths.font("ArialCEItalic.ttf"), 16, FlxColor.WHITE, RIGHT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		psliceVer.scrollFactor.set();
		add(psliceVer);

		var fnfVer:FlxText = new FlxText(0, FlxG.height - 666, FlxG.width, "FNF Emulator: " + funkinVersion, 12);
		fnfVer.setFormat(Paths.font("ArialCEItalic.ttf"), 16, FlxColor.WHITE, RIGHT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		fnfVer.scrollFactor.set();
		add(fnfVer);

		var winVerSPtexts:Array<String> = [
			'I love Mario\n(yes including Sonic)',
			'Baldi please don\'t hit a student',
			'An cool engine :D',
			'Collect all the progress!',
			'Red is so sus...\n(i know. it\'s a outdated joke >:/)',
			'Minecraft Forever!!',
			'If Lua, use "luaScript" folder\nIf Haxe, use "haxeScript" folder!\nUsing just "scripts" folder will NOT work!',
			'We have winning Icons! (it\'s optional)\nBut it\'s not optional for Freeplay State!',
			'Vibin\' Forever',
			'Starry Night (of winter lmao)',
			'Line up for the Ruins!',
			'Engine based of my own Mod...\nVs. WinMario!',
			'Game Jolt is better than Gamebanana btw',
			'Don\'t put Pineapple on a Pizza...\nIn Italy!',
			'Roblox is not good but ok.',
			'I\'m not paying Hundreds of dollars\nfor FL Studio. - WM/LXP',
			'Green? No! Purple? Yes!',
			'temuless engune',
			'Play B-Sides on FPS+\n(who is still using FPS+?)',
			'Modding on V-Slice is BS.\n(How on hell did they do it without problems?)',
			'Modding on CNE is ok.\n(but there is no Lua Support)',
			'Thank god we don\'t have to make\nour Mods on Sourced like Kade.',
			'Suponji Bobu',
			'Nightmare has a Vision?',
			'There is No FNF that can be played\non Xbox... right?',
			'Psych Engine is... Flawless!',
			'Lucas Sanches\nmade Pico Engine, enjoy your day',
			'Not for Mobile. PC only.\ndon\'t port LE to mobile. it\'s useless.',
			'1.0.4 Psych is better than Legacy Psych\n(it\'s my opinion)',
			'You can always change your Username\nInside the Online Settings.',

			#if windows
			'When you close LE, the window will do a fade out transition!',
			'If you\'re on Windows 11...\nThe Pop-Up Color has changed for LE!',
			'To access Master Editor\nPress 7 on Main Menu.\nTo access Converters State, Press 8.'
			#end

			#if mac
			'Wow. Apple\'s Security is really strict about you\nwith the applications... right?',
			'I know it\'s very sad to see nobody makes\ngames or mods for MacOS people.',
			'To access Master Editor\nPress 7 on Main Menu.'
			#end

			#if linux
			'Wow! You on Linux!\nis it worth it..?',
			'Possibly No one makes games for Linux\nBut small people do.',
			'You know you need LibVLC to see\nthe videos... right?',
			'To access Master Editor\nPress 7 on Main Menu.\nTo access Converters State, Press 8.'
			#end

			#if android
			'Be grateful that you have a build that you keep on begging.',
			'That took me a year to finally port this to this device.',
			'To access Master Editor\nTap C.'
			#end

			#if ios
			'Be grateful that you have a build that you keep on begging.',
			'Wow. Apple\'s Security is really strict about you\nwith the applications... right?',
			'Sorry but not sorry for not signing this app.',
			'To access Master Editor\nTap C.'
			#end
		];

		var splashText:String = FlxG.random.getObject(winVerSPtexts);
		
		final now = Date.now();
		final month = now.getMonth();
		final day = now.getDate();

		if (month == 0 && day == 1) splashText = "Happy New Year!";
		else if (month == 1 && day == 14) {
			splashText = "Happy Valentine's Day!";
			if (FlxG.random.bool(50))
				splashText += "\nI've been working on FNF Mods since 2025!";
		}
		else if (month == 1 && day == 15) splashText = "Happy Birthday, Paula! (PxJx/Paxton)";
		else if (month == 2 && day == 10) splashText = "Happy Mar10 Day!";
		else if (month == 2 && day == 17) splashText = "Happy St. Patrick's Day!";
		else if (month == 4 && day == 5) splashText = "Happy Cinco de Mayo!";
		else if (month == 4 && day == 28) splashText = "Happy Birthday, DinoEvan.21!";
		else if (month == 7 && day == 19) splashText = "Today is the Anniversary of Vs. WinMario's Release!!";
		else if (month == 7 && day == 28) splashText = "Happy Birthday, WM/LXP!!";
		else if (month == 8 && day == 13) splashText = "Happy Anniversary, Mario!";
		else if (month == 9 && day == 31) splashText = "Happy Halloween!! (very scary)";
		else if (month == 10 && day == 15) splashText = "Today is the Anniversary of LE's Release!!";
		else if (month == 11 && day == 25) splashText = "Merry Christmas!!";
		
		var winVerSP:FlxText = new FlxText(0, FlxG.height - 630, FlxG.width, splashText, 12);
		winVerSP.setFormat(Paths.font("ArialCEItalic.ttf"), 16, FlxColor.WHITE, RIGHT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		winVerSP.scrollFactor.set();
		add(winVerSP);

		#if ACHIEVEMENTS_ALLOWED
		var leDate = Date.now();
		if (leDate.getMonth() == 7 && leDate.getDate() == 28) {
			backend.Achievements.unlock('birthday');
		}

		if (leDate.getDay() == 5 && leDate.getHours() >= 18) {
			backend.Achievements.unlock('friday_night_play');
		}

		#if MODS_ALLOWED
		backend.Achievements.reloadList();
		#end
		#end

		#if TOUCH_CONTROLS_ALLOWED
		addTouchPad('NONE', ClientPrefs.data.debugkeysLunar ? 'B_C' : 'B');
		addTouchPadCamera();
		#end
	}

	function goToOptions()
	{
		MusicBeatState.switchState(new OptionsState());
		#if !LEGACY_PSYCH OptionsState.onPlayState = false; #end
		if (PlayState.SONG != null)
		{
			PlayState.SONG.arrowSkin = null;
			PlayState.SONG.splashSkin = null;
			#if !LEGACY_PSYCH PlayState.stageUI = 'normal'; #end
		}
	}

	override function update(delta:Float):Void {
		super.update(delta);

		if (subState != null) return;

		bg.speed = FlxMath.lerp(bg.speed, 1.0, delta * 15.0);
		if (!VsliceOptions.LOW_QUALITY)
			lineShader.time.value[0] = SwirlBG.time / 64;
		if (funnyScroll)
			borderBot.titleSpeed = 175 * (Math.sin(SwirlBG.time * 18) + 1.5);

		if(_needsAnalyzerInit && FlxG.sound.music != null && FlxG.sound.music.playing) {
			@:privateAccess
			if(FlxG.sound.music._channel != null && FlxG.sound.music._channel.__audioSource != null) {
				_analyzer = new SpectralAnalyzer(FlxG.sound.music._channel.__audioSource, VIZ_BAR_COUNT, 0.08, 25);
				_analyzer.minFreq = 40;
				_analyzer.maxFreq = 18000;
				_analyzer.minDb = -80;
				_analyzer.maxDb = -15;
				#if !web
				_analyzer.fftN = 512;
				#end
				_needsAnalyzerInit = false;
			}
		}
		if(_vizBars != null) {
			var vizBarW:Int = Std.int(FlxG.width / VIZ_BAR_COUNT);
			if(_analyzer != null) {
				_analyzerLevels = _analyzer.getLevels(_analyzerLevels);
				for(i in 0..._vizBars.members.length) {
					var vbar = _vizBars.members[i];
					if(vbar == null) continue;
					var level:Float = (i < _analyzerLevels.length) ? _analyzerLevels[i].value : 0.0;
					var h:Int = Std.int(Math.max(2, level * VIZ_BAR_MAX_H));
					vbar.setGraphicSize(vizBarW - 1, h);
					vbar.updateHitbox();
					vbar.x = i * vizBarW;
					vbar.y = FlxG.height - h;
					vbar.alpha = 1.0;
				}
			} else {
				for(i in 0..._vizBars.members.length) {
					var vbar = _vizBars.members[i];
					if(vbar == null) continue;
					vbar.setGraphicSize(vizBarW - 1, 2);
					vbar.updateHitbox();
					vbar.y = FlxG.height - 2;
					vbar.alpha = 1.0;
				}
			}
		}

		if (curSelected < -1) return;

		if (ClientPrefs.data.debugkeysLunar) {
			if (controls.justPressed('debug_1') #if TOUCH_CONTROLS_ALLOWED || touchPad?.buttonC.justPressed #end) {
				curSelected = -2;
				FlxTransitionableState.skipNextTransIn = false;
				FlxTransitionableState.skipNextTransOut = false;
				MusicBeatState.switchState(new MasterEditorMenu());
				return;
			}
			#if (!mac && !mobile)
			if (controls.justPressed('debug_2')) {
				curSelected = -2;
				FlxTransitionableState.skipNextTransIn = false;
				FlxTransitionableState.skipNextTransOut = false;
				FlxG.sound.music.fadeOut();
				MusicBeatState.switchState(new ConverterState());
				FlxG.sound.playMusic(Paths.music('converter_menu'));
				return;
			}
			#end
		}
		
		if (controls.BACK #if TOUCH_CONTROLS_ALLOWED || touchPad?.buttonB.justPressed #end || FlxG.mouse.justPressedRight) {
			FlxG.sound.play(Paths.sound("cancelMenu"));
			borderBot.transitionTween(false, 0.25, 0.25, () -> {
				FlxG.switchState(new TitleState());
				FlxG.mouse.visible = false;
			});
			curSelected = -2;
			return;
		}

		#if TOUCH_CONTROLS_ALLOWED
		if (TouchUtil.justPressed) {
			for (option in objs) {
				if (!option.visible) continue;

				if (TouchUtil.overlaps(option)) {
					if (curSelected != option.ID) {
						changeSelection(option.ID);
					} else {
						selectItem();
					}
					break;
				}
			}
		}
		#end

		#if desktop
		if (FlxG.mouse.justMoved && (Math.abs(FlxG.mouse.x - lastMouseX) >= MOUSE_DEADZONE || Math.abs(FlxG.mouse.y - lastMouseY) >= MOUSE_DEADZONE)) {
			FlxG.mouse.visible = true;
			lastMouseX = FlxG.mouse.x;
			lastMouseY = FlxG.mouse.y;

			var hovered:Bool = false;
			for (option in objs) {
				if (!option.visible) continue;

				if (FlxG.mouse.overlaps(option)) {
					hovered = true;
					if (curSelected != option.ID)
						changeSelection(option.ID);
					break;
				}
			}

			if (!hovered && curSelected != -1)
				changeSelection(-1);
		}
		#end

		final leftJustPressed:Bool = (controls.UI_LEFT_P);
		final downJustPressed:Bool = (controls.UI_DOWN_P);

		if (leftJustPressed || controls.UI_RIGHT_P) {
			if (curSelected < 2)
				changeSelection(FlxMath.wrap(curSelected + (leftJustPressed ? -1 : 1), 0, 1));
			else
				changeSelection(FlxMath.wrap(curSelected + (leftJustPressed ? -1 : 1), 2, list.length - 1));
		} else if (downJustPressed || controls.UI_UP_P) {
			if (curSelected < 2)
				changeSelection((curSelected == 1) ? list.length - 1 : 2);
			else
				changeSelection((curSelected == list.length - 1) ? 1 : 0);
		}
		
		if (curSelected < 0) return;

		#if desktop
		if (FlxG.mouse.justPressed) {
			FlxG.mouse.visible = true;
			for (option in objs) {
				if (FlxG.mouse.overlaps(option)) {
					if (option.ID != curSelected)
						changeSelection(option.ID);

					selectItem();
					break;
				}
			}
		}
		#end

		if (curSelected < 0) return;

		if (controls.ACCEPT)
			selectItem();
	}

	function selectItem() {
		FlxG.sound.play(Paths.sound("confirmMenu"));

		FlxTween.tween(borderBot.scrollTitle, {y: borderBot.scrollTitle.y + borderBot.scrollTitle.height, alpha: 0}, 0.5, {ease: FlxEase.quintOut});
		FlxTween.tween(mainMenuTile, {x: mainMenuTile.x - mainMenuTile.width}, 0.75, {ease: FlxEase.cubeIn});

		artTwn.cancel();
		FlxTween.num(artTwn.scale, 0, 1, null, function(num) {
			sideArt.x = FlxG.width - sideArt.width * (0.2 + 0.6 * FlxEase.quintOut(num));
			gradMask.to.value[0] = 1.0 - 0.7 * FlxEase.quintOut(num);
			gradMask.from.value[0] = 1.0 - FlxEase.quintOut(num);
		});

		for (i => obj in objs.members) {
			if (i == curSelected) {
				final clone = obj.bg.clone();
				add(clone);
				clone.setPosition(obj.bg.x, obj.bg.y);

				FlxTween.tween(clone, {"scale.x": 1.5, "scale.y": 1.4, alpha: 0}, 1, {ease: FlxEase.cubeOut});
				FlxTransitionableState.skipNextTransIn = false;
				FlxTransitionableState.skipNextTransOut = false;
				borderBot.transitionTween(false, 0.25, 0.25, obj.select);
			} else {
				FlxTween.tween(obj, {"x": obj.x - 50, alpha: 0}, 0.35, {ease: FlxEase.quintOut});
			}
		}

		curSelected = -2;
	}

	function changeSelection(index:Int = 0) {
		if (index >= 0)
			bg.speed = 10;

		// set old
		if (curSelected >= 0) {
			var lastObj:MainMenuOption = objs.members[curSelected];
			lastObj.bg.color = 0xFF000000;
			lastObj.bg.alpha = 0.6;

			lastObj.text.font = Paths.font('Neon Energy x Italic.ttf');
			@:privateAccess lastObj.text.regenGraphic();
			lastObj.text.origin.set(0, lastObj.text.frameHeight);

			FlxTween.cancelTweensOf(lastObj.text);
			FlxTween.tween(lastObj.text.scale, {x: 10 / 11, y: 10 / 11}, 0.1, {ease: FlxEase.cubeOut});
			lastObj.text.color = 0xFFFFFFFF;
		}

		if (index < 0) {
			curSelected = -1;
			if (!funnyScroll)
				borderBot.scrollText = "LUNAR ENGINE V" + lunarVersion + " • ";
			return;
		}

		// set new
		var curObj:MainMenuOption = objs.members[index];
		curObj.bg.color = 0xFFFFFFFF;
		curObj.bg.alpha = 1;

		curObj.text.font = Paths.font('Neon Energy x Italic.ttf');
		@:privateAccess curObj.text.regenGraphic();
		curObj.text.origin.set(0, curObj.text.frameHeight);
		FlxTween.cancelTweensOf(curObj.text);
		FlxTween.tween(curObj.text.scale, {x: 1, y: 1}, 0.1, {ease: FlxEase.cubeOut});
		curObj.text.color = 0xFF000000;

		// set curSelected
		curSelected = index;

		FlxG.sound.play(Paths.sound("scrollMenu"));
	}

	override function destroy():Void {
		_analyzer = null;
		_analyzerLevels = null;
		if(_vizBars != null) { _vizBars.destroy(); _vizBars = null; }
		super.destroy();
	}
}

private class MainMenuOption extends FlxSpriteGroup {
	public var bg:FlxSprite;
	public var text:FlxText;
	public var select:Void->Void;

	public function new(name:String, select:Void->Void, ?art:String) {
		super();
		this.select = select;

		add(bg = new FlxSprite(Paths.image("menus/MainMenu/" + art)));
		bg.color = 0xFF000000;
		bg.alpha = 0.6;

		add(text = new FlxText(5, 0, 0, Language.getPhrase(name + "_button", name.toUpperCase()), 33));
		text.font = Paths.font('Neon Energy x Italic.ttf');
		text.y = (bg.height - text.height) - 3;
		text.origin.set(0, text.frameHeight);
		text.scale.scale(10 / 11);
	}
}
