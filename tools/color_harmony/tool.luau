--!strict
type Params = { zones: HueZones, amount: number, protect_skin: boolean }

local hooks: Hooks<Params> = {}

local AMOUNT_ONCE_THE_ZONES_ARE_CHOSEN = 50

function hooks.on_change(p: Params, _ctx: Ctx, path: string, _was: any?): Writes?
	if path == "zones" and p.amount == 0 then
		return { amount = AMOUNT_ONCE_THE_ZONES_ARE_CHOSEN }
	end
	return nil
end

return hooks
