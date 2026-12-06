.PHONY: test test-unit test-nvim

test: test-unit test-nvim

test-unit:
	busted --run=ciUnit

test-nvim:
	nvim --headless --clean -u NONE --cmd "set rtp^=." --cmd "runtime plugin/convert.lua" -c "luafile tests/nvim/e2e.lua"
