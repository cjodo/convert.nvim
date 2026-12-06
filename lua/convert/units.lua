local M = {}

M.size_units = {
	'px',
	'rem',
	'cm',
	'in',
	'mm',
	'pt',
	'pc'
}

M.color_units = {
	'rgb',
	'hex',
	'hsl'
}

M.number_units = {
	'bin',
	'hexadecimal',
	'octal'
}

---@alias convert.UnitType "size"|"color"|"number"

---@type table<convert.UnitType, string[]>
M.by_type = {
	size = M.size_units,
	color = M.color_units,
	number = M.number_units,
}

-- Order used by menus and completion. (Pure Lua: unit tests load this module.)
M.types = { "color", "size", "number" }

---@param unit string
---@return convert.UnitType|nil
M.type_of = function(unit)
	for type, list in pairs(M.by_type) do
		for _, u in ipairs(list) do
			if u == unit then
				return type
			end
		end
	end
	return nil
end

--- Units of the given modes (types), in menu order.
---@param modes convert.UnitType[]
---@return string[]
M.enabled = function(modes)
	local out = {}
	for _, type in ipairs(M.types) do
		for _, mode in ipairs(modes) do
			if mode == type then
				for _, u in ipairs(M.by_type[type]) do
					table.insert(out, u)
				end
			end
		end
	end
	return out
end

return M
