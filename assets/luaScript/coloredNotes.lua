--This is a mod made by BloonyFox
-- Edited for Extra Keys
--Colours
dadCols = {150, 150, 150}
dadColsDark = {50, 50, 50}

bfCols = {150, 150, 150}
bfColsDark = {50, 50, 50}

--Colours Kapi style
dadColsKap = {150, 150, 150}
dadColsDarkKap = {50, 50, 50}

bfColsKap = {150, 150, 150}
bfColsDarkKap = {50, 50, 50}

kapSt = true		--Some notes are darker!
kapStVal = -100

--Notes pos:  0 Left, 1 DOWN, 2 UP, 3 Right (Used when keyCount == 4)
kapStNote1 = 1
kapStNote2 = 3

function onCreatePost()
	if notedColored then
		colorizeNotes()
	end
end

function onCountdownTick()
	if notedColored then
		colorizeNotes()
	end
end

function onEvent(name, val1, val2)
	if name == "Change Character" then
		if notedColored then
			colorizeNotes()
		end
	end
end

function colorizeNotes()
	for i = 1, 3 do
		bfCols[i] = getProperty('boyfriend.healthColorArray')[i]
		dadCols[i] = getProperty('dad.healthColorArray')[i]
		
		bfColsDark[i] = getProperty('boyfriend.healthColorArray')[i]-125
		dadColsDark[i] = getProperty('dad.healthColorArray')[i]-125

		bfColsKap[i] = bfCols[i]+kapStVal
		dadColsKap[i] = dadCols[i]+kapStVal
		
		bfColsDarkKap[i] = bfColsDark[i]+kapStVal
		dadColsDarkKap[i] = dadColsDark[i]+kapStVal
		
		--Clamp values between 0 and 255
		bfCols[i] = math.max(0, math.min(255, bfCols[i]))
		dadCols[i] = math.max(0, math.min(255, dadCols[i]))
		bfColsDark[i] = math.max(0, math.min(255, bfColsDark[i]))
		dadColsDark[i] = math.max(0, math.min(255, dadColsDark[i]))
		bfColsKap[i] = math.max(0, math.min(255, bfColsKap[i]))
		dadColsKap[i] = math.max(0, math.min(255, dadColsKap[i]))
		bfColsDarkKap[i] = math.max(0, math.min(255, bfColsDarkKap[i]))
		dadColsDarkKap[i] = math.max(0, math.min(255, dadColsDarkKap[i]))
	end

	noteColFix(bfCols, bfColsDark, bfColsKap, bfColsDarkKap, true)
	noteColFix(dadCols, dadColsDark, dadColsKap, dadColsDarkKap, false)
end

-- Helper function to check if a note column should use the darker Kapi tint
function isDarkNote(noteData)
	if not kapSt then return false end
	local kc = keyCount or 4
	if kc == 4 then
		return (noteData == kapStNote1 or noteData == kapStNote2)
	else
		return (noteData % 2 == 1)
	end
end

function applyColorsToGroup(groupName, stCol, stColDark, stColKap, stColDarkKap, stHit)
	for i = 0, getProperty(groupName .. '.length') - 1 do
		local tmpNoteData = getPropertyFromGroup(groupName, i, 'noteData')
		if getPropertyFromGroup(groupName, i, 'mustPress') == stHit and getPropertyFromGroup(groupName, i, 'rgbShader.enabled', true) then
			if not isDarkNote(tmpNoteData) then
				setPropertyFromGroup(groupName, i, 'rgbShader.r', stCol)
				setPropertyFromGroup(groupName, i, 'rgbShader.b', stColDark)
				setPropertyFromGroup(groupName, i, 'noteSplashData.r', stCol)
				setPropertyFromGroup(groupName, i, 'noteSplashData.b', stColDark)
			else
				setPropertyFromGroup(groupName, i, 'rgbShader.r', stColKap)
				setPropertyFromGroup(groupName, i, 'rgbShader.b', stColDarkKap)
				setPropertyFromGroup(groupName, i, 'noteSplashData.r', stColKap)
				setPropertyFromGroup(groupName, i, 'noteSplashData.b', stColDarkKap)
			end
		end
	end
end

function noteColFix(stCol, stColDark, stColKap, stColDarkKap, stHit)
	stCol = getColorFromHex(rgbToHex(stCol))
	stColDark = getColorFromHex(rgbToHex(stColDark))
	stColKap = getColorFromHex(rgbToHex(stColKap))
	stColDarkKap = getColorFromHex(rgbToHex(stColDarkKap))

	applyColorsToGroup('unspawnNotes', stCol, stColDark, stColKap, stColDarkKap, stHit)
	applyColorsToGroup('notes', stCol, stColDark, stColKap, stColDarkKap, stHit)
end

function rgbToHex(array)
	return string.format('%.2x%.2x%.2x', array[1], array[2], array[3])
end