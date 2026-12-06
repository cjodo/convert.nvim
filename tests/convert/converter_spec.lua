local convert = require("convert.converters")
local utils = require("convert.utils")

-- The same length expressed in every size unit (base font 16px).
local size_values = {
	px = 16,
	rem = 1,
	['in'] = 0.17,
	cm = 0.42,
	mm = 4.23,
	pc = 1,
	pt = 12,
}

describe("Size conversions", function()
	for from, value in pairs(size_values) do
		for to, expected in pairs(size_values) do
			if from ~= to and from ~= "in" and from ~= "cm" and from ~= "mm" then
				it(("converts %s to %s"):format(from, to), function()
					assert.are.equal(expected, utils.round(convert(from, to, value), 2))
				end)
			end
		end
	end

	it("round-trips absolute units exactly", function()
		assert.are.equal(96, utils.round(convert("in", "px", 1), 6))
		assert.are.equal(2.54, utils.round(convert("in", "cm", 1), 6))
		assert.are.equal(10, utils.round(convert("cm", "mm", 1), 6))
		assert.are.equal(72, utils.round(convert("in", "pt", 1), 6))
	end)

	it("uses the base font for rem", function()
		assert.are.equal(2, convert("px", "rem", 20, { base_font = 10 }))
		assert.are.equal(20, convert("rem", "px", 2, { base_font = 10 }))
		assert.are.equal(1, convert("px", "rem", 16))
	end)
end)

describe("Number conversions", function()
	-- 341 in each base, without prefixes (the matchers strip them)
	local values = { bin = "101010101", hexadecimal = "155", octal = "525" }

	for from, value in pairs(values) do
		for to, expected in pairs(values) do
			if from ~= to then
				it(("converts %s to %s"):format(from, to), function()
					assert.are.equal(expected, convert(from, to, value))
				end)
			end
		end
	end
end)

describe("Color conversions", function()
	it("hex to rgb", function()
		assert.are.equal("rgb(255, 0, 128)", convert("hex", "rgb", "ff0080"))
		assert.are.equal("rgb(255, 255, 255)", convert("hex", "rgb", "fff"))
	end)

	it("rgb to hex", function()
		assert.are.equal("FF0080", convert("rgb", "hex", "rgb(255, 0, 128)"))
		assert.are.equal("0A0B0C", convert("rgb", "hex", "rgb(10,11,12)"))
	end)

	it("rgb to hsl and back", function()
		assert.are.equal("hsl(0, 100%, 50%)", convert("rgb", "hsl", "rgb(255, 0, 0)"))
		assert.are.equal("rgb(255, 0, 0)", convert("hsl", "rgb", "hsl(0, 100%, 50%)"))
		assert.are.equal("hsl(210, 50%, 40%)", convert("hex", "hsl", "336699"))
	end)

	it("rounds hsl to rgb instead of truncating", function()
		-- 50% gray is 127.5 per channel
		assert.are.equal("rgb(128, 128, 128)", convert("hsl", "rgb", "hsl(0, 0%, 50%)"))
	end)
end)

describe("Unknown conversions", function()
	it("errors", function()
		assert.has_error(function()
			convert("px", "rgb", 1)
		end)
	end)
end)
