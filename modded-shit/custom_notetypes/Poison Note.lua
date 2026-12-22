local healthDrain = 0

function onCreate()
	for i = 0, getProperty('unspawnNotes.length') - 1 do
		if getPropertyFromGroup('unspawnNotes', i, 'noteType') == 'Poison Note' then
			setPropertyFromGroup('unspawnNotes', i, 'rgbShader.r', getColorFromHex('101010'))
			setPropertyFromGroup('unspawnNotes', i, 'rgbShader.g', getColorFromHex('008000'))
			setPropertyFromGroup('unspawnNotes', i, 'rgbShader.b', getColorFromHex('004000'))

			if getPropertyFromGroup('unspawnNotes', i, 'playable') then
				setPropertyFromGroup('unspawnNotes', i, 'ignoreNote', true)
			end
		end
	end
end

function goodNoteHit(id, noteData, noteType, isSustainNote)
	if not getProperty('playAsOpponent') and noteType == 'Poison Note' then
		healthDrain = healthDrain + 0.6
	end
end

function opponentNoteHit(id, noteData, noteType, isSustainNote)
	if getProperty('playAsOpponent') and noteType == 'Poison Note' then
		healthDrain = healthDrain + 0.6
	end
end

function onUpdate(elapsed)
	if healthDrain > 0 then
		healthDrain = healthDrain - 0.2 * elapsed
		setProperty('health', getProperty('health') - 0.2 * elapsed)
		if healthDrain < 0 then
			healthDrain = 0
		end
	end
end