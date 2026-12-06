local convert = require("convert.converters")
local utils = require("convert.utils")

local M = {}

-- Text written before converted values of these units.
local prefixes = {
	hex = "#",
	bin = "0b",
	hexadecimal = "0x",
	octal = "0o",
}

--- Converts a value and formats it as it should appear in the buffer.
---@param from string
---@param to string
---@param val number|string
---@param opts? convert.ConvertOpts
---@return string
M.convert = function(from, to, val, opts)
	local result = from == to and val or convert(from, to, val, opts)

	if to == "rgb" or to == "hsl" then
		return tostring(result)
	end

	if prefixes[to] then
		return prefixes[to] .. result
	end

	local decimals = to == "px" and 0 or 2
	return utils.format_number(utils.round(tonumber(result), decimals)) .. to
end

return M
