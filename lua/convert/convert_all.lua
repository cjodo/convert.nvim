local utils = require("convert.utils")
local calculator = require("convert.calculator")
local units = require("convert.units")
local base_font = require("convert.parsers.base_font")

---@param bufnr integer
---@param from string
---@param to string
---@param range? { first: integer, last: integer } 1-based inclusive line range; whole buffer when nil
local convert_all = function(bufnr, from, to, range)
  local from_type = nil
  local to_type = nil

  if utils.contains(units.size_units, from) then
    from_type = 'size'
  elseif utils.contains(units.color_units, from) then
    from_type = 'color'
  elseif utils.contains(units.number_units, from) then
    from_type = 'number'
  end

  if utils.contains(units.size_units, to) then
    to_type = 'size'
  elseif utils.contains(units.color_units, to) then
    to_type = 'color'
  elseif utils.contains(units.number_units, to) then
    to_type = 'number'
  end

  if from_type ~= to_type then
    vim.notify(
      ("convert.nvim: cannot convert between incompatible types: %s and %s"):format(tostring(from_type), tostring(to_type)),
      vim.log.levels.ERROR
    )
    return
  end

  local first = range and range.first or 1
  local lines = vim.api.nvim_buf_get_lines(bufnr, first - 1, range and range.last or -1, false)

  local opts = { base_font = base_font.base_font(bufnr) }

  local failed = 0

  for i, line in ipairs(lines) do
    local row = first + i - 1
    -- Every unit on the line, not just the leftmost kind.
    local all_units = utils.find_units(line, row)
    -- Work backward to avoid messing up positions
    for j = #all_units, 1, -1 do
      local found = all_units[j]
      if found.unit == from then
        local ok, converted = pcall(calculator.convert, from, to, found.val, opts)
        if ok then
          vim.api.nvim_buf_set_text(
            bufnr,
            found.pos.row - 1,
            found.pos.start_col - 1,
            found.pos.row - 1,
            found.pos.end_col,
            { converted }
          )
        else
          failed = failed + 1
        end
      end
    end
  end

  if failed > 0 then
    vim.notify(("convert.nvim: %d value(s) could not be converted"):format(failed), vim.log.levels.WARN)
  end
end


return convert_all
