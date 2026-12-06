local utils = require("convert.utils")
local color = require("convert.color")

local converters = {}

-- Size units convert through px, using CSS absolute-unit definitions
-- (1in = 96px = 2.54cm = 72pt = 6pc). rem depends on the root font size.

---@class convert.ConvertOpts
---@field base_font? number Root font size in px used for rem (default 16)

---@type table<string, fun(opts: convert.ConvertOpts): number>
local px_per = {
	px = function() return 1 end,
	rem = function(opts) return opts.base_font or 16 end,
	['in'] = function() return 96 end,
	cm = function() return 96 / 2.54 end,
	mm = function() return 96 / 25.4 end,
	pt = function() return 96 / 72 end,
	pc = function() return 96 / 6 end,
}

for from in pairs(px_per) do
	converters[from] = {}
	for to in pairs(px_per) do
		if from ~= to then
			converters[from][to] = function(val, opts)
				opts = opts or {}
				return tonumber(val) * px_per[from](opts) / px_per[to](opts)
			end
		end
	end
end

for _, from in ipairs({ "hex", "rgb", "hsl" }) do
	converters[from] = {}
	for _, to in ipairs({ "hex", "rgb", "hsl" }) do
		if from ~= to then
			converters[from][to] = function(val)
				return color.convert(from, to, val)
			end
		end
	end
end

converters.bin = {
	hexadecimal = function(val)
		local decimal = tonumber(val, 2)
		if not decimal then
			error("invalid bin string: " .. val, 1)
		end

		return string.format("%X", decimal)
	end,

	octal = function (val)
		local decimal = tonumber(val, 2)
		if not decimal then
			error("invalid bin string: " .. val, 1)
			return
		end

		local octal = ""
		while decimal > 0 do
			local remainder = decimal % 8
			octal = remainder .. octal
			decimal = math.floor(decimal / 8)
		end

		return octal == "" and "0" or octal
	end
}

converters.hexadecimal = {
	bin = function (val)
		return utils.num_convert(val, 16, 2)
	end,
	octal = function (val)
		return utils.num_convert(val, 16, 8)
	end
}

converters.octal = {
	bin = function (val)
		return utils.num_convert(val, 8, 2)
	end,
	hexadecimal = function (val)
		local decimal = tonumber(val, 8)
		return string.format("%X", decimal)
	end,
}


---@param from string
---@param to string
---@param val number|string
---@param opts? convert.ConvertOpts
local function convert(from, to, val, opts)
	if converters[from] and converters[from][to] then
		return converters[from][to](val, opts)
	else
		error("Converter from " .. from .. " to " .. to .. " not found")
	end
end

return convert
