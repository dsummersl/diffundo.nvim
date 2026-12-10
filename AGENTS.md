# Agent Guidelines

This file provides guidance when working with code in this repository.

## Project Overview

See this project's README.md for an overview of the project, and ADR documents in docs/adr/ for architectural decisions.

This is a neovim plugin: `plugin/diffundo.lua` defines the commands and calls
into the Lua package in `lua/diffundo/`. See docs/adr/0003-lua-port.md before
moving anything.

## Project Information

- `make gen` runs `tests/e2e/gen_samples.ts`, which builds each sample undo
  shape in a real headless nvim via RPC and prints `undotree()`, the expanded
  and collapsed history pane lines, its border title/footer and fold captions.
  That output is the ground truth the golden busted tests and the e2e pane
  goldens are derived from.
- A real nvim `:enew` buffer holds one empty line `[""]`, so the oldest state
  diffs `+1 -1 lines`; the fake models this with `{ "" }` as the original state.
- Linear undo chains never fold; only off-trunk branch stretches longer than
  `fold_min` (default 3) fold into `┆ N undos` captions in the expanded pane.
- The history pane (`lua/diffundo/pane.lua`) is one float anchored to the diff
  window (`relative = "win"`); it never takes the focus except through
  `:Diffundo focus`. Its title/footer are the float's border `title`/`footer`.
- Collapsed, the pane shows only the buffer's state (`@`) and the diff's state
  with gap rows between; `history.display` does both via `opts.keep`.
- State text and diff sizes are cached per source buffer in
  `lua/diffundo/cache.lua`; rows are rebuilt incrementally from the newest
  known row (`history.rows({ known = ... })`).

## Development Commands

**IMPORTANT**: Always use the Makefile commands for development tasks.

### Setup
```bash
make setup  # Install rocks into the local lua_modules/ tree
```

### Testing
```bash
make test                                              # Run all tests with busted and coverage
eval $(luarocks --tree lua_modules path --bin) && busted spec/init_spec.lua   # Run specific test file
eval $(luarocks --tree lua_modules path --bin) && busted --filter "earlier"   # Run tests matching a name
```

Tests never launch neovim. `spec/fakevim.lua` is a fake of the slice of the
`vim` global the plugin uses (windows, buffers, `vim.t`, `vim.bo`/`vim.wo`,
`vim.cmd` and a linear undo history); each spec installs it with
`fake:install()`. Add to the fake when the plugin starts using a new part of
the neovim API, and declare that part in `types/vim.lua` so `make type` knows
about it.

The one exception is `tests/e2e/`, a deno test that drives a real headless
neovim through denops.vim to cover the commands and `plugin/` loading. `make
ci` does not run it -- `make e2e` does, and it needs `deno` and `nvim`.

```bash
make e2e                                               # End-to-end test in a real headless neovim
```

### Code Quality
```bash
make lint        # Check code with selene, stylua, and ast-grep
make fix         # Strip comments (ast-grep) and format (stylua)
make type        # Type check with lua-language-server (strict diagnostics)
make complexity  # Check cyclomatic complexity and function length
make treepeat    # Check for duplicate code with treepeat (advisory, not in ci)
make ci          # Run all CI checks (test + lint + type + complexity)
```

**Before completing any feature**, run `make ci` to ensure all checks pass.

## Code Quality Requirements

Writing guidance:

- No comments. Use `---@param`/`---@return`/`---@class` annotations on every public function; no `---` prose lines.
- Modules return a local table `M`; no globals.
- `require` calls at the top of the file only.

## Project Structure

```
plugin/              # the :Diffundo command and <Plug>(DiffundoRepeat)
lua/diffundo/        # Main package source code
spec/                # busted tests (mirror lua/diffundo/ structure, named *_spec.lua)
tests/e2e/           # deno + denops.vim end-to-end test against a real neovim
types/               # ---@meta stubs for lua-language-server (busted globals, the vim API used)
docs/adr/            # Architecture Decision Records
```

## Pull request workflow

### Opening a PR
- Add or update an automated test that exercises the feature or fix.
- Fill in the PR template's "Post-merge verification" section with concrete
  steps someone could run on a fresh checkout of main: commands, URLs,
  locations to check, and what a pass looks like.
- After opening the PR, subscribe to its activity and fix CI failures.
- Never merge unless I explicitly say to.

### When I say "approved, merge and verify"
1. Merge the PR (enable auto-merge if checks are still running).
2. Wait for the CI run on main for the merge commit. If it fails, say so
   and open a fix PR.
3. Check out main fresh, follow the README setup exactly as written, and
   note any step that doesn't work as documented.
4. Run each step in the PR's "Post-merge verification" section.
   Take screenshots where a visual check is needed.
5. Comment the results on the merged PR: what you ran, pass or fail for
   each step, and anything that needs my judgment.
6. If something fails, open a fix PR or issue. Do not edit main directly.
