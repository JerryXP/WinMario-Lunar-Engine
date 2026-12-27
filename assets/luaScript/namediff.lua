function onCreate()
    makeLuaText('difficult', difficultyName .. "", 0, 10, 30); -- You can edit the created by Prisma Text just dont change anything else
    setTextSize('difficult', 20);
    addLuaText('difficult');
end

function onUpdatePost()
    if difficultyName == 'Easy' then
        setTextColor('difficult', '0x00FF00');
    elseif difficultyName == 'Normal' then
        setTextColor('difficult', '0xFFFF00');
    elseif difficultyName == 'Hard' then
        setTextColor('difficult', '0xFF0000');
    elseif difficultyName == 'Erect' then
        setTextColor('difficult', '0xFF0080');
    elseif difficultyName == 'Nightmare' then
        setTextColor('difficult', '0x8000FF');
    end
end