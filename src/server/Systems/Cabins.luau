--!strict
-- Cabinele de proba: intri, se trage perdeaua, iesi cu alta tinuta. Si NPC-urile le folosesc,
-- deci nu tradeaza pe nimeni. Bun de scapat de un shopkeeper care te-a ochit.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Layout = require(ReplicatedStorage.Shared.Layout)
local Shoppers = require(script.Parent.Shoppers)
local Store = require(script.Parent.Store)

export type Outcome = "ok" | "busy" | "wait" | "no"

local Cabins = {}

local occupied: { [number]: Shoppers.Shopper } = {}

function Cabins.isFree(cabinId: number): boolean
	local guest = occupied[cabinId]
	return guest == nil or not guest.alive
end

-- Cate secunde mai are de asteptat pana la urmatoarea schimbare
function Cabins.waitTime(shopper: Shoppers.Shopper): number
	return math.max(0, math.ceil(shopper.nextChange - os.clock()))
end

function Cabins.use(shopper: Shoppers.Shopper, cabin: Layout.Cabin): Outcome
	if not Shoppers.canAct(shopper) or Layout.distance(Shoppers.point(shopper), cabin.inside) > 7 then
		return "no"
	elseif Cabins.waitTime(shopper) > 0 then
		return "wait"
	elseif not Cabins.isFree(cabin.id) then
		return "busy"
	end
	occupied[cabin.id] = shopper
	shopper.nextChange = os.clock() + Config.Cabin.Cooldown
	Shoppers.pause(shopper, Config.Cabin.Seconds)
	-- in mijlocul cabinei, cu fata spre iesire
	Shoppers.teleport(shopper, Vector3.new(cabin.inside.x, 0, cabin.inside.z))
	Shoppers.turn(shopper, Vector3.new(cabin.front.x, 0, cabin.front.z))
	Store.setCurtain(cabin.id, true)
	task.spawn(function()
		task.wait(Config.Cabin.Seconds * 0.5)
		if shopper.alive and not shopper.caught then
			Shoppers.changeOutfit(shopper)
		end
		task.wait(Config.Cabin.Seconds * 0.5)
		if occupied[cabin.id] == shopper then
			occupied[cabin.id] = nil
			Store.setCurtain(cabin.id, false)
		end
	end)
	return "ok"
end

function Cabins.clear()
	table.clear(occupied)
end

return Cabins
