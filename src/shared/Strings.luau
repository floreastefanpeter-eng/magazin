--!strict
-- Toate textele din joc, in romana si engleza. Serverul trimite doar cheia; clientul alege limba.

local Types = require("./Types")

type Entry = { ro: string, en: string }

local entries: { [string]: Entry } = {
	phase_intermission = { ro = "Alegeți magazinul", en = "Pick a store" },
	phase_prep = { ro = "Se deschide magazinul", en = "Store is opening" },
	phase_round = { ro = "Magazin deschis", en = "Store open" },
	phase_results = { ro = "Închidem!", en = "Closing time!" },
	reputation = { ro = "Reputație", en = "Reputation" },
	thieves_inside = { ro = "Hoți în magazin", en = "Thieves inside" },
	you_are = { ro = "Ești", en = "You are" },
	next_find = { ro = "Caută-le pe rafturi", en = "Find them on the shelves" },
	next_hide = { ro = "Acum ascunde ce ai în coș", en = "Now hide what's in your basket" },
	item_basket = { ro = "În coș", en = "In your basket" },
	item_hidden = { ro = "Ascuns", en = "Hidden" },
	basket_name = { ro = "Coș", en = "Basket" },
	taser_name = { ro = "Taser", en = "Taser" },
	your_vote = { ro = "Votul tău", en = "Your vote" },
	map_colt = { ro = "Mic. Te vede imediat", en = "Tiny. Nowhere to hide" },
	map_super = { ro = "Vesel și aglomerat", en = "Bright and busy" },
	map_hiper = { ro = "Uriaș. Ai unde fugi", en = "Huge. Room to run" },
	votes = { ro = "Voturi: {count}", en = "Votes: {count}" },

	role_shopkeeper = { ro = "SHOPKEEPER", en = "SHOPKEEPER" },
	role_shopkeeper_hint = {
		ro = "Găsește hoții dintre clienți. Mătura scoate la iveală ce au ascuns, taserul îi arestează. Dacă lovești clienți cinstiți, te dau afară.",
		en = "Find the thieves among the customers. The broom shakes out hidden loot, the taser arrests. Hit honest customers and you get fired.",
	},
	role_thief = { ro = "HOȚ", en = "THIEF" },
	role_thief_hint = {
		ro = "Ia produsele de pe listă, ascunde-le în haină și ieși pe ușă. Mergi ca un NPC!",
		en = "Grab what's on your list, hide it in your jacket and walk out. Move like an NPC!",
	},
	role_decoy = { ro = "MOMEALĂ", en = "DECOY" },
	role_decoy_hint = {
		ro = "Te-a prins, dar te-ai întors ca un client cinstit. Fă-te suspect: dacă te lovește, pierde reputație!",
		en = "You were caught, but you're back as an honest customer. Act shady: if he hits you, he loses reputation!",
	},
	role_escaped = { ro = "AI SCĂPAT!", en = "YOU ESCAPED!" },
	role_escaped_hint = { ro = "Urmărește restul rundei pe camere.", en = "Watch the rest on the cameras." },

	result_escaped = { ro = "SCĂPAT", en = "ESCAPED" },
	list_title = { ro = "De furat", en = "To steal" },
	list_done = { ro = "Ai tot! Ieși pe ușă.", en = "Got it all! Walk out the door." },
	action_take = { ro = "Ia", en = "Take" },
	action_change = { ro = "Schimbă ținuta", en = "Change outfit" },
	action_pay = { ro = "Golește coșul la casă", en = "Empty basket at checkout" },
	action_stash = { ro = "Ascunde", en = "Hide it" },
	action_sprint = { ro = "Fugi", en = "Run" },
	action_cameras = { ro = "Camere", en = "Cameras" },
	action_emotes = { ro = "Emote-uri", en = "Emotes" },
	emote_buy = { ro = "Cumpără · {count} lei", en = "Buy · {count} coins" },
	emote_use = { ro = "Folosește", en = "Use this one" },
	emote_using = { ro = "Ales", en = "In use" },
	emote_owned = { ro = "Al tău", en = "Owned" },
	emote_hint = {
		ro = "Îl vede toată lumea când câștigi runda.",
		en = "Everyone sees it when you win a round.",
	},
	toast_bought_emote = {
		ro = "Emote cumpărat! Câștigă o rundă ca să-l arăți.",
		en = "Emote bought! Win a round to show it off.",
	},
	action_wardrobe = { ro = "Uniforme", en = "Uniforms" },
	camera_name = { ro = "Camera {index}/{count}", en = "Camera {index}/{count}" },
	coach_thief_1 = {
		ro = "Mergi încet, ca toată lumea. Nimeni nu știe cine ești.",
		en = "Walk slowly, like everyone else. Nobody knows who you are.",
	},
	coach_thief_2 = {
		ro = "Urmează săgeata și ia un produs de pe lista ta.",
		en = "Follow the arrow and take an item from your list.",
	},
	coach_thief_3 = {
		ro = "Acum ascunde-l: apasă butonul galben.",
		en = "Now hide it: press the yellow button.",
	},
	coach_thief_4 = {
		ro = "Bravo! Adună la fel restul listei.",
		en = "Nice! Get the rest of your list the same way.",
	},
	coach_thief_5 = {
		ro = "Ai tot! Ieși pe ușa cu EXIT, fără grabă.",
		en = "That's everything! Walk out through the EXIT.",
	},
	coach_keeper_1 = {
		ro = "Hoții arată exact ca niște clienți. Imediat se deschide ușa.",
		en = "Thieves look just like shoppers. Your door opens soon.",
	},
	coach_keeper_2 = {
		ro = "Clienții adevărați plătesc la casă. Caută pe cine ascunde lucruri.",
		en = "Real shoppers pay at the register. Look for anyone hiding items.",
	},
	coach_keeper_3 = {
		ro = "Ești sigur? Folosește mătura sau taserul. Un nevinovat lovit îți strică reputația.",
		en = "Sure? Use the broom or the taser. Hitting an innocent costs reputation.",
	},
	coach_keeper_4 = {
		ro = "Deschide camerele ca să vezi tot magazinul.",
		en = "Open the cameras to see the whole store.",
	},
	music_on = { ro = "Muzică: pornită", en = "Music: on" },
	music_off = { ro = "Muzică: oprită", en = "Music: off" },
	toast_prize = {
		ro = "Locul {place} săptămâna trecută! +{count} monede și o coroană",
		en = "#{place} last week! +{count} coins and a crown",
	},
	action_ranking = { ro = "Clasament", en = "Leaderboard" },
	rank_thieves = { ro = "Cei mai buni hoți", en = "Best thieves" },
	rank_thieves_unit = { ro = "Evadări", en = "Escapes" },
	rank_keepers = { ro = "Shopkeeperi de top", en = "Top shopkeepers" },
	rank_keepers_unit = { ro = "Hoți prinși", en = "Thieves caught" },
	rank_wins = { ro = "Cele mai multe victorii", en = "Most wins" },
	rank_wins_unit = { ro = "Runde câștigate", en = "Rounds won" },
	rank_rule = {
		ro = "Contează doar rundele cu jucători adevărați. Primii 3 din săptămână iau monede și o coroană.",
		en = "Only rounds against real players count. The weekly top 3 win coins and a crown.",
	},
	rank_scope_week = { ro = "Săptămâna", en = "This week" },
	rank_scope_all = { ro = "Mereu", en = "All time" },
	rank_reset_days = { ro = "O ia de la zero în {count} zile", en = "Starts over in {count} days" },
	rank_reset_hours = { ro = "O ia de la zero în {count} h", en = "Starts over in {count} h" },
	rank_loading = { ro = "Se încarcă…", en = "Loading…" },
	rank_empty = {
		ro = "Nimeni încă. Joacă o rundă cu prietenii și ești primul!",
		en = "Nobody yet. Play a round with friends and be the first!",
	},
	rank_empty_wall = { ro = "Locul 1 e liber!", en = "First place is free!" },
	rank_you = { ro = "Locul {rank}  ·  {score}", en = "You: #{rank}  ·  {score}" },
	rank_you_out = { ro = "Tu: {score}", en = "You: {score}" },
	rank_first = { ro = "Ești primul!", en = "You're number one!" },
	rank_pass = { ro = "Încă {count} și treci de {name}", en = "{count} more to pass {name}" },
	rank_enter = { ro = "Încă {count} și intri în top", en = "{count} more to get on the board" },
	rank_wall_thieves = { ro = "HOȚII SĂPTĂMÂNII", en = "THIEVES OF THE WEEK" },
	rank_wall_keepers = { ro = "SHOPKEEPERII SĂPTĂMÂNII", en = "SHOPKEEPERS OF THE WEEK" },
	camera_exit = { ro = "Ieși", en = "Exit" },

	taser = { ro = "Taser", en = "Taser" },
	broom = { ro = "Mătură", en = "Broom" },
	taser_empty = { ro = "Taserul se încarcă…", en = "Taser is recharging…" },

	toast_basket_full = {
		ro = "Coșul e plin. Golește-l la casă.",
		en = "Basket is full. Empty it at checkout.",
	},
	toast_need_more = {
		ro = "Mai ai {count} pe listă, nu poți pleca încă.",
		en = "{count} left on your list, you can't leave yet.",
	},
	toast_stashed = { ro = "Ai ascuns: {product}", en = "Hidden: {product}" },
	toast_dropped = {
		ro = "Mătura ți-a scos din haină: {product}",
		en = "The broom knocked out: {product}",
	},
	toast_evidence = {
		ro = "I-a căzut din haină: {product}. E HOȚ!",
		en = "Dropped from the jacket: {product}. THIEF!",
	},
	toast_missing = { ro = "{zone}: lipsește {product}", en = "{zone}: missing {product}" },
	zone_aisle = { ro = "Culoarul {number}", en = "Aisle {number}" },
	zone_fridge = { ro = "Frigider", en = "Fridges" },
	zone_storage = { ro = "Depozit", en = "Storage" },
	zone_produce = { ro = "Fructe și legume", en = "Fruit & veg" },
	zone_bakery = { ro = "Brutărie", en = "Bakery" },
	zone_toys = { ro = "Jucării", en = "Toys" },
	zone_tech = { ro = "Electronice", en = "Electronics" },
	zone_clothes = { ro = "Haine", en = "Clothes" },
	toast_changed = {
		ro = "Ai altă ținută! Cine te urmărea te-a pierdut.",
		en = "New outfit! Whoever was following you lost track.",
	},
	toast_cabin_busy = { ro = "Cabina e ocupată.", en = "This fitting room is taken." },
	toast_cabin_wait = {
		ro = "Mai așteaptă {count}s până la altă ținută.",
		en = "Wait {count}s before changing again.",
	},
	toast_wrong = {
		ro = "Client nevinovat! −{penalty} reputație",
		en = "Innocent customer! −{penalty} reputation",
	},
	toast_caught = { ro = "{name} a fost prins!", en = "{name} got caught!" },
	toast_escaped = { ro = "{name} a scăpat cu marfa!", en = "{name} escaped with the goods!" },
	toast_left = { ro = "Un hoț a părăsit jocul.", en = "A thief left the game." },
	toast_sale = {
		ro = "REDUCERE la {product}! Toată lumea la raft!",
		en = "SALE on {product}! Everyone to the shelf!",
	},
	toast_blackout = { ro = "Pană de curent!", en = "Power cut!" },
	toast_opening = { ro = "Shopkeeper-ul a ieșit din birou!", en = "The shopkeeper is out of the office!" },
	toast_waiting = {
		ro = "Runda e în desfășurare. Intri la următoarea.",
		en = "Round in progress. You're in the next one.",
	},
	toast_bought = { ro = "Uniformă cumpărată!", en = "Uniform bought!" },
	toast_poor = { ro = "Nu ai destui lei.", en = "Not enough coins." },

	win_shopkeeper = { ro = "SHOPKEEPER-UL CÂȘTIGĂ", en = "SHOPKEEPER WINS" },
	win_thieves = { ro = "HOȚII CÂȘTIGĂ", en = "THIEVES WIN" },
	reason_fired = {
		ro = "Prea mulți clienți loviți: a fost concediat.",
		en = "Too many customers hit: he got fired.",
	},
	reason_left = { ro = "Shopkeeper-ul a părăsit jocul.", en = "The shopkeeper left the game." },
	reason_escaped = { ro = "Au ieșit cu marfa pe ușă.", en = "They walked out with the goods." },
	reason_caught = { ro = "Hoții au fost prinși.", en = "The thieves were caught." },
	reason_time = {
		ro = "Magazinul s-a închis cu hoții înăuntru.",
		en = "The store closed with thieves inside.",
	},
	coins = { ro = "{count} lei", en = "{count} coins" },
	stat_coins = { ro = "Lei", en = "Coins" },
	stat_wins = { ro = "Victorii", en = "Wins" },
	bot_shopkeeper = { ro = "Nea Gicu (bot)", en = "Mr. Baker (bot)" },

	-- firmele si afisele din magazin
	sign_lobby = { ro = "MAGAZIN", en = "SUPERMARKET" },
	sign_exit = { ro = "IEȘIRE", en = "EXIT" },
	sign_entrance = { ro = "INTRARE", en = "ENTRANCE" },
	sign_register = { ro = "CASA {index}", en = "CHECKOUT {index}" },
	sign_winners = { ro = "CÂȘTIGĂTORII", en = "WINNERS" },
	sign_cabin = { ro = "CABINA {index}", en = "FITTING ROOM {index}" },
	sign_play = { ro = "HAI LA JOACĂ!", en = "PLAY ZONE" },
	sign_offer_1 = { ro = "OFERTĂ", en = "SALE" },
	sign_offer_2 = { ro = "1+1 GRATIS", en = "BUY 1 GET 1" },
	sign_offer_3 = { ro = "-50%", en = "-50%" },
	sign_service = { ro = "RELAȚII CLIENȚI", en = "CUSTOMER SERVICE" },
	sign_serving = { ro = "ACUM SERVIM: 3", en = "NOW SERVING: 3" },
	sign_ticket = { ro = "9481", en = "9481" },
	sign_icecream = { ro = "ÎNGHEȚATĂ", en = "ICE CREAM" },
	sign_news = { ro = "ȘTIRI: TOT NIMIC", en = "NEWS: STILL NOTHING" },
	sign_special = { ro = "OFERTĂ", en = "SPECIAL" },
	sign_wet = { ro = "PODEA UDĂ", en = "WET FLOOR" },

	-- poantele de pe pereti; adaugi una noua aici si in lista din RealDecor
	joke_broom = { ro = "ANGAJATUL LUNII: MĂTURA", en = "EMPLOYEE OF THE MONTH: THE BROOM" },
	joke_days = { ro = "ZILE FĂRĂ FURT: 0", en = "DAYS WITHOUT A THEFT: 0" },
	joke_swept = { ro = "HOȚII VOR FI MĂTURAȚI", en = "SHOPLIFTERS WILL BE SWEPT" },
	joke_sock = {
		ro = "PIERDUT O ȘOSETĂ. RECOMPENSĂ: CEALALTĂ ȘOSETĂ",
		en = "LOST: ONE SOCK. REWARD: THE OTHER SOCK",
	},
	joke_thanks = {
		ro = "MULȚUMIM CĂ AȚI PLĂTIT (DACĂ AȚI PLĂTIT)",
		en = "THANK YOU FOR PAYING (IF YOU DID)",
	},
	joke_npc = {
		ro = "NU, NU TE FACE SĂ ARĂȚI CA UN NPC",
		en = "NO, IT DOESN'T MAKE YOU LOOK LIKE AN NPC",
	},
	joke_summer = { ro = "REDUCERI DE VARĂ (DE VARA TRECUTĂ)", en = "SUMMER SALE (FROM LAST SUMMER)" },
	joke_getaway = { ro = "PARCARE DOAR PENTRU MAȘINI DE FUGIT", en = "GETAWAY CARS ONLY" },
	joke_manager = { ro = "ȘEFUL", en = "MANAGER" },
	joke_credit = { ro = "NU DĂM PE DATORIE. NICI BUNICII", en = "NO CREDIT. NOT EVEN FOR GRANDMA" },
	joke_back = { ro = "REVIN ÎN 5 MINUTE (DIN 1998)", en = "BACK IN 5 MINUTES (SINCE 1998)" },
	joke_wifi = { ro = "PAROLA WIFI: CUMPARACEVA", en = "WIFI PASSWORD: BUYSOMETHING" },
	joke_everything = {
		ro = "AVEM DE TOATE, MAI PUȚIN CE CAUȚI",
		en = "WE HAVE EVERYTHING EXCEPT WHAT YOU NEED",
	},
	joke_water = { ro = "UDAȚI-MĂ (SUNT DE PLASTIC)", en = "PLEASE WATER ME (I'M PLASTIC)" },
	joke_open = { ro = "NON-STOP (NOAPTEA ÎNCHIS)", en = "OPEN 24/7 (CLOSED AT NIGHT)" },
	joke_fragile = { ro = "FRAGIL (OARECUM)", en = "FRAGILE (ISH)" },
	joke_nothieves = { ro = "AICI SIGUR NU SUNT HOȚI", en = "DEFINITELY NO THIEVES HERE" },
	joke_wanted = { ro = "CĂUTAT: CINE A MÂNCAT GOGOAȘA", en = "WANTED: WHO ATE THE DONUT" },

	sign_snack = { ro = "GUSTĂRI", en = "SNACK BAR" },
	sign_photo = { ro = "POZE", en = "PHOTO BOOTH" },
	sign_groceries = { ro = "ALIMENTE", en = "GROCERIES" },
	sign_fresh = { ro = "PROASPETE", en = "FRESH" },
	sign_frozen = { ro = "CONGELATE", en = "FROZEN" },
	sign_plate = { ro = "B 100 MAG", en = "SHOP 100" },
	joke_plate = { ro = "N-AM FOST EU", en = "NOT ME" },
	joke_pyramid = { ro = "NU LUA DE JOS", en = "DON'T TAKE THE BOTTOM ONE" },
	joke_self_1 = { ro = "AȘTEPTAȚI AJUTOR", en = "PLEASE WAIT FOR HELP" },
	joke_self_2 = { ro = "AȚI ÎNCERCAT SĂ PLĂTIȚI?", en = "HAVE YOU TRIED PAYING?" },
	joke_self_3 = { ro = "OBIECT NEAȘTEPTAT: DUMNEAVOASTRĂ", en = "UNEXPECTED ITEM: YOU" },
	joke_soup = { ro = "SUPA ZILEI: CEA DE IERI", en = "SOUP OF THE DAY: YESTERDAY'S" },
	joke_flowers = { ro = "PENTRU CÂND AI UITAT CE ZI E AZI", en = "FOR WHEN YOU FORGOT WHAT DAY IT IS" },
	joke_forklift = { ro = "NU E JUCĂRIE. AM VERIFICAT", en = "NOT A TOY. WE CHECKED" },
	joke_mugshot = { ro = "POZE DE SUSPECT: 2 LA PREȚ DE 1", en = "MUGSHOTS: 2 FOR 1" },
	joke_house = { ro = "DE VÂNZARE: 1 CAMERĂ, FĂRĂ BAIE", en = "FOR SALE: 1 ROOM, NO BATHROOM" },
	joke_mirror = { ro = "ARĂȚI BINE. CUMPĂRĂ", en = "LOOKING GOOD. BUY IT" },
	joke_tv_1 = { ro = "ȘTIRE: CINEVA FURĂ CHIAR ACUM", en = "BREAKING NEWS: SOMEONE IS STEALING" },
	joke_tv_2 = { ro = "FĂRĂ SEMNAL", en = "NO SIGNAL" },
	joke_tv_3 = { ro = "TELEVIZORUL SE UITĂ LA TINE", en = "THIS TV IS WATCHING YOU" },
	joke_ducks = { ro = "NU HRĂNIȚI RAȚELE (CAUCIUC)", en = "DON'T FEED THE DUCKS (RUBBER)" },
	joke_raccoon = { ro = "FII TU RATONUL", en = "BE THE RACCOON" },
	joke_fresh = { ro = "PROASPETE (DE LUNI)", en = "FRESH (ON MONDAY)" },
	joke_bargain = { ro = "JUMĂTATE DE PREȚ. JUMĂTATE MERG", en = "HALF PRICE. HALF WORK" },
	joke_postcard = { ro = "SALUTĂRI DE LA COLȚ", en = "GREETINGS FROM THE CORNER" },
	joke_parking = { ro = "PARCARE PENTRU PĂRINȚI", en = "PARENT PARKING" },
	joke_vending = { ro = "DEFECT. ȘI EU LA FEL", en = "OUT OF ORDER. SAME HERE" },
	joke_atm = { ro = "N-AM BANI. ÎNTREABĂ-L PE TATA", en = "NO MONEY. ASK DAD" },
	joke_cat = { ro = "PISICĂ PIERDUTĂ. E LA CASĂ", en = "LOST CAT. SHE'S AT THE TILL" },
	joke_fuse = { ro = "NU ATINGE. NICIODATĂ", en = "DO NOT TOUCH. EVER" },
	joke_cold = { ro = "CHESTII RECI", en = "COLD STUFF" },
	joke_aisle = { ro = "TOT ALIMENTE", en = "MORE GROCERIES" },
	joke_slogan = { ro = "SIGUR AI NEVOIE DE CEVA", en = "YOU MUST NEED SOMETHING" },
	joke_clock_1 = { ro = "NEW YORK", en = "NEW YORK" },
	joke_clock_2 = { ro = "AICI", en = "HERE" },
	joke_clock_3 = { ro = "PRÂNZ", en = "LUNCH" },
	joke_height = {
		ro = "TREBUIE SĂ FII ATÂT DE ÎNALT CA SĂ AJUNGI LA BOMBOANE",
		en = "YOU MUST BE THIS TALL TO REACH THE CANDY",
	},
	joke_cool_1 = { ro = "BRRR!", en = "BRRR!" },
	joke_cool_2 = { ro = "CHESTII RĂCOROASE", en = "COOL STUFF" },
	joke_cool_3 = { ro = "ÎNCHIDE UȘA, TE ROG", en = "CLOSE THE DOOR, PLEASE" },
	joke_cool_4 = { ro = "PINGUINII CUMPĂRĂ AICI", en = "PENGUINS SHOP HERE" },

	sign_poster_1 = { ro = "PROASPĂT", en = "FRESH" },
	sign_poster_2 = { ro = "PREȚ MIC", en = "LOW PRICES" },
	sign_poster_3 = { ro = "2+1 GRATIS", en = "3 FOR 2" },
	sign_poster_4 = { ro = "ZÂMBIȚI, SUNTEȚI FILMAȚI", en = "SMILE, YOU'RE ON CAMERA" },
	owned = { ro = "Poartă", en = "Wear" },
	equipped = { ro = "Echipată", en = "Wearing" },
	bot = { ro = "bot", en = "bot" },
}

local Strings = {}

function Strings.get(language: string, key: string, args: Types.TextArgs?): string
	local entry = entries[key]
	if not entry then
		return key
	end
	local text = if language == "ro" then entry.ro else entry.en
	if args then
		for name, value in args do
			-- functie, nu text: altfel un "%" din valoare ar strica inlocuirea
			text = string.gsub(text, "{" .. name .. "}", function()
				return tostring(value)
			end)
		end
	end
	return text
end

-- string.upper nu stie diacritice: "SuperCoș" ar iesi "SUPERCOș"
local DIACRITICS: { [string]: string } =
	{ ["ă"] = "Ă", ["â"] = "Â", ["î"] = "Î", ["ș"] = "Ș", ["ț"] = "Ț" }
function Strings.upper(text: string): string
	local result = string.upper(text)
	for small, big in DIACRITICS do
		result = string.gsub(result, small, big)
	end
	return result
end

-- Pentru teste: textul are diacritice sau e exact varianta romaneasca a unei chei?
function Strings.looksRomanian(text: string): boolean
	for small, big in DIACRITICS do
		if string.find(text, small, 1, true) or string.find(text, big, 1, true) then
			return true
		end
	end
	for _, entry in entries do
		if entry.ro == text and entry.en ~= text then
			return true
		end
	end
	return false
end

function Strings.has(key: string): boolean
	return entries[key] ~= nil
end

return Strings
