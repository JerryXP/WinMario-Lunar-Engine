--[[
    Version: 1.0.2 (Optimized & Crash-Free)
    Author: Ralsi (https://gamebanana.com)
    GB Page: https://gamebanana.com
    Crediting: Credits required. Do not remove or edit all this info unless credited.
]]--

local enabled = false
local force = 0
local mul = 1

function onCreatePost()
    makeLuaSprite("waveShader")
    
    runHaxeCode([[
        game.initLuaShader("wave-distortion");
        var shader0 = game.createRuntimeShader("wave-distortion");
        
        FlxG.cameras.remove(game.camHUD, false);
        FlxG.cameras.remove(game.camOther, false);
        
        var camTails = new FlxCamera();
        camTails.bgColor = 0x00;
        
        FlxG.cameras.add(camTails, false);
        FlxG.cameras.add(game.camHUD, false);
        FlxG.cameras.add(game.camOther, false);
        
        game.variables.set("camTails", camTails);
        
        var cams = game.variables.get("customCameras");
        if (cams == null) cams = [];
        cams.push(camTails);
        game.variables.set("customCameras", cams);
        
        camTails.filters = [new ShaderFilter(shader0)];
        game.getLuaObject("waveShader").shader = shader0;
        
        // Cache the camera array so we don't allocate memory on every sustain note
        game.variables.set("camTailsArray", [camTails]);

        var resetCamCache = function(?spr) {
            if (spr == null || spr.filters == null) return;
            spr.__cacheBitmap = null;
            spr.__cacheBitmapData = null;
        };
        
        var fixShaderCoordFix = function(?_) {
            if (game == null || camTails == null) return;
            if (game.camGame != null) resetCamCache(game.camGame.flashSprite);
            resetCamCache(camTails.flashSprite);
            if (game.camHUD != null) resetCamCache(game.camHUD.flashSprite);
            if (game.camOther != null) resetCamCache(game.camOther.flashSprite);
        };
        
        game.variables.set("fixShaderCoordFix", fixShaderCoordFix);
        FlxG.signals.gameResized.add(fixShaderCoordFix);
        fixShaderCoordFix();
    ]])
    
    setShaderBool('waveShader', 'downscroll', downscroll)
    setShaderFloat('waveShader', 'yCorrection', downscroll and -.15 or .15)
    enabled = true
end

function onSpawnNote(i, d, t, s)
    if not s then return end
    runHaxeCode('game.notes.members[' .. i .. '].cameras = game.variables.get("camTailsArray");')
end

function onUpdatePost(elapsed)
    -- Only update shader force when active or still decaying
    if enabled or math.abs(force) >= 0.0001 then
        force = force - force * math.min(crochet * elapsed * 0.02, 1)
        setShaderFloat('waveShader', 'force', force)
    end

    -- Sync camTails using native Psych Lua properties (0 Haxe parsing overhead)
    setProperty('camTails.zoom', getProperty('camHUD.zoom'))
    setProperty('camTails.angle', getProperty('camHUD.angle'))
    setProperty('camTails.alpha', getProperty('camHUD.alpha'))
    setProperty('camTails.visible', getProperty('camHUD.visible'))
    setProperty('camTails.x', getProperty('camHUD.x'))
    setProperty('camTails.y', getProperty('camHUD.y'))
end

function onBeatHit()
    if not enabled then return end
    if curBeat % 2 == 0 then mul = -mul end
    force = force + 0.04 * mul
end

function onEvent(eventName, value1, value2)
    if eventName == 'Wavy Sustains Bump' then
        value1 = tonumber(value1) or 4
        if value2 == 'set' then
            force = value1 * 0.01 * mul
        else
            force = force + value1 * 0.01 * mul
        end
    elseif eventName == 'Wavy Sustains Toggle' then
        enabled = not enabled
    end
end

function onDestroy()
    runHaxeCode([[
        var resizeFn = game.variables.get("fixShaderCoordFix");
        if (resizeFn != null) FlxG.signals.gameResized.remove(resizeFn);
        
        var camTails = game.variables.get("camTails");
        if (camTails != null && FlxG.cameras.list.contains(camTails)) {
            FlxG.cameras.remove(camTails, true);
        }
        
        game.variables.remove("fixShaderCoordFix");
        game.variables.remove("camTailsArray");
        game.variables.remove("camTails");
    ]])
end