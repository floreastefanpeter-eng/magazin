--!strict
-- Apasarea pe E la rafturi si la case.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Layout = require(ReplicatedStorage.Shared.Layout)
local Net = require(ReplicatedStorage.Shared.Net)
local Cabins = require(script.Parent.Cabins)
local Shoppers = require(script.Parent.Shoppers)
local Store = require(script.Parent.Store)

local Interactions = {}

local function onEach(tag: string, action: (ProximityPrompt) -> ())
	local function add(item: Instance)
		if item:IsA("ProximityPrompt") then
			action(item)
		end
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(add)
	for _, item in CollectionService:GetTagged(tag) do
		add(item)
	end
end

function Interactions.init()
	onEach("SlotPrompt", function(prompt)
		prompt.Triggered:Connect(function(player)
			local shopper, layout = Shoppers.ofPlayer(player), Store.layout()
			local id = prompt:GetAttribute("Slot")
			if not shopper or not layout or typeof(id) ~= "number" then
				return
			end
			if Shoppers.take(shopper, layout.slots[id]) == "full" then
				Net.toPlayer(player, "Toast", "toast_basket_full", {}, "bad")
			end
		end)
	end)
	onEach("PayPrompt", function(prompt)
		prompt.Triggered:Connect(function(player)
			local shopper, layout = Shoppers.ofPlayer(player), Store.layout()
			local id = prompt:GetAttribute("Register")
			if not shopper or not layout or typeof(id) ~= "number" then
				return
			end
			local register = layout.registers[id]
			if Layout.distance(Shoppers.point(shopper), register.pay) <= Config.Shopper.ReachDistance then
				Shoppers.pay(shopper)
			end
		end)
	end)
	onEach("CabinPrompt", function(prompt)
		prompt.Triggered:Connect(function(player)
			local shopper, layout = Shoppers.ofPlayer(player), Store.layout()
			local id = prompt:GetAttribute("Cabin")
			if not shopper or not layout or typeof(id) ~= "number" then
				return
			end
			local outcome = Cabins.use(shopper, layout.cabins[id])
			if outcome == "ok" then
				Net.toPlayer(player, "Toast", "toast_changed", {}, "good")
			elseif outcome == "busy" then
				Net.toPlayer(player, "Toast", "toast_cabin_busy", {}, "bad")
			elseif outcome == "wait" then
				Net.toPlayer(player, "Toast", "toast_cabin_wait", { count = Cabins.waitTime(shopper) }, "bad")
			end
		end)
	end)
end

return Interactions
