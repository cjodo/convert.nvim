if vim.g.loaded_convert then
	return
end
vim.g.loaded_convert = true

--- Lines to operate on for :ConvertAll, or nil for the whole buffer.
---@param args vim.api.keyset.create_user_command.command_args
---@return { first: integer, last: integer }|nil
local function command_range(args)
	-- `<cmd>ConvertAll<CR>` from Visual mode passes no range: read the live selection.
	local mode = vim.fn.mode()
	if mode == "v" or mode == "V" or mode == "\22" then
		local region = vim.fn.getregionpos(vim.fn.getpos("v"), vim.fn.getpos("."), { type = mode })
		vim.api.nvim_feedkeys(vim.keycode("<Esc>"), "nx", false)
		if #region > 0 then
			return { first = region[1][1][2], last = region[#region][1][2] }
		end
	end
	if args.range > 0 then
		return { first = args.line1, last = args.line2 }
	end
	return nil
end

vim.api.nvim_create_user_command("ConvertFindCurrent", function()
	require("convert").find_current()
end, { desc = "Convert the unit(s) on the current line" })

vim.api.nvim_create_user_command("ConvertFindNext", function()
	require("convert").find_next()
end, { desc = "Jump to and convert the next line containing a unit" })

vim.api.nvim_create_user_command("ConvertAll", function(args)
	require("convert").convert_all(command_range(args))
end, { range = true, desc = "Convert every instance of one unit to another (buffer or range)" })

vim.keymap.set("n", "<Plug>(ConvertFindCurrent)", "<Cmd>ConvertFindCurrent<CR>", { desc = "Convert unit on current line" })
vim.keymap.set("n", "<Plug>(ConvertFindNext)", "<Cmd>ConvertFindNext<CR>", { desc = "Convert next unit" })
vim.keymap.set({ "n", "x" }, "<Plug>(ConvertAll)", "<Cmd>ConvertAll<CR>", { desc = "Convert all of a unit" })
