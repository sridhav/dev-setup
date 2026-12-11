-- Learning aid: faint hints for where the motions would land -- w, b, e, ^, $
-- above the cursor line, {, } and gg/G in the gutter -- so the right key is on
-- screen instead of in the cheat sheet. On by default; <leader>tp hides it
-- once the motions are habit.
return {
	"tris203/precognition.nvim",
	event = "VeryLazy",
	opts = { startVisible = true },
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
