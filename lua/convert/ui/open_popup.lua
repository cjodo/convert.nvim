local Menu = require("convert.ui.menu")
local calculator = require("convert.calculator")
local utils = require("convert.utils")
local units = require("convert.units")
local config = require("convert.config")
local base_font = require("convert.parsers.base_font")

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
	elseif utils.contains(units.number_units, from_unit) then
		items = to_items(units.number_units)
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
			local opts = { base_font = base_font.base_font(bufnr) }

			-- Convert everything first so a failure leaves the line untouched.
			local converted = {}
			for i, match in ipairs(found_units) do
				local ok, result = pcall(calculator.convert, from_unit, to_unit, match.val, opts)
				if not ok then
					vim.notify("convert.nvim: " .. tostring(result), vim.log.levels.ERROR)
					return
				end
				converted[i] = result
			end

			-- Replace right to left so earlier columns stay valid.
			for i = #found_units, 1, -1 do
				local pos = found_units[i].pos
				vim.api.nvim_buf_set_text(bufnr, pos.row - 1, pos.start_col - 1, pos.row - 1, pos.end_col, { converted[i] })
			end

			-- Cursor on the last character of the last converted value.
			local last = found_units[#found_units]
			local shift = 0
			for i = 1, #found_units - 1 do
				local pos = found_units[i].pos
				shift = shift + #converted[i] - (pos.end_col - pos.start_col + 1)
			end
			local col = last.pos.start_col - 1 + shift + #converted[#converted] - 1
			vim.api.nvim_win_set_cursor(winid, { last.pos.row, col })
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
