local utils = require("convert.utils")
local config = require("convert.config")
local Menu = require("convert.ui.menu")

local M = {}

---@param opts? convert.Config
M.setup = function(opts)
	config.setup(opts)
end

M.find_next = function()
	local cursor_pos = utils.get_cursor_pos()
	local lines = vim.api.nvim_buf_get_lines(0, 0, -1, true)

	for row = cursor_pos.row + 1, #lines do
		local found_units = utils.find_all_units_in_line(lines[row], row)

		if found_units ~= nil then
			vim.api.nvim_win_set_cursor(0, { row, found_units[1].pos.start_col - 1 })
			require("convert.ui.open_popup").open_win(found_units)
			return
		end
	end
end

M.find_current = function()
	local cursor_pos = utils.get_cursor_pos()
	local found_units = utils.find_all_units_in_line(vim.api.nvim_get_current_line(), cursor_pos.row)

	if found_units ~= nil and #found_units > 0 then
		vim.api.nvim_win_set_cursor(0, { cursor_pos.row, found_units[1].pos.start_col - 1 })
		require("convert.ui.open_popup").open_win(found_units)
	end
end

---@param range? { first: integer, last: integer } 1-based inclusive line range; whole buffer when nil
M.convert_all = function(range)
	local modes = config.options.modes
	local units_menu = {}

	if utils.contains(modes, "color") then
		table.insert(units_menu, Menu.separator("Colors"))
		table.insert(units_menu, Menu.item("rgb"))
		table.insert(units_menu, Menu.item("hex"))
		table.insert(units_menu, Menu.item("hsl"))
	end

	if utils.contains(modes, "size") then
		table.insert(units_menu, Menu.separator("Size"))
		table.insert(units_menu, Menu.item("px"))
		table.insert(units_menu, Menu.item("rem"))
		table.insert(units_menu, Menu.item("cm"))
		table.insert(units_menu, Menu.item("in"))
		table.insert(units_menu, Menu.item("mm"))
		table.insert(units_menu, Menu.item("pt"))
		table.insert(units_menu, Menu.item("pc"))
	end

	if utils.contains(modes, "number") then
		table.insert(units_menu, Menu.separator("Numbers"))
		table.insert(units_menu, Menu.item("bin"))
		table.insert(units_menu, Menu.item("hexadecimal"))
		table.insert(units_menu, Menu.item("octal"))
	end

	require("convert.ui.open_split").open_split(config.options, units_menu, range)
end

return M
