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
	rgb = "%f[%w](rgb%(%s*%d+%s*,%s*%d+%s*,%s*%d+%s*%))",
	hex = "#(%x+)%f[^%w]",
	hsl = "%f[%w](hsl%(%s*%d+%s*,%s*%d+%%%s*,%s*%d+%%%s*%))",
	bin = "%f[%w]0b([01]+)%f[^%w]",
	octal = "%f[%w]0o([0-7]+)%f[^%w]",
	hexadecimal = "%f[%w]0x(%x+)%f[^%w]",
}

-- Extra checks a captured value must pass.
M.validators = {
	hex = function(val)
		return #val == 3 or #val == 6
	end,
}

M.extract = {
	rgb_extract = 'rgb%(%s*(%d+)%s*,%s*(%d+)%s*,%s*(%d+)%s*%)',
	hsl_extract = 'hsl%(%s*(%d+)%s*,%s*(%d+)%%%s*,%s*(%d+)%%%s*%)',
}

return M
