# convert.nvim

https://github.com/user-attachments/assets/46320296-58c1-408c-9fd5-e3ee757d9288

## Requirements
- Neovim 0.11+ (no plugin dependencies)
- Run `:checkhealth convert` to verify your setup

## Features
- Convert css units with one simple command
- Root font size (`font-size` on `html`, `:root` or `*`) is read from the buffer for accurate rem conversion
- Convert all in a selection or entire buffer

## Installation: 
Use your favourite plugin manager

- Lazy: 
```lua
return {
    'cjodo/convert.nvim',
    keys = {
        { "<leader>cn", "<cmd>ConvertFindNext<CR>", desc = "Find next convertable unit" },
        { "<leader>cc", "<cmd>ConvertFindCurrent<CR>", desc = "Find convertable unit in current line" },
        -- Add "v" to enable converting a selected region
        { "<leader>ca", "<cmd>ConvertAll<CR>", mode = {"n", "v"}, desc = "Convert all of a specified unit" },
    },
}
```
- Packer: 
```lua
use {
    'cjodo/convert.nvim',
    config = function()
        require('convert').setup()
        vim.keymap.set('n', '<leader>cn', '<cmd>ConvertFindNext<CR>', { desc = 'Find next convertible unit' })
        vim.keymap.set('n', '<leader>cc', '<cmd>ConvertFindCurrent<CR>', { desc = 'Find convertible unit in current line' })
        vim.keymap.set({ 'n', 'v' }, '<leader>ca', '<cmd>ConvertAll<CR>', { desc = 'Convert all of a specified unit' })
    end
}

```
## Commands:

| Command                          | Description                                                                 |
|----------------------------------|-----------------------------------------------------------------------------|
| `:ConvertFindNext [to]`          | Finds the next line with a convertible unit                                 |
| `:ConvertFindCurrent [to]`       | Converts the unit(s) in the current line                                    |
| `:[range]ConvertAll [from to]`   | Converts every `from` in the buffer, range, or visual selection to `to` (same type: size, color, number) |

Without arguments the commands open a menu. With arguments they convert right away,
which makes them easy to map. Arguments tab-complete, and the second `ConvertAll`
argument only offers units of the same type as the first.

```lua
vim.keymap.set('n', '<leader>cr', '<cmd>ConvertFindCurrent rem<CR>', { desc = 'Convert line to rem' })
vim.keymap.set('n', '<leader>cp', '<cmd>ConvertAll px rem<CR>', { desc = 'Convert all px to rem' })
```

### `<Plug>` mappings

Map these instead of the commands if you prefer:

```lua
vim.keymap.set('n', '<leader>cc', '<Plug>(ConvertFindCurrent)')
vim.keymap.set('n', '<leader>cn', '<Plug>(ConvertFindNext)')
vim.keymap.set({ 'n', 'x' }, '<leader>ca', '<Plug>(ConvertAll)')
```

## Usage
Calling `setup()` is optional; the commands work with the defaults below.
You can choose your own custom keys for the ui menu. Keymap lists you pass replace the defaults for that action.

```lua
config = function()
    local convert = require('convert')
    -- defaults
    convert.setup({
        keymaps = {
            focus_next = { "j", "<Down>", "<Tab>" },
            focus_prev = { "k", "<Up>", "<S-Tab>" },
            close = { "<Esc>", "<C-c>", 'qq' },
            submit = { "<CR>", "<Space>" },
        },
        modes = { "color", "size", "number" } -- available conversion modes
    })
end

```
## Development

```sh
make test       # both suites
make test-unit  # pure conversion logic, needs busted
make test-nvim  # UI end-to-end in headless Neovim
```

## Supported Conversions

### Size Units 📏  

| Unit | Description |
|------|------------|
| `px`  | Pixels |
| `rem` | Relative to root element |
| `cm`  | Centimeters |
| `in`  | Inches |
| `mm`  | Millimeters |
| `pt`  | Points |
| `pc`  | Picas |

---

### Color Formats 🎨  

| Format | Description |
|--------|------------|
| `rgb`  | `rgb()` / `rgba()`, Red-Green-Blue |
| `hex`  | `#rgb`, `#rgba`, `#rrggbb`, `#rrggbbaa` |
| `hsl`  | `hsl()` / `hsla()`, Hue-Saturation-Lightness |

Both the legacy comma syntax (`rgba(255, 0, 0, 0.5)`) and the modern space syntax
(`rgb(255 0 0 / 50%)`) are supported, along with percentages and hue units
(`deg`, `turn`, `rad`, `grad`). Alpha is kept, and the output uses the same
syntax style as the input.

---

### Number Systems 🔢  (Experimental)
- Defined with respective prefix: 0b, 0x, 0o

| Format       | Description |
|-------------|------------|
| `bin`       | Binary |
| `hexadecimal` | Hexadecimal |
| `octal`     | Octal |

