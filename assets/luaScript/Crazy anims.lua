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

function goodNoteHit(id, direction, noteType, isSustainNote)
	local rating = getPropertyFromGroup('notes', id, 'rating')

	if swagPlayAnimation then
		if isSustainNote then rating = lastNoteRating end

		if rating == 'marvelous' then
			local layout = layouts[keyCount or 4] or layouts[4]
			local dirName = layout[(direction % #layout) + 1]
			if dirName then
				characterPlayAnim('boyfriend', 'sing' .. dirName .. '-alt', true)
			end
		end

		lastNoteRating = rating
	end
end