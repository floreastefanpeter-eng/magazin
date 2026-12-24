-- Teste pentru regulile jocului. Ruleaza: lune run tests/logic
local process = require("@lune/process")

local Config = require("../src/shared/Config")
local Layout = require("../src/shared/Layout")
local Maps = require("../src/shared/Maps")
local Outfits = require("../src/shared/Outfits")
local Products = require("../src/shared/Products")
local RankingLogic = require("../src/shared/RankingLogic")
local RateLimiter = require("../src/shared/RateLimiter")
local RoundLogic = require("../src/shared/RoundLogic")
local ShopperPlan = require("../src/shared/ShopperPlan")
local ShoppingList = require("../src/shared/ShoppingList")
local Strings = require("../src/shared/Strings")

local passed, failed = 0, 0
local function test(name, body)
	local ok, message = pcall(body)
	if ok then
		passed += 1
	else
		failed += 1
		print(`PICAT  {name}\n       {message}`)
	end
end
local function equal(actual, expected, what)
	if actual ~= expected then
		error(`{what or "valoare"}: am {tostring(actual)}, voiam {tostring(expected)}`, 2)
	end
end
local function seeded(seed)
	local random = seed
	return function()
		random = (random * 16807) % 2147483647
		return random / 2147483647
	end
end

for _, spec in Maps.list do
	local layout = Layout.build(spec, seeded(7))
	test(`{spec.id}: rafturile nu se suprapun si incap in magazin`, function()
		for i, a in layout.obstacles do
			for j, b in layout.obstacles do
				if i < j then
					local apart = a.x1 <= b.x0 or b.x1 <= a.x0 or a.z1 <= b.z0 or b.z1 <= a.z0
					assert(apart, `obstacolele {i} si {j} se suprapun`)
				end
			end
		end
	end)
	test(`{spec.id}: orice raft, casa si usa sunt la indemana pe jos`, function()
		local places =
			{ layout.exit, layout.outsideExit, layout.entrance, layout.outsideEntrance, layout.officeDoor }
		for _, slot in layout.slots do
			table.insert(places, slot.stand)
		end
		for _, register in layout.registers do
			table.insert(places, register.pay)
		end
		for _, cabin in layout.cabins do
			table.insert(places, cabin.inside)
		end
		for _, place in places do
			assert(Layout.isClear(layout, place, place, 1.2), `loc prea stramt la {place.x}, {place.z}`)
		end
		local rng = seeded(3)
		for _ = 1, 1500 do
			local from = places[math.floor(rng() * #places) + 1]
			local to = places[math.floor(rng() * #places) + 1]
			local at = from
			local path = Layout.route(layout, from, to, rng)
			for _, point in path do
				assert(
					Layout.isClear(layout, at, point, 1),
					`drum prin raft: {at.x},{at.z} -> {point.x},{point.z}`
				)
				at = point
			end
			equal(path[#path], to, "ultimul punct")
		end
	end)
	test(`{spec.id}: se poate iesi din orice colt, chiar lipit de raft`, function()
		local shelf = layout.shelves[2].rect
		local path = Layout.route(layout, { x = shelf.x0 - 0.2, z = shelf.z0 + 1 }, layout.exit)
		assert(#path >= 1)
		equal(path[#path], layout.exit)
	end)
	test(`{spec.id}: lista are produse diferite, toate pe raft`, function()
		for seed = 1, 50 do
			local list = ShoppingList.generate(layout, spec.listSize, seeded(seed))
			equal(#list, spec.listSize, "lungime")
			local seen = {}
			for _, id in list do
				assert(not seen[id], "produs dublu")
				seen[id] = true
				local found = false
				for _, slot in layout.slots do
					found = found or slot.productId == id
				end
				assert(found, id .. " nu e pe niciun raft")
			end
		end
	end)
	test(`{spec.id}: planurile se termina cu plecarea`, function()
		for seed = 1, 50 do
			local customer = ShopperPlan.customer(layout, seeded(seed))
			equal(customer[#customer].kind, "leave")
			equal(customer[#customer - 1].kind, "pay")
			local list = ShoppingList.generate(layout, spec.listSize, seeded(seed))
			local takes, stashes = 0, 0
			for _, step in ShopperPlan.thief(layout, list, seeded(seed)) do
				takes += if step.kind == "browse" and step.take then 1 else 0
				stashes += if step.kind == "stash" then 1 else 0
			end
			equal(takes, #list, "luate")
			equal(stashes, #list, "ascunse")
		end
	end)
end

test("ce lipseste din lista", function()
	equal(#ShoppingList.missing({ "a", "b" }, {}), 2)
	equal(#ShoppingList.missing({ "a", "b" }, { "a" }), 1)
	equal(#ShoppingList.missing({ "a", "a" }, { "a" }), 1)
	equal(#ShoppingList.missing({ "a" }, { "b" }), 1)
end)

test("rolurile pentru 0-20 jucatori", function()
	for count = 1, 20 do
		for _, solo in { true, false } do
			local roster = RoundLogic.roster(count, solo)
			assert(roster.shopkeepers + (if roster.botShopkeeper then 1 else 0) >= 1, "niciun shopkeeper")
			local thieves = count - roster.shopkeepers + roster.botThieves
			assert(thieves >= Config.Round.MinThieves, "prea putini hoti")
			equal(roster.botShopkeeper, count == 1 and solo, "bot shopkeeper")
		end
	end
	equal(RoundLogic.roster(0, true).botThieves, 0)
	equal(RoundLogic.roster(8, true).shopkeepers, 1)
	equal(RoundLogic.roster(9, true).shopkeepers, 2)
end)

test("toata lumea ajunge pe rand shopkeeper", function()
	local turns, last = {}, {}
	local rng = seeded(11)
	for round = 1, 12 do
		local candidates = {}
		for id = 1, 6 do
			table.insert(candidates, { id = id, lastTurn = last[id] or 0 })
		end
		for id in RoundLogic.pickShopkeepers(candidates, 1, rng) do
			last[id] = round
			turns[id] = (turns[id] or 0) + 1
		end
	end
	for id = 1, 6 do
		equal(turns[id], 2, `jucatorul {id}`)
	end
end)

test("cine castiga", function()
	local function outcome(timeLeft, reputation, active, escaped)
		return RoundLogic.outcome({
			timeLeft = timeLeft,
			reputation = reputation,
			total = 4,
			active = active,
			escaped = escaped,
		})
	end
	equal(outcome(100, 50, 3, 0), nil)
	equal(outcome(100, 0, 3, 0), "thieves")
	equal(outcome(100, 50, 0, 2), "thieves")
	equal(outcome(100, 50, 0, 1), "shopkeeper")
	equal(outcome(0, 50, 3, 1), "shopkeeper")
	equal(outcome(0, 50, 2, 2), "thieves")
	equal(select(2, outcome(0, 50, 3, 1)), "time")
end)

test("votul pentru harta", function()
	local ids = { "colt", "super", "hiper" }
	equal(RoundLogic.pickMap({ super = 2, colt = 1 }, ids, 3, seeded(1)), "super")
	equal(RoundLogic.pickMap({}, ids, 2, seeded(1)), "colt")
	equal(RoundLogic.pickMap({}, ids, 7, seeded(1)), "super")
	equal(RoundLogic.pickMap({}, ids, 12, seeded(1)), "hiper")
end)

test("limita de mesaje", function()
	local bucket = RateLimiter.new(0, 3)
	local allowed = 0
	for _ = 1, 100 do
		allowed += if RateLimiter.allow(bucket, 0, 2, 3) then 1 else 0
	end
	equal(allowed, 3, "rafala")
	assert(RateLimiter.allow(bucket, 1, 2, 3), "se reincarca")
end)

test("texte: inlocuire si chei", function()
	equal(Strings.get("ro", "coins", { count = 5 }), "5 lei")
	assert(string.find(Strings.get("ro", "toast_caught", { name = "100%d" }), "100%%d"), "procent in nume")
	for _, key in
		{
			"phase_intermission",
			"phase_prep",
			"phase_round",
			"phase_results",
			"role_shopkeeper",
			"role_thief",
			"role_decoy",
			"role_escaped",
			"role_shopkeeper_hint",
			"role_thief_hint",
			"role_decoy_hint",
			"role_escaped_hint",
			"win_shopkeeper",
			"win_thieves",
			"reason_fired",
			"reason_escaped",
			"reason_caught",
			"reason_time",
		}
	do
		assert(Strings.has(key), "lipseste textul " .. key)
	end
end)

test("date: id-uri unice, uniforma gratuita", function()
	for _, list in { Products.list, Outfits.list, Outfits.uniforms, Maps.list } do
		local seen = {}
		for _, item in list do
			assert(not seen[item.id], "id dublu " .. item.id)
			seen[item.id] = true
		end
	end
	equal(Outfits.uniformById.clasic.price, 0)
end)

test("clasament: saptamana incepe luni", function()
	local monday = 1798416000 -- luni, 28 decembrie 2026, 00:00 UTC
	equal(RankingLogic.week(monday), RankingLogic.week(monday - 1) + 1, "luni e alta saptamana")
	equal(RankingLogic.week(monday + 7 * 86400 - 1), RankingLogic.week(monday), "duminica e aceeasi")
	equal(RankingLogic.untilReset(monday - 1), 1)
	equal(RankingLogic.untilReset(monday), 7 * 86400)
end)

test("clasament: scorul nou intra la locul lui", function()
	local rows = {}
	for id = 1, 100 do
		rows = RankingLogic.merge(rows, { id = id, name = "J" .. id, score = id })
	end
	equal(rows[1].id, 100)
	equal(RankingLogic.you(rows, 98, 98).rank, 3)
	equal(RankingLogic.you(rows, 98, 98).gap, 2)
	equal(RankingLogic.you(rows, 98, 98).ahead, "J99")
	equal(RankingLogic.you(rows, 500, 0).rank, nil)
	equal(RankingLogic.you(rows, 500, 0).gap, 2, "ca sa intri il treci pe ultimul")
	rows = RankingLogic.merge(rows, { id = 1, name = "J1", score = 200 })
	equal(#rows, 100, "nu se dubleaza")
	equal(rows[1].id, 1)
	equal(RankingLogic.you(rows, 1, 200).gap, nil, "primul nu are pe cine depasi")
	rows = RankingLogic.merge(rows, { id = 500, name = "Nou", score = 1 })
	equal(#rows, 100, "lista ramane de 100")
	equal(RankingLogic.you({}, 5, 0).gap, 1, "lista goala: ajunge un punct")
end)

print(`{passed} teste trecute, {failed} picate`)
if failed > 0 then
	process.exit(1)
end
