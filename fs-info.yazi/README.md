<img width="1920" height="1080" alt="yazi with a bar in top-right showing storage usage" src="https://github.com/user-attachments/assets/4120c1e2-20ad-4a44-aff0-d17980b9e851" />

this plugin was forked from <https://github.com/walldmtd/fs-usage.yazi>

# Features

- shows a simple text with remaining storage

# Installation

```sh
ya pkg add AminurAlam/yazi-plugins:fs-info
```

# Usage

in `~/.config/yazi/init.lua`

```lua
require('fs-info'):setup({
  top = true, ---@type boolean          whether to show text in header or statusline
  left_align = true, ---@type boolean   left/right align text
  order = 2000, ---@type number         text position
  style = th.mgr.cwd, ---@type ui.Style color of text
})
```
