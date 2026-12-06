local calculator = require("convert.calculator")
local base_font = require("convert.parsers.base_font")

local M = {}

--- Converts matches on one line to `to_unit` and puts the cursor on the end
--- of the last converted value. Nothing changes if any conversion fails.
---@param bufnr integer
---@param winid integer
---@param found_units matched[] all on the same row
---@param to_unit string
---@return boolean ok
M.convert_matches = function(bufnr, winid, found_units, to_unit)
	local opts = { base_font = base_font.base_font(bufnr) }

	local converted = {}
	for i, match in ipairs(found_units) do
		local ok, result = pcall(calculator.convert, match.unit, to_unit, match.val, opts)
		if not ok then
			vim.notify("convert.nvim: " .. tostring(result), vim.log.levels.ERROR)
			return false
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
	return true
end

return M
