--!strict
-- Tipurile care trec intre server si client.

local RankingLogic = require("./RankingLogic")

export type Role = "lobby" | "shopkeeper" | "thief" | "decoy" | "escaped"
export type Phase = "intermission" | "prep" | "round" | "results"
export type Side = "shopkeeper" | "thieves"

export type RoundState = {
	phase: Phase,
	endsAt: number, -- workspace:GetServerTimeNow()
	mapId: string,
	reputation: number,
	thievesTotal: number,
	thievesActive: number,
	thievesEscaped: number,
	votes: { [string]: number },
}

export type ListEntry = { productId: string, state: "missing" | "basket" | "stashed" }

export type RoleState = {
	role: Role,
	list: { ListEntry },
	basketCount: number,
	-- doar hotii primesc asta: personajele coechipierilor
	teammates: { Model },
}

export type ToastStyle = "info" | "good" | "bad"
export type TextArgs = { [string]: string | number }

export type ResultRow = { name: string, role: Role, reward: number, bot: boolean }
export type Results = { winner: Side, reason: string, rows: { ResultRow } }

-- Clasamentul, asa cum ajunge la un jucator. Cheia: "thieves/week", "wins/all"...
export type RankingBoard = { rows: { RankingLogic.Row }, you: RankingLogic.You }
export type RankingView = { resetsIn: number, boards: { [string]: RankingBoard } }

export type ProfileView = {
	coins: number,
	wins: number,
	owned: { [string]: boolean },
	uniform: string,
	emotes: { [string]: boolean },
	emote: string,
	flags: { [string]: boolean }, -- ce a invatat si ce a ales: tutorialul, muzica oprita
}

return nil
