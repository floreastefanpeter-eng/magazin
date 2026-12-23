--!strict
-- Lista produselor din magazin. Cum arata fiecare e in ProductModels (cu acelasi id).

export type Product = {
	id: string,
	ro: string,
	en: string,
	color: { number }, -- culoarea etichetei de pe raft
	cold: boolean, -- sta la frigider
}

local function product(id: string, ro: string, en: string, color: { number }, cold: boolean?): Product
	return { id = id, ro = ro, en = en, color = color, cold = cold == true }
end

local list: { Product } = {
	product("paine", "Pâine", "Bread", { 206, 120, 40 }),
	product("ulei", "Ulei", "Cooking oil", { 230, 160, 0 }),
	product("malai", "Mălai", "Cornmeal", { 235, 150, 0 }),
	product("zacusca", "Zacuscă", "Vegetable spread", { 200, 60, 30 }),
	product("cafea", "Cafea", "Coffee", { 110, 62, 36 }),
	product("pufuleti", "Pufuleți", "Corn puffs", { 245, 110, 20 }),
	product("ciocolata", "Ciocolată", "Chocolate", { 128, 52, 190 }),
	product("napolitane", "Napolitane", "Wafers", { 225, 50, 70 }),
	product("suc", "Suc", "Juice", { 245, 120, 20 }),
	product("apa", "Apă", "Water", { 38, 120, 230 }),
	product("conserva", "Conservă", "Canned food", { 40, 150, 60 }),
	product("paste", "Paste", "Pasta", { 24, 84, 190 }),
	product("detergent", "Detergent", "Detergent", { 30, 120, 235 }),
	product("sapun", "Săpun", "Soap", { 235, 90, 150 }),
	product("hartie", "Hârtie igienică", "Toilet paper", { 60, 160, 225 }),
	product("baterii", "Baterii", "Batteries", { 40, 40, 48 }),
	product("lapte", "Lapte", "Milk", { 38, 110, 220 }, true),
	product("cascaval", "Cașcaval", "Cheese", { 235, 150, 10 }, true),
	product("salam", "Salam", "Salami", { 190, 36, 48 }, true),
	product("iaurt", "Iaurt", "Yogurt", { 230, 80, 140 }, true),
	product("inghetata", "Înghețată", "Ice cream", { 235, 90, 160 }, true),
	product("oua", "Ouă", "Eggs", { 60, 150, 165 }, true),
}

local byId: { [string]: Product } = {}
for _, item in list do
	byId[item.id] = item
end

return { list = list, byId = byId }
