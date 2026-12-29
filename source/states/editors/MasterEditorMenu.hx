package states.editors;

import mikolka.vslice.ui.obj.ModSelector;
import objects.AlphabetMenu;
import mikolka.vslice.components.crash.UserErrorSubstate;
import mikolka.editors.CharSelectEditor;
import mikolka.editors.StickerTest;
import mikolka.compatibility.VsliceOptions;
import backend.WeekData;
import mikolka.vslice.results.ResultState;
import objects.Character;
import flixel.addons.display.FlxBackdrop;
import flixel.addons.display.FlxGridOverlay;
import camellia.MainMenuState;

typedef EditorBtnData = {
	var name:String;
	var x:Float;
	var y:Float;
	var scale:Float;
	var page:Int;
}

class MasterEditorMenu extends MusicBeatState
{
	var curPage:Int = 0;
	var pageHintText:FlxText;
	var menuButtons:FlxTypedGroup<FlxSprite>;

	var desatBg:FlxSprite;
	var bgPage0:FlxSprite;
	var bgPage1:FlxSprite;

	// Exact positions and scales matching your 2-page layout (1280x720)
	var buttonConfigs:Array<EditorBtnData> = [
		// --- PAGE 0 (Cyan / Main Editors) ---
		{ name: 'chart',             x: 156.1, y: 95.3,  scale: 1.0,  page: 0 },
		{ name: 'character',         x: 305.5, y: 318.8, scale: 1.0, page: 0 },
		{ name: 'stage',             x: 620.7, y: 319.3, scale: 1.0, page: 0 },
		{ name: 'week',              x: 842.7, y: 318.6, scale: 1.0, page: 0 },
		{ name: 'dialogue',          x: 223.4, y: 463.6, scale: 1.0, page: 0 },
		{ name: 'dialogue-portrait', x: 533.5, y: 463.6, scale: 1.0, page: 0 },
		{ name: 'note-splash',       x: 782.5, y: 463.1, scale: 1.0, page: 0 },

		// --- PAGE 1 (Red / Secondary Editors) ---
		{ name: 'player',            x: 140.4, y: 88.4,  scale: 1.0,  page: 1 },
		{ name: 'test-stickers',     x: 95.4,  y: 335.8, scale: 1.0,  page: 1 },
		{ name: 'menu-character',    x: 316.5, y: 353.1, scale: 1.0,  page: 1 }
	];
	private var modDir:ModSelector;

	override function create()
	{
		FlxG.camera.bgColor = FlxColor.BLACK;

		FlxG.mouse.visible = true;

		#if DISCORD_ALLOWED
		// Updating Discord Rich Presence
		DiscordClient.changePresence("Editors Main Menu", null);
		#end

		desatBg = new FlxSprite(0, 0).loadGraphic(Paths.image('menuDesat'));
		desatBg.setGraphicSize(FlxG.width, FlxG.height);
		desatBg.updateHitbox();
		desatBg.scrollFactor.set();
		desatBg.color = 0xFF00C8FF; // Starting cyan color for Page 0
		add(desatBg);

		if(!VsliceOptions.LOW_QUALITY) {
			var grid:FlxBackdrop = new FlxBackdrop(FlxGridOverlay.createGrid(80, 80, 160, 160, true, 0x33FFFFFF, 0x0));
			grid.velocity.set(40, 40);
			grid.alpha = 0;
			FlxTween.tween(grid, {alpha: 1}, 0.5, {ease: FlxEase.quadOut});
			add(grid);
		}

		bgPage0 = new FlxSprite(0, 0).loadGraphic(Paths.image('MasterEditor_pg1-bg'));
		bgPage0.setGraphicSize(FlxG.width, FlxG.height);
		bgPage0.updateHitbox();
		add(bgPage0);

		bgPage1 = new FlxSprite(0, 0).loadGraphic(Paths.image('MasterEditor_pg2-bg'));
		bgPage1.setGraphicSize(FlxG.width, FlxG.height);
		bgPage1.updateHitbox();
		add(bgPage1);

		menuButtons = new FlxTypedGroup<FlxSprite>();
		add(menuButtons);

		for (i in 0...buttonConfigs.length)
		{
			var cfg = buttonConfigs[i];
			var btn:FlxSprite = new FlxSprite(cfg.x, cfg.y);
			btn.frames = Paths.getSparrowAtlas('master_editor_buttons/' + cfg.name);
			btn.animation.addByPrefix('idle', 'idle', 24, true);
			btn.animation.addByPrefix('selected', 'selected', 24, true);
			btn.animation.play('idle');

			btn.scale.set(cfg.scale, cfg.scale);
			btn.updateHitbox();
			btn.ID = i;

			menuButtons.add(btn);
		}

		updatePageVisibility();

		#if MODS_ALLOWED
		modDir = new ModSelector(null);
		modDir.allowInput = true;
		add(modDir);
		if(controls.mobileC){

			var btn_sharedY = (FlxG.height - 90);
            var prevBtn =  new PsychUIButton(40,btn_sharedY,"<=",() -> modDir.changeDirectory(-1),140,50);
            prevBtn.text.size = 30;
            prevBtn.text.y -= 10;
            prevBtn.normalStyle.bgColor = 0xFF888888;
            var nextBtn =  new PsychUIButton(((FlxG.width - 40) - 140),btn_sharedY,"=>", () -> modDir.changeDirectory(1),140,50);
            nextBtn.text.size = 30;
            nextBtn.text.y -= 10;
            nextBtn.normalStyle.bgColor = 0xFF888888;
            add(prevBtn);
            add(nextBtn);
		}
		#end

		super.create();

		#if TOUCH_CONTROLS_ALLOWED
		addTouchPad('NONE', 'B_C');
		addTouchPadCamera();
		#end
	}

	override function update(elapsed:Float)
	{
		#if MODS_ALLOWED
		if (controls.UI_LEFT_P)
		{
			modDir.changeDirectory(-1);
		}
		if (controls.UI_RIGHT_P)
		{
			modDir.changeDirectory(1);
		}
		#end

		if (controls.BACK #if TOUCH_CONTROLS_ALLOWED || touchPad?.buttonB.justPressed #end)
		{
			MusicBeatState.switchState(new MainMenuState());
		}

		super.update(elapsed);

		if (FlxG.keys.justPressed.TAB #if TOUCH_CONTROLS_ALLOWED || touchPad?.buttonC.justPressed #end)
		{
			curPage = (curPage == 0) ? 1 : 0;
			FlxG.sound.play(Paths.sound('scrollMenu'));
			updatePageVisibility();
		}

		menuButtons.forEach(function(btn:FlxSprite)
		{
			var cfg = buttonConfigs[btn.ID];
			if (cfg.page != curPage) return; // Ignore buttons on the hidden page

			if (FlxG.mouse.overlaps(btn))
			{
				if (btn.animation.curAnim.name != 'selected')
					btn.animation.play('selected');

				if (FlxG.mouse.justPressed)
				{
					FlxG.sound.play(Paths.sound('confirmMenu'));
					openSelectedEditor(cfg.name);
				}
			}
			else
			{
				if (btn.animation.curAnim.name != 'idle')
					btn.animation.play('idle');
			}
		});
	}

	function updatePageVisibility()
	{
		// Swap background template based on active page
		bgPage0.visible = (curPage == 0);
		bgPage1.visible = (curPage == 1);

		// Smoothly transition menuDesat color based on current page
		if (desatBg != null)
		{
			var targetColor:FlxColor = (curPage == 0) ? 0xFF00C8FF : 0xFFFF3B5C; // Cyan for Page 0, Red for Page 1
			FlxTween.cancelTweensOf(desatBg);
			FlxTween.color(desatBg, 0.35, desatBg.color, targetColor, {ease: FlxEase.quadOut});
		}

		// Show only the buttons assigned to the active page
		menuButtons.forEach(function(btn:FlxSprite)
		{
			btn.visible = (buttonConfigs[btn.ID].page == curPage);
		});
	}

	function openSelectedEditor(name:String)
	{
		switch (name)
		{
			case 'chart':
				LoadingState.loadAndSwitchState(new ChartingState(), false);
			case 'character':
				LoadingState.loadAndSwitchState(new CharacterEditorState(Character.DEFAULT_CHARACTER, false));
			case 'player':
				MusicBeatState.switchState(new CharSelectEditor());
			case 'week':
				MusicBeatState.switchState(new WeekEditorState());
			case 'menu-character':
				MusicBeatState.switchState(new MenuCharacterEditorState());
			case 'dialogue':
				LoadingState.loadAndSwitchState(new DialogueEditorState(), false);
			case 'dialogue-portrait':
				LoadingState.loadAndSwitchState(new DialogueCharacterEditorState(), false);
			case 'note-splash':
				MusicBeatState.switchState(new NoteSplashEditorState());
			case 'stage':
				LoadingState.loadAndSwitchState(new StageEditorState());
			case 'test-stickers':
				MusicBeatState.switchState(new StickerTest());
		}

		FlxG.sound.music.volume = 0;
	}
}
