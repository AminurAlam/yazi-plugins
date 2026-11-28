---@since 25.5.31

---@type fun(opts: table)
local set_config = ya.sync(function(st, opts)
  st.opts = opts
end)

---@type fun(): table
local get_config = ya.sync(function(st)
  return st.opts
    or {
      top = true,
      left_align = true,
      order = 2000,
      style = th.mgr.cwd,
    }
end)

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

---@type fun(): number
local get_state = ya.sync(function(st)
  return st.remaining
end)

local update = ya.sync(function()
  ui.render()
  if ui.render then
    ui.render()
  else
    ya.render() ---@diagnostic disable-line: undefined-field
  end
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
  set_config(tbl_extend(get_config(), opts))
  opts = get_config()

  local HeaderStatus = opts.top == true and Header or Status ---@diagnostic disable-line: undefined-global
  local LeftRight = opts.left_align == true and 'LEFT' or 'RIGHT'

  HeaderStatus:children_add(function()
    if st.remaining then
      return ui.Line({ ui.Span(st.text):style(opts.style) })
    end
  end, opts.order, HeaderStatus[LeftRight])

  local callback = function()
    ya.emit('plugin', {
      st._id,
      ya.quote(tostring(cx.active.current.cwd)),
    })
  end

  ps.sub('cd', callback)
  ps.sub('tab', callback)
  ps.sub('delete', callback)
  ps.sub('theme', update)
end

local function entry(_, job)
  local output = Command('df'):arg({ tostring(job.args[1]) }):output()

  if not output then
    return set_state(nil, nil)
  end

  if not output.status.success then
    return set_state(nil, nil)
  end

  local remaining = tonumber(output.stdout:match('\n%S+%s+%d+%s+%d+%s+(%d+)%s+[%d%-]+%%%s+.*\n'))

  if not remaining or type(remaining) ~= 'number' then
    return set_state(nil, nil)
  end

  if remaining == get_state() then
    return
  end

  set_state(remaining, (' [%s]'):format(format_size(remaining)))
end

return { setup = setup, entry = entry }
