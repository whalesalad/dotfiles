local M = {}

-- Keep common source languages and Markdown fences ready on every machine.
local defaults = {
  'clojure', 'python', 'javascript', 'typescript', 'tsx',
  'markdown', 'markdown_inline', 'go',
}

function M.setup()
  local treesitter = require 'nvim-treesitter'
  local available = {}
  for _, lang in ipairs(treesitter.get_available()) do
    available[lang] = true
  end
  for _, lang in ipairs(treesitter.get_available(4)) do
    available[lang] = nil -- The installer excludes unsupported parsers.
  end
  local attempted = {}

  local function buffer_language(buf)
    if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].buftype == '' then
      -- Neovim/plugin mappings cover aliases such as javascriptreact -> javascript.
      return vim.treesitter.language.get_lang(vim.bo[buf].filetype)
    end
  end

  local function start_highlighting(buf)
    local lang = buffer_language(buf)
    if not lang then
      return false
    end
    local ok, started = pcall(function()
      if not vim.treesitter.language.add(lang)
        or #vim.treesitter.query.get_files(lang, 'highlights') == 0 then
        return false
      end
      -- Validate queries before disabling Vim's fallback syntax highlighting.
      if not vim.treesitter.query.get(lang, 'highlights') then
        return false
      end
      vim.treesitter.start(buf, lang)
      return true
    end)
    return ok and started
  end

  local function install(languages)
    local pending = {}
    for _, lang in ipairs(languages) do
      if available[lang] and not attempted[lang] then
        attempted[lang] = true
        pending[#pending + 1] = lang
      end
    end
    if #pending == 0 then
      return
    end
    treesitter.install(pending):await(vim.schedule_wrap(function(err, success)
      if err or not success then
        vim.notify('Tree-sitter installation incomplete. Retry with :TSInstall '
          .. table.concat(pending, ' ') .. ' (details: :TSLog)', vim.log.levels.WARN)
      end
      -- Include all matching buffers, not just the one that requested a parser.
      for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        start_highlighting(buf)
      end
    end))
  end

  local function on_buffer(buf)
    local lang = buffer_language(buf)
    if lang and not start_highlighting(buf) then
      -- Attempt once per language per session, including failed/offline installs.
      install { lang }
    end
  end

  vim.api.nvim_create_autocmd({ 'FileType', 'BufWinEnter' }, {
    group = vim.api.nvim_create_augroup('WhalesaladTreesitter', { clear = true }),
    callback = function(event)
      on_buffer(event.buf)
    end,
  })

  install(defaults)
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    on_buffer(buf)
  end
end

return M
