--!strict
-- Singurul loc prin care trec mesajele client <-> server.
-- Mesaj nou = un nume in lista asta. Clientul doar CERE; serverul verifica si decide.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local RateLimiter = require("./RateLimiter")

export type ToClient =
	"Round"
	| "Role"
	| "Toast"
	| "Results"
	| "Profile"
	| "Taser"
	| "Fx"
	| "Blackout"
	| "Ranking"
export type ToServer =
	"Ready"
	| "Vote"
	| "Stash"
	| "Sprint"
	| "Swing"
	| "Uniform"
	| "Emote"
	| "AskRanking"
	| "Remember"
	| "Cheat"

local NAMES = {
	"Round",
	"Role",
	"Toast",
	"Results",
	"Profile",
	"Taser",
	"Fx",
	"Blackout",
	"Ranking",
	"Ready",
	"Vote",
	"Stash",
	"Sprint",
	"Swing",
	"Uniform",
	"Emote",
	"AskRanking",
	"Remember",
	"Cheat",
}
local FOLDER = "Remotes"

local Net = {}
local buckets: { [Player]: { [string]: RateLimiter.Bucket } } = {}

function Net.setup()
	assert(RunService:IsServer(), "doar serverul creeaza mesajele")
	local folder = Instance.new("Folder")
	folder.Name = FOLDER
	for _, name in NAMES do
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
	end
	folder.Parent = ReplicatedStorage
	Players.PlayerRemoving:Connect(function(player)
		buckets[player] = nil
	end)
end

local function remote(name: string): RemoteEvent
	local folder = ReplicatedStorage:WaitForChild(FOLDER)
	return folder:WaitForChild(name) :: RemoteEvent
end

-- Server
function Net.toPlayer(player: Player, name: ToClient, ...: any)
	remote(name):FireClient(player, ...)
end

function Net.toAll(name: ToClient, ...: any)
	remote(name):FireAllClients(...)
end

function Net.on(name: ToServer, perSecond: number, burst: number, handler: (Player, ...unknown) -> ())
	remote(name).OnServerEvent:Connect(function(player: Player, ...: unknown)
		local mine = buckets[player]
		if not mine then
			if not player.Parent then
				return
			end
			mine = {}
			buckets[player] = mine
		end
		local now = os.clock()
		local bucket = mine[name]
		if not bucket then
			bucket = RateLimiter.new(now, burst)
			mine[name] = bucket
		end
		if RateLimiter.allow(bucket, now, perSecond, burst) then
			handler(player, ...)
		end
	end)
end

-- Client
function Net.request(name: ToServer, ...: any)
	remote(name):FireServer(...)
end

function Net.listen(name: ToClient, handler: (...any) -> ())
	remote(name).OnClientEvent:Connect(handler)
end

return Net
