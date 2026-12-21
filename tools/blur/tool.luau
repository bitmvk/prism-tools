--!strict
type Params = { radius: number, amount: number }

local f32 = prism.f32
local hooks: Hooks<Params> = {}

local GAUSSIAN_REACH_IN_SIGMAS = 3
local WIDEST_SIGMA_PER_TIMES_SMALLER = 16 / 3
local SMALLEST = 8
local TENT_AND_SPLINE_REACH_IN_SMALL_TEXELS = 3
local GPU_SIGMA_TOLERANCE = 1e-4
local PASSES_THAT_CARRY_ONE_AXIS_OF_THE_BLUR = table.freeze({ blur_h = true, blur_v = true })

local function times_smaller_for(sigma: number): number
	local times = 1
	while times < SMALLEST do
		if sigma <= times * WIDEST_SIGMA_PER_TIMES_SMALLER then
			return times
		end
		times *= 2
	end
	return SMALLEST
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

function hooks.reach(p: Params, ctx: Ctx, pass: string): Length
	assert(PASSES_THAT_CARRY_ONE_AXIS_OF_THE_BLUR[pass], `no reach for pass {pass}`)
	if p.radius == 0 or p.amount == 0 then
		return { render_px = 0 }
	end
	local sigma = f32(f32(p.radius) * f32(ctx.render_px_per_source_px))
	local widest_sigma = sigma * (1 + GPU_SIGMA_TOLERANCE)
	local narrowest_sigma = sigma * (1 - GPU_SIGMA_TOLERANCE)
	return {
		render_px = math.max(
			reach_on_one_axis(widest_sigma, times_smaller_for(narrowest_sigma)),
			reach_on_one_axis(widest_sigma, times_smaller_for(widest_sigma))
		),
	}
end

return hooks
