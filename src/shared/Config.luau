--!strict
-- Toate numerele jocului stau aici. Schimbi un numar, se schimba jocul.

return {
	Language = "en" :: "en" | "ro", -- limba din joc, aceeasi pentru toti

	Round = {
		Intermission = 20, -- pauza + vot pentru harta
		Prep = 12, -- hotii se amesteca in multime, shopkeeper-ul e inchis in birou
		Duration = 300,
		Results = 15, -- scena cu castigatorii
		PlayersPerShopkeeper = 8, -- 1 shopkeeper la fiecare 8 jucatori
		MinThieves = 3, -- daca sunt mai putini oameni, completeaza cu hoti-boti
		EscapeShareToWin = 0.5, -- hotii castiga daca macar jumatate scapa
	},

	Shopper = {
		WalkSpeed = 8, -- IDENTIC pentru NPC si jucatori, altfel se vede diferenta
		HurrySpeed = 13, -- NPC-urile cand e reducere
		SprintSpeed = 15,
		SprintSeconds = 4,
		SprintRecoverySeconds = 12,
		BasketCapacity = 6,
		ReachDistance = 9,
		StashSeconds = 1.8,
		TakeCooldown = 1.2,
	},

	Shopkeeper = { -- viteza lui e in Maps, dupa marimea hartii
		ReputationStart = 100,
		ReputationPerPayingCustomer = 1,
		Taser = {
			Charges = 3,
			RechargeSeconds = 18,
			Cooldown = 1.5,
			Range = 45,
			AimDegrees = 5, -- cat de iertatoare e tinta
			StunSeconds = 3,
			WrongTargetPenalty = 20,
		},
		Broom = {
			Cooldown = 1.1,
			Range = 9,
			AimDegrees = 40,
			StunSeconds = 1.1,
			WrongTargetPenalty = 8,
		},
		MissingItemDelay = 5, -- dupa cate secunde afla ca lipseste un produs
	},

	Cabin = {
		Seconds = 2.6, -- cat sta perdeaua trasa
		Cooldown = 35,
	},

	Decoy = { RespawnDelay = 6 },

	Events = {
		FirstDelay = 45,
		MinGap = 40,
		MaxGap = 70,
		SaleSeconds = 20,
		SaleCrowdShare = 0.6,
		BlackoutSeconds = 9,
	},

	Rewards = {
		Played = 10,
		Win = 50,
		Escape = 40,
		StashedItem = 5,
		Caught = 30,
	},

	Ranking = {
		StoreName = "MagazinTop_v1",
		RefreshSeconds = 90,
		Prizes = { 300, 200, 100 }, -- monede pentru primii 3 de saptamana trecuta
	},

	-- numerele insignelor create pe create.roblox.com; 0 = inca nu exista
	Badges = {
		first_escape = 0,
		first_catch = 0,
		first_win = 0,
		ten_wins = 0,
	} :: { [string]: number },

	Data = { StoreName = "MagazinPlayers_v1", AutosaveSeconds = 90, LockSeconds = 300 },
}
