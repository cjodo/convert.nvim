local utils = require("convert.utils")

---@return string|nil unit, any val
local function first(line)
	local found = utils.find_all_units_in_line(line, 1)
	if found then
		return found[1].unit, found[1].val
	end
end

describe("Unit detection", function()
	local cases = {
		{ "rgb(20, 20, 20)", "rgb", "rgb(20, 20, 20)" },
		{ "rgb(20,20,20)", "rgb", "rgb(20,20,20)" },
		{ "hsl(200, 30%, 30%)", "hsl", "hsl(200, 30%, 30%)" },
		{ "#feefff", "hex", "feefff" },
		{ "#fff;", "hex", "fff" },
		{ "20px", "px", 20 },
		{ "1.5rem", "rem", 1.5 },
		{ "20cm", "cm", 20 },
		{ "20mm", "mm", 20 },
		{ "20in", "in", 20 },
		{ "20pt", "pt", 20 },
		{ "2pc", "pc", 2 },
		{ "0b101", "bin", "101" },
		{ "0xff", "hexadecimal", "ff" },
		{ "0o17", "octal", "17" },
	}

	for _, case in ipairs(cases) do
		it("matches " .. case[1], function()
			local unit, val = first(case[1])
			assert.are.equal(case[2], unit)
			assert.are.equal(case[3], val)
		end)
	end

	it("returns nil when nothing matches", function()
		assert.is_nil(utils.find_all_units_in_line("display: flex;", 1))
	end)

	it("does not match inside words", function()
		assert.is_nil(first("h2in: x"))
		assert.is_nil(first("margin: auto"))
		assert.is_nil(first("16pxs"))
		assert.is_nil(first("a0xff"))
	end)

	it("accepts 3, 4, 6 and 8 digit hex colors only", function()
		assert.are.equal("abcd", select(2, first("#abcd")))
		assert.are.equal("abcdef12", select(2, first("#abcdef12")))
		assert.is_nil(first("#abcde"))
		assert.is_nil(first("#ab"))
		assert.is_nil(first("#abcdefg"))
	end)

	it("matches modern color syntax", function()
		local modern = {
			{ "rgba(255, 0, 0, 0.5)", "rgb" },
			{ "rgb(255 0 0 / 50%)", "rgb" },
			{ "rgb(100%, 0%, 0%)", "rgb" },
			{ "RGB(1, 2, 3)", "rgb" },
			{ "hsla(120, 50%, 50%, .3)", "hsl" },
			{ "hsl(120deg 50% 50%)", "hsl" },
			{ "hsl(0.5turn, 50%, 50%)", "hsl" },
			{ "hsl(210.5, 50.2%, 40%)", "hsl" },
		}
		for _, case in ipairs(modern) do
			local unit, val = first("color: " .. case[1] .. ";")
			assert.are.equal(case[2], unit, case[1])
			assert.are.equal(case[1], val)
		end
	end)

	it("rejects malformed color functions", function()
		assert.is_nil(first("rgb(1, 2)"))
		assert.is_nil(first("rgb(a, b, c)"))
		assert.are_not.equal("hsl", first("hsl(1px 2% 3%)"))
		assert.is_nil(first("rgb(var(--r), 0, 0)"))
	end)

	it("ignores unsupported units", function()
		assert.is_nil(first("1em 2ch"))
		assert.are.equal("px", first("1em 16px"))
	end)

	it("infers the leftmost unit", function()
		for _ = 1, 20 do -- pairs() order must not matter
			assert.are.equal("hex", first("border: #fff 1px solid"))
			assert.are.equal("px", first("border: 1px solid #fff"))
		end
	end)

	it("returns every match of the inferred unit with positions", function()
		local found = utils.find_all_units_in_line("margin: 16px 2rem 32px;", 7)
		assert.are.equal(2, #found)
		assert.are.same({ row = 7, start_col = 9, end_col = 12 }, found[1].pos)
		assert.are.same({ row = 7, start_col = 19, end_col = 22 }, found[2].pos)
	end)

	it("find_units returns all units ordered by column", function()
		local found = utils.find_units("a: 1px #fff 2rem", 1)
		local units = {}
		for _, m in ipairs(found) do table.insert(units, m.unit) end
		assert.are.same({ "px", "hex", "rem" }, units)
	end)
end)
