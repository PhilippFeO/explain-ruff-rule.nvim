local M = {}

M.config = {}

---Show Floating Window explaining the submitted Ruff rule. The Window contains the output of the `ruff rule {rule}` command.
---@param rule string | nil
---@return nil
local function show_rule(rule)
  -- Dont show anything if no rule was provided (if user aborts vim.ui.select())
  if rule == nil then
    return
  end
  -- Run `ruff rule {rule}`
  local output = vim.fn.systemlist("ruff rule " .. vim.fn.shellescape(rule))

  -- Open in a floating window
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, output)
  vim.bo[buf].filetype = "markdown"
  vim.bo[buf].modifiable = false

  -- Adjust width of floating window to the length of the longes line
  local max_line_length = math.max(
  -- `output` is a List => function receives index
  -- Since it's a Vim function, it's indices start at 0, so `+ 1` for Lua compatability
    unpack(vim.fn.map(output,
      function(i)
        return #output[i + 1]
      end
    )))
  local width = math.min(vim.o.columns - 6, max_line_length)
  local height = math.min(vim.o.lines - 6, #output)

  vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = height,
    row = math.floor((vim.o.lines - height) / 2),
    col = math.floor((vim.o.columns - width) / 2),
    style = "minimal",
    border = "rounded",
    title = " ruff: " .. rule .. " ",
    title_pos = "center",
  })

  -- Close with q or <ESC>
  vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = buf, silent = true })
  vim.keymap.set("n", "<Esc>", "<cmd>close<cr>", { buffer = buf, silent = true })
end

function M.setup(opts)
  -- Merge user config
  M.config = vim.tbl_deep_extend("force", M.config, opts or {})

  vim.api.nvim_create_user_command("ExplainRuffRule", function(uc_opts)
    ---@type string | integer
    vim.print(uc_opts.args)
    local rule = uc_opts.args
    local rules = {}

    -- If no arg given, try to grab the rule code from the diagnostic under cursor
    if rule == "" then
      -- (1, 0) indexed (row, col)-tuple
      local cursor = vim.api.nvim_win_get_cursor(0)
      local diagnostics = vim.diagnostic.get(0, { lnum = cursor[1] - 1 })
      -- Iterate over all diagnostics for the current line and collect them
      -- (to be selected by the user)
      for _, d in ipairs(diagnostics) do
        if d.source == 'Ruff' then
          table.insert(rules, d.code)
        end
      end
    end

    -- Show or select rule
    if #rules == 0 then
      vim.notify("No ruff rule found at cursor", vim.log.levels.WARN)
      return
    elseif #rules == 1 then
      show_rule(rules[1])
    else
      vim.ui.select(
        rules,
        { prompt = 'Chose a Rule:', },
        function(chosen_rule)
          show_rule(chosen_rule)
        end
      )
    end
  end, {
    desc = "Explain a ruff rule (uses diagnostic under cursor if no rule given)",
  })
end

M.setup({})
