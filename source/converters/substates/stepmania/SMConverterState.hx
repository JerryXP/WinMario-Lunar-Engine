package converters.substates.stepmania;

import converters.substates.stepmania.SMFile.SongConfig;
import haxe.Json;
import openfl.events.Event;
import openfl.net.FileFilter;
import openfl.net.FileReference;
#if sys
import sys.io.File;
import sys.FileSystem;
#end

using StringTools;

class SMConverterState extends MusicBeatState
{
    var statusText:FlxText;
    var fileRef:FileReference;
    var flipChart:Bool = false;

    public function new()
    {
        super();
    }

    override function create()
    {
        super.create();

        FlxG.mouse.visible = true;

        var bg = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.fromRGB(25, 25, 35));
        add(bg);

        /*var titleText = new FlxText(0, 80, FlxG.width, "StepMania (.sm / .ssc) to FNF (.json) Converter");
        titleText.setFormat(Paths.font("vcr.ttf"), 36, FlxColor.WHITE, CENTER);
        add(titleText);*/

        statusText = new FlxText(0, 0, FlxG.width - 100,
            "Press [ENTER] to select a .sm or .ssc file\n" +
            "Press [TAB] to toggle Flip Chart (Currently: OFF)\n" +
            "Press [ESCAPE / BACK] to return");
        statusText.setFormat(Paths.font("vcr.ttf"), 24, FlxColor.CYAN, CENTER);
        statusText.screenCenter();
        add(statusText);
    }

    override function update(elapsed:Float)
    {
        super.update(elapsed);

        if (FlxG.keys.justPressed.TAB)
        {
            flipChart = !flipChart;
            updateStatus("Ready.\nFlip Chart: " + (flipChart ? "ON" : "OFF"));
        }

        if (controls.ACCEPT)
        {
            browseSMFile();
        }

        if (controls.BACK)
        {
            MusicBeatState.switchState(new converters.substates.NonFunkinConvertState());
        }
    }

    function updateStatus(msg:String)
    {
        statusText.text = msg + "\n\n[ENTER] Select .sm / .ssc File  |  [TAB] Toggle Flip  |  [ESC] Back";
        statusText.screenCenter();
    }

    function browseSMFile()
    {
        fileRef = new FileReference();
        fileRef.addEventListener(Event.SELECT, onSMSelected);
        fileRef.browse([new FileFilter("StepMania Simfile (*.sm, *.ssc)", "*.sm;*.ssc")]);
    }

    function onSMSelected(e:Event)
    {
        fileRef.removeEventListener(Event.SELECT, onSMSelected);
        fileRef.addEventListener(Event.COMPLETE, onSMLoaded);
        fileRef.load();
        updateStatus("Loading " + fileRef.name + "...");
    }

    function onSMLoaded(e:Event)
    {
        fileRef.removeEventListener(Event.COMPLETE, onSMLoaded);
        try
        {
            var rawSM:String = fileRef.data.toString();
            var smFile:SMFile = parseString(rawSM);
            var jsonOut:String = toFNFJson(smFile, 0, null, flipChart, true);

            var baseName:String = (smFile.title != null && smFile.title != '') ? smFile.title : 'SMSong';
            var outFileName:String = baseName.toLowerCase().replace(' ', '-') + '.json';

            var saveRef = new FileReference();
            saveRef.save(jsonOut, outFileName);
            updateStatus("Converted '" + baseName + "'! Choose where to save " + outFileName + ".");
        }
        catch (err:Dynamic)
        {
            updateStatus("Error converting file:\n" + Std.string(err));
        }
    }

    // --- Keep your existing static helper functions below ---

    public static function parseString(smString:String):SMFile
    {
        return new SMFile(smString.replace('\r\n', '\n'));
    }

    public static function toFNFJson(
        smFile:SMFile,
        chartIndex:Int = 0,
        ?config:SongConfig,
        flipChart:Bool = false,
        prettyPrint:Bool = true
    ):String
    {
        var cfg:SongConfig = {
            song: (config != null && config.song != null && config.song != '') ? config.song : (smFile.title != '' ? smFile.title : 'SMSong'),
            speed: (config != null && config.speed != null) ? config.speed : 1.0,
            player1: (config != null && config.player1 != null && config.player1 != '') ? config.player1 : 'bf',
            player2: (config != null && config.player2 != null && config.player2 != '') ? config.player2 : 'dad',
            gfVersion: (config != null && config.gfVersion != null && config.gfVersion != '') ? config.gfVersion : 'gf'
        };

        var fnfChart = smFile.makeFNFChart(chartIndex, cfg, flipChart);
        return prettyPrint ? Json.stringify(fnfChart, null, '\t') : Json.stringify(fnfChart);
    }

    #if sys
    public static function loadFile(smPath:String):SMFile
    {
        if (!FileSystem.exists(smPath))
            throw 'SM file not found: $smPath';

        return parseString(File.getContent(smPath));
    }

    public static function convertFileToDisk(
        smPath:String,
        ?outputPath:String,
        chartIndex:Int = 0,
        ?config:SongConfig,
        flipChart:Bool = false
    ):String
    {
        var smFile = loadFile(smPath);
        var json = toFNFJson(smFile, chartIndex, config, flipChart);

        var finalOut = outputPath;
        if (finalOut == null || finalOut == '')
        {
            var baseName = (config != null && config.song != null && config.song != '') ? config.song : smFile.title;
            if (baseName == null || baseName == '') baseName = 'SMSong';
            finalOut = '${baseName.toLowerCase().replace(' ', '-')}.json';
        }

        File.saveContent(finalOut, json);
        return finalOut;
    }
    #end
}
