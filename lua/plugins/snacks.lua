--- Helper to allow switching between pickers without losing the already-typed
--- input, for when you used the wrong picker
--- https://github.com/folke/snacks.nvim/discussions/2003#discussioncomment-13653042
---@type table<string, snacks.picker.Config>
local reopen_state = {}

---@param picker snacks.Picker
---@param source string
---@param opts? snacks.picker.Config
local reopen_picker = function(picker, source, opts)
  local on_close = picker.opts.on_close
  picker.opts.on_close = function(picker) ---@diagnostic disable-line
    if not picker.skip_reset then ---@diagnostic disable-line
      reopen_state = {}
    end
    if type(on_close) == 'function' then
      on_close(picker)
    end
  end
  local from_source = picker.opts.source
  if from_source then
    reopen_state[from_source] = picker.opts
    reopen_state[from_source].pattern = picker:filter().pattern
    reopen_state[from_source].search = picker:filter().search
  end
  picker.skip_reset = true ---@diagnostic disable-line
  picker:close()
  Snacks.picker.pick(source, vim.tbl_extend('force', reopen_state[source] or {}, opts or {}))
end

-- The smart picker with custom filtering based on the context it was opened
-- from. When opened from a terminal buffer, I move the other terminal buffers
-- to the top of the list, because I keep terminals in a separate tab and
-- rarely want to open anything except other terminals in that tab.
local function smart_from_context()
  local is_term = require('calum.tabs').buffer_is_terminal
  if is_term(0) then
    local current_buf = vim.api.nvim_get_current_buf()
    Snacks.picker.smart {
      multi = {
        {
          source = 'buffers',
          filter = {
            filter = function(item)
              if item.buf ~= current_buf and is_term(item.buf) then
                item.score_add = (item.score_add or 0) + 1000
              end
              return true
            end,
          },
        },
        'recent',
        'files',
      },
    }
  else
    Snacks.picker.smart()
  end
end

local scratch_folder = vim.fn.stdpath 'data' .. '/scratch'
local scratch_source = require 'calum.picker.source.scratch'
local qflist_source = require 'calum.picker.source.qflist'

---@type LazyPluginSpec
return {
  'folke/snacks.nvim',
  lazy = false,
  dependencies = {
    {
      'folke/todo-comments.nvim',
      optional = true,
      keys = {
        {
          '<leader>st',
          function()
            Snacks.picker.todo_comments()
          end,
          desc = 'Todo',
        },
        {
          '<leader>sT',
          function()
            Snacks.picker.todo_comments { keywords = { 'TODO', 'FIX', 'FIXME' } }
          end,
          desc = 'Todo/Fix/Fixme',
        },
      },
    },
  },
  keys = {
    {
      '<leader>gi',
      function()
        Snacks.picker.gh_issue()
      end,
      desc = 'GitHub Issues (open)',
    },
    {
      '<leader>gI',
      function()
        Snacks.picker.gh_issue { state = 'all' }
      end,
      desc = 'GitHub Issues (all)',
    },
    {
      '<leader>gp',
      function()
        Snacks.picker.gh_pr()
      end,
      desc = 'GitHub Pull Requests (open)',
    },
    {
      '<leader>gP',
      function()
        Snacks.picker.gh_pr { state = 'all' }
      end,
      desc = 'GitHub Pull Requests (all)',
    },
    {
      '<leader>ts',
      function()
        ---@diagnostic disable-next-line: missing-fields
        require 'calum.scratch' { ft = 'org' }
      end,
      desc = '[S]cratch Notes Buffer',
    },
    {
      '<leader>te',
      function()
        -- Allows using <CR> to evaluate lua code
        ---@diagnostic disable-next-line: missing-fields
        require 'calum.scratch' { ft = 'lua' }
      end,
      desc = '[S]cratch [E]val Buffer',
    },
    {
      '<leader>tS',
      function()
        require('calum.scratch').select()
      end,
      desc = '[S]elect [S]cratch Buffer',
    },
    -- Open git in browser
    {
      '<leader>mgr',
      function()
        ---@diagnostic disable-next-line: missing-fields
        require('snacks').gitbrowse.open { what = 'repo' }
      end,
      desc = 'Open git repo',
    },
    {
      '<leader>mgb',
      function()
        ---@diagnostic disable-next-line: missing-fields
        require('snacks').gitbrowse.open { what = 'branch' }
      end,
      desc = 'Open git branch',
    },
    {
      '<leader>mgc',
      function()
        ---@diagnostic disable-next-line: missing-fields
        require('snacks').gitbrowse.open { what = 'commit' }
      end,
      desc = 'Open git commit',
    },
    {
      '<leader>mgf',
      function()
        ---@diagnostic disable-next-line: missing-fields
        require('snacks').gitbrowse.open { what = 'file' }
      end,
      desc = 'Open git file',
    },
    {
      '<leader>mgp',
      function()
        ---@diagnostic disable-next-line: missing-fields
        require('snacks').gitbrowse.open { what = 'permalink' }
      end,
      desc = 'Open git permalink',
    },
    -- Delete buffer without affecting windows/tabs
    {
      '<leader>bd',
      function()
        require('snacks').bufdelete.delete()
      end,
      desc = 'Delete buffer',
    },
    {
      '<leader>bO',
      function()
        require('snacks').bufdelete.other()
      end,
      desc = 'Delete other buffers',
    },
    {
      '<leader>bA',
      function()
        require('snacks').bufdelete.all()
      end,
      desc = 'Delete all buffers',
    },
    {
      '<leader><leader>',
      function()
        smart_from_context()
      end,
      desc = '[ ] Smart open',
    },
    {
      '<leader>s/',
      function()
        Snacks.picker.lines()
      end,
      desc = '[/] Fuzzily search in current buffer',
    },
    {
      '<leader>sm',
      function()
        Snacks.picker.marks()
      end,
      desc = '[M]arks',
    },
    {
      '<leader>/',
      function()
        Snacks.picker.grep()
      end,
      desc = 'Grep',
    },
    {
      '<leader>sb',
      function()
        Snacks.picker.buffers()
      end,
      desc = '[S]earch [B]uffers',
    },
    {
      '<leader>sp',
      function()
        Snacks.picker.projects()
      end,
      desc = '[S]earch [P]rojects',
    },
    {
      '<leader>sf',
      function()
        Snacks.picker.files()
      end,
      desc = '[S]earch [F]iles',
    },
    {
      '<leader>sP',
      function()
        Snacks.picker.grep { cwd = vim.fn.stdpath 'data' .. '/lazy' }
      end,
      desc = 'Search plugin code',
    },
    {
      '<leader>sX',
      function()
        Snacks.picker.grep { cwd = scratch_folder }
      end,
      desc = 'Grep scratch files',
    },
    {
      '<leader>sq',
      function()
        Snacks.picker.qflist {
          finder = qflist_source.qflist,
          confirm = qflist_source.confirm,
        }
      end,
      desc = '[S]earch [Q]uickfix list',
    },
    {
      '<leader>sl',
      function()
        Snacks.picker.loclist()
      end,
      desc = '[S]earch [L]ocation list',
    },
    {
      '<leader>s.',
      function()
        Snacks.picker.recent()
      end,
      desc = 'Recent files',
    },
    {
      '<leader>s?',
      function()
        Snacks.picker()
      end,
      desc = '[S]earch pickers',
    },
    {
      '<leader>:',
      function()
        Snacks.picker.command_history()
      end,
      desc = 'Command history',
    },
    {
      '<leader>s*',
      function()
        Snacks.picker.grep_word()
      end,
      desc = 'Visual selection or word',
      mode = { 'n', 'x' },
    },
    {
      '<leader>gb',
      function()
        Snacks.picker.git_branches()
      end,
      desc = 'Git Branches',
    },
    {
      '<leader>gl',
      function()
        Snacks.picker.git_log()
      end,
      desc = 'Git Log',
    },
    {
      '<leader>gL',
      function()
        Snacks.picker.git_log_line()
      end,
      desc = 'Git Log Line',
    },
    {
      '<leader>gs',
      function()
        Snacks.picker.git_status()
      end,
      desc = 'Git Status',
    },
    {
      '<leader>gS',
      function()
        Snacks.picker.git_stash()
      end,
      desc = 'Git Stash',
    },
    {
      '<leader>gd',
      function()
        Snacks.picker.git_diff()
      end,
      desc = 'Git Diff (Hunks)',
    },
    {
      '<leader>gf',
      function()
        Snacks.picker.git_log_file()
      end,
      desc = 'Git Log File',
    },
    {
      '<leader>sh',
      function()
        Snacks.picker.help()
      end,
      desc = 'Help Pages',
    },
    {
      '<leader>sr',
      function()
        Snacks.picker.resume()
      end,
      desc = 'Resume',
    },
    {
      '<leader>su',
      function()
        Snacks.picker.undo()
      end,
      desc = 'Undo History',
    },
    {
      '<leader>sd',
      function()
        Snacks.picker.diagnostics()
      end,
      desc = 'Diagnostics',
    },
    {
      '<leader>sD',
      function()
        Snacks.picker.diagnostics_buffer()
      end,
      desc = 'Buffer Diagnostics',
    },
    {
      'gd',
      function()
        Snacks.picker.lsp_definitions()
      end,
      desc = 'Goto Definition',
    },
    {
      'gD',
      function()
        Snacks.picker.lsp_declarations()
      end,
      desc = 'Goto Declaration',
    },
    {
      'grr',
      function()
        Snacks.picker.lsp_references()
      end,
      nowait = true,
      desc = 'References',
    },
    {
      'gI',
      function()
        Snacks.picker.lsp_implementations()
      end,
      desc = 'Goto Implementation',
    },
    {
      'gy',
      function()
        Snacks.picker.lsp_type_definitions()
      end,
      desc = 'Goto T[y]pe Definition',
    },
    {
      'gai',
      function()
        Snacks.picker.lsp_incoming_calls()
      end,
      desc = 'C[a]lls Incoming',
    },
    {
      'gao',
      function()
        Snacks.picker.lsp_outgoing_calls()
      end,
      desc = 'C[a]lls Outgoing',
    },
    {
      '<leader>ss',
      function()
        Snacks.picker.lsp_symbols { tree = true, keep_parents = true }
      end,
      desc = 'LSP Symbols',
    },
    {
      '<leader>sS',
      function()
        Snacks.picker.lsp_workspace_symbols { tree = true, keep_parents = true }
      end,
      desc = 'LSP Workspace Symbols',
    },
    {
      ']w',
      function()
        Snacks.words.jump(vim.v.count1)
      end,
      desc = 'Next Reference',
      mode = { 'n', 't' },
    },
    {
      '[w',
      function()
        Snacks.words.jump(-vim.v.count1)
      end,
      desc = 'Prev Reference',
      mode = { 'n', 't' },
    },
    {
      '<leader>N',
      desc = 'Neovim News',
      function()
        Snacks.win {
          file = vim.api.nvim_get_runtime_file('doc/news.txt', false)[1],
          width = 0.6,
          height = 0.6,
          wo = {
            spell = false,
            wrap = false,
            signcolumn = 'yes',
            statuscolumn = ' ',
            conceallevel = 3,
          },
        }
      end,
    },
    {
      '<leader>sn',
      function()
        Snacks.picker.notifications()
      end,
      desc = 'Notification History',
    },
    {
      '<leader>Un',
      function()
        Snacks.notifier.hide()
      end,
      desc = 'Dismiss All Notifications',
    },
    {
      '<leader>sx',
      function()
        require('calum.scratch').select()
      end,
      desc = 'Select Scratch Buffer',
    },
  },
  ---@type snacks.Config
  opts = {
    bigfile = { enabled = true },
    -- quickfile breaks syntax highlighting for filetypes that need the old
    -- regex syntax in addition to treesitter
    quickfile = { enabled = false },
    indent = {
      enabled = true,
      -- Shows only the indent guide for the current scope
      indent = {
        enabled = false,
      },
      animate = {
        enabled = false,
      },
    },
    words = {},
    -- dashboard = { example = 'files' },
    input = {},
    scratch = {
      root = scratch_folder,
    },
    picker = {
      layout = {
        -- reverse = true,
        preset = function()
          return vim.o.columns >= 120 and 'telescope' or 'vertical'
        end,
      },
      formatters = {
        file = {
          filename_first = true,
        },
      },
      previewers = {
        diff = {
          -- Fancy seems to be the best option. There is the "syntax" option to
          -- use neovim built-in, but that is for the "diff" filetype, not the
          -- regular diff view, so syntax highlighting doesn't seem to work
          -- (although installing the "diff" treesitter parser adds some
          -- highlighting for the "diff" parts of the syntax)
          style = 'fancy',
        },
      },
      sources = {
        scratch = {
          finder = scratch_source.scratch,
          format = scratch_source.format,
          actions = scratch_source.actions,
        },
        files = {
          win = {
            input = {
              keys = {
                ['<M-g>'] = { 'switch_smart', mode = { 'i', 'n' } },
              },
            },
          },
          actions = {
            switch_smart = function(picker)
              reopen_picker(picker, 'smart', {
                pattern = picker:filter().pattern,
              })
            end,
          },
        },
        smart = {
          multi = {
            'buffers',
            'recent',
            {
              source = 'files',
              -- Currently we need to define the key here because the same key
              -- is defined in the files config above, but I'll make a PR so
              -- the key can be defined like normal below
              -- https://github.com/folke/snacks.nvim/pull/2695
              win = {
                input = {
                  keys = {
                    ['<M-g>'] = { 'switch_grep', mode = { 'i', 'n' } },
                  },
                },
              },
            },
          },
          -- win = { input = { keys = {
          --   ['<M-g>'] = { 'switch_grep', mode = { 'i', 'n' } },
          -- } } },
          actions = {
            switch_grep = function(picker)
              reopen_picker(picker, 'grep', {
                search = picker:filter().pattern,
              })
            end,
          },
        },
        grep = {
          win = {
            input = {
              keys = {
                ['<M-g>'] = { 'switch_files', mode = { 'i', 'n' } },
              },
            },
          },
          actions = {
            switch_files = function(picker)
              reopen_picker(picker, 'files', {
                pattern = picker:filter().search,
              })
            end,
          },
        },
      },
    },
    notifier = {},
    zen = {
      toggles = {
        dim = false,
      },
    },
  },
  init = function()
    -- Inform LSP about file rename in mini.files
    vim.api.nvim_create_autocmd('User', {
      pattern = 'MiniFilesActionRename',
      callback = function(event)
        Snacks.rename.on_rename_file(event.data.from, event.data.to)
      end,
    })
    vim.api.nvim_create_autocmd('User', {
      pattern = 'VeryLazy',
      callback = function()
        -- Create some toggle mappings
        Snacks.toggle.option('spell', { name = 'Spelling' }):map '<leader>Us'
        Snacks.toggle.option('wrap', { name = 'Wrap' }):map '<leader>Uw'
        Snacks.toggle.option('relativenumber', { name = 'Relative Number' }):map '<leader>UL'
        Snacks.toggle.option('foldenable', { name = 'Folding' }):map 'zi'
        Snacks.toggle.diagnostics():map '<leader>Ud'
        Snacks.toggle.line_number():map '<leader>Ul'
        Snacks.toggle.option('conceallevel', { off = 0, on = vim.o.conceallevel > 0 and vim.o.conceallevel or 2 }):map '<leader>Uc'
        local anti_conceal = true
        Snacks.toggle({
          name = 'Markdown Anti-conceal',
          get = function()
            return anti_conceal
          end,
          set = function(state)
            anti_conceal = state
            -- setup() must be re-run with a non-empty table; it resets render-markdown's cached buffer config
            require('render-markdown').setup { anti_conceal = { enabled = state } }
            require('render-markdown').enable()
          end,
        }):map '<leader>Um'
        Snacks.toggle.treesitter():map '<leader>UT'
        Snacks.toggle.option('background', { off = 'light', on = 'dark', name = 'Dark Background' }):map '<leader>Ub'
        Snacks.toggle.inlay_hints():map '<leader>Uh'
        Snacks.toggle.indent():map '<leader>Ug'
        Snacks.toggle.dim():map '<leader>UD'
        Snacks.toggle.zen():map '<leader>Uz'
        Snacks.toggle.zoom():map '<leader>UZ'
        Snacks.toggle.animate():map '<leader>Ua'

        Snacks.config.style('notification', { focusable = false })
      end,
    })
  end,
}
