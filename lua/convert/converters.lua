local patterns = require("convert.patterns")
local utils = require("convert.utils")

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

local function hex_to_rgb(val)
	local str = tostring(val)
	local hex = str:gsub("#", "")

	if #hex == 3 then
		local r = tonumber(hex:sub(1, 1) .. hex:sub(1, 1), 16)
		local g = tonumber(hex:sub(2, 2) .. hex:sub(2, 2), 16)
		local b = tonumber(hex:sub(3, 3) .. hex:sub(3, 3), 16)
		return string.format("rgb(%d, %d, %d)", r, g, b)
	end

	local r = tonumber(hex:sub(1, 2), 16)
	local g = tonumber(hex:sub(3, 4), 16)
	local b = tonumber(hex:sub(5, 6), 16)
	return string.format("rgb(%d, %d, %d)", r, g, b)
end

---@param hsl string
local function hsl_to_rgb(hsl)
	local h, s, l = hsl:match(patterns.extract.hsl_extract)
	h = tonumber(h) / 360
	s = tonumber(s) / 100
	l = tonumber(l) / 100

	local function hue2rgb(p, q, t)
		if t < 0 then t = t + 1 end
		if t > 1 then t = t - 1 end
		if t < 1 / 6 then return p + (q - p) * 6 * t end
		if t < 1 / 2 then return q end
		if t < 2 / 3 then return p + (q - p) * (2 / 3 - t) * 6 end
		return p
	end

	local r, g, b
	if s == 0 then
		r, g, b = l, l, l -- achromatic
	else
		local q = l < 0.5 and l * (1 + s) or l + s - l * s
		local p = 2 * l - q
		r = hue2rgb(p, q, h + 1 / 3)
		g = hue2rgb(p, q, h)
		b = hue2rgb(p, q, h - 1 / 3)
	end

	return string.format("rgb(%d, %d, %d)", utils.round(r * 255), utils.round(g * 255), utils.round(b * 255))
end

local function rgb_to_hex(rgb)
	local r, g, b = rgb:match(patterns.extract.rgb_extract)
	local hex = string.format("%02X%02X%02X", tonumber(r), tonumber(g), tonumber(b))
	return hex
end

local function rgb_to_hsl(val)
	local r, g, b = val:match(patterns.extract.rgb_extract)
	r = tonumber(r) / 255
	g = tonumber(g) / 255
	b = tonumber(b) / 255

	local max = math.max(r, g, b)
	local min = math.min(r, g, b)
	local h, s, l = 0, 0, (max + min) / 2

	if max ~= min then
		local d = max - min
		s = l > 0.5 and d / (2 - max - min) or d / (max + min)
		if max == r then
			h = (g - b) / d + (g < b and 6 or 0)
		elseif max == g then
			h = (b - r) / d + 2
		elseif max == b then
			h = (r - g) / d + 4
		end
		h = h / 6
	end

	return string.format("hsl(%d, %d%%, %d%%)", utils.round(h * 360), utils.round(s * 100), utils.round(l * 100))
end

converters.hex = {
	rgb = hex_to_rgb,
	hsl = function(val)
		local rgb = hex_to_rgb(val)
		return rgb_to_hsl(rgb)
	end
}

converters.rgb = {
	hex = rgb_to_hex,
	hsl = rgb_to_hsl,
}

converters.hsl = {
	rgb = hsl_to_rgb,
	hex = function(val)
		local rgb = hsl_to_rgb(val)
		return rgb_to_hex(rgb)
	end
}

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
