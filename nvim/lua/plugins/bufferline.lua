-- Open buffers as tabs along the top. Hidden while only one buffer is open.

-- Every tab gets a coloured icon, from mini.icons (lua/plugins/mini-icons.lua).
-- A file it doesn't know at all gets the plain file icon in a hue picked from
-- its extension (or its name, without one), so unknown kinds of file still
-- differ from each other on the bar.
local function element_icon(e)
	local ok, icons = pcall(require, "mini.icons")
	if not ok or e.directory then
		return nil
	end
	local name = vim.fn.fnamemodify(e.path, ":t")
	local glyph, hl, is_default = icons.get("file", name)
	if is_default then
		local key = (e.extension and e.extension ~= "") and e.extension or name
		hl = require("plugins.mini-icons").hue_for(key)
	end
	return glyph, hl
end

-- The tab bar's ◀ ▶ markers (shown when there are more tabs than fit) are
-- only text in bufferline: the right one even falls inside the last tab's
-- click area, so clicking it opened that file. Wrap each in its own click
-- region that scrolls the bar one tab that way, by opening the first file
-- hidden on that side.
local LEFT_MARKER, RIGHT_MARKER = "\u{f0d9}", "\u{f0da}"

function _G.dev_setup_tab_scroll(side)
	local state = require("bufferline.state")
	local vis, all = state.visible_components, state.components
	if #vis == 0 then
		return
	end
	local edge = side == 1 and vis[1].id or vis[#vis].id
	for i, c in ipairs(all) do
		if c.id == edge then
			local target = all[side == 1 and i - 1 or i + 1]
			if target then
				require("bufferline").go_to(side == 1 and i - 1 or i + 1, true)
			end
			return
		end
	end
end

function _G.dev_setup_tabline()
	local line = _G.nvim_bufferline()
	for side, icon in ipairs({ LEFT_MARKER, RIGHT_MARKER }) do
		line = line:gsub(
			"(%%#BufferLineTruncMarker# %d+ %%#BufferLineTruncMarker#" .. vim.pesc(icon) .. " )",
			"%%" .. side .. "@v:lua.dev_setup_tab_scroll@%1%%X",
			1
		)
	end
	return line
end

-- bufferline points 'tabline' at itself on every setup(); call after each.
local function setup(opts)
	require("bufferline").setup(opts)
	vim.o.tabline = "%!v:lua.dev_setup_tabline()"
end

-- Rebuilt whenever the colourscheme changes, so the tab bar follows
-- `make light` / `make dark` and a profile switch in an open Neovim.
local function make_opts()
	return {
		-- Colours for whichever theme is active: Catppuccin's bufferline port
		-- under that profile, a palette-built set under any other
		-- (lua/config/theme.lua). Taking Catppuccin's unconditionally is what
		-- painted a Mocha-black tab bar over the light scleral theme:
		-- no-clown-fiesta light leaves 'background' on "dark", so the port
		-- handed back its dark flavour.
		highlights = require("config.theme").bufferline(),
		options = {
			-- Ours win over the colourscheme's. bufferline is "themable" by
			-- default, which means it registers its highlights with
			-- `default = true` and any group a colourscheme already defines
			-- stays put -- kanso.nvim ships BufferLineBufferSelected with no
			-- background, which left the open tab unlifted. We supply a full
			-- palette-built set for every profile, so there is nothing to
			-- defer to.
			themable = false,
			-- Snacks.bufdelete keeps the window layout when a buffer closes.
			close_command = function(n)
				Snacks.bufdelete(n)
			end,
			right_mouse_command = function(n)
				Snacks.bufdelete(n)
			end,
			-- Each tab a block with a full-cell gap either side (the separator
			-- is drawn in the bar's colour), and the open one underlined in the
			-- accent; colours in lua/config/theme.lua. tab_size 0: each tab is
			-- as wide as its name, not padded out to a fixed width, so more fit.
			separator_style = { "█", "█" },
			tab_size = 0,
			-- A long name is cut to this many characters, ending in "…".
			max_name_length = 20,
			truncate_names = true,
			indicator = { style = "underline" },
			get_element_icon = element_icon,
			left_trunc_marker = LEFT_MARKER,
			right_trunc_marker = RIGHT_MARKER,
			diagnostics = "nvim_lsp",
			always_show_bufferline = false,
			-- Start the tabs after the file tree instead of drawing over it.
			-- The entry stays (that is what reserves the width); only its label
			-- goes, because the explorer already names itself in its own border
			-- title and two "Explorer"s stacked is one too many.
			offsets = {
				{ filetype = "snacks_layout_box", text = "", highlight = "Directory", text_align = "left" },
			},
		},
	}
end

-- Keep at most MAX_BUFFERS files open: opening one more closes the one used
-- least recently. With dozens open the bar showed a handful and hid the rest
-- behind its arrows, with no way to tell how many. Never closed: a file with
-- unsaved changes, a pinned one (<leader>bp), one showing in a window, and
-- anything that isn't a plain file (terminals, help, the tree).
local MAX_BUFFERS = 8

local function is_pinned(buf)
	local ok, groups = pcall(require, "bufferline.groups")
	return ok and groups._is_pinned({ id = buf }) or false
end

local function trim_buffers()
	local candidates, count = {}, 0
	for _, info in ipairs(vim.fn.getbufinfo({ buflisted = 1 })) do
		if vim.bo[info.bufnr].buftype == "" then
			count = count + 1
			if info.changed == 0 and #info.windows == 0 and not is_pinned(info.bufnr) then
				table.insert(candidates, info)
			end
		end
	end
	table.sort(candidates, function(a, b)
		return a.lastused < b.lastused
	end)
	for _, info in ipairs(candidates) do
		if count <= MAX_BUFFERS then
			break
		end
		Snacks.bufdelete({ buf = info.bufnr })
		count = count - 1
	end
end

return {
	"akinsho/bufferline.nvim",
	version = "*",
	dependencies = { "nvim-mini/mini.icons" },
	event = "VeryLazy",
	keys = {
		-- [b / ]b are Neovim's own :bprev / :bnext; these follow the tab order
		-- instead, which changes once buffers are pinned or moved.
		{ "[b", "<cmd>BufferLineCyclePrev<cr>", desc = "Previous buffer" },
		{ "]b", "<cmd>BufferLineCycleNext<cr>", desc = "Next buffer" },
		{ "[B", "<cmd>BufferLineMovePrev<cr>", desc = "Move buffer left" },
		{ "]B", "<cmd>BufferLineMoveNext<cr>", desc = "Move buffer right" },
		{ "<leader>bp", "<cmd>BufferLineTogglePin<cr>", desc = "Pin buffer" },
		{ "<leader>bP", "<cmd>BufferLineGroupClose ungrouped<cr>", desc = "Delete unpinned buffers" },
	},
	opts = make_opts,
	config = function(_, opts)
		setup(opts)
		vim.api.nvim_create_autocmd("ColorScheme", {
			group = vim.api.nvim_create_augroup("dev_setup_bufferline", { clear = true }),
			desc = "Rebuild the tab bar's colours after a theme switch",
			callback = function()
				setup(make_opts())
			end,
		})
		-- BufEnter, not BufAdd: the file just opened is in a window by then,
		-- so it is never the one closed.
		vim.api.nvim_create_autocmd("BufEnter", {
			group = vim.api.nvim_create_augroup("dev_setup_buffer_limit", { clear = true }),
			desc = "Close the least recently used file past " .. MAX_BUFFERS,
			callback = function()
				vim.schedule(trim_buffers)
			end,
		})
	end,
}
