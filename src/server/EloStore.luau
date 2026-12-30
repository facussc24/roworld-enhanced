--!nonstrict
-- One independent Elo record per account. No dependency on Stars, purchases or
-- client inventory. Never treat a failed read as a new player.
local Store = {}
local WEIGHT = { 1, 0.5, 0.25 }
local DAY = 86400

local function record(old)
	if old == nil then
		return { rating = 1000, games = 0, last = 0, receipts = {}, recent = {} }
	end
	assert(type(old) == "table" and type(old.rating) == "number" and type(old.games) == "number"
		and type(old.receipts) == "table" and type(old.recent) == "table", "Invalid Elo record")
	return old
end

local function summary(r)
	return { rating = r.rating, games = r.games, last = r.last }
end

function Store.read(db, uid)
	return summary(record(db:GetAsync("u" .. uid)))
end

-- UpdateAsync may rerun the callback. Derive the entire new value from the
-- authoritative record, retaining receipt IDs even for capped matches.
function Store.save(db, uid, matchId, time, duels)
	assert(#duels > 0 and #matchId > 0)
	local saved = db:UpdateAsync("u" .. uid, function(old)
		local r = record(old)
		if table.find(r.receipts, matchId) then return r end
		local recent = {}
		for other, times in r.recent do
			local keep = {}
			for _, t in times do
				if t > time - DAY then table.insert(keep, t) end
			end
			if #keep > 0 then recent[other] = keep end
		end
		local total, counted = 0, 0
		for _, duel in duels do
			local key = tostring(duel.uid)
			local times = recent[key] or {}
			local weight = WEIGHT[#times + 1]
			if weight then
				total += duel.points * weight
				counted += 1
				table.insert(times, time)
				recent[key] = times
			end
		end
		local change = if total < 0 then -math.round(-total) else math.round(total)
		local receipts = table.clone(r.receipts)
		table.insert(receipts, matchId)
		if #receipts > 128 then table.remove(receipts, 1) end
		local rating = math.max(0, r.rating + change)
		return {
			rating = rating, games = r.games + (if counted > 0 then 1 else 0),
			last = if counted > 0 then rating - r.rating else r.last,
			recent = recent, receipts = receipts, capped = counted == 0,
		}
	end)
	assert(saved and table.find(saved.receipts, matchId), "Missing Elo receipt")
	return summary(saved), saved.capped
end

return Store
