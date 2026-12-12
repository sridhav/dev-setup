-- Which window is active, at a glance: everything but the window you're in
-- fades (the file tree while you're in the code, and the reverse), and the
-- whole editor fades when you move to another tmux pane (focus-events, on in
-- tmux/tmux.conf), matching tmux fading the other panes. Only the text fades
-- towards the background; the background itself never changes (THEMES.md,
-- "One background, three programs"). <leader>tv turns it off and on.
return {
	"TaDaa/vimade",
	event = "VeryLazy",
	opts = {
		recipe = { "default", { animate = false } },
		ncmode = "windows",
		fadelevel = 0.5,
		enablefocusfading = true,
	},
	keys = {
		{ "<leader>tv", "<cmd>VimadeToggle<cr>", desc = "Toggle fading inactive windows (vimade)" },
	},
}
