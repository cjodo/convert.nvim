local Menu = require("convert.ui.menu")
local convert_all = require("convert.convert_all")

local M = {}

local PANE_WIDTH = 38 -- inner width; each pane adds 2 columns of border

---@param config convert.Config
---@param items convert.MenuItem[]
---@param range? { first: integer, last: integer }
M.open_split = function(config, items, range)
	local bufnr = vim.api.nvim_get_current_buf()
	local origin_unit = nil

	local height = math.min(#items, math.max(vim.o.lines - 6, 1))
	local row = math.max(math.floor((vim.o.lines - height - 2) / 2) - 1, 0)
	local col = math.max(math.floor((vim.o.columns - (PANE_WIDTH + 2) * 2) / 2), 0)

	local left, right
	local closing = false
	local function close_all()
		if closing then
			return
		end
		closing = true
		left:close()
		right:close()
	end

	right = Menu.open({
		items = items,
		title = "[To Unit]",
		keymaps = config.keymaps,
		enter = false,
		win_config = { relative = "editor", row = row, col = col + PANE_WIDTH + 2, width = PANE_WIDTH, height = height },
		on_submit = function(item)
			if origin_unit == nil then
				vim.notify("convert.nvim: choose an origin unit first", vim.log.levels.WARN)
				return
			end
			close_all()
			convert_all(bufnr, origin_unit, item.text, range)
		end,
		on_close = close_all,
	})

	left = Menu.open({
		items = items,
		title = "[Origin]",
		keymaps = config.keymaps,
		win_config = { relative = "editor", row = row, col = col, width = PANE_WIDTH, height = height },
		on_change = function(item)
			origin_unit = item.text
		end,
		on_submit = function(item)
			origin_unit = item.text
			right:focus()
		end,
		on_close = close_all,
	})

	-- Dismiss both panes once focus moves to any other window.
	local group = vim.api.nvim_create_augroup("convert.split", { clear = true })
	vim.api.nvim_create_autocmd("WinEnter", {
		group = group,
		callback = function()
			if closing then
				return true -- delete this autocmd
			end
			local win = vim.api.nvim_get_current_win()
			if win ~= left.win and win ~= right.win then
				vim.schedule(close_all)
				return true
			end
		end,
	})
end

return M
