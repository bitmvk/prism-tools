--!strict
type Params = { radius: number, edge_aware: boolean }

local f32 = prism.f32
local hooks: Hooks<Params> = {}

local BOX_AND_SPLINE_SUPPORT_IN_STEPS = 3
local ROUNDING_PX = 2

local function coarse_step(sigma: number, finest: number): number
	local step = COARSEST_STEP
	while step > finest and sigma < SIGMAS_PER_COARSE_STEP * step do
		step = step // 2
	end
	return step
end

local function no_feather(p: Params): boolean
	return p.radius == 0
end

hooks.identity = no_feather

local function sigma_in_render_px(p: Params, ctx: Ctx): number
	return f32(p.radius * ctx.render_px_per_source_px) * SIGMA_PER_RADIUS
end

function hooks.runs(p: Params, ctx: Ctx, pass: string): boolean
	if p.edge_aware then
		return false
	end
	local at_full_size = coarse_step(sigma_in_render_px(p, ctx), 1) == 1
	return pass == "blurred" or at_full_size == (pass == "blur_h")
end

local GUIDED_PASS = "guided"

function hooks.reach(p: Params, ctx: Ctx, pass: string): Length
	if p.edge_aware ~= (pass == GUIDED_PASS) then
		return { render_px = 0 }
	end
	local sigma = sigma_in_render_px(p, ctx)
	local reach: number
	if p.edge_aware then
		local step = coarse_step(sigma, FINEST_GUIDED_STEP)
		local one_blur = CUTOFF_SIGMAS * math.max(sigma, step) + step
		reach = 2 * one_blur + BOX_AND_SPLINE_SUPPORT_IN_STEPS * step
	else
		local step = coarse_step(sigma, 1)
		local around = if step == 1 then 0 else BOX_AND_SPLINE_SUPPORT_IN_STEPS * step
		reach = CUTOFF_SIGMAS * sigma + around
	end
	return { render_px = math.ceil(math.max(reach + ROUNDING_PX, 0)) }
end

return hooks
