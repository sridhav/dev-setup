-- Markdown viewer: GitHub-style rendering in the browser, live as you type, with
-- scroll sync, Mermaid and math. A terminal can't do real typography (heading
-- sizes, proportional fonts), so the nice view lives in a browser tab and the
-- editor shows the plain source. <leader>mp opens it, <leader>mp again closes
-- it. Pure Lua: no Node or Deno to install. The page follows the OS light/dark
-- appearance, the same signal `make light` / `make dark` flip.
return {
	"brianhuster/live-preview.nvim",
	ft = { "markdown", "html", "asciidoc", "svg" },
	cmd = "LivePreview",
	keys = {
		{
			"<leader>mp",
			function()
				if require("livepreview").is_running() then
					vim.cmd("LivePreview close")
					vim.notify("Markdown viewer closed")
				else
					vim.cmd("LivePreview start")
				end
			end,
			desc = "Markdown viewer in the browser (toggle)",
		},
	},
}
