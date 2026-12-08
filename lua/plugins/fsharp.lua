-- F# support (no LazyVim extra exists, so this mirrors how the lang extras are built)
return {
  -- Syntax highlighting / indent
  {
    "nvim-treesitter/nvim-treesitter",
    opts = function(_, opts)
      opts.ensure_installed = opts.ensure_installed or {}
      vim.list_extend(opts.ensure_installed, { "fsharp" })
    end,
  },

  -- Install tooling through Mason
  {
    "mason-org/mason.nvim",
    opts = function(_, opts)
      opts.ensure_installed = opts.ensure_installed or {}
      vim.list_extend(opts.ensure_installed, { "fsautocomplete", "fantomas", "netcoredbg" })
    end,
  },

  -- mason-lspconfig auto-enables installed servers; stop it from attaching a
  -- second fsautocomplete client next to Ionide's
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        fsautocomplete = { enabled = false },
      },
    },
  },

  -- Ionide-vim: LSP (it ships its own vim.lsp config for fsautocomplete, so
  -- do NOT also add fsautocomplete to lspconfig servers) + F# Interactive (FSI)
  {
    "ionide/Ionide-vim",
    ft = { "fsharp", "fsharp_project" },
    init = function()
      -- Mason puts fsautocomplete on PATH inside nvim
      vim.g["fsharp#fsautocomplete_command"] = { "fsautocomplete" }
      -- FSI window: 12-line split at the bottom (use "vnew" for a vertical split)
      vim.g["fsharp#fsi_window_command"] = "vnew"
      -- Keep focus in the code buffer when sending to FSI
      vim.g["fsharp#fsi_focus_on_send"] = 0
    end,
    config = function()
      vim.api.nvim_create_autocmd("FileType", {
        pattern = "fsharp",
        callback = function(ev)
          local function map(mode, lhs, rhs, desc)
            vim.keymap.set(mode, lhs, rhs, { buffer = ev.buf, silent = true, desc = desc })
          end
          -- Built in: <M-CR> sends line/selection, <M-@> toggles the FSI window
          map("n", "<localleader>t", "<cmd>FsiShow<cr>", "FSI: toggle window")
          map("n", "<localleader>l", "<cmd>call fsharp#sendLineToFsi()<cr>", "FSI: send line")
          map("v", "<localleader>s", ":call fsharp#sendSelectionToFsi()<cr><esc>", "FSI: send selection")
          map("n", "<localleader>b", "<cmd>FsiEvalBuffer<cr>", "FSI: send buffer")
          map("n", "<localleader>r", "<cmd>FsiReset<cr>", "FSI: reset session")
        end,
      })

      -- The FSI buffer is a :terminal; in terminal mode every key goes to the
      -- REPL. Add escape hatches for that buffer only.
      vim.api.nvim_create_autocmd("TermOpen", {
        callback = function(ev)
          if not vim.api.nvim_buf_get_name(ev.buf):find("fsi", 1, true) then
            return
          end
          local function tmap(lhs, rhs, desc)
            vim.keymap.set("t", lhs, rhs, { buffer = ev.buf, silent = true, desc = desc })
          end
          -- <Esc> leaves terminal mode -> normal mode, so `:` and all other
          -- normal-mode keys work again (press `i` to type in the REPL again)
          tmap("<Esc>", [[<C-\><C-n>]], "FSI: normal mode")
          -- Window navigation without leaving terminal mode first
          tmap("<C-h>", "<cmd>wincmd h<cr>", "Go to left window")
          tmap("<C-j>", "<cmd>wincmd j<cr>", "Go to lower window")
          tmap("<C-k>", "<cmd>wincmd k<cr>", "Go to upper window")
          tmap("<C-l>", "<cmd>wincmd l<cr>", "Go to right window")
        end,
      })
    end,
  },

  -- Formatting: Fantomas
  {
    "stevearc/conform.nvim",
    opts = {
      formatters_by_ft = {
        fsharp = { "fantomas" },
      },
    },
  },

  -- Debugging: netcoredbg (dap.core extra is already enabled)
  {
    "mfussenegger/nvim-dap",
    optional = true,
    opts = function()
      local dap = require("dap")
      dap.adapters.coreclr = {
        type = "executable",
        command = "netcoredbg",
        args = { "--interpreter=vscode" },
      }
      dap.configurations.fsharp = {
        {
          type = "coreclr",
          name = "Launch .dll",
          request = "launch",
          program = function()
            return vim.fn.input("Path to dll: ", vim.fn.getcwd() .. "/bin/Debug/", "file")
          end,
        },
      }
    end,
  },

  -- Testing: neotest (test.core extra is already enabled)
  {
    "nvim-neotest/neotest",
    optional = true,
    dependencies = { "Issafalcon/neotest-dotnet" },
    opts = {
      adapters = { ["neotest-dotnet"] = {} },
    },
  },
}
