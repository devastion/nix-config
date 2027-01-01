local buffer = {}

---@class agent.Source
---@field buf integer
---@field name string
---@field tick integer

---@param buf integer
---@return agent.Source?
function buffer.snapshot(buf)
  if buf == 0 then buf = vim.api.nvim_get_current_buf() end
  if not vim.api.nvim_buf_is_valid(buf) then return end
  return {
    buf = buf,
    name = vim.api.nvim_buf_get_name(buf),
    tick = vim.api.nvim_buf_get_changedtick(buf),
  }
end

---@param source agent.Source
---@return boolean
function buffer.unchanged(source)
  return vim.api.nvim_buf_is_valid(source.buf)
    and vim.api.nvim_buf_get_name(source.buf) == source.name
    and vim.api.nvim_buf_get_changedtick(source.buf) == source.tick
end

return buffer
