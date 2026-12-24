--!strict
-- Statisticile din Creator Dashboard (Analytics): cati trec de prima runda, cine castiga pe fiecare
-- harta, cand pleaca lumea, de unde vin si unde se duc banii. Fara date personale.

local AnalyticsService = game:GetService("AnalyticsService")

local Stats = {}

type Fields = { [string]: any }

local STEPS = { "Joined", "First round started", "First round finished", "Second round started" }

-- Statisticile nu au voie sa strice jocul
local function quietly(action: () -> ())
	local ok, message = pcall(action)
	if not ok then
		warn("[Stats] " .. tostring(message))
	end
end

local function fields(first: string?, second: string?, third: string?): Fields
	local result: Fields = {}
	local keys = Enum.AnalyticsCustomFieldKeys
	if first then
		result[keys.CustomField01.Name] = first
	end
	if second then
		result[keys.CustomField02.Name] = second
	end
	if third then
		result[keys.CustomField03.Name] = third
	end
	return result
end

-- Pasii unui jucator nou, in ordine
function Stats.step(player: Player, step: number)
	quietly(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, step, STEPS[step])
	end)
end

function Stats.event(player: Player, name: string, first: string?, second: string?, third: string?)
	quietly(function()
		AnalyticsService:LogCustomEvent(player, name, 1, fields(first, second, third))
	end)
end

function Stats.earned(player: Player, amount: number, balance: number, source: string)
	if amount > 0 then
		quietly(function()
			AnalyticsService:LogEconomyEvent(
				player,
				Enum.AnalyticsEconomyFlowType.Source,
				"Coins",
				amount,
				balance,
				Enum.AnalyticsEconomyTransactionType.Gameplay.Name,
				source
			)
		end)
	end
end

function Stats.spent(player: Player, amount: number, balance: number, item: string)
	if amount > 0 then
		quietly(function()
			AnalyticsService:LogEconomyEvent(
				player,
				Enum.AnalyticsEconomyFlowType.Sink,
				"Coins",
				amount,
				balance,
				Enum.AnalyticsEconomyTransactionType.Shop.Name,
				item
			)
		end)
	end
end

return Stats
