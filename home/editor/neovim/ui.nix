# Look and feel: colours, dashboard, notifications, statusline, bufferline, which-key.
#
# Colours: Stylix's nixvim target loads mini.base16 with Stylix's palette (modules/nixos/stylix.nix)
# when Neovim starts; mini.base16 also themes bufferline, which-key, neo-tree, blink.cmp, fzf-lua,
# noice, trouble, gitsigns and dap-ui. On top of that the colours follow the wallpaper, live:
# Noctalia writes the wallpaper's palette to ~/.local/state/nvim/noctalia-palette.lua
# (home/noctalia.nix) and signals every running Neovim, which re-applies it (the Lua at the end).
# Stylix's palette is only what you see before Noctalia has written that file.
{ config, lib, ... }:

let
  # The same base16 palette Stylix uses everywhere else (Ghostty, the bar, GTK, ...).
  c = config.lib.stylix.colors.withHashtag;

  # The same 16 names as Lua expressions (`p.base00`, ...), to build the Lua versions of the
  # lualine theme and the highlight groups below from the same Nix code.
  luaPalette = lib.genAttrs (map (n: "base0${n}") [
    "0"
    "1"
    "2"
    "3"
    "4"
    "5"
    "6"
    "7"
    "8"
    "9"
    "A"
    "B"
    "C"
    "D"
    "E"
    "F"
  ]) (k: lib.generators.mkLuaInline "p.${k}");
  toLua = lib.generators.toLua { };

  # A lualine theme built from a palette. lualine's "auto" theme guesses from
  # highlight groups and gets confused once Normal has no background.
  # Section "c" has no background so the statusline shows the terminal through it.
  mkLualineTheme =
    c:
    let
      mode = color: {
        a = {
          fg = c.base00;
          bg = color;
          gui = "bold";
        };
        b = {
          fg = c.base05;
          bg = c.base02;
        };
        c = {
          fg = c.base04;
          bg = "NONE";
        };
      };
    in
    {
      normal = mode c.base0D;
      insert = mode c.base0B;
      visual = mode c.base0E;
      replace = mode c.base08;
      command = mode c.base0A;
      terminal = mode c.base0C;
      inactive = {
        a = {
          fg = c.base04;
          bg = "NONE";
        };
        b = {
          fg = c.base04;
          bg = "NONE";
        };
        c = {
          fg = c.base03;
          bg = "NONE";
        };
      };
    };
  lualineTheme = mkLualineTheme c;

  # Highlight groups that would otherwise paint an opaque block inside Ghostty
  # (terminal opacity 0.85). Floats and menus keep their base01 background on purpose:
  # they need contrast to be readable.
  #
  # nixvim applies these with nvim_set_hl, which replaces the whole group, so each one
  # also restores its palette foreground (otherwise line numbers etc. turn bright white).
  clear = fg: {
    inherit fg;
    bg = "none";
    ctermbg = "none";
  };
  # Group -> which palette colour its text keeps.
  transparentGroups = {
    # Stylix makes these transparent; the colours put the palette's text colour back.
    Normal = "base05";
    NonText = "base03";
    SignColumn = "base03";
    LineNr = "base03";
    LineNrAbove = "base03";
    LineNrBelow = "base03";
    # Extra groups Stylix does not cover.
    NormalNC = "base05"; # unfocused windows
    EndOfBuffer = "base03";
    FoldColumn = "base0C";
    WinSeparator = "base02";
    CursorLineNr = "base0D";
    StatusLine = "base04";
    StatusLineNC = "base03";
    TabLineFill = "base03";
    # neo-tree copies Normal when it starts, so it needs its own entries.
    NeoTreeNormal = "base05";
    NeoTreeNormalNC = "base05";
    NeoTreeEndOfBuffer = "base03";
  };
  highlightsFor = palette: lib.mapAttrs (_: key: clear palette.${key}) transparentGroups;
in
{
  # Stylix makes Normal, the sign column and the number column transparent.
  stylix.targets.nixvim.transparentBackground = {
    main = true;
    signColumn = true;
    numberLine = true;
  };

  programs.nixvim = {
    highlightOverride = highlightsFor c;

    # Live colours from the wallpaper (see the top of this file). Runs last, after the plugins
    # are set up.
    extraConfigLuaPost = ''
      do
        local palette_file = vim.fn.stdpath("state") .. "/noctalia-palette.lua"

        -- The palette as mini.base16 colours, then the transparent groups and the lualine theme
        -- rebuilt from it (generated from the same Nix code as the build-time ones above).
        local function apply()
          local ok, p = pcall(dofile, palette_file)
          if not ok or type(p) ~= "table" then
            return -- no palette written yet: keep Stylix's
          end
          require("mini.base16").setup({ palette = p })
          for group, opts in pairs(${toLua (highlightsFor luaPalette)}) do
            vim.api.nvim_set_hl(0, group, opts)
          end
          local has_lualine, lualine = pcall(require, "lualine")
          if has_lualine then
            local cfg = lualine.get_config()
            cfg.options.theme = ${toLua (mkLualineTheme luaPalette)}
            lualine.setup(cfg)
          end
        end

        -- Noctalia's hook (home/noctalia.nix) sends SIGUSR1 to the Neovims listed in this
        -- directory, one empty file per process id, removed when Neovim exits. A list rather
        -- than `pkill nvim`: a Neovim without this handler (`nvim --clean`) would be killed by
        -- the signal.
        local dir = (vim.env.XDG_RUNTIME_DIR or vim.fn.stdpath("run")) .. "/nvim-noctalia"
        vim.fn.mkdir(dir, "p")
        local pid_file = dir .. "/" .. vim.fn.getpid()
        local f = io.open(pid_file, "w")
        if f then
          f:close()
        end
        vim.api.nvim_create_autocmd("VimLeavePre", {
          callback = function()
            os.remove(pid_file)
          end,
        })
        local signal = vim.uv.new_signal()
        signal:start("sigusr1", vim.schedule_wrap(apply))

        apply()
      end
    '';

    plugins = {
      # Breadcrumbs (file > class > method) in the window bar, like VS Code.
      dropbar.enable = true;

      # --- Icons & core UI ---
      web-devicons.enable = true;
      nui.enable = true;

      # --- Dashboard ---
      alpha = {
        enable = true;
        theme = "dashboard";
      };
      notify = {
        enable = true;
        settings = {
          timeout = 3000;
          # nvim-notify needs a real colour to fade from when Normal is transparent.
          background_colour = c.base00;
        };
      };

      indent-blankline.enable = true;
      illuminate.enable = true;
      zen-mode.enable = true;
      smear-cursor.enable = true;
      # --- Noice ---
      noice = {
        enable = true;
        settings = {
          lsp.override = {
            "vim.lsp.util.convert_input_to_markdown_lines" = true;
            "vim.lsp.util.stylize_markdown" = true;
          };
          presets = {
            bottom_search = true;
            command_palette = true;
            long_message_to_split = true;
            lsp_doc_border = true;
          };
        };
      };

      # --- Bufferline & Lualine ---
      bufferline = {
        enable = true;
        settings.options = {
          diagnostics = "nvim_lsp";
          always_show_bufferline = false;
          offsets = [
            {
              filetype = "neo-tree";
              text = "Explorer";
              highlight = "Directory";
              text_align = "left";
            }
          ];
        };
      };

      lualine = {
        enable = true;
        settings.options = {
          theme = lualineTheme;
          globalstatus = true;
          disabled_filetypes.statusline = [
            "dashboard"
            "alpha"
          ];
        };
      };

      # --- Which-Key ---
      which-key = {
        enable = true;
        settings = {
          preset = "helix";
          spec = [
            {
              __unkeyed-1 = "<leader>b";
              group = "buffer";
            }
            {
              __unkeyed-1 = "<leader>c";
              group = "code";
            }
            {
              __unkeyed-1 = "<leader>cr";
              group = "refactor (java)";
            }
            {
              __unkeyed-1 = "<leader>d";
              group = "debug";
            }
            {
              __unkeyed-1 = "<leader>f";
              group = "file/find";
            }
            {
              __unkeyed-1 = "<leader>g";
              group = "git";
            }
            {
              __unkeyed-1 = "<leader>o";
              group = "tasks (overseer)";
            }
            {
              __unkeyed-1 = "<leader>q";
              group = "quit/session";
            }
            {
              __unkeyed-1 = "<leader>s";
              group = "search";
            }
            {
              __unkeyed-1 = "<leader>t";
              group = "test";
            }
            {
              __unkeyed-1 = "<leader>u";
              group = "ui/toggle";
            }
            {
              __unkeyed-1 = "<leader>w";
              group = "windows";
            }
            {
              __unkeyed-1 = "<leader>x";
              group = "diagnostics/quickfix";
            }
            {
              __unkeyed-1 = "[";
              group = "prev";
            }
            {
              __unkeyed-1 = "]";
              group = "next";
            }
            {
              __unkeyed-1 = "g";
              group = "goto";
            }
            {
              __unkeyed-1 = "gs";
              group = "surround";
            }
          ];
        };
      };

    };
    keymaps = [
      {
        mode = "n";
        key = "<leader>;";
        action.__raw = "function() require('dropbar.api').pick() end";
        options.desc = "Pick Breadcrumb";
      }
      {
        mode = "n";
        key = "<leader>uw";
        action = "<cmd>set wrap!<cr>";
        options.desc = "Toggle Word Wrap";
      }
      {
        mode = "n";
        key = "<leader>ul";
        action = "<cmd>set relativenumber!<cr>";
        options.desc = "Toggle Relative Number";
      }
      {
        mode = "n";
        key = "<leader>uh";
        action.__raw = "function() vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled()) end";
        options.desc = "Toggle Inlay Hints";
      }
      {
        mode = "n";
        key = "<leader>uz";
        action = "<cmd>ZenMode<cr>";
        options.desc = "Toggle Zen Mode";
      }
      {
        mode = "n";
        key = "<leader>un";
        action.__raw = "function() require('notify').dismiss({ silent = true, pending = true }) end";
        options.desc = "Dismiss All Notifications";
      }
    ];
  };
}
