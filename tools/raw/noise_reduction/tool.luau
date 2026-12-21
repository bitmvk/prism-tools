--!strict
type Params = { strength: number }

local hooks: Hooks<Params> = {}

local function no_strength(p: Params): boolean
	return p.strength == 0
end

hooks.identity = no_strength

return hooks
