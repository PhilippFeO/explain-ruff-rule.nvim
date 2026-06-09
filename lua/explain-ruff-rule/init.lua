-- vim.lsp.get_clients({name="ruff"})[1].id == 4
-- vim.lsp.diagnostic.get_namespace(4) == 44
-- vim.diagnostic.get(0, {namespace=44}) == {} (ruff is often 45, basedpyright: 50 <> 54)

local M = {}

M.config = {}

function M.setup(opts)
  -- Merge user config
  M.config = vim.tbl_deep_extend("force", M.config, opts or {})
end

---Show Floating Window explaining the submitted Ruff rule. The Window contains the output of the `ruff rule {rule}` command.
---@param rule string | nil
---@return nil
local function show_rule(rule)
  -- Dont show anything if no rule was provided (if user aborts vim.ui.select()).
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

  -- Adjust width of floating window to the length of the longes line.
  -- Find index of chapter '## References' (if present) to exclude it's lines from the max_line_length calculation. This chapter contains mostly URLs, which are long and distort the width of the Floating Window since it's width should be aligned to the text/explanation/content.
  -- With respecting URLs there would be a lot of empty space next to the explanation.
  local idx = vim.iter(output):enumerate():find(function(_, v) return v == '## References' end)
  local max_line_length = math.max(
    unpack(
    -- `h map()`: `output` is a list => function receives index.
    -- Since it's a native Vim function, it's indices start at 0, so `+ 1` for Lua compatability.
      vim.fn.map(
        output,
        function(i)
          -- Skip everything after "## References", ie. URLs, s. above.
          if idx ~= nil and i >= idx then
            return 0
          else
            return #output[i + 1]
          end
        end
      )))
  local width = math.min(vim.o.columns - 6, max_line_length)
  local height = math.min(vim.o.lines - 6, #output)

  vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = height,
    -- center floating window
    row = math.floor((vim.o.lines - height) / 2),
    col = math.floor((vim.o.columns - width) / 2),
    -- plain text window
    style = "minimal",
    border = M.config.border,
    title = " ruff: " .. rule .. " ",
    title_pos = "center",
  })

  -- Close with q or <ESC>
  vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = buf, silent = true })
  vim.keymap.set("n", "<Esc>", "<cmd>close<cr>", { buffer = buf, silent = true })
end


---Collect Ruff rule(s), let user select and show Floating Window containing the rule's documentation.
function M.run()
  vim.api.nvim_create_user_command("ExplainRuffRule", function(uc_opts)
    ---@alias Rule string
    ---@type table<table<Rule, string>>
    local rules = {}
    --- Used to pad all rule codes, so the message align in the selection UI.
    ---@type string | integer
    local longest_rule_code = ''

    -- Use submitted rule
    if uc_opts.args ~= "" then
      table.insert(rules, uc_opts.args)
    end

    -- If no rule given, try to grab the rule code from the diagnostic under cursor.
    if #rules == 0 then
      -- (1, 0) indexed (row, col)-tuple
      local cursor = vim.api.nvim_win_get_cursor(0)
      local diagnostics = vim.diagnostic.get(0, { lnum = cursor[1] - 1 })
      -- Iterate over all diagnostics for the current line and collect them (to be selected by the user).
      for _, d in ipairs(diagnostics) do
        if d.source == 'Ruff' then
          if #d.code > #longest_rule_code then longest_rule_code = d.code end
          table.insert(rules, { code = d.code, message = d.message })
        end
      end
    end

    -- Show or select rule
    if #rules == 0 then
      vim.notify("No ruff rule found at cursor.", vim.log.levels.WARN)
      return
    elseif #rules == 1 then
      show_rule(rules[1].code)
    else
      local format_pad_string = string.format('%%-%ds', #longest_rule_code)
      vim.ui.select(
        rules,
        {
          prompt = 'Select a Rule:',
          format_item =
          ---Pad rule codes with space, so messages align.
          ---@param code_msg table<Rule, string>
          ---@return string
              function(code_msg)
                return string.format(format_pad_string, code_msg.code) .. '   ' .. code_msg.message
              end
        },
        ---@param selected_rule table<Rule, string>
        function(selected_rule)
          show_rule(selected_rule.code)
        end
      )
    end
  end, {
    nargs = '?',
    desc = "Explain a ruff rule (uses diagnostic under cursor if no rule given)",
  })
end

return M
