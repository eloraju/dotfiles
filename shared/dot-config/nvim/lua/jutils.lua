local M = {}

---@return string|nil
M.get_repo_root = function()
  local cwd = vim.fn.expand("%:p:h")
  local repo_root = vim.fn.systemlist("git -C " .. cwd .. " rev-parse --show-toplevel")[1]
  return repo_root
end

return M
