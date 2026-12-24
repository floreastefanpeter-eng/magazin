--!strict
-- Toate sunetele. Fara nimic incarcat, jocul foloseste sunetele incluse in Roblox (fara muzica).
-- Ca sa auzi sunetele noastre: incarci fisierele din audio/ pe create.roblox.com
-- (Creations > Development Items > Audio) si scrii aici numarul fiecaruia. 0 = neincarcat.

local UPLOADED: { [string]: number } = {
	music_lobby = 0,
	music_store = 0,
	win = 0,
	lose = 0,
	coin = 0,
	door = 0,
	beep = 0,
	hide = 0,
	taser = 0,
	broom = 0,
}

export type Note = { at: number, pitch: number } -- secunde, semitonuri

local function pick(name: string, builtIn: string): string
	local id = UPLOADED[name] or 0
	return if id > 0 then `rbxassetid://{id}` else builtIn
end

local PING = "rbxasset://sounds/electronicpingshort.wav"

-- Cat timp sunetul nu e incarcat, il cantam din clopotelul inclus in Roblox
local JINGLES: { [string]: { Note } } = {
	win = {
		{ at = 0, pitch = 0 },
		{ at = 0.12, pitch = 4 },
		{ at = 0.24, pitch = 7 },
		{ at = 0.42, pitch = 12 },
	},
	lose = { { at = 0, pitch = 3 }, { at = 0.2, pitch = 0 }, { at = 0.44, pitch = -5 } },
	coin = { { at = 0, pitch = 12 }, { at = 0.07, pitch = 17 } },
	door = { { at = 0, pitch = 7 }, { at = 0.32, pitch = 3 } },
	beep = { { at = 0, pitch = 14 } },
	hide = { { at = 0, pitch = 5 }, { at = 0.08, pitch = 10 } },
}

return {
	step = "rbxasset://sounds/action_footsteps_plastic.mp3",
	hit = "rbxasset://sounds/snap.mp3",
	click = "rbxasset://sounds/clickfast.wav",
	alert = "rbxasset://sounds/bass.wav",
	taser = pick("taser", PING),
	broom = pick("broom", "rbxasset://sounds/swordslash.wav"),
	PING = PING,
	JINGLES = JINGLES,
	-- "" = nu avem fisierul
	file = function(name: string): string
		return pick(name, "")
	end,
}
