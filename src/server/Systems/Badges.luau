--!strict
-- Insignele Roblox. Le creezi pe create.roblox.com si pui numerele lor in Config.Badges; 0 = nu exista.

local BadgeService = game:GetService("BadgeService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local Badges = {}

local ids = Config.Badges
local given: { [Player]: { [string]: boolean } } = setmetatable({}, { __mode = "k" }) :: any

function Badges.give(player: Player, name: string)
	local id = ids[name] or 0
	local mine: { [string]: boolean } = given[player] or {}
	given[player] = mine
	if id == 0 or mine[name] then
		return
	end
	mine[name] = true
	task.spawn(function()
		local ok, message = pcall(function()
			if not BadgeService:UserHasBadgeAsync(player.UserId, id) then
				BadgeService:AwardBadgeAsync(player.UserId, id)
			end
		end)
		if not ok then
			mine[name] = false -- mai incercam data viitoare
			warn("[Badges] " .. tostring(message))
		end
	end)
end

return Badges
