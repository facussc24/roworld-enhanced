--!strict
-- Presentation only. Ratings and eligibility are calculated on the server.
local Ranks = {}
function Ranks.name(profile: any): string
	if profile.games == 0 then return "Unranked" end
	local r = profile.rating
	return if r >= 1600 then "Master" elseif r >= 1450 then "Diamond"
		elseif r >= 1300 then "Platinum" elseif r >= 1150 then "Gold"
		elseif r >= 1000 then "Silver" else "Bronze"
end

function Ranks.label(profile: any, short: boolean?): string
	if type(profile) ~= "table" then return if profile == false then "Elo offline" else "Loading Elo…" end
	local score = tostring(profile.rating) .. " Elo"
	if short then return score end
	return Ranks.name(profile) .. " · " .. score
end

return Ranks
