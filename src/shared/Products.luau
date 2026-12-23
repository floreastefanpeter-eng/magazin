--!strict
-- Produsele din magazin. shape + size + color = cum arata pe raft (facute din cod, fara modele).

export type Shape = "box" | "can" | "bottle" | "bag" | "ball"
export type Product = {
	id: string,
	icon: string,
	ro: string,
	en: string,
	shape: Shape,
	size: { number },
	color: { number },
	cold: boolean,
}

local function product(
	id: string,
	icon: string,
	ro: string,
	en: string,
	shape: Shape,
	size: { number },
	color: { number },
	cold: boolean?
): Product
	return {
		id = id,
		icon = icon,
		ro = ro,
		en = en,
		shape = shape,
		size = size,
		color = color,
		cold = cold == true,
	}
end

local list: { Product } = {
	product("paine", "🍞", "Pâine", "Bread", "bag", { 1.1, 0.6, 0.6 }, { 201, 142, 78 }),
	product("ulei", "🌻", "Ulei", "Cooking oil", "bottle", { 0.5, 1.2, 0.5 }, { 240, 200, 50 }),
	product("malai", "🌽", "Mălai", "Cornmeal", "bag", { 0.7, 1, 0.45 }, { 250, 215, 90 }),
	product("zacusca", "🍆", "Zacuscă", "Vegetable spread", "can", { 0.6, 0.7, 0.6 }, { 190, 75, 40 }),
	product("cafea", "☕", "Cafea", "Coffee", "box", { 0.6, 1, 0.4 }, { 92, 52, 32 }),
	product("pufuleti", "🍿", "Pufuleți", "Corn puffs", "bag", { 0.8, 1.1, 0.4 }, { 255, 150, 40 }),
	product("ciocolata", "🍫", "Ciocolată", "Chocolate", "box", { 0.9, 0.25, 0.5 }, { 110, 50, 130 }),
	product("napolitane", "🧇", "Napolitane", "Wafers", "box", { 0.9, 0.35, 0.5 }, { 225, 60, 70 }),
	product("suc", "🧃", "Suc", "Juice", "bottle", { 0.55, 1.2, 0.55 }, { 255, 120, 30 }),
	product("apa", "💧", "Apă", "Water", "bottle", { 0.55, 1.25, 0.55 }, { 130, 200, 245 }),
	product("conserva", "🥫", "Conservă", "Canned food", "can", { 0.6, 0.6, 0.6 }, { 180, 185, 190 }),
	product("paste", "🍝", "Paste", "Pasta", "box", { 0.5, 1.1, 0.35 }, { 50, 100, 190 }),
	product("detergent", "🧴", "Detergent", "Detergent", "bottle", { 0.7, 1.1, 0.45 }, { 60, 130, 220 }),
	product("sapun", "🧼", "Săpun", "Soap", "box", { 0.6, 0.35, 0.4 }, { 245, 180, 205 }),
	product(
		"hartie",
		"🧻",
		"Hârtie igienică",
		"Toilet paper",
		"can",
		{ 0.8, 0.8, 0.8 },
		{ 245, 245, 245 }
	),
	product("baterii", "🔋", "Baterii", "Batteries", "box", { 0.4, 0.6, 0.2 }, { 40, 40, 45 }),
	product("lapte", "🥛", "Lapte", "Milk", "box", { 0.5, 1.1, 0.5 }, { 240, 245, 255 }, true),
	product("cascaval", "🧀", "Cașcaval", "Cheese", "box", { 0.8, 0.45, 0.6 }, { 255, 205, 70 }, true),
	product("salam", "🥩", "Salam", "Salami", "can", { 0.4, 1, 0.4 }, { 160, 45, 50 }, true),
	product("iaurt", "🥣", "Iaurt", "Yogurt", "can", { 0.5, 0.55, 0.5 }, { 120, 190, 250 }, true),
	product("oua", "🥚", "Ouă", "Eggs", "box", { 1, 0.4, 0.6 }, { 215, 195, 165 }, true),
	product(
		"inghetata",
		"🍦",
		"Înghețată",
		"Ice cream",
		"box",
		{ 0.8, 0.55, 0.55 },
		{ 250, 170, 200 },
		true
	),
}

local byId: { [string]: Product } = {}
for _, item in list do
	byId[item.id] = item
end

return { list = list, byId = byId }
