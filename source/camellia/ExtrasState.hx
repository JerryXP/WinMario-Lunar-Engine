package camellia;

import camellia.shaders.Invert;
import camellia.shaders.TileLine;
import camellia.objects.SwirlBG;
import camellia.objects.Border;
import mikolka.compatibility.VsliceOptions;
#if !LEGACY_PSYCH
import states.AchievementsMenuState;
#if MODS_ALLOWED
import states.ModsMenuState;
#end
#end
import states.SoundtrackState;
#if TOUCH_CONTROLS_ALLOWED
import mobile.backend.TouchUtil;
import mobile.backend.SwipeUtil;
#end

class ExtrasState extends MusicBeatState {
	public static var fromMainMenu:Bool = false;

	var bg:SwirlBG;
	var lineShader:TileLine;
	var borderTop:Border;
	var borderBot:Border;

	var curSelected:Int = -1;
	var exiting:Bool = false;
	var selectOutline:FlxSprite;
	var banners:FlxTypedGroup<FlxSprite>;
	var echoBanners:FlxTypedGroup<FlxSprite>; // incase we have a similar issue to echoSlot
	var echoInvert:Invert;
	var infoGroup:FlxSpriteGroup;

	var extras:Array<String> = [#if ACHIEVEMENTS_ALLOWED "awards", #end
	 #if MODS_ALLOWED "mods", #end
	 "ost", "gallery"
	 #if ONLINE_ALLOWED , "online" #end];
	var colorSets:Array<Array<FlxColor>> = [
		#if ACHIEVEMENTS_ALLOWED
		[0xFF935825, 0xFFFFC800], // awards
		#end
		#if MODS_ALLOWED
		[0xFF379680, 0xFF98FBAF], // mods
		#end
		[0xFF7D1E57, 0xFFC53C9C], // ost
		[0xFF911a1a, 0xFF9e3333] // gallery
		#if ONLINE_ALLOWED
		,[0xFF1E577D, 0xFF3C9CC5]  // online
		#end
	];

	// variables to create a mouse deadzone
	final MOUSE_DEADZONE = 5; // technically 10, but goes in both directions.
	var lastMouseX:Float = 0;
	var lastMouseY:Float = 0;
	final BANNER_SCALE:Float = 0.65;

	override function create():Void {
		super.create();

		FlxG.mouse.visible = true;
		#if FLX_MOUSE
		FlxG.mouse.useSystemCursor = false;
		#end
		lastMouseX = FlxG.mouse.x;
		lastMouseY = FlxG.mouse.y;

		add(bg = new SwirlBG(0xFF808080, 0xFF505050));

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
		}

		add(selectOutline = new FlxSprite(FlxG.width * 0.5, FlxG.height * 0.5, Paths.image("menus/Story/outline")));
		selectOutline.scale.set(BANNER_SCALE, BANNER_SCALE);
		selectOutline.updateHitbox();
		selectOutline.x -= selectOutline.width * 0.5;
		selectOutline.y -= selectOutline.height * 0.5;
		selectOutline.alpha = 0.0;

		add(banners = new FlxTypedGroup<FlxSprite>());
		add(echoBanners = new FlxTypedGroup<FlxSprite>());
		echoInvert = new Invert();
		echoInvert.percent.value = [ 0.0 ];
		for (i => extra in extras) {
			var banner = new FlxSprite(FlxG.width * 0.5 + 55 * BANNER_SCALE * (i - (extras.length - 1) * 0.5), FlxG.height + 225 * BANNER_SCALE * (i - (extras.length - 1) * 0.5), Paths.image('menus/Extras/$extra'));
			banner.scale.set(BANNER_SCALE, BANNER_SCALE);
			banner.updateHitbox();
			banner.color = (i == curSelected) ? 0xFFFFFFFF : 0xFF808080;
			banner.x -= banner.width * 0.5;
			banner.y -= banner.height * 0.5;
			banner.alpha = 0.9;

			var echo = new FlxSprite(banner.x, banner.y, Paths.image('menus/Extras/$extra'));
			echo.scale.set(BANNER_SCALE, BANNER_SCALE);
			echo.updateHitbox();
			echo.visible = false;
			banners.add(banner);
			echoBanners.add(echo);
		}

		var extrasTile = new flixel.addons.display.FlxBackdrop(Paths.image('menus/Extras/bigText'), Y);
		extrasTile.velocity.y = 25;
		add(extrasTile);

		add(borderTop = new Border(true, "SELECT AN EXTRA • ", "Extras"));
		add(borderBot = new Border(false));

		// TODO: make a shortcut for these buttons for cleanup.
		final buttonY = borderBot.border.y + 58; // unfortunately 58 is the only number that centers it.
		var upButton = new FlxSprite(borderBot.x + 40, buttonY, Paths.image('menus/keyIndicator'));
		upButton.scrollFactor.set(0, 1);
		add(upButton);

		var downButton = new FlxSprite(upButton.x + upButton.width + 3, buttonY, Paths.image('menus/keyIndicator'));
		downButton.angle = 180;
		downButton.scrollFactor.set(0, 1);
		add(downButton);

		var changeSongTxt = new FlxText((downButton.x + downButton.width) + 5, downButton.y, 0, Language.getPhrase("extras_scroll", "Scroll"), 16);
		changeSongTxt.font = Paths.font('Neon Energy x Italic.ttf');
		changeSongTxt.scrollFactor.set(0, 1);
		add(changeSongTxt);

		(fromMainMenu ? borderTop : borderBot).transitionTween(true);
		fromMainMenu = false;

		#if TOUCH_CONTROLS_ALLOWED
		addTouchPad('NONE', 'B');
		addTouchPadCamera();
		#end
	}

	function selectExtra() {
		if (curSelected < 0) return;

		var cls:Class<MusicBeatState> = switch (extras[curSelected]) {
			#if ACHIEVEMENTS_ALLOWED
			case "awards": AchievementsMenuState;
			#end
			#if MODS_ALLOWED
			case "mods": ModsMenuState;
			#end
			case "ost": SoundtrackState;
			case "gallery": states.GalleryState;
			#if ONLINE_ALLOWED
			case "online": online.states.MultiplayerMenuState;
			#end
			default: null;
		};

		if (cls == null) return;

		exiting = true;
		FlxG.sound.play(Paths.sound("confirmMenu"));
		echoBanners.members[curSelected].visible = true;
		if (VsliceOptions.FLASHBANG)
			echoBanners.members[curSelected].shader = echoInvert;
		echoBanners.members[curSelected].setPosition(banners.members[curSelected].x, banners.members[curSelected].y);
		FlxTween.num(0, 1, 0.15, {ease: FlxEase.cubeOut}, function(num) {
			echoInvert.percent.value[0] = num;
		});
		echoBanners.members[curSelected].scale.set(BANNER_SCALE, BANNER_SCALE);
		FlxTween.tween(echoBanners.members[curSelected], {"scale.x": 1.5 * BANNER_SCALE, "scale.y": 1.4 * BANNER_SCALE, "alpha": 0}, 1, {ease: FlxEase.cubeOut});
		borderBot.transitionTween(false, 0.25, 0.25, function() {
			FlxG.switchState(Type.createInstance(cls, []));
		});
	}

	function changeSelection(to:Int) {
		if (curSelected >= 0)
			banners.members[curSelected].color = 0xFF808080;

		curSelected = to;
		if (curSelected < 0) {
			selectOutline.alpha = 0.0;
			bg.targetColor1 = 0xFF808080;
			bg.targetColor2 = 0xFF505050;
			return;
		}

		banners.members[curSelected].color = 0xFFFFFFFF;

		bg.speed = 10;
		selectOutline.alpha = 0.0;

		var colors = colorSets[curSelected % colorSets.length];
		bg.targetColor1 = colors[0];
		bg.targetColor2 = colors[1];
	}

	override function update(delta:Float) {
		super.update(delta);

		bg.speed = FlxMath.lerp(bg.speed, 1.0, delta * 15.0);
		if (!VsliceOptions.LOW_QUALITY)
			lineShader.time.value[0] = SwirlBG.time / 64;

		selectOutline.alpha = FlxMath.lerp(selectOutline.alpha, 1 + Math.min(curSelected, 0), delta * 10);
		selectOutline.scale.x = selectOutline.scale.y = (1.15 - 0.15 * selectOutline.alpha) * BANNER_SCALE;

		final halfLen = (extras.length - 1) * 0.5;
		final xOffset = (curSelected < 0 ? 0 : 15 * BANNER_SCALE * (halfLen - curSelected));
		final yOffset = (curSelected < 0 ? 0 : 55 * BANNER_SCALE * (halfLen - curSelected));
		for (i => banner in banners.members) {
			banner.setPosition(
				FlxMath.lerp(banner.x, (FlxG.width - banner.width) * 0.5 + 35 * BANNER_SCALE * (i - halfLen) + xOffset, delta * 10),
				FlxMath.lerp(banner.y, (FlxG.height - banner.height) * 0.5 + 215 * BANNER_SCALE * (i - halfLen) + yOffset, delta * 10)
			);
		}

		if (curSelected >= 0) {
			final selBanner = banners.members[curSelected];
			selectOutline.setPosition(selBanner.x + (selBanner.width - selectOutline.width) * 0.5, selBanner.y + (selBanner.height - selectOutline.height) * 0.5);
		}

		if (exiting) return;

		#if desktop
		if (FlxG.mouse.justMoved && (Math.abs(FlxG.mouse.x - lastMouseX) >= MOUSE_DEADZONE || Math.abs(FlxG.mouse.y - lastMouseY) >= MOUSE_DEADZONE)) {
			FlxG.mouse.visible = true;
			lastMouseX = FlxG.mouse.x;
			lastMouseY = FlxG.mouse.y;

			var hovered:Bool = false;
			for (i => banner in banners.members) {
				if (FlxG.mouse.overlaps(banner)) {
					hovered = true;
					if (curSelected != i) {
						FlxG.sound.play(Paths.sound("scrollMenu"));
						changeSelection(i);
					}
					break;
				}
			}

			if (!hovered && curSelected != -1)
				changeSelection(-1);
		}
		#end

		if (controls.BACK #if TOUCH_CONTROLS_ALLOWED || touchPad?.buttonB.justPressed #end || FlxG.mouse.justPressedRight) {
 			exiting = true;
 			FlxG.sound.play(Paths.sound("cancelMenu"));
 			borderTop.transitionTween(false, 0, 0.25, function() {
 				FlxG.switchState(new camellia.MainMenuState());
 			});
 		}

		#if TOUCH_CONTROLS_ALLOWED
 		if (SwipeUtil.swipeUp || SwipeUtil.swipeDown) {
 			changeSelection(FlxMath.wrap(curSelected + (SwipeUtil.swipeUp ? 1 : -1), 0, extras.length - 1));
 			FlxG.sound.play(Paths.sound("scrollMenu"));
 		}

 		if (TouchUtil.justPressed) {
 			for (i => banner in banners.members) {
 				if (TouchUtil.overlaps(banner)) {
 					if (i != curSelected) {
 						FlxG.sound.play(Paths.sound("scrollMenu"));
 						changeSelection(i);
 					} else {
 						selectExtra();
 					}
 					break;
 				}
 			}
 		}
 		#end

		final downJustPressed:Bool = (controls.UI_DOWN_P);
		if (downJustPressed || controls.UI_UP_P) {
			FlxG.mouse.visible = false;
			changeSelection(FlxMath.wrap(curSelected + (downJustPressed ? 1 : -1), 0, extras.length - 1));
			FlxG.sound.play(Paths.sound("scrollMenu"));
		}

		#if desktop
		if (FlxG.mouse.justPressed) {
			for (i => banner in banners.members) {    
				if (FlxG.mouse.overlaps(banner)) {
					if (i != curSelected)
						changeSelection(i);
					selectExtra();
					break;
				}
			}
		} else #end if (controls.ACCEPT)
			selectExtra();
	}
}