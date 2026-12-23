--!strict
-- Evenimente surpriza: reduceri (inghesuiala la un raft) si pene de curent.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Layout = require(ReplicatedStorage.Shared.Layout)
local Net = require(ReplicatedStorage.Shared.Net)
local Brains = require(script.Parent.Brains)

local StoreEvents = {}

function StoreEvents.sale(layout: Layout.Layout)
	local slot = layout.slots[math.random(#layout.slots)]
	Net.toAll("Toast", "toast_sale", { product = "@" .. slot.productId }, "info")
	Brains.rushTo(slot, Config.Events.SaleCrowdShare, Config.Events.SaleSeconds)
end

function StoreEvents.blackout()
	Net.toAll("Toast", "toast_blackout", {}, "bad")
	Net.toAll("Blackout", Config.Events.BlackoutSeconds)
end

-- Ruleaza cat timp isOpen() e adevarat
function StoreEvents.run(layout: Layout.Layout, isOpen: () -> boolean)
	local gap = Config.Events.FirstDelay
	while true do
		local finish = os.clock() + gap
		while os.clock() < finish do
			task.wait(0.5)
			if not isOpen() then
				return
			end
		end
		if math.random() < 0.65 then
			StoreEvents.sale(layout)
		else
			StoreEvents.blackout()
		end
		gap = Config.Events.MinGap + math.random() * (Config.Events.MaxGap - Config.Events.MinGap)
	end
end

return StoreEvents
