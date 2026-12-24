--!strict
-- Banii, victoriile si uniformele fiecarui jucator, salvate intre sesiuni.
-- Blocare de sesiune: un singur server scrie datele unui jucator la un moment dat.
-- Daca incarcarea esueaza, jucatorul joaca cu un profil temporar care NU se salveaza niciodata.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Emotes = require(ReplicatedStorage.Shared.Emotes)
local Net = require(ReplicatedStorage.Shared.Net)
local Outfits = require(ReplicatedStorage.Shared.Outfits)
local Signal = require(ReplicatedStorage.Shared.Signal)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Types = require(ReplicatedStorage.Shared.Types)
local Stats = require(script.Parent.Stats)

type Profile = {
	version: number,
	coins: number,
	wins: number,
	owned: { [string]: boolean },
	uniform: string,
	emotes: { [string]: boolean },
	emote: string,
	flags: { [string]: boolean },
	rounds: number, -- cate runde a terminat
	prizeWeek: number, -- ultima saptamana pentru care a primit premiul
}
type Stored = { data: Profile?, lock: { id: string, time: number }? }
type Session = { profile: Profile, persistent: boolean }

local PlayerData = {
	loaded = Signal.new() :: Signal.Signal<Player>, -- doar cand datele adevarate au ajuns
}

local VERSION = 1
local FLAGS = { taughtThief = true, taughtKeeper = true, muted = true }
local COINS = Strings.get(Config.Language, "stat_coins")
local WINS = Strings.get(Config.Language, "stat_wins")
local LOCK_ID = if game.JobId ~= "" then game.JobId else "studio"
local sessions: { [Player]: Session } = {}
local store: DataStore? = nil

local function newProfile(): Profile
	return {
		version = VERSION,
		coins = 0,
		wins = 0,
		owned = { clasic = true },
		uniform = "clasic",
		emotes = { [Emotes.default] = true },
		emote = Emotes.default,
		flags = {},
		rounds = 0,
		prizeWeek = 0,
	}
end

-- Datele vechi sau stricate nu au voie sa crape jocul
local function sanitize(raw: any): Profile
	local profile = newProfile()
	if typeof(raw) ~= "table" then
		return profile
	end
	if typeof(raw.coins) == "number" and raw.coins == raw.coins then
		profile.coins = math.max(0, math.floor(raw.coins))
	end
	if typeof(raw.wins) == "number" and raw.wins == raw.wins then
		profile.wins = math.max(0, math.floor(raw.wins))
	end
	if typeof(raw.owned) == "table" then
		for id in raw.owned do
			if Outfits.uniformById[id] then
				profile.owned[id] = true
			end
		end
	end
	if typeof(raw.uniform) == "string" and profile.owned[raw.uniform] then
		profile.uniform = raw.uniform
	end
	-- cine a jucat inainte sa existe emote-urile nu are campurile astea
	if typeof(raw.emotes) == "table" then
		for id in raw.emotes do
			if Emotes.byId[id] then
				profile.emotes[id] = true
			end
		end
	end
	if typeof(raw.emote) == "string" and profile.emotes[raw.emote] then
		profile.emote = raw.emote
	end
	if typeof(raw.flags) == "table" then
		for name in FLAGS do
			profile.flags[name] = if raw.flags[name] == true then true else nil
		end
	end
	for _, name in { "rounds", "prizeWeek" } do
		local value = raw[name]
		if typeof(value) == "number" and value == value then
			(profile :: any)[name] = math.max(0, math.floor(value))
		end
	end
	return profile
end

local function key(player: Player): string
	return `player_{player.UserId}`
end

local function withRetry(attempts: number, action: () -> ()): boolean
	local pause = 1
	for attempt = 1, attempts do
		local ok, message = pcall(action)
		if ok then
			return true
		end
		warn(`[PlayerData] incercarea {attempt}/{attempts}: {message}`)
		if attempt < attempts then
			task.wait(pause)
			pause *= 2
		end
	end
	return false
end

local function claim(player: Player): Profile?
	local dataStore = store
	if not dataStore then
		return nil
	end
	for _ = 1, 4 do
		local loaded: Profile? = nil
		local ok = withRetry(3, function()
			loaded = nil
			dataStore:UpdateAsync(key(player), function(old: any)
				local stored: Stored = if typeof(old) == "table" then old else {}
				local lock = stored.lock
				if lock and lock.id ~= LOCK_ID and os.time() - lock.time < Config.Data.LockSeconds then
					loaded = nil
					return nil
				end
				loaded = sanitize(stored.data)
				return { data = loaded, lock = { id = LOCK_ID, time = os.time() } }
			end)
		end)
		if not ok then
			return nil
		end
		if loaded then
			return loaded
		end
		if not player.Parent then
			return nil
		end
		task.wait(5) -- serverul vechi inca salveaza
	end
	return nil
end

local function save(player: Player, session: Session, release: boolean)
	local dataStore = store
	if not dataStore or not session.persistent then
		return
	end
	withRetry(3, function()
		dataStore:UpdateAsync(key(player), function(old: any)
			local lock = if typeof(old) == "table" then old.lock else nil
			if lock and lock.id ~= LOCK_ID then
				return nil -- alt server a preluat datele
			end
			return {
				data = session.profile,
				lock = if release then nil else { id = LOCK_ID, time = os.time() },
			}
		end)
	end)
end

local function publish(player: Player, session: Session)
	local profile = session.profile
	local view: Types.ProfileView = {
		coins = profile.coins,
		wins = profile.wins,
		owned = profile.owned,
		uniform = profile.uniform,
		emotes = profile.emotes,
		emote = profile.emote,
		flags = profile.flags,
	}
	Net.toPlayer(player, "Profile", view)
	local stats = player:FindFirstChild("leaderstats")
	if stats then
		local coins, wins = stats:FindFirstChild(COINS), stats:FindFirstChild(WINS)
		if coins and coins:IsA("IntValue") and wins and wins:IsA("IntValue") then
			coins.Value, wins.Value = profile.coins, profile.wins
		end
	end
end

local function join(player: Player)
	if sessions[player] then
		return
	end
	-- profil temporar imediat, ca sa nu astepte nimeni dupa retea
	local session: Session = { profile = newProfile(), persistent = false }
	sessions[player] = session

	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	for _, name in { COINS, WINS } do
		local value = Instance.new("IntValue")
		value.Name = name
		value.Parent = stats
	end
	stats.Parent = player

	local loaded = claim(player)
	if loaded then
		-- ce a castigat cat timp se incarca se aduna
		loaded.coins += session.profile.coins
		loaded.wins += session.profile.wins
		loaded.rounds += session.profile.rounds
		for name, value in session.profile.flags do
			loaded.flags[name] = value
		end
		session.profile = loaded
		session.persistent = true
	end
	if sessions[player] ~= session then
		save(player, session, true) -- a iesit intre timp: eliberam blocarea
		return
	end
	publish(player, session)
	if session.persistent then
		if session.profile.rounds == 0 then
			Stats.step(player, 1)
		end
		PlayerData.loaded.fire(player)
	end
end

local function leave(player: Player)
	local session = sessions[player]
	sessions[player] = nil
	if session then
		save(player, session, true)
	end
end

function PlayerData.publish(player: Player)
	local session = sessions[player]
	if session then
		publish(player, session)
	end
end

function PlayerData.reward(player: Player, coins: number, won: boolean)
	local session = sessions[player]
	if not session then
		return
	end
	session.profile.coins += coins
	session.profile.rounds += 1
	if won then
		session.profile.wins += 1
	end
	if session.persistent and session.profile.rounds == 1 then
		Stats.step(player, 3)
	end
	Stats.earned(player, coins, session.profile.coins, "Round")
	publish(player, session)
end

-- Cate runde a terminat; nil cat timp nu stim (datele nu s-au incarcat)
function PlayerData.rounds(player: Player): number?
	local session = sessions[player]
	return if session and session.persistent then session.profile.rounds else nil
end

function PlayerData.wins(player: Player): number
	local session = sessions[player]
	return if session then session.profile.wins else 0
end

-- Premiul saptamanii se da o singura data, pe orice server ar intra
function PlayerData.claimPrize(player: Player, week: number, coins: number): boolean
	local session = sessions[player]
	if not session or not session.persistent or session.profile.prizeWeek >= week then
		return false
	end
	session.profile.prizeWeek = week
	session.profile.coins += coins
	Stats.earned(player, coins, session.profile.coins, "Weekly prize")
	publish(player, session)
	return true
end

function PlayerData.uniform(player: Player): Outfits.Outfit
	local session = sessions[player]
	local id = if session then session.profile.uniform else "clasic"
	return (Outfits.uniformById[id] or Outfits.uniforms[1]).outfit
end

function PlayerData.emote(player: Player): string
	local session = sessions[player]
	return if session then session.profile.emote else Emotes.default
end

export type Purchase = "bought" | "equipped" | "poor" | "invalid"

-- Pretul vine mereu din lista serverului, niciodata de la client
local function purchase(profile: Profile, owned: { [string]: boolean }, id: string, price: number): Purchase
	if owned[id] then
		return "equipped"
	end
	if profile.coins < price then
		return "poor"
	end
	profile.coins -= price
	owned[id] = true
	return "bought"
end

-- Cumpara daca nu o are, apoi o imbraca
function PlayerData.chooseUniform(player: Player, id: string): Purchase
	local session, uniform = sessions[player], Outfits.uniformById[id]
	if not session or not uniform then
		return "invalid"
	end
	local profile = session.profile
	local outcome = purchase(profile, profile.owned, id, uniform.price)
	if outcome == "bought" then
		Stats.spent(player, uniform.price, profile.coins, "uniform_" .. id)
	end
	if outcome ~= "poor" then
		profile.uniform = id
		publish(player, session)
	end
	return outcome
end

function PlayerData.chooseEmote(player: Player, id: string): Purchase
	local session, emote = sessions[player], Emotes.byId[id]
	if not session or not emote then
		return "invalid"
	end
	local profile = session.profile
	local outcome = purchase(profile, profile.emotes, id, emote.price)
	if outcome == "bought" then
		Stats.spent(player, emote.price, profile.coins, "emote_" .. id)
	end
	if outcome ~= "poor" then
		profile.emote = id
		publish(player, session)
	end
	return outcome
end

function PlayerData.init()
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Config.Data.StoreName)
	end)
	if ok then
		store = result
	else
		warn("[PlayerData] fara salvare (publica jocul si activeaza API Services): " .. tostring(result))
	end

	local function shop(name: "Uniform" | "Emote", choose: (Player, string) -> Purchase, thanks: string)
		Net.on(name, 3, 5, function(player, id)
			if typeof(id) ~= "string" then
				return
			end
			local outcome = choose(player, id)
			if outcome == "bought" then
				Net.toPlayer(player, "Toast", thanks, {}, "good")
			elseif outcome == "poor" then
				Net.toPlayer(player, "Toast", "toast_poor", {}, "bad")
			end
		end)
	end
	shop("Uniform", PlayerData.chooseUniform, "toast_bought")
	shop("Emote", PlayerData.chooseEmote, "toast_bought_emote")
	Net.on("Remember", 2, 5, function(player, name, value)
		local session = sessions[player]
		if session and typeof(name) == "string" and FLAGS[name] and typeof(value) == "boolean" then
			local new = value and not session.profile.flags[name]
			session.profile.flags[name] = if value then true else nil
			if new and name ~= "muted" then
				Stats.event(player, "TutorialDone", name)
			end
		end
	end)
end

function PlayerData.start()
	Players.PlayerAdded:Connect(join)
	Players.PlayerRemoving:Connect(leave)
	for _, player in Players:GetPlayers() do
		task.spawn(join, player)
	end
	game:BindToClose(function()
		if RunService:IsStudio() then
			return
		end
		local waiting = 0
		for player in table.clone(sessions) do
			waiting += 1
			task.spawn(function()
				leave(player)
				waiting -= 1
			end)
		end
		local deadline = os.clock() + 25
		while waiting > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
	while true do
		task.wait(Config.Data.AutosaveSeconds)
		for player, session in table.clone(sessions) do
			if sessions[player] == session then
				task.spawn(save, player, session, false)
				task.wait(0.2)
			end
		end
	end
end

return PlayerData
