local Menu = require("convert.ui.menu")
local calculator = require("convert.calculator")
local utils = require("convert.utils")
local units = require("convert.units")
local config = require("convert.config")

local M = {}

---@param list string[]
---@return convert.MenuItem[]
local function to_items(list)
	return vim.tbl_map(Menu.item, list)
end

--- Opens popup window for convert in a single line
---@param found_units matched[]
M.open_win = function(found_units)
	if not found_units or #found_units == 0 then
		return
	end

	local from_unit = found_units[1].unit
	local from_val = found_units[1].val

	local items
	if utils.contains(units.color_units, from_unit) then
		items = to_items(units.color_units)
	elseif utils.contains(units.size_units, from_unit) then
		items = to_items(units.size_units)
	else
		return
	end

	local bufnr = vim.api.nvim_get_current_buf()
	local winid = vim.api.nvim_get_current_win()

	local menu
	menu = Menu.open({
		items = items,
		title = "[Convert " .. from_val .. " To]",
		keymaps = config.options.keymaps,
		win_config = {
			relative = "cursor",
			row = 1,
			col = 0,
			width = 40,
		},
		on_submit = function(item)
			menu:close()
			local to_unit = item.text

			for i = #found_units, 1, -1 do
				local match = found_units[i]
				if match.unit == from_unit then
					local converted = calculator.convert(from_unit, to_unit, tonumber(match.val))
					vim.api.nvim_buf_set_text(
						bufnr,
						match.pos.row - 1,
						match.pos.start_col - 1,
						match.pos.row - 1,
						match.pos.end_col,
						{ converted }
					)
				end
			end

			-- Move cursor to end of last converted unit
			local last = found_units[#found_units]
			vim.api.nvim_win_set_cursor(winid, { last.pos.row, last.pos.end_col + #to_unit })
		end,
	})

	-- Dismiss when focus leaves the popup.
	vim.api.nvim_create_autocmd("WinLeave", {
		buffer = menu.buf,
		once = true,
		callback = function()
			vim.schedule(function()
				menu:close()
			end)
		end,
	})
end

return M
