--!strict
-- Same device pixels and centre anchor as StructureLayer._place.
local Hit = { SUPER_SCALE = 1.45 }

function Hit.nearest(plates: any, special: any, pos: Vector2): number?
	local best: number? = nil
	local distance = math.huge
	for sid, plate in plates do
		local half = plate.size * (if special and special[sid] then Hit.SUPER_SCALE else 1) * 0.5
		local dx, dy = pos.X - plate.x, pos.Y - plate.y
		if math.abs(dx) <= half and math.abs(dy) <= half then
			local d = dx * dx + dy * dy
			if d < distance or (d == distance and best ~= nil and sid < best) then
				best, distance = sid, d
			end
		end
	end
	return best
end

return Hit
