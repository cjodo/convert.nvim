local color = require("convert.color")
local convert = color.convert

describe("color.convert", function()
	it("keeps legacy comma output for opaque colors", function()
		assert.are.equal("rgb(255, 0, 128)", convert("hex", "rgb", "ff0080"))
		assert.are.equal("hsl(210, 50%, 40%)", convert("hex", "hsl", "336699"))
		assert.are.equal("FF0080", convert("rgb", "hex", "rgb(255, 0, 128)"))
	end)

	it("expands short hex", function()
		assert.are.equal("rgb(255, 255, 255)", convert("hex", "rgb", "fff"))
		assert.are.equal("rgba(255, 0, 0, 0.533)", convert("hex", "rgb", "f008"))
	end)

	it("reads and writes alpha in hex", function()
		assert.are.equal("rgba(255, 0, 128, 0.502)", convert("hex", "rgb", "ff008080"))
		assert.are.equal("FF008080", convert("rgb", "hex", "rgba(255, 0, 128, 0.5)"))
		assert.are.equal("FF0080", convert("rgb", "hex", "rgba(255, 0, 128, 1)"))
	end)

	it("keeps alpha between rgb and hsl", function()
		assert.are.equal("hsla(0, 100%, 50%, 0.5)", convert("rgb", "hsl", "rgba(255, 0, 0, .5)"))
		assert.are.equal("rgba(255, 0, 0, 0.25)", convert("hsl", "rgb", "hsla(0, 100%, 50%, 25%)"))
	end)

	it("keeps space-separated syntax", function()
		assert.are.equal("hsl(0 100% 50%)", convert("rgb", "hsl", "rgb(255 0 0)"))
		assert.are.equal("hsl(0 100% 50% / 0.5)", convert("rgb", "hsl", "rgb(255 0 0 / 50%)"))
		assert.are.equal("rgb(255 0 0 / 0.5)", convert("hsl", "rgb", "hsl(0deg 100% 50% / .5)"))
	end)

	it("accepts rgb percentages", function()
		assert.are.equal("FF0080", convert("rgb", "hex", "rgb(100%, 0%, 50.2%)"))
	end)

	it("accepts hue units and decimals", function()
		assert.are.equal("rgb(0, 255, 255)", convert("hsl", "rgb", "hsl(0.5turn, 100%, 50%)"))
		assert.are.equal("rgb(0, 255, 255)", convert("hsl", "rgb", "hsl(200grad, 100%, 50%)"))
		assert.are.equal("rgb(0, 255, 255)", convert("hsl", "rgb", "hsl(3.14159265rad, 100%, 50%)"))
		assert.are.equal("rgb(0, 255, 255)", convert("hsl", "rgb", "hsl(-180, 100%, 50%)"))
		assert.are.equal("hsl(210, 50%, 40%)", convert("rgb", "hsl", "rgb(51, 102, 153)"))
		assert.are.equal("hsl(197.4, 71.4%, 72.5%)", convert("hex", "hsl", "87CEEB"))
	end)

	it("round-trips hex through hsl", function()
		for _, hex in ipairs({ "87CEEB", "336699", "FF0080", "000000", "FFFFFF", "123456" }) do
			assert.are.equal(hex, convert("hsl", "hex", convert("hex", "hsl", hex)))
		end
	end)

	it("clamps out-of-range values", function()
		assert.are.equal("FF0000", convert("rgb", "hex", "rgb(300, -5, 0)"))
	end)

	it("errors on invalid input", function()
		assert.has_error(function() convert("rgb", "hex", "rgb(1, 2)") end)
		assert.has_error(function() convert("hex", "rgb", "abcde") end)
	end)
end)
