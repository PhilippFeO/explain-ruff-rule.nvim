# explain-ruff-rule.nvim

A Neovim plugin that explains [Ruff](https://docs.astral.sh/ruff/) lint rules in a floating window — either by rule code or directly from a diagnostic under the cursor.

Place the cursor on a (line with) Ruff diagnostic and run `:ExplainRuffRule`. A centered floating window opens with the rule's documentation rendered as Markdown.

## Requirements

- Neovim 0.10+
- [`ruff`](https://docs.astral.sh/ruff/installation/) available on `$PATH`
- A Ruff LSP server configured in Neovim (e.g. via [Mason](https://github.com/mason-org/mason.nvim))

## Installation (lazy.nvim)

The plugin only makes sense, when `Ruff` is used, which targets Python, so don't forget `ft = python`.

```lua
{
  'PhilippFeO/explain-ruff-rule.nvim'
  ft = 'python',
}
```

### Manual

Make sure (the command) `ruff` is available.  
When Using Mason add `vim.fn.stdpath('data') .. '/mason/bin/` to your `$PATH`.

## Usage

| Command | Description |
|---------|-------------|
| `:ExplainRuffRule` | Explain the Ruff rule from thediagnostic from the current cursor line |
| `:ExplainRuffRule E501` | Explain a specific rule by code |

Inside the floating window:

| Key | Action |
|-----|--------|
| `q` | Close |
| `<Esc>` | Close |

## How it works

The plugin registers the `:ExplainRuffRule` command on setup. When called without an argument it reads the first Ruff diagnostic on the current line, then shells out to `ruff rule <code>` and displays the output in a centered floating window with Markdown syntax highlighting.

The `after/ftplugin/python.lua` file auto-loads the plugin for Python buffers once the `ruff` LSP client attaches, so no manual setup call is required for Python files.

<!-- ## Setup -->
<!---->
<!-- The plugin calls `setup({})` automatically, so explicit configuration is optional. If you need to customize it: -->
<!---->
<!-- ```lua -->
<!-- require("explain-ruff-rule").setup({ -->
<!--   -- future options -->
<!-- }) -->
```
