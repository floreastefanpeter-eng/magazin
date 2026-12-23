--!strict
-- Emote-urile de victorie. Fiecare e o functie: la secunda t, in ce unghi sta fiecare incheietura.
-- Sunt inventate de noi si nu cer animatii incarcate pe Roblox.
--
-- Unghiuri in grade { x, y, z }: x pozitiv = membrul merge in fata, z = in lateral
-- (la dreapta pentru +). lift = cat sare, spin = rotire pe loc, flip = rostogolire, shift = pas lateral.

export type Angles = { number }
export type Pose = {
	joints: { [string]: Angles },
	lift: number?,
	spin: number?,
	flip: number?,
	shift: number?,
}
export type Emote = {
	id: string,
	ro: string,
	en: string,
	price: number,
	money: boolean?, -- ploua cu bancnote
	pose: (t: number) -> Pose,
}

local sin, abs, floor, pi = math.sin, math.abs, math.floor, math.pi

-- 0..1 lin, pentru treceri line intre doua pozitii
local function smooth(x: number): number
	local clamped = math.clamp(x, 0, 1)
	return clamped * clamped * (3 - 2 * clamped)
end

local list: { Emote } = {
	{
		id = "wave",
		ro = "Pa-pa!",
		en = "Bye-bye!",
		price = 0,
		pose = function(t)
			local sway = sin(t * 3)
			return {
				joints = {
					RightShoulder = { 0, 0, 150 + sin(t * 9) * 14 },
					RightElbow = { 0, 0, sin(t * 9) * 26 },
					LeftShoulder = { 0, 0, -14 },
					LeftElbow = { 40, 0, 0 },
					Waist = { 0, 0, sway * 5 },
					Neck = { 0, 0, sway * -9 },
				},
			}
		end,
	},
	{
		id = "joy",
		ro = "Săritura de bucurie",
		en = "Jump for joy",
		price = 100,
		pose = function(t)
			local jump = abs(sin(t * 4.5))
			local crouch = (1 - jump) * 34
			return {
				joints = {
					RightShoulder = { 0, 0, 80 + jump * 80 },
					LeftShoulder = { 0, 0, -80 - jump * 80 },
					RightHip = { crouch, 0, jump * 26 },
					LeftHip = { crouch, 0, jump * -26 },
					RightKnee = { -crouch * 2, 0, 0 },
					LeftKnee = { -crouch * 2, 0, 0 },
					RightAnkle = { crouch, 0, 0 },
					LeftAnkle = { crouch, 0, 0 },
					Neck = { jump * 14, 0, 0 },
				},
				lift = jump * 2.2 - (1 - jump) * 0.35,
			}
		end,
	},
	{
		id = "robot",
		ro = "Robotul",
		en = "The Robot",
		price = 200,
		pose = function(t)
			-- miscari sacadate: se tine fix intre doua batai
			local beat = floor(t * 2)
			local snap = smooth((t * 2 - beat) * 5)
			local side = if beat % 2 == 0 then 1 else -1
			local value = side * (snap * 2 - 1)
			return {
				joints = {
					RightShoulder = { 45 + value * 45, 0, 8 },
					RightElbow = { 90, 0, 0 },
					LeftShoulder = { 45 - value * 45, 0, -8 },
					LeftElbow = { 90, 0, 0 },
					Waist = { 0, value * 24, 0 },
					Neck = { 0, value * -40, 0 },
					RightKnee = { -8 - value * 8, 0, 0 },
					LeftKnee = { -8 + value * 8, 0, 0 },
				},
			}
		end,
	},
	{
		id = "disco",
		ro = "Regele disco",
		en = "Disco king",
		price = 300,
		pose = function(t)
			local swing = sin(t * 6)
			local up = smooth(swing * 1.6 + 0.5)
			return {
				joints = {
					-- bratul arata cand spre tavan, cand spre podea
					RightShoulder = { 35 * (1 - up), 0, -28 + up * 178 },
					LeftShoulder = { 28, 0, -38 },
					LeftElbow = { 78, 0, 70 },
					Waist = { 0, swing * -16, swing * 9 },
					Neck = { up * 12, 0, swing * -12 },
					RightHip = { 0, 0, 10 + swing * 7 },
					LeftHip = { 0, 0, -10 + swing * 7 },
					RightKnee = { -14 - swing * 12, 0, 0 },
					LeftKnee = { -14 + swing * 12, 0, 0 },
				},
				shift = swing * 0.28,
			}
		end,
	},
	{
		id = "hora",
		ro = "Hora",
		en = "Hora folk dance",
		price = 400,
		pose = function(t)
			-- pasi in lateral, bratele intinse ca la hora, cate un picior aruncat in fata
			local step = sin(t * 2.2)
			local kick = sin(t * 8.8)
			return {
				joints = {
					RightShoulder = { 0, 0, 92 + kick * 7 },
					LeftShoulder = { 0, 0, -92 - kick * 7 },
					RightElbow = { 0, 0, 42 },
					LeftElbow = { 0, 0, -42 },
					RightHip = { math.max(0, kick) * 58, 0, 0 },
					LeftHip = { math.max(0, -kick) * 58, 0, 0 },
					RightKnee = { math.max(0, kick) * -26, 0, 0 },
					LeftKnee = { math.max(0, -kick) * -26, 0, 0 },
					Neck = { 0, 0, step * 10 },
				},
				lift = abs(kick) * 0.35,
				shift = step * 1.1,
			}
		end,
	},
	{
		id = "chicken",
		ro = "Găina fericită",
		en = "Happy chicken",
		price = 500,
		pose = function(t)
			local flap = sin(t * 13)
			local dip = (sin(t * 3.2) + 1) / 2
			return {
				joints = {
					RightShoulder = { -10, 0, 52 + flap * 26 },
					LeftShoulder = { -10, 0, -52 - flap * 26 },
					RightElbow = { 0, 0, -118 },
					LeftElbow = { 0, 0, 118 },
					Waist = { -18 - dip * 12, sin(t * 3.2) * 14, 0 },
					Neck = { 12 + sin(t * 13) * 16, 0, 0 },
					RightHip = { 34 * dip + 12, 0, 12 },
					LeftHip = { 34 * dip + 12, 0, -12 },
					RightKnee = { -62 * dip - 14, 0, 0 },
					LeftKnee = { -62 * dip - 14, 0, 0 },
					RightAnkle = { 28 * dip, 0, 0 },
					LeftAnkle = { 28 * dip, 0, 0 },
				},
				lift = -0.3 * dip - 0.03,
			}
		end,
	},
	{
		id = "flip",
		ro = "Salt pe spate",
		en = "Backflip",
		price = 750,
		pose = function(t)
			local cycle = t % 2
			local air = math.clamp((cycle - 0.45) / 0.85, 0, 1)
			local flying = air > 0 and air < 1
			local height = if flying then sin(air * pi) else 0
			-- se ghemuieste inainte si dupa salt
			local crouch = if flying then height * 70 else 34 * sin(math.clamp(cycle / 0.45, 0, 1) * pi)
			-- bratele isi iau avant, urca la salt si coboara dupa aterizare
			local arms = if flying
				then 60 + height * 60
				elseif cycle < 1 then 60 * smooth((cycle - 0.25) / 0.2) - 45 * sin(
					math.clamp(cycle / 0.3, 0, 1) * pi
				)
				else 60 * (1 - smooth((cycle - 1.3) / 0.35))
			return {
				joints = {
					RightShoulder = { arms, 0, 14 },
					LeftShoulder = { arms, 0, -14 },
					RightHip = { crouch, 0, 0 },
					LeftHip = { crouch, 0, 0 },
					RightKnee = { -crouch * 1.5, 0, 0 },
					LeftKnee = { -crouch * 1.5, 0, 0 },
					Waist = { crouch * -0.3, 0, 0 },
				},
				lift = height * 4.6 - (if flying then 0 else crouch * 0.011),
				flip = smooth(air) * 360,
			}
		end,
	},
	{
		id = "money",
		ro = "Ploaia de bani",
		en = "Make it rain",
		price = 1200,
		money = true,
		pose = function(t)
			local flick = (sin(t * 11) + 1) / 2
			local groove = sin(t * 5.5)
			return {
				joints = {
					-- mana stanga tine teancul, dreapta arunca bancnotele
					LeftShoulder = { 58, 0, 12 },
					LeftElbow = { 52, 0, 0 },
					RightShoulder = { 62 + flick * 22, 0, -20 },
					RightElbow = { 58 - flick * 44, 0, 0 },
					Waist = { 6, groove * 10, 0 },
					Neck = { 12, groove * -12, groove * 9 },
					RightKnee = { -10 - groove * 10, 0, 0 },
					LeftKnee = { -10 + groove * 10, 0, 0 },
				},
				shift = groove * 0.2,
			}
		end,
	},
}

local byId: { [string]: Emote } = {}
for _, emote in list do
	byId[emote.id] = emote
end

return { list = list, byId = byId, default = "wave" }
