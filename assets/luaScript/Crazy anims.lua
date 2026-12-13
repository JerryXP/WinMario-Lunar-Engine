local lastNoteRating = "unknown"

local layouts = {
	[1] = {'UP'},
	[2] = {'LEFT', 'RIGHT'},
	[3] = {'LEFT', 'UP', 'RIGHT'},
	[4] = {'LEFT', 'DOWN', 'UP', 'RIGHT'},
	[5] = {'LEFT', 'DOWN', 'UP', 'UP', 'RIGHT'},
	[6] = {'LEFT', 'UP', 'RIGHT', 'LEFT', 'DOWN', 'RIGHT'},
	[7] = {'LEFT', 'UP', 'RIGHT', 'UP', 'LEFT', 'DOWN', 'RIGHT'},
	[8] = {'LEFT', 'DOWN', 'UP', 'RIGHT', 'LEFT', 'DOWN', 'UP', 'RIGHT'},
	[9] = {'LEFT', 'DOWN', 'UP', 'RIGHT', 'UP', 'LEFT', 'DOWN', 'UP', 'RIGHT'}
}

local function handleSwagAnim(id, direction, noteType, isSustainNote, defaultChar)
	if not swagPlayAnimation then return end
	if getPropertyFromGroup('notes', id, 'noAnimation') then return end

	local rating = getPropertyFromGroup('notes', id, 'rating')
	if isSustainNote then rating = lastNoteRating end

	if rating == 'marvelous' then
		local layout = layouts[keyCount or 4] or layouts[4]
		local dirName = layout[(direction % #layout) + 1]
		if dirName then
			local isGf = getPropertyFromGroup('notes', id, 'gfNote') or noteType == 'GF Sing'
			local targetChar = isGf and 'gf' or defaultChar
			playAnim(targetChar, 'sing' .. dirName .. '-alt', true)
		end
	end

	lastNoteRating = rating
end

function goodNoteHit(id, direction, noteType, isSustainNote)
	if not playAsOpponent then
		handleSwagAnim(id, direction, noteType, isSustainNote, 'boyfriend')
	end
end

function opponentNoteHit(id, direction, noteType, isSustainNote)
	if playAsOpponent then
		handleSwagAnim(id, direction, noteType, isSustainNote, 'dad')
	end
end