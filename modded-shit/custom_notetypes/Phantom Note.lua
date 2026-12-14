function onCreate()
	for i = 0, getProperty('unspawnNotes.length') - 1 do
		if getPropertyFromGroup('unspawnNotes', i, 'noteType') == 'Phantom Note' then
			setPropertyFromGroup('unspawnNotes', i, 'texture', 'noteassetshit/PHANOTE_assets')

			if getPropertyFromGroup('unspawnNotes', i, 'playable') then
				setPropertyFromGroup('unspawnNotes', i, 'ignoreNote', true)
				setPropertyFromGroup('unspawnNotes', i, 'hitCausesMiss', true)
				setPropertyFromGroup('unspawnNotes', i, 'lowPriority', true)
			end
		end
	end
end