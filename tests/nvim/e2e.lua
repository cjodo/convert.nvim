-- End-to-end UI checks inside a real (headless) Neovim. Run with `make test-nvim`.
local failures = 0
local function check(name, cond, got)
	if cond then
		print("ok   " .. name)
	else
		failures = failures + 1
		print("FAIL " .. name .. (got ~= nil and ("  got: " .. vim.inspect(got)) or ""))
	end
end
local function feed(keys) vim.api.nvim_feedkeys(vim.keycode(keys), "xt", false) end
local function lines() return vim.api.nvim_buf_get_lines(0, 0, -1, false) end
local function nwins() return #vim.api.nvim_tabpage_list_wins(0) end
local function set(l) vim.api.nvim_buf_set_lines(0, 0, -1, false, l) end
local function eq(name, want, got) check(name, vim.deep_equal(want, got), got) end

--- Pick items in a menu by moving down `n` times, then submit.
local function pick(n)
	for _ = 1, n do feed("j") end
	feed("<CR>")
end

require("convert").setup()
check("setup() without opts", true)
check("commands defined", vim.fn.exists(":ConvertAll") == 2 and vim.fn.exists(":ConvertFindNext") == 2)

-- Popup: sizes
set({ "a { margin: 16px 32px; }" })
vim.api.nvim_win_set_cursor(0, { 1, 0 })
vim.cmd("ConvertFindCurrent")
check("popup opened", nwins() == 2)
eq("popup title", { { "[Convert 16 To]" } }, vim.api.nvim_win_get_config(0).title)
pick(1) -- px, rem
check("popup closed", nwins() == 1)
eq("px -> rem", { "a { margin: 1rem 2rem; }" }, lines())
eq("cursor on end of last converted value", { 1, 20 }, vim.api.nvim_win_get_cursor(0))

-- Popup: same unit is a no-op instead of a crash
set({ "a { margin: 16px; }" })
vim.cmd("ConvertFindCurrent")
pick(0)
eq("px -> px", { "a { margin: 16px; }" }, lines())

-- Popup: colors
set({ "b { color: #ffffff; }" })
vim.cmd("ConvertFindCurrent")
check("popup opens for hex colors", nwins() == 2)
pick(0) -- rgb
eq("hex -> rgb", { "b { color: rgb(255, 255, 255); }" }, lines())
vim.cmd("ConvertFindCurrent")
pick(2) -- rgb, hex, hsl
eq("rgb -> hsl", { "b { color: hsl(0, 0%, 100%); }" }, lines())

set({ "c { color: rgb(255 0 0 / 50%); }" })
vim.cmd("ConvertFindCurrent")
pick(1) -- hex
eq("modern rgb with alpha -> 8 digit hex", { "c { color: #FF000080; }" }, lines())

-- Popup: numbers
set({ "x = 0xff" })
vim.cmd("ConvertFindCurrent")
check("popup opens for numbers", nwins() == 2)
pick(0) -- bin
eq("hexadecimal -> bin", { "x = 0b11111111" }, lines())

-- Popup dismissal
set({ "a { margin: 16px; }" })
vim.cmd("ConvertFindCurrent")
feed("<Esc>")
check("esc closes popup", nwins() == 1)
vim.cmd("ConvertFindCurrent")
vim.cmd("wincmd p")
vim.wait(50)
check("leaving closes popup", nwins() == 1)

-- Base font from html rule
set({ "html { font-size: 10px; }", "a { margin: 20px; }" })
vim.api.nvim_win_set_cursor(0, { 1, 0 })
vim.cmd("ConvertFindNext")
pick(1)
eq("rem uses html font-size", { "html { font-size: 10px; }", "a { margin: 2rem; }" }, lines())

-- ConvertAll. Menu: Colors, rgb, hex, hsl, Size, px, ... (cursor starts on rgb)
local function convert_all_px_to_rem()
	pick(3) -- origin: hex, hsl, px (skips the Size heading)
	pick(4) -- to: hex, hsl, px, rem
end

set({ "a { margin: 16px; }", "b { border: #fff 32px; }" })
vim.cmd("ConvertAll")
check("split opened 2 panes", nwins() == 3)
pick(3)
eq("enter moves focus to right pane", { { "[To Unit]" } }, vim.api.nvim_win_get_config(0).title)
pick(4)
check("split closed", nwins() == 1)
eq("whole buffer, including lines that start with another unit",
	{ "a { margin: 1rem; }", "b { border: #fff 2rem; }" }, lines())

set({ "a { margin: 16px; }", "b { padding: 32px; }" })
vim.cmd("2ConvertAll")
convert_all_px_to_rem()
eq(":2ConvertAll only line 2", { "a { margin: 16px; }", "b { padding: 2rem; }" }, lines())

set({ "a { margin: 16px; }", "b { padding: 32px; }", "c { top: 48px; }" })
vim.keymap.set("x", "<F5>", "<Plug>(ConvertAll)")
vim.api.nvim_win_set_cursor(0, { 2, 0 })
feed("Vj<F5>")
check("visual mode exited", vim.fn.mode() == "n", vim.fn.mode())
convert_all_px_to_rem()
eq("visual selection only", { "a { margin: 16px; }", "b { padding: 2rem; }", "c { top: 3rem; }" }, lines())

vim.cmd("ConvertAll")
vim.cmd("wincmd p")
vim.wait(50)
check("split closes on leaving", nwins() == 1, nwins())

-- Command arguments (no menus)
local notified = {}
local orig_notify = vim.notify
vim.notify = function(msg, level) table.insert(notified, { msg, level }) end

set({ "a { margin: 16px 32px; }" })
vim.api.nvim_win_set_cursor(0, { 1, 0 })
vim.cmd("ConvertFindCurrent rem")
check("FindCurrent {to} opens no popup", nwins() == 1)
eq("FindCurrent {to}", { "a { margin: 1rem 2rem; }" }, lines())

set({ "x", "c { color: #ff0000; }" })
vim.api.nvim_win_set_cursor(0, { 1, 0 })
vim.cmd("ConvertFindNext hsl")
eq("FindNext {to}", { "x", "c { color: hsl(0, 100%, 50%); }" }, lines())

set({ "a { margin: 16px; color: #fff; }", "b { top: 32px; }", "c { left: 48px; }" })
vim.cmd("2,3ConvertAll px rem")
check("ConvertAll {from} {to} opens no menu", nwins() == 1)
eq("range ConvertAll {from} {to}", { "a { margin: 16px; color: #fff; }", "b { top: 2rem; }", "c { left: 3rem; }" }, lines())
vim.cmd("ConvertAll hex rgb")
eq("ConvertAll colors on a mixed line", { "a { margin: 16px; color: rgb(255, 255, 255); }", "b { top: 2rem; }", "c { left: 3rem; }" }, lines())

local before = lines()
notified = {}
vim.cmd("ConvertFindCurrent hsl")
vim.cmd("ConvertAll px")
vim.cmd("ConvertAll px hsl")
vim.cmd("ConvertAll foo rem")
vim.cmd("ConvertAll px rem extra")
eq("invalid arguments change nothing", before, lines())
check("invalid arguments are reported", #notified == 5, notified)
check("errors are ERROR level", vim.iter(notified):all(function(n) return n[2] == vim.log.levels.ERROR end), notified)
vim.notify = orig_notify

-- Completion
local function complete(line) return vim.fn.getcompletion(line, "cmdline") end
eq("complete first unit", { "px", "pt", "pc" }, complete("ConvertAll p"))
eq("complete second unit by type", { "hex", "hsl" }, complete("ConvertAll rgb "))
eq("complete with range", { "rem" }, complete("'<,'>ConvertAll px r"))
eq("no third argument", {}, complete("ConvertAll px rem "))
eq("find commands complete {to}", { "hex", "hsl", "hexadecimal" }, complete("ConvertFindCurrent h"))
eq("find commands take one argument", {}, complete("ConvertFindNext px "))
require("convert").setup({ modes = { "size" } })
eq("completion respects modes", {}, complete("ConvertFindCurrent h"))
require("convert").setup()

vim.cmd("checkhealth convert")
local health = table.concat(lines(), "\n")
check("healthcheck has no errors", health:find("convert.nvim") ~= nil and not health:find("ERROR"))

print(failures == 0 and "ALL PASS" or (failures .. " FAILED"))
vim.cmd(failures == 0 and "qall!" or "cquit!")
