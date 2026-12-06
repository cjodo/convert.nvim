--- Minimal selectable menu built on a native floating window.

local M = {}

local ns = vim.api.nvim_create_namespace("convert.menu")

---@class convert.MenuItem
---@field text string
---@field separator? boolean Non-selectable heading

---@param text string
---@return convert.MenuItem
M.item = function(text)
	return { text = text }
end

---@param text string
---@return convert.MenuItem
M.separator = function(text)
	return { text = text, separator = true }
end

---@class convert.MenuOpts
---@field items convert.MenuItem[]
---@field title string
---@field win_config vim.api.keyset.win_config Position/size fields for nvim_open_win
---@field keymaps convert.Keymaps
---@field enter? boolean Focus the window on open (default true)
---@field on_change? fun(item: convert.MenuItem)
---@field on_submit? fun(item: convert.MenuItem)
---@field on_close? fun()

---@class convert.Menu
---@field buf integer
---@field win integer
---@field items convert.MenuItem[]
---@field private _closed boolean
---@field private _opts convert.MenuOpts
local Menu = {}
Menu.__index = Menu

---@param items convert.MenuItem[]
---@param width integer
---@return string[]
local function render(items, width)
	local lines = {}
	for _, item in ipairs(items) do
		if item.separator then
			local label = "─ " .. item.text .. " "
			local fill = math.max(width - vim.fn.strdisplaywidth(label), 0)
			table.insert(lines, label .. string.rep("─", fill))
		else
			table.insert(lines, " " .. item.text)
		end
	end
	return lines
end

---@param opts convert.MenuOpts
---@return convert.Menu
M.open = function(opts)
	local self = setmetatable({ items = opts.items, _opts = opts, _closed = false }, Menu)

	self.buf = vim.api.nvim_create_buf(false, true)
	vim.bo[self.buf].bufhidden = "wipe"
	vim.bo[self.buf].filetype = "convert_menu"

	local width = opts.win_config.width or 40
	vim.api.nvim_buf_set_lines(self.buf, 0, -1, false, render(opts.items, width))
	for i, item in ipairs(opts.items) do
		if item.separator then
			vim.api.nvim_buf_set_extmark(self.buf, ns, i - 1, 0, { line_hl_group = "Title" })
		end
	end
	vim.bo[self.buf].modifiable = false

	local win_config = vim.tbl_extend("force", {
		style = "minimal",
		border = "rounded",
		title = opts.title,
		title_pos = "center",
		height = #opts.items,
	}, opts.win_config)

	self.win = vim.api.nvim_open_win(self.buf, opts.enter ~= false, win_config)
	vim.wo[self.win].cursorline = true
	vim.wo[self.win].winhighlight = "CursorLine:PmenuSel"

	self:_set_keymaps(opts.keymaps)

	local group = vim.api.nvim_create_augroup("convert.menu." .. self.buf, { clear = true })
	vim.api.nvim_create_autocmd("CursorMoved", {
		group = group,
		buffer = self.buf,
		callback = function()
			self:_on_cursor_moved()
		end,
	})
	vim.api.nvim_create_autocmd({ "WinClosed", "BufWipeout" }, {
		group = group,
		buffer = self.buf,
		callback = function()
			self:close()
		end,
	})

	self:select(self:_next_index(0, 1))
	return self
end

---@param index integer
---@param step integer 1 or -1
---@return integer
function Menu:_next_index(index, step)
	local n = #self.items
	for _ = 1, n do
		index = ((index - 1 + step) % n) + 1
		if not self.items[index].separator then
			return index
		end
	end
	return index
end

---@return integer
function Menu:current_index()
	return vim.api.nvim_win_get_cursor(self.win)[1]
end

---@return convert.MenuItem
function Menu:current()
	return self.items[self:current_index()]
end

---@param index integer
function Menu:select(index)
	if self._closed or not vim.api.nvim_win_is_valid(self.win) then
		return
	end
	vim.api.nvim_win_set_cursor(self.win, { index, 0 })
	-- CursorMoved only fires for the current window, and only later; notify now.
	self:_on_cursor_moved()
end

function Menu:_on_cursor_moved()
	local index = self:current_index()
	local item = self.items[index]
	if item.separator then
		-- Landed on a heading (mouse, gg, G, ...): skip past it.
		local step = (self._last_index and self._last_index > index) and -1 or 1
		return self:select(self:_next_index(index, step))
	end
	if index ~= self._last_index then
		self._last_index = index
		if self._opts.on_change then
			self._opts.on_change(item)
		end
	end
end

function Menu:focus()
	if vim.api.nvim_win_is_valid(self.win) then
		vim.api.nvim_set_current_win(self.win)
	end
end

function Menu:close()
	if self._closed then
		return
	end
	self._closed = true
	pcall(vim.api.nvim_del_augroup_by_name, "convert.menu." .. self.buf)
	if vim.api.nvim_win_is_valid(self.win) then
		vim.api.nvim_win_close(self.win, true)
	end
	if self._opts.on_close then
		self._opts.on_close()
	end
end

---@param keymaps convert.Keymaps
function Menu:_set_keymaps(keymaps)
	local actions = {
		focus_next = function()
			self:select(self:_next_index(self:current_index(), 1))
		end,
		focus_prev = function()
			self:select(self:_next_index(self:current_index(), -1))
		end,
		close = function()
			self:close()
		end,
		submit = function()
			if self._opts.on_submit then
				self._opts.on_submit(self:current())
			end
		end,
	}

	for action, keys in pairs(keymaps) do
		local fn = actions[action]
		if fn then
			for _, lhs in ipairs(type(keys) == "table" and keys or { keys }) do
				vim.keymap.set("n", lhs, fn, { buffer = self.buf, nowait = true, desc = "convert: " .. action })
			end
		end
	end
end

return M
