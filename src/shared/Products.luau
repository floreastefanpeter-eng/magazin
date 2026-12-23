--!strict
-- Lista produselor din magazin. Cum arata fiecare e in ProductModels (cu acelasi id).

export type Product = {
	id: string,
	ro: string,
	en: string,
	color: { number }, -- culoarea etichetei de pe raft
	section: Section, -- raionul in care sta
}
export type Section = "dry" | "cold" | "produce" | "bakery" | "toys" | "tech" | "clothes"

local function product(id: string, ro: string, en: string, color: { number }, section: Section?): Product
	return { id = id, ro = ro, en = en, color = color, section = section or "dry" }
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
	product("lapte", "Lapte", "Milk", { 38, 110, 220 }, "cold"),
	product("cascaval", "Cașcaval", "Cheese", { 235, 150, 10 }, "cold"),
	product("salam", "Salam", "Salami", { 190, 36, 48 }, "cold"),
	product("iaurt", "Iaurt", "Yogurt", { 230, 80, 140 }, "cold"),
	product("inghetata", "Înghețată", "Ice cream", { 235, 90, 160 }, "cold"),
	product("oua", "Ouă", "Eggs", { 60, 150, 165 }, "cold"),
	product("mere", "Mere", "Apples", { 214, 40, 48 }, "produce"),
	product("banane", "Banane", "Bananas", { 232, 176, 0 }, "produce"),
	product("morcovi", "Morcovi", "Carrots", { 240, 120, 20 }, "produce"),
	product("rosii", "Roșii", "Tomatoes", { 222, 52, 40 }, "produce"),
	product("pepene", "Pepene", "Watermelon", { 40, 150, 70 }, "produce"),
	product("struguri", "Struguri", "Grapes", { 126, 64, 180 }, "produce"),
	product("croissant", "Croissant", "Croissant", { 208, 130, 50 }, "bakery"),
	product("gogoasa", "Gogoașă", "Donut", { 235, 90, 150 }, "bakery"),
	product("covrig", "Covrig", "Pretzel", { 168, 96, 44 }, "bakery"),
	product("tort", "Tort", "Cake", { 235, 100, 140 }, "bakery"),
	product("briosa", "Brioșă", "Cupcake", { 150, 90, 200 }, "bakery"),
	product("ursulet", "Ursuleț de pluș", "Teddy bear", { 170, 110, 60 }, "toys"),
	product("masinuta", "Mașinuță", "Toy car", { 225, 45, 50 }, "toys"),
	product("minge", "Minge", "Beach ball", { 40, 130, 230 }, "toys"),
	product("ratusca", "Rățușcă", "Rubber duck", { 235, 180, 0 }, "toys"),
	product("cuburi", "Cuburi", "Toy blocks", { 60, 170, 90 }, "toys"),
	product("telefon", "Telefon", "Phone", { 50, 60, 80 }, "tech"),
	product("casti", "Căști", "Headphones", { 130, 60, 200 }, "tech"),
	product("consola", "Consolă", "Game console", { 230, 60, 90 }, "tech"),
	product("laptop", "Laptop", "Laptop", { 90, 100, 120 }, "tech"),
	product("camera", "Cameră foto", "Camera", { 40, 140, 150 }, "tech"),
	product("tricou", "Tricou", "T-shirt", { 40, 150, 230 }, "clothes"),
	product("sapca", "Șapcă", "Cap", { 230, 70, 60 }, "clothes"),
	product("adidasi", "Adidași", "Sneakers", { 60, 170, 100 }, "clothes"),
	product("ochelari", "Ochelari de soare", "Sunglasses", { 245, 120, 40 }, "clothes"),
}

local byId: { [string]: Product } = {}
for _, item in list do
	byId[item.id] = item
end

return { list = list, byId = byId }
