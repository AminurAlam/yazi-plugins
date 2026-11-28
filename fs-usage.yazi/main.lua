---@since 25.5.31

---@type fun(remaining: number?, text: string?)
local set_state = ya.sync(function(st, remaining, text)
  st.remaining = remaining
  st.text = text

  if ui.render then
    ui.render()
  else
    ya.render() ---@diagnostic disable-line: undefined-field
  end
end)

---@type fun(): {remaining: number}
local get_state = ya.sync(function(st)
  return {
    remaining = st.remaining,
  }
end)

--- merge configs overwriting `LEFT` with `RIGHT`
--- unless `LEFT` is an empty table
---@generic T
---@param default T
---@param config any
---@return T
local function tbl_extend(default, config)
  if type(default) ~= type(config) then
    return default
  end

  if type(default) ~= 'table' then
    if config ~= nil then
      return config
    else
      return default
    end
  end

  local count = 0
  for key, _ in pairs(default) do
    default[key] = tbl_extend(default[key], config[key])
    count = count + 1
  end

  -- the left table was empty so we
  -- probably always want the right table
  if count == 0 then
    return config
  end

  return default
end

----------------------------------------------------------------------

---@param size number
---@return string
local format_size = function(size)
  local units = { 'K', 'M', 'G', 'T' }
  local unit_index = 1
  while size > 1024 and unit_index < #units do
    size = size / 1024
    unit_index = unit_index + 1
  end

  return ('%.2f'):format(size):gsub('(%d),?0*$', '%1') .. units[unit_index]
end

local function setup(st, opts)
  opts = tbl_extend({
    position = { parent = 'Header', align = 'LEFT', order = 2000 },
    style = th.mgr.cwd,
  }, opts)

  -- Translate opts.position.parent option into a component reference
  if opts.position.parent == 'Header' then
    opts.position.parent = Header ---@diagnostic disable-line: undefined-global
  elseif opts.position.parent == 'Status' then
    opts.position.parent = Status ---@diagnostic disable-line: undefined-global
  else
    -- Just set it to nil, it's gonna cause errors anyway
    opts.position.parent = nil
  end

  -- Initial state
  st.style = opts.style

  -- Add the component to the parent
  opts.position.parent:children_add(function(self) ---@diagnostic disable-line: undefined-field
    -- No point showing anything if usage is nil
    if not st.remaining then
      return
    end

    return ui.Line({ ui.Span(st.text):style(st.style) })
  end, opts.position.order, opts.position.parent[opts.position.align])

  ---Pass cwd to the plugin for df
  local function callback()
    ya.emit('plugin', {
      st._id,
      ya.quote(tostring(cx.active.current.cwd)),
    })
  end

  -- Subscribe to events
  ps.sub('cd', callback)
  ps.sub('tab', callback)
  ps.sub('delete', callback)
  ps.sub(
    'theme',
    ya.sync(function(st)
      if ui.render then
        ui.render()
      else
        ya.render() ---@diagnostic disable-line: undefined-field
      end
    end)
  )
  -- These are the only relevant events that actually work
  -- Note: df might not immediately reflect usage changes
  --  when deleting files
end

-- Called from ya.emit in the callback
local function entry(_, job)
  local cwd = job.args[1]

  local output = Command('df'):arg({ tostring(cwd) }):output()

  if not output then
    set_state(nil, nil)
    return
  end

  -- If df fails, hide the module
  if not output.status.success then
    set_state(nil, nil)
    return
  end

  local remaining = tonumber(output.stdout:match('\n%S+%s+%d+%s+%d+%s+(%d+)%s+[%d%-]+%%%s+.*\n'))

  if not remaining or type(remaining) ~= 'number' then
    set_state(nil, nil)
    return
  end

  local st = get_state()

  -- If nothing has changed, don't bother updating
  if remaining == st.remaining then
    return
  end

  local text = ' [' .. format_size(remaining) .. ']'

  set_state(remaining, text)
end

return { setup = setup, entry = entry }
