--- Parsing and formatting of CSS colors (CSS Color Module Level 4 syntax for
--- hex, rgb()/rgba() and hsl()/hsla()). Pure Lua: no `vim` access.

local M = {}

---@class convert.Color
---@field r number 0-255
---@field g number 0-255
---@field b number 0-255
---@field a number 0-1

---@alias convert.ColorStyle "comma"|"space"

local function clamp(v, lo, hi)
	return math.min(math.max(v, lo), hi)
end

local function round(v, decimals)
	local mult = 10 ^ (decimals or 0)
	return math.floor(v * mult + 0.5) / mult
end

--- Number without a trailing ".0" or trailing zeros.
local function fmt(v)
	if v == math.floor(v) then
		return string.format("%d", v)
	end
	return (string.format("%.4f", v):gsub("0+$", ""))
end

local function trim(s)
	return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

---@param token string
---@return number|nil value, string unit
local function number(token)
	local value, unit = trim(token):match("^([+-]?%d*%.?%d+)([%a%%]*)$")
	return tonumber(value), unit and unit:lower() or ""
end

---@param token string|nil
---@return number|nil
local function alpha(token)
	if token == nil then
		return 1
	end
	local v, unit = number(token)
	if not v then
		return nil
	end
	if unit == "%" then
		v = v / 100
	elseif unit ~= "" then
		return nil
	end
	return clamp(v, 0, 1)
end

--- Splits the inside of rgb()/hsl() into 3 components plus optional alpha.
---@param inner string
---@return string[]|nil parts, string|nil alpha, convert.ColorStyle style
local function split_args(inner)
	local parts = {}
	if inner:find(",") then
		for part in (inner .. ","):gmatch("([^,]*),") do
			table.insert(parts, trim(part))
		end
		if #parts ~= 3 and #parts ~= 4 then
			return nil, nil, "comma"
		end
		return { parts[1], parts[2], parts[3] }, parts[4], "comma"
	end

	local main, a = inner:match("^(.-)/(.*)$")
	main = main or inner
	for part in main:gmatch("%S+") do
		table.insert(parts, part)
	end
	if #parts ~= 3 then
		return nil, nil, "space"
	end
	return parts, a and trim(a), "space"
end

---@param val string e.g. "ff0080" or "f08c" (no "#")
---@return convert.Color|nil
local function parse_hex(val)
	val = val:gsub("^#", "")
	if not val:match("^%x+$") then
		return nil
	end
	if #val == 3 or #val == 4 then
		val = val:gsub("(%x)", "%1%1")
	end
	if #val ~= 6 and #val ~= 8 then
		return nil
	end
	return {
		r = tonumber(val:sub(1, 2), 16),
		g = tonumber(val:sub(3, 4), 16),
		b = tonumber(val:sub(5, 6), 16),
		a = #val == 8 and tonumber(val:sub(7, 8), 16) / 255 or 1,
	}
end

---@param val string e.g. "rgb(255, 0, 0)" or "rgb(255 0 0 / 50%)"
---@return convert.Color|nil, convert.ColorStyle|nil
local function parse_rgb(val)
	local inner = val:match("^%s*[rR][gG][bB][aA]?%((.*)%)%s*$")
	if not inner then
		return nil
	end
	local parts, a, style = split_args(inner)
	if not parts then
		return nil
	end

	local channels = {}
	for i, part in ipairs(parts) do
		local v, unit = number(part)
		if not v then
			return nil
		end
		if unit == "%" then
			v = v * 2.55
		elseif unit ~= "" then
			return nil
		end
		channels[i] = clamp(v, 0, 255)
	end

	local av = alpha(a)
	if not av then
		return nil
	end
	return { r = channels[1], g = channels[2], b = channels[3], a = av }, style
end

local hue_units = {
	[""] = 1,
	deg = 1,
	grad = 0.9,
	rad = 180 / math.pi,
	turn = 360,
}

---@param val string e.g. "hsl(210, 50%, 40%)" or "hsl(210deg 50% 40% / .5)"
---@return convert.Color|nil, convert.ColorStyle|nil
local function parse_hsl(val)
	local inner = val:match("^%s*[hH][sS][lL][aA]?%((.*)%)%s*$")
	if not inner then
		return nil
	end
	local parts, a, style = split_args(inner)
	if not parts then
		return nil
	end

	local h, hunit = number(parts[1])
	if not h or not hue_units[hunit] then
		return nil
	end
	h = (h * hue_units[hunit]) % 360

	local sl = {}
	for i = 2, 3 do
		local v, unit = number(parts[i])
		if not v or (unit ~= "%" and unit ~= "") then
			return nil
		end
		sl[i - 1] = clamp(v, 0, 100) / 100
	end
	local s, l = sl[1], sl[2]

	local av = alpha(a)
	if not av then
		return nil
	end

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
		r, g, b = l, l, l
	else
		local q = l < 0.5 and l * (1 + s) or l + s - l * s
		local p = 2 * l - q
		h = h / 360
		r = hue2rgb(p, q, h + 1 / 3)
		g = hue2rgb(p, q, h)
		b = hue2rgb(p, q, h - 1 / 3)
	end

	return { r = r * 255, g = g * 255, b = b * 255, a = av }, style
end

--- Parses a color value as captured by the matchers.
---@param unit "hex"|"rgb"|"hsl"
---@param val string
---@return convert.Color|nil color, convert.ColorStyle|nil style nil for hex
M.parse = function(unit, val)
	if unit == "hex" then
		return parse_hex(val), nil
	elseif unit == "rgb" then
		return parse_rgb(val)
	elseif unit == "hsl" then
		return parse_hsl(val)
	end
	return nil
end

---@param color convert.Color
---@return number h 0-360, number s 0-100, number l 0-100
local function to_hsl(color)
	local r, g, b = color.r / 255, color.g / 255, color.b / 255
	local max, min = math.max(r, g, b), math.min(r, g, b)
	local h, s, l = 0, 0, (max + min) / 2

	if max ~= min then
		local d = max - min
		s = l > 0.5 and d / (2 - max - min) or d / (max + min)
		if max == r then
			h = (g - b) / d + (g < b and 6 or 0)
		elseif max == g then
			h = (b - r) / d + 2
		else
			h = (r - g) / d + 4
		end
		h = h / 6
	end

	return h * 360, s * 100, l * 100
end

--- Formats a color for the buffer (hex without "#").
---@param unit "hex"|"rgb"|"hsl"
---@param color convert.Color
---@param style? convert.ColorStyle default "comma"
---@return string
M.format = function(unit, color, style)
	local opaque = round(color.a, 3) >= 1
	local a = fmt(round(color.a, 3))

	if unit == "hex" then
		local hex = string.format("%02X%02X%02X", round(color.r), round(color.g), round(color.b))
		if not opaque then
			hex = hex .. string.format("%02X", round(color.a * 255))
		end
		return hex
	end

	local x, y, z, pct
	if unit == "rgb" then
		x, y, z, pct = fmt(round(color.r)), fmt(round(color.g)), fmt(round(color.b)), ""
	elseif unit == "hsl" then
		local h, s, l = to_hsl(color)
		x, y, z, pct = fmt(round(h, 1) % 360), fmt(round(s, 1)), fmt(round(l, 1)), "%"
	else
		error("unknown color format: " .. tostring(unit))
	end

	if style == "space" then
		local body = ("%s %s%s %s%s"):format(x, y, pct, z, pct)
		return opaque and ("%s(%s)"):format(unit, body) or ("%s(%s / %s)"):format(unit, body, a)
	end
	local body = ("%s, %s%s, %s%s"):format(x, y, pct, z, pct)
	return opaque and ("%s(%s)"):format(unit, body) or ("%sa(%s, %s)"):format(unit, body, a)
end

--- Converts between color formats, keeping alpha and comma/space style.
---@param from "hex"|"rgb"|"hsl"
---@param to "hex"|"rgb"|"hsl"
---@param val string
---@return string
M.convert = function(from, to, val)
	local color, style = M.parse(from, val)
	if not color then
		error(("invalid %s color: %s"):format(from, tostring(val)))
	end
	return M.format(to, color, style)
end

return M
