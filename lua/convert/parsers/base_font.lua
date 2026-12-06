local M = {}

M.default_size = 16

-- rem is relative to the root element, so only rules that target it count.
local root_selectors = {
	["html"] = true,
	[":root"] = true,
	["*"] = true,
}

-- px per unit of a root font-size; relative units resolve against the
-- browser default of 16px.
local px_per = {
	px = 1,
	[""] = 1,
	rem = M.default_size,
	em = M.default_size,
	["%"] = M.default_size / 100,
	pt = 96 / 72,
}

---@param s string
---@return string
local function trim(s)
	return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

---@param selector_text string e.g. "html, body"
---@return boolean
local function targets_root(selector_text)
	for selector in selector_text:gmatch("[^,]+") do
		if root_selectors[trim(selector)] then
			return true
		end
	end
	return false
end

--- Root font size in px declared in CSS text; the last matching declaration
--- wins, as in the cascade. Rules nested in at-rules (@media) are ignored.
---@param text string
---@return number
M.parse = function(text)
	text = text:gsub("/%*.-%*/", "") -- strip comments
	local size = M.default_size

	for selector, block in text:gmatch("([^{}]*)(%b{})") do
		if targets_root(selector) then
			for value, unit in block:gmatch("font%-size%s*:%s*([%d%.]+)%s*([%a%%]*)") do
				local factor = px_per[unit:lower()]
				if factor and tonumber(value) then
					size = tonumber(value) * factor
				end
			end
		end
	end

	return size
end

--- Root font size in px for a buffer.
---@param bufnr? integer default current buffer
---@return number
M.base_font = function(bufnr)
	local lines = vim.api.nvim_buf_get_lines(bufnr or 0, 0, -1, false)
	return M.parse(table.concat(lines, "\n"))
end

return M
