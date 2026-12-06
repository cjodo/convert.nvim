local patterns = require("convert.patterns")

---@generic T
---@param fn fun(v: T): boolean
---@param list T[]
---@return T[]
local function filter(fn, list)
	local out = {}
	for _, v in ipairs(list) do
		if fn(v) then table.insert(out, v) end
	end
	return out
end

local M = {}

---@class cursor_pos
---@field	row integer
---@field col integer

--- current cursor pos in active buffer
---@return cursor_pos
M.get_cursor_pos = function()
	local pos = vim.api.nvim_win_get_cursor(0)
	---@type cursor_pos
	return { row = pos[1], col = pos[2] }
end


---full matched string position
---@class matched_pos
---@field row integer
---@field start_col integer 1-based, inclusive
---@field end_col integer 1-based, inclusive

---@class matched
---@field unit string
---@field val number|string number for size units, string otherwise
---@field pos matched_pos

local size_units = require("convert.units").size_units

--- Every unit match in a line, ordered by column.
---@param line string
---@param row integer
---@return matched[]
M.find_units = function(line, row)
	local results = {}

	for unit, pattern in pairs(patterns.matchers) do
		local valid = patterns.validators[unit]
		local start_pos = 1
		while start_pos <= #line do
			local s, e, val = line:find(pattern, start_pos)
			if s == nil then break end

			if not valid or valid(val) then
				table.insert(results, {
					unit = unit,
					val = M.contains(size_units, unit) and tonumber(val) or val,
					pos = { row = row, start_col = s, end_col = e },
				})
			end

			start_pos = e + 1
		end
	end

	table.sort(results, function(a, b)
		if a.pos.start_col ~= b.pos.start_col then
			return a.pos.start_col < b.pos.start_col
		end
		return a.unit < b.unit
	end)
	return results
end

--- Matches of the line's first unit (leftmost match), or nil if there are none.
---@param line string
---@param row integer
---@return matched[] | nil
M.find_all_units_in_line = function(line, row)
	local all = M.find_units(line, row)
	if #all == 0 then
		return nil
	end

	local unit = all[1].unit
	return filter(function(m) return m.unit == unit end, all)
end

---@param num number
---@param numDecimalPlaces number
M.round = function(num, numDecimalPlaces)
	local mult = 10 ^ (numDecimalPlaces or 0)
	return math.floor(num * mult + 0.5) / mult
end

--- Formats a number without a trailing ".0" (Lua 5.3+ prints floats that way).
---@param num number
---@return string
M.format_number = function(num)
	if num == math.floor(num) then
		return string.format("%d", num)
	end
	return (string.format("%.4f", num):gsub("0+$", ""))
end

M.contains = function(table, value)
	for _, v in ipairs(table) do
		if v == value then
			return true
		end
	end
	return false
end

M.get_file_extension = function(url)
	return url:match("^.+(%..+)$")
end


M.merge = function (t1, t2)
	local result = {}
	for _, v in ipairs(t1) do
		table.insert(result, v)
	end
	for _, v in ipairs(t2) do
		table.insert(result, v)
	end
	return result
end

---Converts a base num to a base^to num
---@param num integer
---@param base integer
---@param to integer
---@return string | nil
M.num_convert = function (num, base, to)
	local decimal = tonumber(num, base)
	if not decimal then
		error("invalid base " .. base .. " string")
		return nil
	end

	local ret = ""
	while decimal > 0 do
		local remainder = decimal % to
		ret = remainder .. ret
		decimal = math.floor(decimal / to)
	end

	return ret == "" and "0" or ret
end

return M
