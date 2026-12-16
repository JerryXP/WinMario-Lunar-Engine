package camellia.objects;

import flixel.addons.display.FlxBackdrop;
import flixel.math.FlxRect;

class Border extends FlxSpriteGroup {
    public var titleSpeed:Float = 25;
    public var wipeBg:FlxSprite;

    public var top:Bool;
    public var border:FlxSprite;
    public var scrollTitle:FlxBackdrop;
    public var miniText:FlxSprite;
    public var camelliaLogo:FlxSprite;

    public var fill(default, set):Float = 0;
    public var scrollText(get, set):String;
    var _scrollText:String = "";

    var curTransTwn:FlxTween;

    function syncChildren():Void {
        if (scrollTitle != null) {
            scrollTitle.y = border.y;
        }
        if (miniText != null) {
            miniText.y = border.y + 55;
        }
        if (camelliaLogo != null) {
            camelliaLogo.y = border.y + (border.height - camelliaLogo.height) * 0.5;
        }
    }

    public function transitionTween(fromScene:Bool, ?startDelay:Float = 0.25, ?endDelay:Float = 0.25, ?finish:Void->Void) {
        if (curTransTwn != null)
            curTransTwn.cancel();

        final baseBorderY:Float = top ? 0 : (FlxG.height - border.height);
        final offscreenY:Float = top ? -FlxG.height : FlxG.height;

        // Keep whatever Y offset each child already had relative to border.y
        final scrollOffsetY:Float = (scrollTitle != null) ? (scrollTitle.y - border.y) : 0;
        final miniOffsetY:Float = (miniText != null) ? (miniText.y - border.y) : 0;
        final logoOffsetY:Float = (camelliaLogo != null) ? (camelliaLogo.y - border.y) : 0;

        inline function sync():Void {
            if (scrollTitle != null) scrollTitle.y = border.y + scrollOffsetY;
            if (miniText != null) miniText.y = border.y + miniOffsetY;
            if (camelliaLogo != null) camelliaLogo.y = border.y + logoOffsetY;
        }

        wipeBg.visible = true;
        if (fromScene) {
            border.y = offscreenY;
            wipeBg.y = 0;
        } else {
            border.y = baseBorderY;
            wipeBg.y = offscreenY;
        }
        sync();

        final targetBorderY:Float = fromScene ? baseBorderY : offscreenY;
        final targetWipeY:Float = fromScene ? offscreenY : 0;

        curTransTwn = FlxTween.tween(wipeBg, {y: targetWipeY}, 0.65, {
            ease: (fromScene ? FlxEase.cubeOut : FlxEase.cubeIn),
            startDelay: startDelay,
            onUpdate: function(twn) {
                border.y = FlxMath.lerp(fromScene ? offscreenY : baseBorderY, targetBorderY, twn.scale);
                sync();
            },
            onComplete: function(twn) {
                curTransTwn = null;
                border.y = targetBorderY;
                sync();
                if (fromScene) wipeBg.visible = false;

                if (finish == null) return;

                new FlxTimer().start(endDelay, function(tmr) {
                    finish();
                });
            }
        });
    }

    public function new(top:Bool, ?scrollTxt:String, ?miniTextDir:String) {
        super();
        this.top = top;

        add(wipeBg = new FlxSprite(0, 0).makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK));
        wipeBg.scrollFactor.set(0, 0);
        wipeBg.visible = false;

        add(border = new FlxSprite(0, 0, Paths.image("menus/border" + (top ? "Top" : ""))));
        border.scrollFactor.set(0, 1);
        if (!top)
            border.y = FlxG.height - border.height;

        if (top) {
            scrollTitle = makeScrollBackdrop(scrollTxt != null ? scrollTxt : "");
            scrollTitle.y = border.y;
            add(scrollTitle);

            add(miniText = new FlxSprite(border.x + 300, border.y + 55, Paths.image('menus/$miniTextDir/text')));
            miniText.setGraphicSize(0, 26);
            miniText.updateHitbox();
            miniText.x -= miniText.width;
            miniText.scrollFactor.set(0, 1);
        } else {
            add(camelliaLogo = new FlxSprite(border.x + border.width - 35, border.y + border.height * 0.5, Paths.image('menus/camelliaLogo')));
            camelliaLogo.scale.set(0.5, 0.5);
            camelliaLogo.updateHitbox();
            camelliaLogo.scrollFactor.set(0, 1);
            camelliaLogo.x -= camelliaLogo.width;
            camelliaLogo.y = border.y + (border.height - camelliaLogo.height) * 0.5;
        }
    }

    public function makeScrollBackdrop(txt:String):FlxBackdrop {
        _scrollText = txt;
        var tempTxt = new FlxText(0, 0, 0, txt);
        tempTxt.setFormat(Paths.font("Neon Energy x Italic.ttf"), 32, 0xFFFFFFFF, RIGHT);
        tempTxt.drawFrame();

        var backdrop = new FlxBackdrop(tempTxt.graphic, X);
        backdrop.scrollFactor.set(0, 1);
        backdrop.alpha = 0.05;
        backdrop.velocity.x = -titleSpeed;
        tempTxt.destroy();
        return backdrop;
    }

    override function update(elapsed:Float) {
        super.update(elapsed);
        if (scrollTitle != null)
            scrollTitle.velocity.x = -titleSpeed;
    }

    function set_fill(value:Float) {
        final offsetY = top ? -value : 0;
        border.clipRect = new FlxRect(0, offsetY, border.graphic.width, border.graphic.height + value);
        border.offset.y = (-0.5 * (border.height - border.graphic.height)) - offsetY;
        return fill = value;
    }

    function get_scrollText() {
        return _scrollText;
    }

    function set_scrollText(value:String) {
        if (scrollTitle != null && _scrollText != value) {
            final oldX = scrollTitle.x;
            final oldY = scrollTitle.y;
            final idx = members.indexOf(scrollTitle);
            remove(scrollTitle, true);
            scrollTitle.destroy();

            scrollTitle = makeScrollBackdrop(value);
            scrollTitle.setPosition(oldX, oldY);
            insert(idx, scrollTitle);
        }
        return _scrollText = value;
    }
}