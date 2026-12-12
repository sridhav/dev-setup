-- Which window is active, at a glance: the window you're in looks normal and
-- the rest look dull -- their text faded and their background tinted a shade
-- darker (the theme's mantle), the file tree while you're in the code and the
-- reverse. The whole editor dulls when you move to another tmux pane
-- (focus-events, on in tmux/tmux.conf), matching tmux dulling its other panes
-- the same way (window-style). The tint is the one deliberate exception to
-- "one background" (THEMES.md): the owner asked for inactive panes to recede.
-- It follows the active theme, re-applied on every colourscheme change.
-- <leader>tv turns it off and on.
local function rgb(hex)
	hex = hex:gsub("#", "")
	return { tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16), tonumber(hex:sub(5, 6), 16) }
end

return {
	"TaDaa/vimade",
	event = "VeryLazy",
	opts = {
		recipe = { "default", { animate = false } },
		ncmode = "windows",
		fadelevel = 0.5,
		enablefocusfading = true,
	},
	config = function(_, opts)
		local function apply()
			local o = vim.deepcopy(opts)
			local ok, theme = pcall(require, "config.theme")
			local c = ok and theme.palette() or nil
			if c and c.mantle then
				o.tint = { bg = { rgb = rgb(c.mantle), intensity = 1 } }
			end
			require("vimade").setup(o)
		end
		apply()
		vim.api.nvim_create_autocmd("ColorScheme", {
			group = vim.api.nvim_create_augroup("vimade_theme_tint", { clear = true }),
			callback = apply,
		})
	end,
	keys = {
		{ "<leader>tv", "<cmd>VimadeToggle<cr>", desc = "Toggle dulling inactive windows (vimade)" },
	},
}
