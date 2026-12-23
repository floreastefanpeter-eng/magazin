--!strict
-- Regulile rundei, ca functii simple care se pot testa fara Roblox.

local Config = require("./Config")
local Layout = require("./Layout")
local Types = require("./Types")

export type Candidate = { id: number, lastTurn: number }
export type Roster = { shopkeepers: number, botThieves: number, botShopkeeper: boolean }
export type Score = {
	timeLeft: number,
	reputation: number,
	total: number,
	active: number,
	escaped: number,
}

type Ranked = { id: number, turn: number, tie: number }

local RoundLogic = {}

function RoundLogic.roster(players: number, soloAsThief: boolean): Roster
	if players <= 0 then
		return { shopkeepers = 0, botThieves = 0, botShopkeeper = false }
	end
	local shopkeepers = math.ceil(players / Config.Round.PlayersPerShopkeeper)
	if players == 1 and soloAsThief then
		shopkeepers = 0
	end
	return {
		shopkeepers = shopkeepers,
		botThieves = math.max(0, Config.Round.MinThieves - (players - shopkeepers)),
		botShopkeeper = shopkeepers == 0,
	}
end

-- Ajunge shopkeeper cine a asteptat cel mai mult; la egalitate decide zarul.
function RoundLogic.pickShopkeepers(
	candidates: { Candidate },
	count: number,
	rng: Layout.Rng
): { [number]: boolean }
	local order = Layout.shuffle(candidates, rng)
	local ranked: { Ranked } = {}
	for index, candidate in order do
		ranked[index] = { id = candidate.id, turn = candidate.lastTurn, tie = index }
	end
	table.sort(ranked, function(a: Ranked, b: Ranked)
		if a.turn ~= b.turn then
			return a.turn < b.turn
		end
		return a.tie < b.tie
	end)
	local chosen: { [number]: boolean } = {}
	for index = 1, math.min(count, #ranked) do
		chosen[ranked[index].id] = true
	end
	return chosen
end

function RoundLogic.outcome(score: Score): (Types.Side?, string)
	if score.reputation <= 0 then
		return "thieves", "fired"
	end
	if score.active > 0 and score.timeLeft > 0 then
		return nil, ""
	end
	if score.total > 0 and score.escaped / score.total >= Config.Round.EscapeShareToWin then
		return "thieves", "escaped"
	end
	return "shopkeeper", if score.active > 0 then "time" else "caught"
end

function RoundLogic.pickMap(
	votes: { [string]: number },
	ids: { string },
	players: number,
	rng: Layout.Rng
): string
	local best, tied = 0, {}
	for _, id in ids do
		local count = votes[id] or 0
		if count > best then
			best, tied = count, { id }
		elseif count == best and count > 0 then
			table.insert(tied, id)
		end
	end
	if #tied > 0 then
		return tied[math.floor(rng() * #tied) + 1]
	end
	-- fara voturi: harta dupa cati oameni sunt
	return ids[if players <= 4 then 1 elseif players <= 8 then math.min(2, #ids) else #ids]
end

return RoundLogic
