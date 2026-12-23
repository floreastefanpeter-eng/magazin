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
local Strings = require(ReplicatedStorage.Shared.Strings)
local Types = require(ReplicatedStorage.Shared.Types)

type Profile = {
	version: number,
	coins: number,
	wins: number,
	owned: { [string]: boolean },
	uniform: string,
	emotes: { [string]: boolean },
	emote: string,
}
type Stored = { data: Profile?, lock: { id: string, time: number }? }
type Session = { profile: Profile, persistent: boolean }

local PlayerData = {}

local VERSION = 1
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
		session.profile = loaded
		session.persistent = true
	end
	if sessions[player] ~= session then
		save(player, session, true) -- a iesit intre timp: eliberam blocarea
		return
	end
	publish(player, session)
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
	if won then
		session.profile.wins += 1
	end
	publish(player, session)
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
