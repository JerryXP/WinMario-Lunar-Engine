package converters.substates.stepmania;

import haxe.ds.StringMap;
import converters.substates.stepmania.SMUtils.SwagSection;


// Ye olde format:
// typedef FNFJson = {
//     song: String,
//     sectionLengths: Array<Dynamic>,
//     sections: Int,
//     notes: Array<SwagSection>,
//     events: Array<Dynamic>,
//     bpm: Float,
//     needsVoices: Bool,
//     speed: Float,
//     player1: String,
//     player2: String,
//     gfVersion: String,
//     stage: String,
//     validScore: Bool
// };

typedef FNFJson = {
	var song:String;
	var notes:Array<SwagSection>;
	var events:Array<Dynamic>;
	var bpm:Float;
	var needsVoices:Bool;
	var speed:Float;

	var player1:String;
	var player2:String;
	var gfVersion:String;
	var stage:String;

	var validScore:Bool;
}

typedef SongConfig = {
    ?song:String,
    ?speed:Float,
    ?player1:String,
    ?player2:String,
    ?gfVersion:String
};

class SMFile
{
    public var extraHeaderTags:StringMap<String>;
    public var bpms:Array<Array<Float>>;
    public var charts:Array<SMChart>;
    public var title:String;
    public var chartOffset:Float = 0;

    // Stores per-chart overrides for .ssc split-timing
    var chartOverrides:Array<{ ?bpms:Array<Array<Float>>, ?offset:Float }>;

    public function new(filecontent:String)
    {
        bpms = [];
        charts = [];
        chartOverrides = [];
        extraHeaderTags = new StringMap();
        _parseChart(filecontent);
    }

    function _parseChart(chartstr:String)
    {
        var currHeaderEntry = '';
        var parsingTag = false;

        var isSSC = false;
        var sscChartTags:StringMap<String> = null;

        inline function finalizeSSCChart()
        {
            if (sscChartTags != null && sscChartTags.exists('NOTES'))
            {
                var stepsType = getOrDefault(sscChartTags.get('STEPSTYPE'), 'dance-single');
                var desc = getOrDefault(sscChartTags.get('DESCRIPTION'), '');
                var diff = getOrDefault(sscChartTags.get('DIFFICULTY'), 'Medium');
                var meter = getOrDefault(sscChartTags.get('METER'), '1');
                var radar = getOrDefault(sscChartTags.get('RADARVALUES'), '0,0,0,0,0');
                var notes = sscChartTags.get('NOTES');

                // Reconstruct the .sm #NOTES format so SMChart works without changes
                var combinedNotes = '$stepsType:$desc:$diff:$meter:$radar:$notes';
                charts.push(new SMChart(combinedNotes));

                var overrideBpms = sscChartTags.exists('BPMS') ? SMUtils.parseBPMStr(sscChartTags.get('BPMS')) : null;
                var overrideOffset:Null<Float> = sscChartTags.exists('OFFSET') ? Std.parseFloat(sscChartTags.get('OFFSET')) : null;
                chartOverrides.push({ bpms: overrideBpms, offset: overrideOffset });
            }
        }

        for (i in 0...chartstr.length)
        {
            var ch = chartstr.charAt(i);
            switch (ch)
            {
                case SMUtils.TAG_START:
                    parsingTag = true;
                case SMUtils.TAG_END:
                    parsingTag = false;
                    var parsedentry = SMUtils.parseEntry(currHeaderEntry);
                    if (!parsedentry.shouldParse)
                    {
                        currHeaderEntry = '';
                        continue;
                    }

                    if (parsedentry.tag == 'NOTEDATA')
                    {
                        if (isSSC) finalizeSSCChart();
                        isSSC = true;
                        sscChartTags = new StringMap();
                    }
                    else if (isSSC)
                    {
                        sscChartTags.set(parsedentry.tag, parsedentry.value);
                    }
                    else
                    {
                        switch (parsedentry.tag)
                        {
                            case 'BPMS':
                                bpms = SMUtils.parseBPMStr(parsedentry.value);
                            case 'NOTES':
                                charts.push(new SMChart(parsedentry.value));
                                chartOverrides.push({ bpms: null, offset: null });
                            case 'OFFSET':
                                chartOffset = Std.parseFloat(parsedentry.value);
                            case 'TITLE':
                                title = parsedentry.value;
                            default:
                                extraHeaderTags.set(parsedentry.tag, parsedentry.value);
                        }
                    }
                    currHeaderEntry = '';
                default:
                    if (parsingTag)
                        currHeaderEntry += ch;
            }
        }

        if (isSSC) finalizeSSCChart();
    }

    public static inline function getOrDefault<T>(val:Null<T>, defaultVal:T)
    {
        return val == null ? defaultVal : val;
    }

    public function makeFNFChart(chartIndex = 0, song_config:SongConfig = null, flipchart = false)
    {
        if (song_config == null)
            song_config = {};

        var overrideData = (chartIndex < chartOverrides.length) ? chartOverrides[chartIndex] : null;
        var activeBpms = (overrideData != null && overrideData.bpms != null && overrideData.bpms.length > 0) ? overrideData.bpms : bpms;
        var activeOffset = (overrideData != null && overrideData.offset != null) ? overrideData.offset : chartOffset;

        var songTitle = (title != null && title != '') ? title : extraHeaderTags.get('TITLE');

        var fnfjson:FNFJson = {
            song: getOrDefault(song_config.song, songTitle),
            notes: [],
            events: [],
            bpm: activeBpms[0][1],
            needsVoices: false,
            speed: getOrDefault(song_config.speed, 1.0),
            player1: getOrDefault(song_config.player1, 'bf'),
            player2: getOrDefault(song_config.player2, 'dad'),
            gfVersion: getOrDefault(song_config.gfVersion, 'gf'),
            stage: '',
            validScore: true
        };

        var fnfchart = charts[chartIndex].toFNF(activeBpms, activeOffset, flipchart);
        fnfjson.notes = fnfjson.notes.concat(fnfchart);
        return { song: fnfjson };
    }
}
