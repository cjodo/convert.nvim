local parse = require("convert.parsers.base_font").parse

describe("base font parsing", function()
	it("defaults to 16px", function()
		assert.are.equal(16, parse(".a { font-size: 10px; }"))
	end)

	it("reads html, :root and * on one line", function()
		assert.are.equal(10, parse("html { font-size: 10px; }"))
		assert.are.equal(12, parse(":root{font-size:12px}"))
		assert.are.equal(14, parse("* { font-size: 14px }"))
	end)

	it("reads multi-line rules and selector lists", function()
		assert.are.equal(20, parse("html,\nbody {\n  color: red;\n  font-size: 20px;\n}"))
	end)

	it("returns a number, not a string", function()
		assert.are.equal("number", type(parse("html { font-size: 10px; }")))
	end)

	it("converts relative and point units to px", function()
		assert.are.equal(10, parse("html { font-size: 62.5%; }"))
		assert.are.equal(20, parse("html { font-size: 1.25rem; }"))
		assert.are.equal(16, parse("html { font-size: 12pt; }"))
	end)

	it("ignores body and look-alike selectors", function()
		assert.are.equal(16, parse("body { font-size: 10px; }"))
		assert.are.equal(16, parse(".html { font-size: 10px; }"))
		assert.are.equal(16, parse("thtml { font-size: 10px; }"))
	end)

	it("lets the last declaration win", function()
		assert.are.equal(12, parse("html { font-size: 10px; }\n:root { font-size: 12px; }"))
	end)

	it("ignores comments and @media blocks", function()
		assert.are.equal(16, parse("/* html { font-size: 10px; } */"))
		assert.are.equal(16, parse("@media print { html { font-size: 10px; } }"))
	end)
end)
