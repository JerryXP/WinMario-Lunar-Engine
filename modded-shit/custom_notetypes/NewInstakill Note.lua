function onCreate()
	for i = 0, getProperty('unspawnNotes.length') - 1 do
		if getPropertyFromGroup('unspawnNotes', i, 'noteType') == 'NewInstakill Note' then
			setPropertyFromGroup('unspawnNotes', i, 'noteSplashData.texture', 'noteSplashes/noteSplashes-electric')
			setPropertyFromGroup('unspawnNotes', i, 'texture', 'noteassetshit/KILLNOTE_assets')
			setPropertyFromGroup('unspawnNotes', i, 'hitHealth', -500)
			setPropertyFromGroup('unspawnNotes', i, 'missHealth', 500)
			setPropertyFromGroup('unspawnNotes', i, 'hitCausesMiss', true)

			if getPropertyFromGroup('unspawnNotes', i, 'playable') then
				setPropertyFromGroup('unspawnNotes', i, 'ignoreNote', true)
				setPropertyFromGroup('unspawnNotes', i, 'rgbShader.enabled', false)
			end
		end
	end
end

function goodNoteHit(id, noteData, noteType, isSustainNote)
	if noteType == 'NewInstakill Note' then
	end
end

function noteMiss(id, noteData, noteType, isSustainNote)
	if noteType == 'NewInstakill Note' then
	end
end