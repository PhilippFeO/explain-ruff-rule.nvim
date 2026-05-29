local M = {}

M.config = {}

function M.setup(opts)
  -- Merge user config
  M.config = vim.tbl_deep_extend("force", M.config, opts or {})

  vim.api.nvim_create_user_command("ExplainRuffRule", function(uc_opts)
    ---@type string | integer
    local rule = uc_opts.args

    -- If no arg given, try to grab the rule code from the diagnostic under cursor
    if rule == "" then
      -- (1, 0) indexed (row, col)-tuple
      local cursor = vim.api.nvim_win_get_cursor(0)
      local diagnostics = vim.diagnostic.get(0, { lnum = cursor[1] - 1 })
      -- Iterate over all diagnostics for the current line
      for _, d in ipairs(diagnostics) do
        -- The FIRST diagnostic is grabbed and displayed!
        -- TODO: Handle all diagnostics <29-05-2026>
        if d.source == 'Ruff' then
          rule = d.code
        end
      end
    end

    if rule == "" then
      vim.notify("No ruff rule found at cursor", vim.log.levels.WARN)
      return
    end

    -- Run `ruff rule {rule}`
    local output = vim.fn.systemlist("ruff rule " .. vim.fn.shellescape(tostring(rule)))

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
    local width = max_line_length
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
  end, {
    desc = "Explain a ruff rule (uses diagnostic under cursor if no rule given)",
  })
end

M.setup({})
