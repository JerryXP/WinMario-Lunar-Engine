--This is a port made by BloonyFox
--Original idea by Ethan_DOORSnFNFFan
-- VSLICE/FNF MOBILE EDITION: https://gamebanana.com/mods/701086

function onCountdownTick()
	--Colorize strums
	colorizeStrums()
end

function onEvent(name, val1, val2)
	--Change character fixes
	if name == "Change Character" then
		colorizeStrums()
	end
end

function colorizeStrums()
	local kc = keyCount or 4
	-- Opponent (0 to kc - 1)
	strumColFix(0, kc - 1, getProperty('dad.healthColorArray'))
	
	-- Player 1 (kc to kc * 2 - 1)
	strumColFix(kc, (kc * 2) - 1, getProperty('boyfriend.healthColorArray'))
end

function strumColFix(stFrom, stTo, stCol)
	stCol = getColorFromHex(rgbToHex(stCol))
	for i = stFrom, stTo do
		setPropertyFromGroup('strumLineNotes', i, 'color', stCol)
	end
end

function rgbToHex(array)
	return string.format('%.2x%.2x%.2x', array[1], array[2], array[3])
end