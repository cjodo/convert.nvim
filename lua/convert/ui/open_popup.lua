local Menu = require("convert.ui.menu")
local units = require("convert.units")
local config = require("convert.config")
local apply = require("convert.apply")

local M = {}

--- Opens popup window for convert in a single line
---@param found_units matched[]
M.open_win = function(found_units)
	if not found_units or #found_units == 0 then
		return
	end

	local type = units.type_of(found_units[1].unit)
	if not type then
		return
	end

	local bufnr = vim.api.nvim_get_current_buf()
	local winid = vim.api.nvim_get_current_win()

	local menu
	menu = Menu.open({
		items = vim.tbl_map(Menu.item, units.by_type[type]),
		title = "[Convert " .. found_units[1].val .. " To]",
		keymaps = config.options.keymaps,
		win_config = {
			relative = "cursor",
			row = 1,
			col = 0,
			width = 40,
		},
		on_submit = function(item)
			menu:close()
			apply.convert_matches(bufnr, winid, found_units, item.text)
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
