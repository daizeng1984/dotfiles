-- nvim config of the sticky note, used instead of neovim/nvim (see toggle.sh): no plugins, so it
-- opens instantly. Saves by itself. Keys on top of normal vim:
--   q          hide the note (same as Meta+N / tray icon); macros are on Q instead
--   <Space>    task on/off: text -> [ ] -> [x] -> [ ] (visual: all selected lines)
--   o O <CR>   on a task, start the next one (<CR> on an empty task ends the list)
--   >> <<      indent subtask
--   ,t         new task at the end of the first list
--   ,c         move finished tasks (with their subtasks) to archive.md
--   ,a         open archive.md, ,a again to go back
--   ,d         insert today's date
-- Meta+Shift+H (voice.sh) dictates a new task, from anywhere
local note = vim.env.STICKY_NOTE_FILE or vim.api.nvim_buf_get_name(0)
local archive = vim.fs.joinpath(vim.fs.dirname(note), "archive.md")
local map, api = vim.keymap.set, vim.api

vim.g.mapleader = ","
local o = vim.opt
o.termguicolors = true
o.background = "light"
o.number = false
o.signcolumn = "no"
o.laststatus = 0
o.ruler = false
o.showmode = true
o.shortmess:append("IWF")
o.wrap = true
o.linebreak = true
o.breakindent = true
o.expandtab = true
o.shiftwidth = 2
o.tabstop = 2
o.ignorecase = true
o.smartcase = true
o.scrolloff = 3
o.swapfile = false
o.undofile = true
o.autoread = true
o.updatetime = 1000 -- autosave delay while typing (CursorHoldI)
o.fillchars = { eob = " " }
o.mouse = "a"

-- sticky note colors; the yellow background is kitty's (toggle.sh)
local function hl(name, val) api.nvim_set_hl(0, name, val) end
hl("Normal", { fg = "#3d3a2a" })
hl("Title", { fg = "#9a5b00", bold = true })
hl("Visual", { bg = "#f0d878" })
hl("Search", { bg = "#f5b942", fg = "#3d3a2a" })
hl("MsgArea", { fg = "#8a8060" })
hl("WinBar", { bg = "NONE" })
hl("ModeMsg", { fg = "#9a5b00", bold = true })
hl("NoteOpen", { fg = "#c2410c", bold = true })
hl("NoteDone", { fg = "#a89f78", strikethrough = true })
hl("NoteTag", { fg = "#2f6f9f" })

-- no markdown filetype: its treesitter/syntax colors would win over these, and its ftplugin
-- sets shiftwidth=4. matchadd() is per window
vim.cmd("filetype off | syntax off")
local function highlight()
  if vim.w.note_hl then return end
  vim.w.note_hl = true
  vim.fn.matchadd("Title", [[^#\+ .*]])
  vim.fn.matchadd("NoteOpen", [[^\s*[-*] \zs\[ \] ]])
  vim.fn.matchadd("NoteTag", [[\%(^\|\s\)\zs[@#][^[:space:]#]\+]])
  vim.fn.matchadd("NoteTag", [[https\?://[^[:space:])>]\+]])
  vim.fn.matchadd("NoteDone", [[^\s*[-*] \[[xX]\].*]], 11) -- over the tags
end

-- tasks ---------------------------------------------------------------------
local function parse(line)
  local indent, mark, text = line:match("^(%s*)[-*] %[([ xX])%]%s?(.*)$")
  return indent, mark, text
end

local function toggle_task(line)
  local indent, mark, text = parse(line)
  if mark then
    return ("%s- [%s] %s"):format(indent, mark == " " and "x" or " ", text)
  end
  if line:match("^%s*$") or line:match("^#+ ") then return line end
  indent, text = line:match("^(%s*)(.*)$")
  return indent .. "- [ ] " .. text:gsub("^[-*] ", "")
end

local function toggle_range(first, last)
  local lines = api.nvim_buf_get_lines(0, first - 1, last, false)
  api.nvim_buf_set_lines(0, first - 1, last, false, vim.tbl_map(toggle_task, lines))
end

map("n", "<Space>", function()
  local row = vim.fn.line(".")
  toggle_range(row, row + vim.v.count1 - 1)
end)
map("x", "<Space>", function()
  local a, b = vim.fn.line("v"), vim.fn.line(".")
  toggle_range(math.min(a, b), math.max(a, b))
  api.nvim_feedkeys(vim.keycode("<Esc>"), "n", false)
end)

-- o / O / <CR> continue a task list
for _, key in ipairs({ "o", "O" }) do
  map("n", key, function()
    local indent = parse(api.nvim_get_current_line())
    -- 0<C-d> drops the autoindent first
    return indent and key .. "0<C-d>" .. indent .. "- [ ] " or key
  end, { expr = true })
end
map("i", "<CR>", function()
  local indent, _, text = parse(api.nvim_get_current_line())
  local row, col = unpack(api.nvim_win_get_cursor(0))
  if not indent or col < #api.nvim_get_current_line() then
    api.nvim_feedkeys(vim.keycode("<CR>"), "ni", false)
  elseif text == "" then
    api.nvim_set_current_line("")
  else
    local new = indent .. "- [ ] "
    api.nvim_buf_set_lines(0, row, row, false, { new })
    api.nvim_win_set_cursor(0, { row + 1, #new })
  end
end)

-- adds a task at the end of the first list (or fills the empty one there), returns its row
local function add_task(text)
  local lines, last = api.nvim_buf_get_lines(0, 0, -1, false), nil
  for i, line in ipairs(lines) do
    if parse(line) then
      last = i
    elseif last and not line:match("^%s+%S") then
      break
    end
  end
  local row = last or #lines
  local empty = last and select(3, parse(lines[last])) == ""
  api.nvim_buf_set_lines(0, empty and row - 1 or row, row, false, { "- [ ] " .. text })
  return empty and row or row + 1
end

map("n", "<leader>t", function()
  api.nvim_win_set_cursor(0, { add_task(""), 0 })
  vim.cmd("startinsert!")
end)

map("n", "<leader>c", function()
  if api.nvim_buf_get_name(0) == archive then return end
  local keep, done, depth = {}, {}, nil
  for _, line in ipairs(api.nvim_buf_get_lines(0, 0, -1, false)) do
    local indent, mark = parse(line)
    local width = #line:match("^%s*")
    if depth and (line:match("^%s*$") or width <= depth) then depth = nil end
    if not depth and mark and mark ~= " " then depth = #indent end
    table.insert(depth and done or keep, line)
  end
  if #done == 0 then return vim.notify("no finished tasks") end
  -- archive first: if that fails, nothing is lost from the note
  local out = { "## " .. os.date("%Y-%m-%d") }
  vim.list_extend(out, done)
  table.insert(out, "")
  if vim.fn.writefile(out, archive, "a") ~= 0 then return end
  api.nvim_buf_set_lines(0, 0, -1, false, keep)
  vim.notify(#done .. " line(s) -> archive.md")
end)

map("n", "<leader>a", function()
  vim.cmd.update()
  local target = api.nvim_buf_get_name(0) == archive and note or archive
  vim.cmd.edit(vim.fn.fnameescape(target))
end)
map("n", "<leader>d", function() api.nvim_put({ os.date("%Y-%m-%d") }, "c", true, true) end)

-- hide, save, clipboard -----------------------------------------------------
local function save()
  if vim.bo.modified and vim.bo.buftype == "" and api.nvim_buf_get_name(0) ~= "" then
    vim.cmd("silent! lockmarks update")
  end
end
map("n", "q", function()
  save()
  if vim.env.STICKY_NOTE_TOGGLE then
    vim.system({ vim.env.STICKY_NOTE_TOGGLE }, { detach = true })
  end
end, { nowait = true })
map("n", "Q", "q")
map({ "n", "i", "x" }, "<C-s>", function() save() end)
map("n", "j", "gj")
map("n", "k", "gk")
map("n", "<Esc>", "<cmd>nohlsearch<CR>")
-- same as keys.vimrc; <C-Insert> is what Cmd+C sends (keyd)
map("x", "<C-c>", '"+ygv')
map("x", "<C-Insert>", '"+ygv')

local group = api.nvim_create_augroup("sticky", {})
local function on(events, fn, pattern)
  api.nvim_create_autocmd(events, { group = group, pattern = pattern, callback = fn, nested = true })
end
on({ "InsertLeave", "TextChanged", "CursorHoldI", "FocusLost", "VimLeavePre" }, save)
on({ "VimEnter", "WinEnter" }, highlight)
on({ "FocusGained" }, function() vim.cmd("silent! checktime") end) -- edited elsewhere
on({ "BufReadPost" }, function()
  local row = vim.fn.line([['"]])
  if row > 1 and row <= vim.fn.line("$") then vim.cmd([[normal! g`"]]) end
end)
-- first start: on VimEnter, lines set in BufNewFile are dropped again by nvim 0.13
on({ "VimEnter" }, function()
  if api.nvim_buf_get_name(0) ~= note or vim.uv.fs_stat(note) then return end
  api.nvim_buf_set_lines(0, 0, -1, false, { "# Tasks", "- [ ] ", "", "# Notes", "" })
  vim.cmd("2 | startinsert!")
end)

-- fcitx5: back to English when leaving insert mode, otherwise normal mode keys go to rime;
-- back to Chinese on the next insert if it was on
if vim.fn.executable("fcitx5-remote") == 1 then
  local was_on = false
  on({ "InsertLeave" }, function()
    vim.system({ "fcitx5-remote" }, { text = true }, function(r)
      was_on = vim.trim(r.stdout or "") == "2"
      if was_on then vim.system({ "fcitx5-remote", "-c" }) end
    end)
  end)
  on({ "InsertEnter" }, function()
    if was_on then vim.system({ "fcitx5-remote", "-o" }) end
  end)
end

-- voice task (voice.sh, Meta+Shift+H): Handy records, then pastes the text into the focused window
-- like after Meta+H. The note takes the focus and turns that one paste into a task. Whether Handy
-- records is read from its microphone stream, so stopping with Meta+H or cancelling works too.
local focused = true
on({ "FocusGained" }, function() focused = true end)
on({ "FocusLost" }, function() focused = false end)

local function toggle_window() vim.system({ vim.env.STICKY_NOTE_TOGGLE }, { detach = true }) end
local function take_focus(tries)
  if focused or tries == 0 then return end
  -- visible without focus: the first toggle hides it, the second one shows it with focus
  toggle_window()
  vim.defer_fn(function() take_focus(tries - 1) end, 700)
end

local voice, deadline = nil, 0 -- nil, "starting", "listening" or "transcribing"
local timer = vim.uv.new_timer()
local labels = { starting = "… Handy", listening = "● 在听 (Meta+Shift+H 结束)", transcribing = "… 转写中" }
local function set_voice(state, seconds)
  voice, deadline = state, vim.uv.now() + (seconds or 0) * 1000
  vim.o.winbar = state and "%#NoteOpen#" .. labels[state] or ""
  if not state then timer:stop() end
  vim.cmd.redraw()
end

local function poll()
  vim.system({ "pactl", "list", "source-outputs" }, { text = true, env = { LC_ALL = "C" } }, vim.schedule_wrap(function(r)
    if not voice then return end
    -- cpal is the audio library Handy records with; its streams are named after that
    local recording = (r.stdout or ""):find('application.name = "cpal-pulseaudio-', 1, true) ~= nil
    if recording then
      if voice ~= "listening" then set_voice("listening") end
    elseif voice == "listening" then
      set_voice("transcribing", 60) -- the model may have to load first
      take_focus(2)
    elseif vim.uv.now() > deadline then -- cancelled, nothing said, or Handy didn't start
      set_voice(nil)
    end
  end))
end

function _G.StickyVoice()
  if voice ~= "listening" then
    set_voice("starting", 10)
    take_focus(2)
    timer:start(300, 300, vim.schedule_wrap(poll))
  end
  vim.system({ vim.env.STICKY_NOTE_HANDY or "handy", "--toggle-transcription" }, { detach = true })
  return ""
end

local paste, chunks = vim.paste, {}
vim.paste = function(lines, phase)
  if voice ~= "transcribing" then return paste(lines, phase) end
  -- long pastes come in several calls: phase 1, 2.., 3; -1 is all at once
  if phase == -1 or phase == 1 then chunks = {} end
  table.insert(chunks, table.concat(lines, "\n"))
  if phase == -1 or phase == 3 then
    local text = vim.trim(table.concat(chunks):gsub("%s*\n%s*", " "))
    text = text:gsub("。$", ""):gsub("([^.])%.$", "%1")
    set_voice(nil)
    if text == "" then return true end
    if api.nvim_buf_get_name(0) ~= note then
      save()
      vim.cmd.edit(vim.fn.fnameescape(note))
    end
    local row = add_task(text)
    api.nvim_win_set_cursor(0, { row, #api.nvim_buf_get_lines(0, row - 1, row, false)[1] })
    save()
  end
  return true
end

-- fixed address for voice.sh; a leftover socket of a killed nvim would block it
if vim.env.STICKY_NOTE_SOCKET then
  os.remove(vim.env.STICKY_NOTE_SOCKET)
  vim.fn.serverstart(vim.env.STICKY_NOTE_SOCKET)
end
