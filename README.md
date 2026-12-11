# filetreeasy-vdiff3-adapter.nvim

[filetreeasy.nvim](https://github.com/hl037/filetreeasy.nvim) plugin opening
[vdiff3.nvim](https://github.com/hl037/vdiff3.nvim) sessions from the file
tree:

- a conflicted file shows a red `[Resolve]` button: a click opens the vdiff3
  merge of the file (index stages 1, 2, 3, output in the working tree);
- the git status icon is clickable:

  | Status | Action |
  |---|---|
  | conflict `═` | merge of the file, as `[Resolve]` |
  | staged `●`, renamed `➜` | `:Gitvdiff --cached -- <path>` |
  | modified `✚`, deleted `✖` | `:Gitvdiff HEAD -- <path>` |
  | untracked `?`, ignored `◌` | nothing (message) |

- `=` on a file or directory opens a popup asking for the path to compare it
  with (relative paths are taken from its directory), then the vdiff3 diff of
  both (the node on the left). `<CR>` or `:w` compares, `:q` cancels.

## Requirements

- filetreeasy.nvim with `filetreeasy.plugins.git` (clickable `git_status`
  area) and `filetreeasy.path_popup.open()`
- vdiff3.nvim

## Installation

vim-plug:

```vim
Plug 'hl037/treeasy.nvim'
Plug 'hl037/filetreeasy.nvim'
Plug 'hl037/vdiff3.nvim'
Plug 'hl037/filetreeasy-vdiff3-adapter.nvim'
```

The adapter is a filetreeasy plugin, placed after the git plugin, which
provides the statuses:

```lua
require("filetreeasy-vdiff3-adapter").setup()  -- optional: defaults below
require("filetreeasy").setup({
  plugins = {
    require("filetreeasy.plugins.git"),
    require("filetreeasy.plugins.pick_win"),
    require("filetreeasy-vdiff3-adapter"),
  },
})
```

## Configuration

```lua
require("filetreeasy-vdiff3-adapter").setup({
  keys = {
    compare = "=",  -- a key, a list of keys, or false
  },
})
```

Color of the button (treeasy class `filetreeasy`): `vdiff3_resolve`.

## API

```lua
local a = require("filetreeasy-vdiff3-adapter")
a.resolve(path)             -- vdiff3 merge of a conflicted file
a.git_diff(path, status)    -- action of the status icon (filetreeasy status name)
a.compare(path)             -- compare popup
```
