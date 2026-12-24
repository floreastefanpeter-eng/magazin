--!strict
-- Ce stie clientul despre joc, plus textele in limba din Config.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Products = require(ReplicatedStorage.Shared.Products)
local Signal = require(ReplicatedStorage.Shared.Signal)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Types = require(ReplicatedStorage.Shared.Types)

local language: string = Config.Language

local State = {
	language = language,
	round = nil :: Types.RoundState?,
	role = { role = "lobby", list = {}, basketCount = 0, teammates = {} } :: Types.RoleState,
	profile = {
		coins = 0,
		wins = 0,
		owned = {},
		uniform = "clasic",
		emotes = {},
		emote = "wave",
		flags = {},
	} :: Types.ProfileView,
	roundChanged = Signal.new() :: Signal.Signal<>,
	roleChanged = Signal.new() :: Signal.Signal<>,
	profileChanged = Signal.new() :: Signal.Signal<>,
}

function State.productName(id: string): string
	local product = Products.byId[id]
	if not product then
		return id
	end
	return if language == "ro" then product.ro else product.en
end

-- Argumentele care incep cu "@" sunt produse si se traduc si ele
function State.text(key: string, args: Types.TextArgs?): string
	local resolved: Types.TextArgs = {}
	for name, value in args or {} do
		if
			typeof(value) == "string"
			and string.sub(value, 1, 1) == "@"
			and Products.byId[string.sub(value, 2)]
		then
			resolved[name] = State.productName(string.sub(value, 2))
		elseif
			typeof(value) == "string"
			and Strings.has(string.sub(value, 2))
			and string.sub(value, 1, 1) == "#"
		then
			resolved[name] = Strings.get(language, string.sub(value, 2), args) -- text in text: "Aisle 2"
		else
			resolved[name] = value
		end
	end
	return Strings.get(language, key, resolved)
end

function State.pick(item: { ro: string, en: string }): string
	return if language == "ro" then item.ro else item.en
end

function State.isPlaying(): boolean
	local round = State.round
	return round ~= nil and (round.phase == "prep" or round.phase == "round")
end

function State.init()
	Net.listen("Round", function(round: Types.RoundState)
		State.round = round
		State.roundChanged.fire()
	end)
	Net.listen("Role", function(role: Types.RoleState)
		State.role = role
		State.roleChanged.fire()
	end)
	Net.listen("Profile", function(profile: Types.ProfileView)
		State.profile = profile
		State.profileChanged.fire()
	end)
end

return State
