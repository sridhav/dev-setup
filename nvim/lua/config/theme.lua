-- Which colorscheme this Neovim should wear.
--
-- The OS appearance is the source of truth for light/dark (see sh/theme.sh),
-- and a *profile* picks which pair of themes light/dark mean:
--
--   catppuccin     light -> latte                 dark -> mocha
--   scleral        light -> no clown fiesta light dark -> kanagawa dragon
--   kanso-scleral  light -> kanso pearl           dark -> kanagawa dragon
--   cornea         light -> cornea light          dark -> cornea dark
--   cornea-clear / -clear-medium / -lens / -lens-vivid: their own light, cornea dark
--   kanso-paper / -soft / -distinct / -distinct-plus / -clear: their own light, kanagawa dragon
--
-- The two scleral profiles are chosen for the lowest visible light scatter;
-- their halves come from different families because each is picked on its own
-- merits. They differ only in the light half, which is the one that scatters.
-- Both are read from the cache `make light` / `make dark` write, so Neovim
-- never has to shell out.
local M = {}

local function cache_dir()
  return (vim.env.XDG_CACHE_HOME or (vim.env.HOME .. "/.cache")) .. "/dev-setup/"
end

local function read(name, allowed, fallback)
  local f = io.open(cache_dir() .. name, "r")
  if f then
    local v = (f:read("l") or ""):gsub("%s", "")
    f:close()
    if allowed[v] then return v end
  end
  return fallback
end

function M.mode()
  local m = read("flavour", { light = true, dark = true }, nil)
  if m then return m end
  return vim.env.DEV_SETUP_THEME == "light" and "light" or "dark"
end

-- The profiles this Neovim knows, and what each resolves to. SCHEMES is the
-- `:colorscheme` name, which is *not* the slug -- `kanagawa-dragon` is the slug
-- but `kanagawa` is the colourscheme. SLUGS is the slug every per-theme file is
-- named after; it has to match THEME_PROFILES in sh/lib.sh and
-- DEV_SETUP_PROFILE_SLUGS in zsh/theme.zsh (THEMES.md).
local SCHEMES = {
  catppuccin      = { light = "catppuccin",       dark = "catppuccin" },
  scleral         = { light = "no-clown-fiesta",  dark = "kanagawa-dragon" },
  ["kanso-scleral"] = { light = "kanso-pearl",    dark = "kanagawa-dragon" },
  ["kanso-paper"] = { light = "kanso-pearl", dark = "kanagawa-dragon" },
  ["kanso-paper-soft"] = { light = "kanso-pearl", dark = "kanagawa-dragon" },
  ["kanso-paper-distinct"] = { light = "kanso-pearl", dark = "kanagawa-dragon" },
  ["kanso-paper-distinct-plus"] = { light = "kanso-pearl", dark = "kanagawa-dragon" },
  ["kanso-paper-clear"] = { light = "kanso-pearl", dark = "kanagawa-dragon" },
  cornea          = { light = "catppuccin",       dark = "catppuccin" },
  ["cornea-clear"] = { light = "catppuccin", dark = "catppuccin" },
  ["cornea-clear-medium"] = { light = "catppuccin", dark = "catppuccin" },
  ["cornea-lens"] = { light = "catppuccin", dark = "catppuccin" },
  ["cornea-lens-vivid"] = { light = "catppuccin", dark = "catppuccin" },
}

-- Profiles whose themes were designed in this repo (ghostty/themes, CORNEA.md)
-- and so have no Neovim plugin of their own. They wear catppuccin.nvim with
-- the generated palette poured into it through color_overrides: Catppuccin's
-- highlight coverage, none of Catppuccin's colours. M.apply then adjusts what
-- Catppuccin's own choices get wrong for these targets (see tune_designed).
-- true: both modes. "light" / "dark": only that mode (the other half is a
-- picked theme with a Neovim scheme of its own).
local ON_CATPPUCCIN = {
  cornea = true,
  ["cornea-clear"] = true,
  ["cornea-clear-medium"] = true,
  ["cornea-lens"] = true,
  ["cornea-lens-vivid"] = true,
}

-- Profiles that set keywords and functions bold. Ghostty draws their bold in
-- the font's Medium weight (font-style-bold in the profile's Ghostty theme),
-- so code is told apart by weight as well as colour, without a heavy stroke
-- (CORNEA.md: weight up to Medium).
local function designed(profile, mode)
  local v = ON_CATPPUCCIN[profile]
  return v == true or v == mode
end

-- The Kanso Paper family (THEMES.md): the real Kanso Pearl colourscheme, so
-- Kanso decides what is highlighted and how, with its colours swapped for the
-- profile's palette (nvim/lua/themes/<slug>.lua) through kanso.nvim's own
-- colors.theme.pearl overrides. Six hue families, mapped the way Kanso uses
-- its own: keywords violet, functions blue, strings green, types cyan,
-- numbers red, constants amber.
local KANSO_PAPER = {
  ["kanso-paper"] = true,
  ["kanso-paper-soft"] = true,
  ["kanso-paper-distinct"] = true,
  ["kanso-paper-distinct-plus"] = true,
  ["kanso-paper-clear"] = true,
}

local function blend(a, b, t)
  local function ch(h, i) return tonumber(h:sub(i, i + 1), 16) end
  local out = "#"
  for i = 2, 6, 2 do
    out = out .. string.format("%02x", math.floor(ch(a, i) * t + ch(b, i) * (1 - t) + 0.5))
  end
  return out
end

local function kanso_paper(c)
  return {
    ui = {
      fg = c.text, fg_dim = c.subtext0, fg_reverse = c.surface1,
      bg_dim = c.mantle, bg_m3 = c.base, bg_m2 = c.base, bg_m1 = c.base, bg = c.base,
      bg_p1 = c.surface0, bg_p2 = c.surface0,
      nontext = c.overlay0, whitespace = c.surface2, special = c.overlay2,
      indent_line = c.surface1, active_indent_line = c.surface2,
      bg_visual = c.surface1, bg_search = c.surface2,
      cursor_line_nr_foreground = c.overlay0, cursor_line_nr_active_foreground = c.text,
      cursor_bg = c.text, cursor_fg = c.base,
      pmenu = { fg = c.subtext1, bg = c.base, bg_sel = c.surface1, bg_thumb = c.surface1, bg_sbar = c.base },
      float = { fg = c.subtext1, bg = c.base, fg_border = c.surface2, bg_border = c.base },
    },
    syn = {
      string = c.green, number = c.red, constant = c.peach, identifier = c.mauve,
      parameter = c.subtext1, fun = c.blue, statement = c.mauve, keyword = c.mauve,
      operator = c.subtext0, preproc = c.subtext0, type = c.teal, regex = c.yellow,
      deprecated = c.overlay1, comment = c.overlay2, punct = c.subtext0,
      special1 = c.yellow, special2 = c.mauve, special3 = c.mauve,
    },
    vcs = { added = c.green, removed = c.red, changed = c.yellow, untracked = c.overlay0 },
    diff = {
      add = blend(c.green, c.base, 0.18), delete = blend(c.red, c.base, 0.18),
      change = blend(c.blue, c.base, 0.14), text = blend(c.yellow, c.base, 0.24),
    },
    diag = { error = c.red, ok = c.green, warning = c.yellow, info = c.blue, hint = c.teal },
    term = {
      c.subtext1, c.red, c.green, c.yellow, c.blue, c.mauve, c.teal, c.text,
      c.overlay2, c.red, c.green, c.yellow, c.blue, c.mauve, c.teal, c.subtext1,
      c.peach, c.red,
    },
  }
end

local WEIGHTED = { ["cornea-clear-medium"] = true }

-- Done after the colorscheme rather than through catppuccin's no_italic and
-- custom_highlights: its compiler captures the options table the first time it
-- loads, so a second setup() changes the palette (read fresh) but not those.
--   * No italics. A slanted stroke is one more thing for an irregular cornea
--     to smear, and the palette already separates comments by contrast.
--   * Line numbers on overlay0, the faintest *text* slot (APCA Lc 63 light,
--     -43 dark). Catppuccin draws them in surface1, a background tone: Lc ~14
--     here, under the Lc 30 floor for anything meant to be read.
local function tune_designed(c, weighted)
  for name, hl in pairs(vim.api.nvim_get_hl(0, {})) do
    if hl.italic and not hl.link then
      hl.italic = false
      vim.api.nvim_set_hl(0, name, hl)
    end
  end
  vim.api.nvim_set_hl(0, "LineNr", { fg = c.overlay0 })
  vim.api.nvim_set_hl(0, "LineNrAbove", { fg = c.overlay0 })
  vim.api.nvim_set_hl(0, "LineNrBelow", { fg = c.overlay0 })
  if weighted then
    local groups = { "Keyword", "Statement", "Conditional", "Repeat", "Exception", "Include", "Function" }
    for name in pairs(vim.api.nvim_get_hl(0, {})) do
      if name:match("^@keyword") or name:match("^@function") then table.insert(groups, name) end
    end
    for _, name in ipairs(groups) do
      local hl = vim.api.nvim_get_hl(0, { name = name })
      if not hl.link then
        hl.bold = true
        vim.api.nvim_set_hl(0, name, hl)
      end
    end
  end
end

local SLUGS = {
  catppuccin      = { light = "latte",       dark = "mocha" },
  scleral         = { light = "ncf-light",   dark = "kanagawa-dragon" },
  ["kanso-scleral"] = { light = "kanso-pearl", dark = "kanagawa-dragon" },
  ["kanso-paper"] = { light = "kanso-paper", dark = "kanagawa-dragon" },
  ["kanso-paper-soft"] = { light = "kanso-paper-soft", dark = "kanagawa-dragon" },
  ["kanso-paper-distinct"] = { light = "kanso-paper-distinct", dark = "kanagawa-dragon" },
  ["kanso-paper-distinct-plus"] = { light = "kanso-paper-distinct-plus", dark = "kanagawa-dragon" },
  ["kanso-paper-clear"] = { light = "kanso-paper-clear", dark = "kanagawa-dragon" },
  cornea          = { light = "cornea-light", dark = "cornea-dark" },
  ["cornea-clear"] = { light = "cornea-clear-light", dark = "cornea-dark" },
  ["cornea-clear-medium"] = { light = "cornea-clear-light", dark = "cornea-dark" },
  ["cornea-lens"] = { light = "cornea-lens-light", dark = "cornea-dark" },
  ["cornea-lens-vivid"] = { light = "cornea-lens-vivid-light", dark = "cornea-dark" },
}

-- Validated against SLUGS rather than a second list, so adding a profile above
-- is the only edit; an unknown name falls back to Catppuccin.
function M.profile()
  local allowed = {}
  for name in pairs(SLUGS) do allowed[name] = true end
  return read("profile", allowed, "catppuccin")
end

function M.slug()
  return (SLUGS[M.profile()] or SLUGS.catppuccin)[M.mode()]
end

-- The 26 Catppuccin colour names for whichever theme is active, so the bars
-- (lualine, bufferline) can be coloured the same way under every profile.
--
-- Catppuccin publishes its own palettes; everything else is generated into
-- nvim/lua/themes/<slug>.lua by sh/gen-theme.py, with the same keys.
--
-- Not keyed off vim.o.background: a colourscheme is free to leave that wrong,
-- and the scleral profile's light half does (no-clown-fiesta's light variant
-- applies light colours with 'background' still on "dark"). Anything reading
-- the flag then picks its dark defaults over a light page -- lualine's "auto"
-- theme above all. The cache is the source of truth here, as everywhere else.
function M.palette()
  local slug = M.slug()
  if slug == "latte" or slug == "mocha" then
    local ok, p = pcall(function() return require("catppuccin.palettes").get_palette(slug) end)
    if ok and p then return p end
  end
  local ok, p = pcall(require, "themes." .. slug)
  if ok and type(p) == "table" then return p end
  return require("catppuccin.palettes").get_palette("mocha")
end

-- A lualine theme in Catppuccin's shape, from any palette. Used for the
-- profiles that have no lualine port of their own; the Catppuccin profile
-- keeps the official one ("auto" finds it).
function M.lualine_theme()
  local c = M.palette()
  local function mode_colors(accent)
    return { a = { bg = accent, fg = c.base, gui = "bold" }, b = { bg = c.surface0, fg = accent } }
  end
  local t = {
    normal   = mode_colors(c.blue),
    insert   = mode_colors(c.green),
    terminal = mode_colors(c.teal),
    command  = mode_colors(c.peach),
    visual   = mode_colors(c.mauve),
    replace  = mode_colors(c.red),
    inactive = {
      a = { bg = c.mantle, fg = c.blue },
      b = { bg = c.mantle, fg = c.surface1, gui = "bold" },
      c = { bg = c.mantle, fg = c.overlay0 },
    },
  }
  -- The middle section is the bar's own background: the same mantle the tmux
  -- bar uses, so the two read as one surface. Without it lualine leaves the
  -- gaps between sections on the colourscheme's StatusLine group, which is
  -- where the light "gap" in a dark bar came from.
  for _, name in ipairs({ "normal", "insert", "terminal", "command", "visual", "replace" }) do
    t[name].c = { bg = c.mantle, fg = c.text }
  end
  return t
end

-- Bufferline highlights, in the same spirit as catppuccin's bufferline port:
-- the open buffer on the editor's own background, the rest sunk into the
-- mantle the bar is drawn on. Catppuccin keeps its port (M.bufferline below);
-- this is for the profiles that have none, which would otherwise be left with
-- whatever bufferline derives -- for a colourscheme that lies about
-- 'background', a near-black tab bar over a light page.
function M.bufferline_highlights()
  local c = M.palette()
  local hl, on_bar, on_page = {}, { bg = c.mantle }, { bg = c.base }
  local function set(group, fg, bg, extra)
    hl[group] = vim.tbl_extend("force", { fg = fg, bg = bg }, extra or {})
  end
  set("fill", c.overlay0, c.mantle)
  set("background", c.overlay1, c.mantle)
  set("buffer_visible", c.subtext0, c.base)
  set("buffer_selected", c.text, c.base, { bold = true, italic = false })
  set("separator", c.mantle, c.mantle)
  set("separator_visible", c.mantle, c.base)
  set("separator_selected", c.mantle, c.base)
  set("indicator_visible", c.base, c.base)
  set("indicator_selected", c.blue, c.base)
  set("duplicate", c.overlay0, c.mantle, { italic = true })
  set("duplicate_visible", c.subtext0, c.base, { italic = true })
  set("duplicate_selected", c.text, c.base, { italic = true })
  set("tab", c.overlay1, c.mantle)
  set("tab_selected", c.blue, c.base, { bold = true })
  set("tab_separator", c.mantle, c.mantle)
  set("tab_separator_selected", c.mantle, c.base)
  set("offset_separator", c.mantle, c.mantle)
  -- One colour per state, on the bar or on the page depending on the tab.
  for _, s in ipairs({
    { "modified", c.peach }, { "close_button", c.overlay1 },
    { "error", c.red }, { "warning", c.yellow }, { "info", c.sky }, { "hint", c.teal },
    { "error_diagnostic", c.red }, { "warning_diagnostic", c.yellow },
    { "info_diagnostic", c.sky }, { "hint_diagnostic", c.teal },
  }) do
    local name, colour = s[1], s[2]
    hl[name] = vim.tbl_extend("force", { fg = colour }, on_bar)
    hl[name .. "_visible"] = vim.tbl_extend("force", { fg = colour }, on_page)
    hl[name .. "_selected"] = vim.tbl_extend("force", { fg = colour, bold = true }, on_page)
  end
  hl.close_button_selected = { fg = c.red, bg = c.base }
  return hl
end

-- Bufferline's colours for the active profile: Catppuccin's own port where it
-- applies, the table above otherwise.
function M.bufferline()
  if M.profile() == "catppuccin" then
    local ok, t = pcall(function() return require("catppuccin.special.bufferline").get_theme() end)
    if ok and t then return t end
  end
  return M.bufferline_highlights()
end

function M.apply()
  local mode, profile = M.mode(), M.profile()
  -- Set it first, for the colorschemes that pick their variant from it...
  vim.o.background = mode
  local scheme = (SCHEMES[profile] or SCHEMES.catppuccin)[mode]
  -- Catppuccin is set up afresh on every apply, so leaving the cornea profile
  -- takes its palette back out. The compiled cache is keyed on these options,
  -- so this costs a recompile only when they actually change.
  local ok_ctp, ctp = pcall(require, "catppuccin")
  if ok_ctp and M.catppuccin_opts then
    local opts = M.catppuccin_opts
    if designed(profile, mode) then
      local flavour = mode == "light" and "latte" or "mocha"
      opts = vim.tbl_deep_extend("force", opts, {
        color_overrides = { [flavour] = M.palette() },
      })
    end
    ctp.setup(opts)
  end
  -- kanso.nvim merges every setup() into its config, so set the Pearl overrides
  -- outright each time: the Kanso Paper palette for those profiles, nothing for
  -- plain Kanso Pearl (kanso-scleral), which must stay as shipped.
  if scheme == "kanso-pearl" then
    local ok_k, kanso = pcall(require, "kanso")
    if ok_k then
      kanso.config.colors.theme.pearl = (KANSO_PAPER[profile] and mode == "light") and kanso_paper(M.palette()) or {}
    end
  end
  -- A missing colorscheme must not break startup: fall back to catppuccin,
  -- which is always installed.
  local ok = pcall(vim.cmd.colorscheme, scheme)
  if not ok then pcall(vim.cmd.colorscheme, "catppuccin") end
  -- Set before the colorscheme and deliberately not re-asserted after: setting
  -- 'background' once a colorscheme is loaded makes Neovim reset every
  -- highlight group to its built-in default, throwing the theme away. So a
  -- theme that ignores the flag (no-clown-fiesta's light variant, the scleral
  -- profile's light half, leaves it on "dark" while painting light) cannot be
  -- corrected -- which is why nothing here is allowed to trust it. Kanso Pearl
  -- reads it properly; no-clown-fiesta does not, and the next theme might not.
  --
  -- The two bars are drawn on the mantle (M.lualine_theme, M.bufferline), but
  -- the cells neither plugin paints -- the stretch between lualine's middle
  -- and right sections above all -- fall back to these groups. Left on the
  -- colourscheme's own they were a paler shade than the bar, which is the gap
  -- that appeared and disappeared with the length of the middle section.
  local c = M.palette()
  if designed(profile, mode) then tune_designed(c, WEIGHTED[profile]) end
  vim.api.nvim_set_hl(0, "StatusLine", { fg = c.text, bg = c.mantle })
  vim.api.nvim_set_hl(0, "StatusLineNC", { fg = c.overlay1, bg = c.mantle })
  vim.api.nvim_set_hl(0, "TabLineFill", { fg = c.overlay0, bg = c.mantle })
  M._applied = profile .. "/" .. mode
end

-- Re-apply only on a real change; recompiling a colorscheme on every focus
-- event is wasted work.
function M.sync()
  if M._applied ~= (M.profile() .. "/" .. M.mode()) then M.apply() end
end

return M
