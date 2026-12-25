--!strict
type Params = {
	presence: { texture: number, clarity: number, dehaze: number, vibrance: number, saturation: number },
}

local f32 = prism.f32
local hooks: Hooks<Params> = {}

local AIRLIGHT_WHEN_THERE_IS_NO_FRAME = table.freeze({ 1, 1, 1, 1 })
local DARK_CHANNEL_PATCH_RADIUS_PER_LONG_EDGE = f32(0.015)
local DARK_CHANNEL_PATCH_RADIUS_PX = table.freeze({ min = 1, max = 3 })
local BRIGHTEST_SHARE_OF_DARK_CHANNEL = f32(0.001)
local AIRLIGHT_CHANNEL_FLOOR = 0.02
local RGBA_F32_BYTES = 16
local F32_BYTES = 4
local HAZE_WINDOW_SIGMA_PX = 2
local PX_PER_HAZE_CELL = 2
local HAZE_MAP_FLAT_VARIANCE = 1e-3
local TEXTURE_ROUNDING_PX = 4
local HAZE_MAP_WHEN_THERE_IS_NO_FRAME = table.freeze({ 1, 1, 0, 0 })

function hooks.reach(p: Params, ctx: Ctx, pass: string): Length
	assert(pass == "texture_h" or pass == "texture_v", `no reach for pass {pass}`)
	local scale = f32(ctx.render_px_per_source_px)
	local sigma_hi = math.max(f32(TEXTURE_SIGMA_HI_SOURCE_PX * scale), TEXTURE_NARROWEST_SIGMA_HI)
	local taps = math.min(math.ceil(f32(sigma_hi * TEXTURE_CUTOFF_SIGMAS)), TEXTURE_LARGEST_REACH_PX)
	return { render_px = taps + TEXTURE_ROUNDING_PX }
end

local function only_dehaze_reads_the_haze(p: Params, ctx: Ctx): boolean
	return p.presence.dehaze ~= 0
end

hooks.probe_needed = only_dehaze_reads_the_haze

local function at_least_positive_zero(x: number): number
	return if x > 0 then x else 0
end

local function smaller_ignoring_nan(smallest_so_far: number, channel: number): number
	return if smallest_so_far ~= smallest_so_far or channel < smallest_so_far then channel else smallest_so_far
end

local function patch_radius(w: number, h: number): number
	return math.clamp(
		math.round(f32(math.max(w, h) * DARK_CHANNEL_PATCH_RADIUS_PER_LONG_EDGE)),
		DARK_CHANNEL_PATCH_RADIUS_PX.min,
		DARK_CHANNEL_PATCH_RADIUS_PX.max
	)
end

local function dark_channel(img: Image, w: number, h: number): Image
	local dark = prism.blob(w, h, 1, "f32")
	local line = buffer.create(w * F32_BYTES)
	for y, row in img:rows() do
		for x = 0, w - 1 do
			local at = x * RGBA_F32_BYTES
			local red_or_green = smaller_ignoring_nan(buffer.readf32(row, at), buffer.readf32(row, at + F32_BYTES))
			local smallest_channel = smaller_ignoring_nan(red_or_green, buffer.readf32(row, at + 2 * F32_BYTES))
			buffer.writef32(line, x * F32_BYTES, at_least_positive_zero(smallest_channel))
		end
		dark:set_row(y, line)
	end
	return prism.min_filter(dark, patch_radius(w, h))
end

local function kept_before(m_a: number, at_a: number, m_b: number, at_b: number): boolean
	return m_a > m_b or (m_a == m_b and at_a < at_b)
end

local function sift_down_weakest_first(heap_m: { number }, heap_at: { number }, size: number, from: number)
	local i = from
	local m, at = heap_m[i], heap_at[i]
	while true do
		local child = 2 * i
		if child > size then
			break
		end
		if child < size and kept_before(heap_m[child], heap_at[child], heap_m[child + 1], heap_at[child + 1]) then
			child += 1
		end
		if not kept_before(m, at, heap_m[child], heap_at[child]) then
			break
		end
		heap_m[i], heap_at[i] = heap_m[child], heap_at[child]
		i = child
	end
	heap_m[i], heap_at[i] = m, at
end

local function sift_up_weakest_first(heap_m: { number }, heap_at: { number }, from: number)
	local i = from
	local m, at = heap_m[i], heap_at[i]
	while i > 1 do
		local parent = i // 2
		if not kept_before(heap_m[parent], heap_at[parent], m, at) then
			break
		end
		heap_m[i], heap_at[i] = heap_m[parent], heap_at[parent]
		i = parent
	end
	heap_m[i], heap_at[i] = m, at
end

local function brightest_in_order_ties_by_position(dark: Image, w: number, k: number): { number }
	local heap_m: { number }, heap_at: { number } = table.create(k), table.create(k)
	local count = 0
	for y, row in dark:rows() do
		for x = 0, w - 1 do
			local m = buffer.readf32(row, x * F32_BYTES)
			if count < k then
				count += 1
				heap_m[count], heap_at[count] = m, y * w + x
				sift_up_weakest_first(heap_m, heap_at, count)
			elseif m > heap_m[1] then
				heap_m[1], heap_at[1] = m, y * w + x
				sift_down_weakest_first(heap_m, heap_at, count, 1)
			end
		end
	end
	local order = table.create(count)
	for i = 1, count do
		order[i] = i
	end
	table.sort(order, function(a: number, b: number): boolean
		return kept_before(heap_m[a], heap_at[a], heap_m[b], heap_at[b])
	end)
	local top_at = table.create(count)
	for i, slot in order do
		top_at[i] = heap_at[slot]
	end
	return top_at
end

local function airlight(img: Image, w: number, h: number): { number }
	local n = w * h
	local k = math.clamp(math.ceil(f32(n * BRIGHTEST_SHARE_OF_DARK_CHANNEL)), 1, n)
	local brightest = brightest_in_order_ties_by_position(dark_channel(img, w, h), w, k)
	local sr, sg, sb = 0, 0, 0
	for _, at in brightest do
		local cr, cg, cb = img:get(at % w, at // w)
		sr += at_least_positive_zero(cr)
		sg += at_least_positive_zero(cg)
		sb += at_least_positive_zero(cb)
	end
	local inv = 1 / k
	local function floored(sum: number): number
		return f32(math.max(sum * inv, AIRLIGHT_CHANNEL_FLOOR))
	end
	return { floored(sr), floored(sg), floored(sb), 1 }
end

local SHARE_OF_LIGHT_AS_BRIGHT_AS_THE_AIR_EVEN_WHEN_BOTH_ARE_INFINITE = 1

local function share_of_air(light: number, air: number): number
	return if light > 0
		then (if light == air then SHARE_OF_LIGHT_AS_BRIGHT_AS_THE_AIR_EVEN_WHEN_BOTH_ARE_INFINITE else light / air)
		else 0
end

local function haze_and_guide_per_pixel(img: Image, w: number, h: number, air: { number }): (Image, buffer)
	local haze = prism.blob(w, h, 1, "f32")
	local guide = buffer.create(w * h * F32_BYTES)
	local line = buffer.create(w * F32_BYTES)
	local air_r, air_g, air_b = air[1], air[2], air[3]
	for y, row in img:rows() do
		for x = 0, w - 1 do
			local at = x * RGBA_F32_BYTES
			local r = share_of_air(buffer.readf32(row, at), air_r)
			local g = share_of_air(buffer.readf32(row, at + F32_BYTES), air_g)
			local b = share_of_air(buffer.readf32(row, at + 2 * F32_BYTES), air_b)
			buffer.writef32(line, x * F32_BYTES, math.min(r, g, b, 1))
			buffer.writef32(guide, (y * w + x) * F32_BYTES, math.sqrt(math.min((r + g + b) / 3, HAZE_GUIDE_BRIGHTEST)))
		end
		haze:set_row(y, line)
	end
	return haze, guide
end

local function negated(img: Image, w: number, h: number): Image
	local out = prism.blob(w, h, 1, "f32")
	local line = buffer.create(w * F32_BYTES)
	for y, row in img:rows() do
		for x = 0, w - 1 do
			buffer.writef32(line, x * F32_BYTES, -buffer.readf32(row, x * F32_BYTES))
		end
		out:set_row(y, line)
	end
	return out
end

local function negated_without_specks_and_with_outlines_restored(haze: Image, w: number, h: number): Image
	local radius = patch_radius(w, h)
	local lowest_around = prism.min_filter(haze, radius)
	return prism.min_filter(negated(lowest_around, w, h), radius)
end

local function window_moments_per_cell(negated_haze: Image, guide: buffer, w: number, h: number): Image
	local moments = prism.blob(w, h, 4, "f32")
	local line = buffer.create(w * RGBA_F32_BYTES)
	for y, row in negated_haze:rows() do
		for x = 0, w - 1 do
			local at = x * RGBA_F32_BYTES
			local haze = -buffer.readf32(row, x * F32_BYTES)
			local g = buffer.readf32(guide, (y * w + x) * F32_BYTES)
			buffer.writef32(line, at, g)
			buffer.writef32(line, at + F32_BYTES, haze)
			buffer.writef32(line, at + 2 * F32_BYTES, g * g)
			buffer.writef32(line, at + 3 * F32_BYTES, g * haze)
		end
		moments:set_row(y, line)
	end
	local cells_w, cells_h = math.ceil(w / PX_PER_HAZE_CELL), math.ceil(h / PX_PER_HAZE_CELL)
	return prism.resize(prism.blur(moments, HAZE_WINDOW_SIGMA_PX), cells_w, cells_h)
end

local function lines_through_windows(moments: Image): Image
	local w, h = moments:size()
	local lines = prism.blob(w, h, 2, "f32")
	local line = buffer.create(w * 2 * F32_BYTES)
	for y, row in moments:rows() do
		for x = 0, w - 1 do
			local at = x * RGBA_F32_BYTES
			local mean_guide = buffer.readf32(row, at)
			local mean_haze = buffer.readf32(row, at + F32_BYTES)
			local variance = math.max(buffer.readf32(row, at + 2 * F32_BYTES) - mean_guide * mean_guide, 0)
			local covariance = buffer.readf32(row, at + 3 * F32_BYTES) - mean_guide * mean_haze
			local slope = covariance / (variance + HAZE_MAP_FLAT_VARIANCE)
			buffer.writef32(line, x * 2 * F32_BYTES, slope)
			buffer.writef32(line, (x * 2 + 1) * F32_BYTES, mean_haze - slope * mean_guide)
		end
		lines:set_row(y, line)
	end
	return prism.blur(lines, HAZE_WINDOW_SIGMA_PX / PX_PER_HAZE_CELL)
end

local function haze_lines_over_guide(img: Image, w: number, h: number, air: { number }): { number }
	local per_pixel_haze, guide = haze_and_guide_per_pixel(img, w, h, air)
	local negated_haze = negated_without_specks_and_with_outlines_restored(per_pixel_haze, w, h)
	local lines = lines_through_windows(window_moments_per_cell(negated_haze, guide, w, h))
	local cells_w, cells_h = lines:size()
	local map = table.create(2 + 2 * cells_w * cells_h, 0)
	map[1], map[2] = cells_w, cells_h
	for y, row in lines:rows() do
		for x = 0, cells_w - 1 do
			local slope_at = 3 + 2 * (cells_w * y + x)
			map[slope_at] = buffer.readf32(row, 2 * x * F32_BYTES)
			map[slope_at + 1] = buffer.readf32(row, (2 * x + 1) * F32_BYTES)
		end
	end
	return map
end

function hooks.probe(p: Params, ctx: Ctx, img: Image?): ({ number }, { number })
	if not img then
		return AIRLIGHT_WHEN_THERE_IS_NO_FRAME, HAZE_MAP_WHEN_THERE_IS_NO_FRAME
	end
	local w, h = img:size()
	if w * h == 0 then
		return AIRLIGHT_WHEN_THERE_IS_NO_FRAME, HAZE_MAP_WHEN_THERE_IS_NO_FRAME
	end
	local air = airlight(img, w, h)
	return air, haze_lines_over_guide(img, w, h, air)
end

return hooks
