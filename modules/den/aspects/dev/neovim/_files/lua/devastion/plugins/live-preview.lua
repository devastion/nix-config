local lazy = require('devastion.utils.lazy')
local util = require('devastion.utils')

local address, port = '127.0.0.1', 5500
local guarded = false

local load = lazy.load({ 'live-preview.nvim' }, function()
  local secret = require('devastion.utils.secret')
  local expect = util.expect
  local utils = require('livepreview.utils')
  local handler = require('livepreview.server.handler')
  local websocket = require('livepreview.server.websocket')
  local request, serve = handler.request, handler.serve_file
  local send = websocket.send_json
  if
    not (
      expect(
        'livepreview utils.get_plugin_path',
        utils.get_plugin_path,
        'function'
      )
      and expect('livepreview handler.request', request, 'function')
      and expect('livepreview handler.serve_file', serve, 'function')
      and expect(
        'livepreview handler.send_http_response',
        handler.send_http_response,
        'function'
      )
      and expect('livepreview websocket.send_json', send, 'function')
    )
  then
    return
  end
  local assets = utils.get_plugin_path()

  require('livepreview.config').set({
    address = address,
    port = port,
    dynamic_root = true,
  })
  handler.request = function(client, text)
    local host = ('%s:%d'):format(address, port)
    local origin = text:match('\r\nOrigin: ([^\r]+)')
    if
      text:match('\r\nHost: ([^\r]+)') == host
      and (not origin or origin == 'http://' .. host)
    then
      return request(client, text)
    end
    return { path = '..' }
  end
  handler.serve_file = vim.schedule_wrap(function(client, path, ...)
    local file = vim.uv.fs_realpath(path)
    local root = vim.tbl_get(require('livepreview'), 'serverObj', 'webroot')
    local inside = file
      and expect('livepreview serverObj.webroot', root, 'string')
      and vim.iter({ root, assets }):any(function(folder)
        return vim.fs.relpath(vim.uv.fs_realpath(folder), file) ~= nil
      end)
    if inside and not secret.matches(file) then
      serve(client, file, ...)
    else
      handler.send_http_response(client, '404 Not Found', 'text/plain', '')
    end
  end)
  websocket.send_json = function(client, message)
    local path = message.filepath
    if not (path and secret.matches(path)) then send(client, message) end
  end
  guarded = true
end)

vim.api.nvim_create_user_command('MDPreview', function()
  load()
  local name = vim.api.nvim_buf_get_name(0)
  if not guarded then
    vim.notify(
      'The preview is off: its secret guard is missing',
      vim.log.levels.ERROR
    )
  elseif require('devastion.utils.secret').is_secret(0) then
    util.warn('Secret files have no preview')
  elseif not require('livepreview.utils').supported_filetype(name) then
    util.warn('Not a Markdown file')
  else
    vim.cmd.LivePreview('start')
  end
end, { desc = 'Preview Markdown in the browser' })
vim.api.nvim_create_user_command('MDPreviewStop', function()
  load()
  vim.cmd.LivePreview('close')
end, { desc = 'Stop the Markdown preview' })
