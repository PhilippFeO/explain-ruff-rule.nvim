---@diagnostic disable-next-line: unused-local
local function on_attach(client, bufnr)
  -- Guard: only run once per buffer
  if vim.b[0].did_my_python_plugin then return end
  vim.b[0].did_my_python_plugin = true

  require('explain-ruff-rule') --.on_attach(client, bufnr)
end

-- LSP may already be attached (e.g. on :e or buffer re-use)
-- for _, client in ipairs(vim.lsp.get_clients({ bufnr = 0, name = "ruff" })) do
--   on_attach(client, 0)
--   return
-- end

-- Load plugin after 'ruff' attached to the buffer, ie. LspAttach was fired.
vim.api.nvim_create_autocmd("LspAttach", {
  buffer = 0, -- buffer-local: auto-cleaned when buffer is wiped
  callback = function(args)
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    if client and client.name == "ruff" then
      on_attach(client, args.buf)
    end
  end,
})
