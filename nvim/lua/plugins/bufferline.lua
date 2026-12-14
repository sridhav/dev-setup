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
			-- Each tab a wide block with a full-cell gap either side (the
			-- separator is drawn in the bar's colour), and the open one
			-- underlined in the accent; colours in lua/config/theme.lua. A
			-- tab can't be taller than its one terminal row, so width is the
			-- only way to make it bigger.
			separator_style = { "█", "█" },
			tab_size = 22,
			indicator = { style = "underline" },
			get_element_icon = element_icon,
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
		require("bufferline").setup(opts)
		vim.api.nvim_create_autocmd("ColorScheme", {
			group = vim.api.nvim_create_augroup("dev_setup_bufferline", { clear = true }),
			desc = "Rebuild the tab bar's colours after a theme switch",
			callback = function()
				require("bufferline").setup(make_opts())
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
