--!strict
-- Calculele clasamentului, fara nimic din Roblox, ca sa le putem testa.

export type Row = { id: number, name: string, score: number }
export type You = {
	score: number,
	rank: number?, -- doar daca esti in lista (primii 100)
	gap: number?, -- cat iti lipseste ca sa treci de cel din fata, sau ca sa intri in lista
	ahead: string?, -- cine e in fata ta; nil daca trebuie intai sa intri in lista
}

local RankingLogic = {
	Boards = { "thieves", "keepers", "wins" },
	Scopes = { "week", "all" },
	Limit = 100, -- atat da Roblox intr-o singura cerere
	Shown = 10,
}

local DAY = 86400
local WEEK = 7 * DAY

-- Saptamana incepe luni la 00:00 UTC (1 ianuarie 1970 a fost joi)
function RankingLogic.week(time: number): number
	return (time + 3 * DAY) // WEEK
end

function RankingLogic.untilReset(time: number): number
	return WEEK - (time + 3 * DAY) % WEEK
end

-- Pune scorul nou in lista, la locul lui, fara sa asteptam urmatoarea citire
function RankingLogic.merge(rows: { Row }, row: Row): { Row }
	local result: { Row } = {}
	for _, other in rows do
		if other.id ~= row.id then
			table.insert(result, other)
		end
	end
	if row.score > 0 then
		local at = #result + 1
		for index, other in result do
			if row.score > other.score then
				at = index
				break
			end
		end
		table.insert(result, at, row)
	end
	while #result > RankingLogic.Limit do
		table.remove(result)
	end
	return result
end

function RankingLogic.you(rows: { Row }, id: number, score: number): You
	for index, row in rows do
		if row.id == id then
			local front = rows[index - 1]
			return {
				score = row.score,
				rank = index,
				gap = if front then front.score - row.score + 1 else nil,
				ahead = if front then front.name else nil,
			}
		end
	end
	local last = rows[#rows]
	local full = #rows >= RankingLogic.Limit
	return { score = score, gap = if full and last then last.score - score + 1 else 1 }
end

return RankingLogic
