---@class convert.Keymaps
---@field focus_next string[]
---@field focus_prev string[]
---@field close string[]
---@field submit string[]

---@class convert.Config
---@field keymaps convert.Keymaps
---@field modes ("color"|"size"|"number")[]

---@type convert.Config
local defaults = {
	keymaps = {
		focus_next = { "j", "<Down>", "<Tab>" },
		focus_prev = { "k", "<Up>", "<S-Tab>" },
		close = { "<Esc>", "<C-c>", "qq" },
		submit = { "<CR>", "<Space>" },
	},
	modes = { "color", "size", "number" },
}

local M = {}

---@type convert.Config
M.options = vim.deepcopy(defaults)

---@param opts? convert.Config
M.setup = function(opts)
	vim.validate("opts", opts, "table", true)
	opts = opts or {}
	vim.validate("opts.keymaps", opts.keymaps, "table", true)
	vim.validate("opts.modes", opts.modes, "table", true)

	-- Lists replace the defaults rather than merging index-by-index.
	M.options = vim.tbl_extend("force", vim.deepcopy(defaults), {
		keymaps = vim.tbl_extend("force", defaults.keymaps, opts.keymaps or {}),
		modes = opts.modes or defaults.modes,
	})
end

return M
