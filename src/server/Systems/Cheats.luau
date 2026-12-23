--!strict
-- Scurtaturi de test. Merg DOAR in Studio, nu si in jocul publicat.
-- F6 sare peste faza curenta, F7 schimba rolul la urmatoarea runda solo,
-- F8 porneste o reducere, F9 e consola Roblox, F10 pana de curent.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Net = require(ReplicatedStorage.Shared.Net)
local Round = require(script.Parent.Round)
local Store = require(script.Parent.Store)
local StoreEvents = require(script.Parent.StoreEvents)

local Cheats = {}

function Cheats.init()
	if not RunService:IsStudio() then
		return
	end
	Net.on("Cheat", 3, 5, function(_, command)
		local layout = Store.layout()
		if command == "skip" then
			Round.forceSkip()
		elseif command == "role" then
			Round.swapSoloRole()
		elseif command == "sale" and layout and Round.isOpen() then
			StoreEvents.sale(layout)
		elseif command == "blackout" then
			StoreEvents.blackout()
		end
	end)
end

return Cheats
