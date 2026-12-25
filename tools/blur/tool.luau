--!strict
type Params = { radius: number, amount: number }

local f32 = prism.f32
local hooks: Hooks<Params> = {}

local GAUSSIAN_REACH_IN_SIGMAS = 3
local TENT_AND_SPLINE_REACH_IN_SMALL_TEXELS = 3
local GPU_SIGMA_TOLERANCE = 1e-4
local TIMES_SMALLER_OF_PASS = table.freeze({
	cover = 1,
	blur_h = 1,
	blur_v = 1,
	shrink_to_half = 2,
	half_h = 2,
	half_v = 2,
	shrink_to_quarter = 4,
	quarter_h = 4,
	quarter_v = 4,
	shrink_to_eighth = 8,
	eighth_h = 8,
	eighth_v = 8,
})

local function times_smaller_for(sigma: number): number
	local times = 1
	while times < MOST_TIMES_SMALLER do
		if sigma <= times * WIDEST_SIGMA_PER_TIMES_SMALLER then
			return times
		end
		times *= 2
	end
	return MOST_TIMES_SMALLER
end

local function variance_of_shrinking_and_enlarging(times_smaller: number): number
	return 0.5 * times_smaller * times_smaller + 1 / 12
end

local function sigma_left_once_smaller(sigma: number, times_smaller: number): number
	return math.sqrt(sigma * sigma - variance_of_shrinking_and_enlarging(times_smaller)) / times_smaller
end

local function farthest_gaussian_tap(sigma: number): number
	return math.max(math.ceil(GAUSSIAN_REACH_IN_SIGMAS * sigma) - 1, 0)
end

local function reach_on_one_axis(sigma: number, times_smaller: number): number
	if times_smaller == 1 then
		return farthest_gaussian_tap(sigma)
	end
	local taps = farthest_gaussian_tap(sigma_left_once_smaller(sigma, times_smaller))
	return (taps + TENT_AND_SPLINE_REACH_IN_SMALL_TEXELS) * times_smaller - 1
end

local function sigma_in_render_px(p: Params, ctx: Ctx): number
	return f32(p.radius * ctx.render_px_per_source_px)
end

local function blurs_at_the_size_of(pass: string, p: Params, sigma: number): boolean
	return p.radius ~= 0 and p.amount ~= 0 and TIMES_SMALLER_OF_PASS[pass] == times_smaller_for(sigma)
end

function hooks.runs(p: Params, ctx: Ctx, pass: string): boolean
	return blurs_at_the_size_of(pass, p, sigma_in_render_px(p, ctx))
end

function hooks.reach(p: Params, ctx: Ctx, pass: string): Length
	local sigma = sigma_in_render_px(p, ctx)
	if not blurs_at_the_size_of(pass, p, sigma) then
		return { render_px = 0 }
	end
	return { render_px = reach_on_one_axis(sigma * (1 + GPU_SIGMA_TOLERANCE), times_smaller_for(sigma)) }
end

return hooks
