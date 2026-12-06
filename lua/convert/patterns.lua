local color = require("convert.color")

local M = {}

-- %f[%w.] / %f[^%w] are frontiers: a value must not be glued to surrounding
-- word characters, so "h2in" or "margin" never match. The first capture is
-- the value handed to the converters.
local size = "%f[%w.](%d+%.?%d*)"

M.matchers = {
	px = size .. "px%f[^%w]",
	rem = size .. "rem%f[^%w]",
	['in'] = size .. "in%f[^%w]", -- "in" is a reserved lua keyword
	mm = size .. "mm%f[^%w]",
	cm = size .. "cm%f[^%w]",
	pt = size .. "pt%f[^%w]",
	pc = size .. "pc%f[^%w]",
	-- rgb()/rgba()/hsl()/hsla() and any hex length; validators reject bad ones
	rgb = "%f[%w]([rR][gG][bB][aA]?%b())",
	hex = "#(%x+)%f[^%w]",
	hsl = "%f[%w]([hH][sS][lL][aA]?%b())",
	bin = "%f[%w]0b([01]+)%f[^%w]",
	octal = "%f[%w]0o([0-7]+)%f[^%w]",
	hexadecimal = "%f[%w]0x(%x+)%f[^%w]",
}

-- Extra checks a captured value must pass.
M.validators = {}
for _, unit in ipairs({ "hex", "rgb", "hsl" }) do
	M.validators[unit] = function(val)
		return color.parse(unit, val) ~= nil
	end
end

return M
