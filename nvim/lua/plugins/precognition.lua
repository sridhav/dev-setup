-- Learning aid: faint hints for where the motions would land -- w, b, e, ^, $
-- above the cursor line, {, } and gg/G in the gutter -- so the right key is on
-- screen instead of in the cheat sheet. Off by default (too noisy on dense lines
-- like hex colours); <leader>tp shows it when wanted.
return {
	"tris203/precognition.nvim",
	event = "VeryLazy",
	opts = { startVisible = false },
	keys = {
		{
			"<leader>tp",
			function()
				require("precognition").toggle()
			end,
			desc = "Toggle motion hints (precognition)",
		},
	},
}
