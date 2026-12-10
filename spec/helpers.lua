local restore = require("diffundo.restore")
local split = require("diffundo.split")

local M = {}

---@param vim table
---@param seq integer
function M.show(vim, seq)
  split.open()
  restore.within_source(function()
    vim.cmd("silent undo " .. seq)
    split.place(vim.api.nvim_buf_get_lines(0, 0, -1, false), seq)
  end)
end

return M
