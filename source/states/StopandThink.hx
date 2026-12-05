package states;

import flixel.FlxState;

class StopandThink extends FlxState {
    override function create() {

        #if (html5 || web)
		MusicBeatState.switchState(new states.errorDesktops.OhNoHTML5());
        #end

        #if (VIDEOS_ALLOWED && !x86_BUILD)
        MusicBeatState.switchState(new IntroVideoState());
        #else
        if (Date.now().getMonth() == 7 && Date.now().getDate() == 28) {
			MusicBeatState.switchState(new birthday.TitleState());
		} else {
			MusicBeatState.switchState(new mikolka.vslice.ui.title.TitleState());
		}
        #end

        super.create();
    }
}