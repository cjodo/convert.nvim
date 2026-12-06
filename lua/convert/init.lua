local utils = require("convert.utils")
local config = require("convert.config")
local units = require("convert.units")

local M = {}

---@param opts? convert.Config
M.setup = function(opts)
	config.setup(opts)
end

---@param msg string
local function err(msg)
	vim.notify("convert.nvim: " .. msg, vim.log.levels.ERROR)
end

--- Checks that `to` is a known unit of the same type as `from`.
---@param from string
---@param to string
---@return boolean
local function compatible(from, to)
	local to_type = units.type_of(to)
	if not to_type then
		err(("unknown unit '%s'"):format(to))
		return false
	end
	local from_type = units.type_of(from)
	if from_type ~= to_type then
		err(("cannot convert %s (%s) to %s (%s)"):format(from, tostring(from_type), to, to_type))
		return false
	end
	return true
end

--- Converts the found units to `to`, or opens the popup when `to` is nil.
---@param found_units matched[]
---@param to? string
local function convert_or_prompt(found_units, to)
	if to == nil then
		require("convert.ui.open_popup").open_win(found_units)
	elseif compatible(found_units[1].unit, to) then
		require("convert.apply").convert_matches(0, 0, found_units, to)
	end
end

---@param to? string Target unit; prompts when nil
M.find_next = function(to)
	local cursor_pos = utils.get_cursor_pos()
	local lines = vim.api.nvim_buf_get_lines(0, 0, -1, true)

	for row = cursor_pos.row + 1, #lines do
		local found_units = utils.find_all_units_in_line(lines[row], row)

		if found_units ~= nil then
			vim.api.nvim_win_set_cursor(0, { row, found_units[1].pos.start_col - 1 })
			convert_or_prompt(found_units, to)
			return
		end
	end
end

---@param to? string Target unit; prompts when nil
M.find_current = function(to)
	local cursor_pos = utils.get_cursor_pos()
	local found_units = utils.find_all_units_in_line(vim.api.nvim_get_current_line(), cursor_pos.row)

	if found_units ~= nil and #found_units > 0 then
		vim.api.nvim_win_set_cursor(0, { cursor_pos.row, found_units[1].pos.start_col - 1 })
		convert_or_prompt(found_units, to)
	end
end

---@param range? { first: integer, last: integer } 1-based inclusive line range; whole buffer when nil
---@param from? string
---@param to? string Both from and to skip the menu
M.convert_all = function(range, from, to)
	if from or to then
		if not (from and to) then
			return err("ConvertAll takes no arguments or both {from} and {to}")
		end
		if not units.type_of(from) then
			return err(("unknown unit '%s'"):format(from))
		end
		if compatible(from, to) then
			require("convert.convert_all")(vim.api.nvim_get_current_buf(), from, to, range)
		end
		return
	end

	local Menu = require("convert.ui.menu")
	local headings = { color = "Colors", size = "Size", number = "Numbers" }
	local units_menu = {}

	for _, type in ipairs(units.types) do
		if utils.contains(config.options.modes, type) then
			table.insert(units_menu, Menu.separator(headings[type]))
			vim.list_extend(units_menu, vim.tbl_map(Menu.item, units.by_type[type]))
		end
	end

	require("convert.ui.open_split").open_split(config.options, units_menu, range)
end

--- Command-line completion for unit arguments.
---@param arglead string
---@param cmdline string
---@param cursorpos integer
---@return string[]
M.complete = function(arglead, cmdline, cursorpos)
	local before = cmdline:sub(1, cursorpos)
	local args = vim.split(before:match("^.-Convert%a*!?%s+(.*)$") or "", "%s+")
	local candidates = units.enabled(config.options.modes)

	-- ConvertAll takes {from} {to}; the find commands take only {to}.
	local max_args = before:match("ConvertAll") and 2 or 1
	if #args > max_args then
		return {}
	end

	-- Second ConvertAll argument: only units of the first one's type.
	if #args == 2 then
		local type = units.type_of(args[1])
		candidates = vim.tbl_filter(function(u)
			return u ~= args[1] and units.type_of(u) == type
		end, candidates)
	end

	return vim.tbl_filter(function(u)
		return vim.startswith(u, arglead)
	end, candidates)
end

return M
