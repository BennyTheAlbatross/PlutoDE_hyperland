-- Loaded into a genuine embedded Neovim, after its normal user configuration.
local channel, palette = ...
local api = vim.api
local group = api.nvim_create_augroup('PlutoJoplinEmbedded', { clear = true })
local M = {}
local function filename(title) return (title or 'Untitled'):gsub('[%z\r\n/\\]', ' ') .. '.md' end
_G.PlutoJoplin = M
local function state()
  local b = api.nvim_get_current_buf()
  local note = vim.b[b].pluto_joplin
  return { managed = note ~= nil, id = note and note.id or '', title = note and note.title or vim.fn.fnamemodify(api.nvim_buf_get_name(b), ':t'), parent_id = note and note.parent_id or '', updatedTime = note and note.updatedTime or vim.NIL, modified = vim.bo[b].modified }
end
local function notify()
  vim.rpcnotify(channel, 'joplin_state', state())
end
local function theme()
  local p = palette
  local groups = {
    Normal = {fg=p.ink,bg=p.inputBackground}, NormalNC = {fg=p.ink,bg=p.inputBackground},
    NormalFloat = {fg=p.ink,bg=p.face}, FloatBorder = {fg=p.teal,bg=p.face},
    SignColumn = {bg=p.inputBackground}, LineNr = {fg=p.light,bg=p.inputBackground},
    CursorLine = {bg=p.face}, CursorLineNr = {fg=p.teal,bold=true},
    Visual = {fg=p.selectionText,bg=p.selection}, Search = {fg=p.inputBackground,bg=p.warning},
    IncSearch = {fg=p.inputBackground,bg=p.teal}, StatusLine = {fg=p.ink,bg=p.utility},
    StatusLineNC = {fg=p.light,bg=p.face}, Pmenu = {fg=p.ink,bg=p.face},
    PmenuSel = {fg=p.selectionText,bg=p.selection}, ErrorMsg = {fg=p.urgent},
    WarningMsg = {fg=p.warning}, Cursor = {fg=p.inputBackground,bg=p.teal},
  }
  for name, value in pairs(groups) do api.nvim_set_hl(0, name, value) end
end
api.nvim_create_autocmd('ColorScheme', {group=group, callback=theme})
api.nvim_create_autocmd({'BufEnter','BufModifiedSet','TextChanged','TextChangedI'}, {group=group, callback=function() vim.schedule(notify) end})
vim.keymap.set({'n','i','v','s','o','c','t'}, '<F6>', function() vim.rpcnotify(channel, 'joplin_navigation', {}) end, {desc='Focus Joplin notebook/note navigation'})
function M.open(note)
  local current = state()
  if current.managed and note.id ~= '' and current.id == note.id and (current.modified or current.updatedTime == note.updatedTime) then
    notify()
    return {ok=true}
  end
  if current.modified then return {ok=false,error='Unsaved Neovim buffer. Use :w before switching notes, or :q! to discard and close.'} end
  vim.cmd.stopinsert()
  local old = api.nvim_get_current_buf()
  local old_note = vim.b[old].pluto_joplin
  local buffer = api.nvim_create_buf(true, false)
  api.nvim_set_current_buf(buffer)
  local identifier = note.id ~= '' and note.id or ('new-' .. tostring(vim.uv.hrtime()))
  api.nvim_buf_set_name(buffer, 'joplin://' .. identifier .. '/' .. filename(note.title))
  vim.b[buffer].pluto_joplin_key = identifier
  vim.b[buffer].pluto_joplin = {id=note.id or '',title=note.title,parent_id=note.parent_id,updatedTime=note.updatedTime or vim.NIL}
  vim.bo[buffer].buftype = 'acwrite'
  vim.bo[buffer].bufhidden = 'hide'
  vim.bo[buffer].swapfile = false
  vim.bo[buffer].filetype = 'markdown'
  api.nvim_buf_set_lines(buffer, 0, -1, false, vim.split(note.body or '', '\n', {plain=true}))
  vim.bo[buffer].modified = note.id == ''
  api.nvim_create_autocmd('BufWriteCmd', {group=group, buffer=buffer, command='call PlutoJoplinEmbeddedWrite()'})
  if old_note and api.nvim_buf_is_valid(old) and not vim.bo[old].modified then pcall(api.nvim_buf_delete,old,{force=false}) end
  theme()
  notify()
  if note.id == '' then vim.cmd.startinsert() end
  return {ok=true}
end
-- Use a Vimscript abort/throw boundary: Lua autocmd errors alone can fail to
-- abort :wq on Neovim 0.12. A rejected API write must never close this buffer.
vim.cmd([[
function! PlutoJoplinEmbeddedWrite() abort
  let result = luaeval('PlutoJoplin.write(_A)', str2nr(expand('<abuf>')))
  if !get(result, 'ok', 0)
    throw 'Joplin: ' . get(result, 'error', 'Save failed; buffer retained')
  endif
endfunction
]])
function M.write(buffer)
  local metadata = vim.b[buffer].pluto_joplin
  local payload = {id=metadata.id,parent_id=metadata.parent_id,title=metadata.title,body=table.concat(api.nvim_buf_get_lines(buffer,0,-1,false),'\n'),expectedUpdatedTime=metadata.updatedTime}
  local result = vim.rpcrequest(channel, 'joplin_write', payload)
  if not result.ok then return result end
  metadata.id = result.id
  metadata.updatedTime = result.updatedTime or vim.NIL
  vim.b[buffer].pluto_joplin = metadata
  vim.bo[buffer].modified = false
  vim.rpcnotify(channel, 'joplin_saved', {id=result.id,updatedTime=result.updatedTime or vim.NIL})
  notify()
  return result
end
function M.rename(title)
  if title:match('^%s*$') then return {ok=false,error='A note title cannot be empty'} end
  local note = vim.b.pluto_joplin
  if not note then return {ok=false,error='The current Neovim buffer is not a Joplin note'} end
  if note.title ~= title then
    note.title = title
    vim.b.pluto_joplin = note
    api.nvim_buf_set_name(0, 'joplin://' .. vim.b.pluto_joplin_key .. '/' .. filename(title))
    vim.bo.modified = true
    notify()
  end
  return {ok=true}
end
function M.palette(value) palette=value; theme() end
theme()
notify()
return true
