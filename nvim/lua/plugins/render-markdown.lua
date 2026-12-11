return {
	"MeanderingProgrammer/render-markdown.nvim",
	dependencies = { "nvim-treesitter/nvim-treesitter", "nvim-tree/nvim-web-devicons" },
	ft = { "markdown" },
	opts = {
		-- Off by default: .md opens as plain source, and the nice view is the
		-- browser viewer (<leader>mp, live-preview.lua). <leader>tm still renders
		-- in place for a quick look.
		enabled = false,
		-- When on: one rule, no surprises: normal mode shows the page rendered (reading),
		-- insert mode shows it raw (editing). The default flipped the line under
		-- the cursor back to raw markdown, so text jumped as you moved; that
		-- "anti-conceal" is off.
		render_modes = { "n", "c", "t" },
		anti_conceal = { enabled = false },
		completions = { lsp = { enabled = true } }, -- checkbox/callout items in blink.cmp
		-- LaTeX needs extra system tools (utftex / pylatexenc) we don't install.
		latex = { enabled = false },
	},
	keys = {
		{ "<leader>tm", "<cmd>RenderMarkdown buf_toggle<cr>", ft = "markdown", desc = "Toggle markdown rendering" },
	},
}
