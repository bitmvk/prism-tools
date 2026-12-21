--!strict
type Params = {
	bitmap: string?,
	model: string,
	quality: "fast" | "balanced" | "best",
	feather: number,
	shift: number,
	contrast: number,
}

local hooks: Hooks<Params> = {}

local INPUT_PX_WHEN_NO_MODEL_IS_INSTALLED = 1024

local function mask_not_made_yet(p: Params): boolean
	return p.bitmap == nil
end

hooks.identity = mask_not_made_yet

local SHIFT_LONG_EDGE_SHARE_AT_FULL_STRENGTH = 0.01
local FULL_STRENGTH = 100
local INTERPOLATED_AND_ROUNDING_PX = 2

function hooks.reach(p: Params, ctx: Ctx, pass: string): Length
	local long_edge = math.max(ctx.source_size_px.x, ctx.source_size_px.y)
	local shift_px = math.abs(p.shift) / FULL_STRENGTH * SHIFT_LONG_EDGE_SHARE_AT_FULL_STRENGTH * long_edge
	return { render_px = math.ceil(shift_px * ctx.render_px_per_source_px + INTERPOLATED_AND_ROUNDING_PX) }
end

local function request(p: Params): MlRequest
	local settings = prism.ml.settings
	return {
		model = p.model,
		quality = p.quality,
		second_pass = settings.second_pass,
		matting = settings.matting,
		matting_model = if settings.matting then settings.matting_model else nil,
	}
end

function hooks.bake_size(p: Params, ctx: Ctx): number
	return prism.ml.input_size(request(p)) or INPUT_PX_WHEN_NO_MODEL_IS_INSTALLED
end

function hooks.bake(input: Image, p: Params, ctx: Ctx): { [string]: Image }
	if p.model == "" then
		error("no model is chosen for this mask", 0)
	end
	local mask, why = prism.ml.run(input, request(p))
	if not mask then
		error(why, 0)
	end
	return { bitmap = mask }
end

return hooks
