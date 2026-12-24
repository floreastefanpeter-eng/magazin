--!strict
-- Muzica si sunetele care insotesc jocul. Pana de curent opreste si muzica din magazin.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Net = require(ReplicatedStorage.Shared.Net)
local Sounds = require(ReplicatedStorage.Shared.Sounds)
local Types = require(ReplicatedStorage.Shared.Types)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local Audio = {}

local MUSIC_VOLUME = 0.28
local HURRY = 30 -- ultimele secunde: muzica merge mai repede
local music: { [string]: Sound } = {}
local dark = false

function Audio.play(name: string, volume: number)
	local file = Sounds.file(name)
	if file ~= "" then
		Ui.sound(file, volume)
		return
	end
	for _, note in Sounds.JINGLES[name] or {} do
		task.delay(note.at, function()
			Ui.sound(Sounds.PING, volume * 0.7, 2 ^ (note.pitch / 12))
		end)
	end
end

-- Fara fisierele noastre nu exista muzica, deci nici buton pentru ea
function Audio.hasMusic(): boolean
	return next(music) ~= nil
end

function Audio.isMuted(): boolean
	return State.profile.flags.muted == true
end

function Audio.toggleMusic()
	State.profile.flags.muted = not Audio.isMuted()
	State.profileChanged.fire()
	Net.request("Remember", "muted", Audio.isMuted())
end

local function refreshMusic()
	local round = State.round
	local wanted = if State.isPlaying() then "music_store" else "music_lobby"
	local left = if round then round.endsAt - workspace:GetServerTimeNow() else math.huge
	for name, sound in music do
		local on = name == wanted and not Audio.isMuted() and not (dark and State.isPlaying())
		if on and not sound.IsPlaying then
			sound:Play()
		end
		sound.PlaybackSpeed = if round and round.phase == "round" and left < HURRY then 1.12 else 1
		Ui.tween(sound, TweenInfo.new(if on then 1.2 else 0.5), { Volume = if on then MUSIC_VOLUME else 0 })
	end
end

function Audio.init()
	for _, name in { "music_lobby", "music_store" } do
		local file = Sounds.file(name)
		if file ~= "" then
			music[name] = Ui.make("Sound", {
				Name = name,
				SoundId = file,
				Looped = true,
				Volume = 0,
				Parent = SoundService,
			})
		end
	end

	local phase: string, role: string, basket: number, coins: number? = "", "lobby", 0, nil
	State.roundChanged.connect(function()
		local round = State.round
		if round and round.phase ~= phase then
			phase = round.phase
			if phase == "prep" or phase == "round" then
				Audio.play("door", 0.5)
			end
		end
	end)
	State.roleChanged.connect(function()
		local now = State.role
		if now.role == "escaped" and role ~= "escaped" then
			Audio.play("win", 0.5)
		elseif now.role == "decoy" and role == "thief" then
			Audio.play("lose", 0.5)
		elseif now.role == "thief" and role == "thief" and now.basketCount > basket then
			Audio.play("hide", 0.4)
		end
		role, basket = now.role, now.basketCount
	end)
	State.profileChanged.connect(function()
		local now = State.profile.coins
		if coins and now > coins then
			Audio.play("coin", 0.45)
		end
		coins = now
	end)
	Net.listen("Results", function(results: Types.Results)
		local mine: Types.Side = if State.role.role == "shopkeeper" then "shopkeeper" else "thieves"
		if State.role.role ~= "lobby" then
			Audio.play(if results.winner == mine then "win" else "lose", 0.55)
		end
	end)
	Net.listen("Blackout", function(seconds: number)
		dark = true
		task.wait(seconds)
		dark = false
	end)
end

function Audio.start()
	task.spawn(function()
		while Audio.hasMusic() do
			refreshMusic()
			task.wait(0.5)
		end
	end)
	-- casele de marcat piuie din cand in cand, ca intr-un magazin adevarat
	while true do
		task.wait(3 + math.random() * 5)
		local round = State.round
		local registers = CollectionService:GetTagged("Register")
		local register = registers[math.random(math.max(1, #registers))]
		local camera = workspace.CurrentCamera
		if
			register
			and register:IsA("BasePart")
			and camera
			and round
			and round.phase == "round"
			and not dark
		then
			local away = (register.Position - camera.CFrame.Position).Magnitude
			local volume = 0.22 * math.clamp(1 - away / 70, 0, 1)
			if volume > 0.02 then
				Audio.play("beep", volume)
			end
		end
	end
end

return Audio
