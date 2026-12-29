package mobile.objects;

import openfl.display.BitmapData;
import openfl.display.Shape;
import flixel.util.FlxSignal.FlxTypedSignal;
import flixel.graphics.FlxGraphic;
import flixel.util.FlxSignal.FlxTypedSignal;
import openfl.geom.Matrix;

/**
 * A zone with 4 hint's (A hitbox).
 * It's really easy to customize the layout.
 *
 * @author: Karim Akra and Lily Ross (mcagabe19)
 */
class Hitbox extends MobileInputManager
{
	final offsetFir:Int = (ClientPrefs.data.hitbox2 ? Std.int(FlxG.height / 4) * 3 : 0);
	final offsetSec:Int = (ClientPrefs.data.hitbox2 ? 0 : Std.int(FlxG.height / 4));

	public var buttonLeft:TouchButton = new TouchButton(0, 0, [MobileInputID.HITBOX_LEFT, MobileInputID.NOTE_LEFT]);
	public var buttonDown:TouchButton = new TouchButton(0, 0, [MobileInputID.HITBOX_DOWN, MobileInputID.NOTE_DOWN]);
	public var buttonUp:TouchButton = new TouchButton(0, 0, [MobileInputID.HITBOX_UP, MobileInputID.NOTE_UP]);
	public var buttonRight:TouchButton = new TouchButton(0, 0, [MobileInputID.HITBOX_RIGHT, MobileInputID.NOTE_RIGHT]);
	public var buttonExtra:TouchButton = new TouchButton(0, 0, [MobileInputID.EXTRA_1]);
	public var buttonExtra2:TouchButton = new TouchButton(0, 0, [MobileInputID.EXTRA_2]);

	public var instance:MobileInputManager;
	public var onButtonDown:FlxTypedSignal<TouchButton->Void> = new FlxTypedSignal<TouchButton->Void>();
	public var onButtonUp:FlxTypedSignal<TouchButton->Void> = new FlxTypedSignal<TouchButton->Void>();

	public var laneButtons:Array<TouchButton> = [];

	var storedButtonsIDs:Map<String, Array<MobileInputID>> = new Map<String, Array<MobileInputID>>();
	var hitboxType:HitboxType;

	/**
	 * Create the zone.
	 */
	public function new(?extraMode:ExtraActions = NONE, colorMap:Array<FlxColor>)
	{
		super();
		hitboxType = switch (ClientPrefs.data.hitboxType)
		{
			case "Gradient": GRADIENT;
			case "No Gradient": NO_GRADIENT;
			case "No Gradient (Old)": NO_GRADIENT_OLD;
			case "Bars only": BARS_ONLY;
			case "Hidden": NONE;
			default: BARS_ONLY;
		};

		// for (button in Reflect.fields(this))
		// {
		// 	var field = Reflect.field(this, button);
		// 	if (Std.isOfType(field, TouchButton))
		// 		storedButtonsIDs.set(button, Reflect.getProperty(field, 'IDs'));
		// }

		final HITBOX_NOTE_SIZE = FlxG.width / 4;
		final keyCount:Int = backend.ExtraKeys.keyCount;
		final laneWidth:Float = FlxG.width / keyCount;
		final defaultIDs:Array<MobileInputID> = [
			MobileInputID.NOTE_LEFT,
			MobileInputID.NOTE_DOWN,
			MobileInputID.NOTE_UP,
			MobileInputID.NOTE_RIGHT
		];

		var laneY:Int = 0;
		var laneHeight:Int = FlxG.height;

		if (extraMode == SINGLE || extraMode == DOUBLE)
		{
			laneY = offsetSec;
			laneHeight = Std.int(FlxG.height / 4) * 3;
		}

		for (i in 0...keyCount)
		{
			var ids:Array<MobileInputID> = (keyCount == 4 && i < defaultIDs.length) ? [MobileInputID.HITBOX_LEFT, defaultIDs[i]] : [];
			var colColor:FlxColor = (i < colorMap.length) ? colorMap[i] : 0xFFFFFFFF;

			var hint:TouchButton = createHint(laneWidth * i, laneY, laneWidth, laneHeight, colColor);
			hint.ID = i;
			hint.IDs = ids;

			laneButtons.push(hint);
			add(hint);
		}

		if (keyCount == 4)
		{
			buttonLeft = laneButtons[0];
			buttonDown = laneButtons[1];
			buttonUp = laneButtons[2];
			buttonRight = laneButtons[3];
		}

		var extraColor1:FlxColor = colorMap[colorMap.length - 2];
		var extraColor2:FlxColor = colorMap[colorMap.length - 1];

		switch (extraMode)
		{
			case SINGLE:
				add(buttonExtra = createHint(0, offsetFir, FlxG.width, Std.int(FlxG.height / 4), extraColor1));
			case DOUBLE:
				add(buttonExtra = createHint(0, offsetFir, Std.int(FlxG.width / 2), Std.int(FlxG.height / 4), extraColor1));
				add(buttonExtra2 = createHint(Std.int(FlxG.width / 2), offsetFir, Std.int(FlxG.width / 2), Std.int(FlxG.height / 4), extraColor2));
			default:
				// ???
		}

		for (button in Reflect.fields(this))
		{
			if (Std.isOfType(Reflect.field(this, button), TouchButton))
				Reflect.setProperty(Reflect.getProperty(this, button), 'IDs', storedButtonsIDs.get(button));
		}

		storedButtonsIDs.clear();
		scrollFactor.set();
		updateTrackedButtons();

		instance = this;
	}

	/**
	 * Clean up memory.
	 */
	override function destroy()
	{
		super.destroy();
		onButtonUp.destroy();
		onButtonDown.destroy();

		for (btn in laneButtons)
			FlxDestroyUtil.destroy(btn);
		laneButtons = [];

		for (fieldName in Reflect.fields(this))
		{
			var field = Reflect.field(this, fieldName);
			if (Std.isOfType(field, TouchButton))
				Reflect.setField(this, fieldName, FlxDestroyUtil.destroy(field));
		}
	}

	private function createHint(X:Float, Y:Float, Width:Float, Height:Float, Color:Int = 0xFFFFFF):TouchButton
	{
		var hint = new TouchButton(X, Y);
		hint.statusAlphas = [];
		hint.statusIndicatorType = NONE;
		hint.loadGraphic(createHintGraphic(Width, Height,hitboxType));

		hint.label = new FlxSprite();
		hint.labelStatusDiff = (ClientPrefs.data.hitboxType != "Hidden") ? ClientPrefs.data.controlsAlpha : 0.00001;
		hint.label.loadGraphic(createHintGraphic(Width, Math.floor(Height * 0.035),hitboxType, true));
		if (ClientPrefs.data.hitbox2)
			hint.label.offset.y -= (hint.height - hint.label.height) / 2;
		else
			hint.label.offset.y += (hint.height - hint.label.height) / 2;

		if (ClientPrefs.data.hitboxType != "Hidden")
		{
			var hintTween:FlxTween = null;
			var hintLaneTween:FlxTween = null;

			hint.onDown.callback = function()
			{
				onButtonDown.dispatch(hint);

				if (hintTween != null)
					hintTween.cancel();

				if (hintLaneTween != null)
					hintLaneTween.cancel();

				hintTween = FlxTween.tween(hint, {alpha: ClientPrefs.data.controlsAlpha}, ClientPrefs.data.controlsAlpha / 100, {
					ease: FlxEase.circInOut,
					onComplete: (twn:FlxTween) -> hintTween = null
				});

				hintLaneTween = FlxTween.tween(hint.label, {alpha: 0.00001}, ClientPrefs.data.controlsAlpha / 10, {
					ease: FlxEase.circInOut,
					onComplete: (twn:FlxTween) -> hintTween = null
				});
			}

			hint.onOut.callback = hint.onUp.callback = function()
			{
				onButtonUp.dispatch(hint);

				if (hintTween != null)
					hintTween.cancel();

				if (hintLaneTween != null)
					hintLaneTween.cancel();

				hintTween = FlxTween.tween(hint, {alpha: 0.00001}, ClientPrefs.data.controlsAlpha / 10, {
					ease: FlxEase.circInOut,
					onComplete: (twn:FlxTween) -> hintTween = null
				});

				hintLaneTween = FlxTween.tween(hint.label, {alpha: ClientPrefs.data.controlsAlpha}, ClientPrefs.data.controlsAlpha / 100, {
					ease: FlxEase.circInOut,
					onComplete: (twn:FlxTween) -> hintTween = null
				});
			}
		}
		else
		{
			hint.onDown.callback = () -> onButtonDown.dispatch(hint);
			hint.onOut.callback = hint.onUp.callback = () -> onButtonUp.dispatch(hint);
		}

		hint.immovable = hint.multiTouch = true;
		hint.solid = hint.moves = false;
		hint.alpha = 0.00001;
		hint.label.alpha = (hitboxType != NONE) ? ClientPrefs.data.controlsAlpha : 0.00001;
		hint.canChangeLabelAlpha = false;
		hint.label.antialiasing = hint.antialiasing = ClientPrefs.data.antialiasing;
		hint.color = Color;
		#if FLX_DEBUG
		hint.ignoreDrawDebug = true;
		#end
		return hint;
	}

	function createHintGraphic(Width:Float, Height:Float, type:HitboxType, ?isLane:Bool = false):FlxGraphic
	{
		var shape:Shape = new Shape();
		final lineThick:Float = Math.max(4, 10 * backend.ExtraKeys.scale());
		shape.graphics.beginFill(0xFFFFFF);
		switch (hitboxType)
		{
			case NO_GRADIENT:
				var matrix:Matrix = new Matrix();
				matrix.createGradientBox(Width, Height, 0, 0, 0);

				if (isLane)
					shape.graphics.beginFill(0xFFFFFF);
				else
					shape.graphics.beginGradientFill(RADIAL, [0xFFFFFF, 0xFFFFFF], [0, 1], [60, 255], matrix, PAD, RGB, 0);
				shape.graphics.drawRect(0, 0, Width, Height);
				shape.graphics.endFill();
			case NO_GRADIENT_OLD:
				shape.graphics.lineStyle(lineThick, 0xFFFFFF, 1);
				shape.graphics.drawRect(0, 0, Width, Height);
				shape.graphics.endFill();

			case GRADIENT:
				shape.graphics.lineStyle(3, 0xFFFFFF, 1);
				shape.graphics.drawRect(0, 0, Width, Height);
				shape.graphics.lineStyle(0, 0, 0);
				shape.graphics.drawRect(3, 3, Width - 6, Height - 6);
				shape.graphics.endFill();
				if (isLane)
					shape.graphics.beginFill(0xFFFFFF);
				else
					shape.graphics.beginGradientFill(RADIAL, [0xFFFFFF, FlxColor.TRANSPARENT], [1, 0], [0, 255], null, null, null, 0.5);
				shape.graphics.drawRect(3, 3, Width - 6, Height - 6);
				shape.graphics.endFill();
			case BARS_ONLY:
				if (isLane)
				{
					shape.graphics.lineStyle(lineThick, 0xFFFFFF, 1);
					shape.graphics.drawRect(0, 0, Width, Height);
					shape.graphics.endFill();
				}
			default:
				
		}
		var bitmap:BitmapData = new BitmapData(Std.int(Width), Std.int(Height), true, 0);
		bitmap.draw(shape);

		return FlxG.bitmap.add(bitmap);
	}
}

enum HitboxType
{
	SOLID;
	GRADIENT;
	NO_GRADIENT;
	NO_GRADIENT_OLD;
	BARS_ONLY;
	NONE;
}
