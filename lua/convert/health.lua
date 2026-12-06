local M = {}

M.check = function()
	vim.health.start("convert.nvim")

	if vim.fn.has("nvim-0.11") == 1 then
		vim.health.ok("Neovim " .. tostring(vim.version()))
	else
		vim.health.error("Neovim 0.11+ is required", "Upgrade Neovim")
	end

	local options = require("convert.config").options
	local known = { color = true, size = true, number = true }
	for _, mode in ipairs(options.modes) do
		if known[mode] then
			vim.health.ok("mode: " .. mode)
		else
			vim.health.warn("unknown mode: " .. tostring(mode), 'Valid modes are "color", "size" and "number"')
		end
	end

	for _, action in ipairs({ "focus_next", "focus_prev", "close", "submit" }) do
		if not options.keymaps[action] or #options.keymaps[action] == 0 then
			vim.health.warn("no keys mapped for menu action: " .. action)
		end
	end
end

return M
