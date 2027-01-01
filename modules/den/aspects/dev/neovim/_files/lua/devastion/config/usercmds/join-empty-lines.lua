local util = require('devastion.utils')

vim.api.nvim_create_user_command('JoinEmptyLines', function(args)
  local limit = args.args == '' and 1 or tonumber(args.args)
  if args.bang then limit = 0 end
  if not limit then
    vim.notify('Usage: JoinEmptyLines[!] [n]', vim.log.levels.ERROR)
    return
  end
  util.replace_lines(args, function(lines)
    local kept, run = {}, 0
    for _, line in ipairs(lines) do
      run = line:find('%S') and 0 or run + 1
      if run <= limit then kept[#kept + 1] = run == 0 and line or '' end
    end
    if args.line2 == vim.api.nvim_buf_line_count(0) then
      while kept[#kept] == '' do
        kept[#kept] = nil
      end
    end
    return kept
  end)
end, {
  nargs = '?',
  bang = true,
  range = '%',
  desc = 'Keep one blank line per run (or [n], ! keeps none)',
})
