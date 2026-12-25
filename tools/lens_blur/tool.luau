--!strict
type Params = { radius: number, highlights: number }

local f32 = prism.f32
local hooks: Hooks<Params> = {}

local TIMES_SMALLER_OF_PASS = table.freeze({
	shrink_to_half = 2,
	half_disc = 2,
	shrink_to_quarter = 4,
	quarter_disc = 4,
	shrink_to_eighth = 8,
	row_1_real = 8,
	row_1_imaginary = 8,
	row_2_real = 8,
	row_2_imaginary = 8,
	row_3_real = 8,
	row_3_imaginary = 8,
	columns = 8,
})

local function times_smaller_for(radius: number): number
	if radius <= WIDEST_RADIUS_AT_FULL_SIZE_PX then
		return 1
	elseif radius <= WIDEST_RADIUS_AT_HALF_SIZE_PX then
		return 2
	elseif radius <= WIDEST_RADIUS_AT_QUARTER_SIZE_PX then
		return 4
	end
	return MOST_TIMES_SMALLER
end

function hooks.runs(p: Params, ctx: Ctx, pass: string): boolean
	return TIMES_SMALLER_OF_PASS[pass] == times_smaller_for(f32(p.radius * ctx.render_px_per_source_px))
end

return hooks
