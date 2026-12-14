-- File icons for the tree, the picker, the tab bar and the status line.
--
-- mini.icons instead of nvim-web-devicons: its colours are nine highlight
-- groups (MiniIconsBlue, MiniIconsRed, ...) that catppuccin.nvim fills from
-- the palette, so icons follow every profile and light/dark. nvim-web-devicons
-- uses its own fixed hex colours, and its light variant darkens many of them
-- to near-black, which left the tree black and white. snacks prefers mini.icons
-- when it is installed, and the mock below answers anything that asks for
-- nvim-web-devicons (bufferline, lualine, render-markdown).
--
-- Every icon gets a colour: whatever mini.icons would draw grey gets one of the
-- hues below instead, picked from its name, so the same kind of file always
-- has the same colour.
local HUES = { "MiniIconsAzure", "MiniIconsBlue", "MiniIconsCyan", "MiniIconsGreen",
	"MiniIconsOrange", "MiniIconsPurple", "MiniIconsRed", "MiniIconsYellow" }

local function hue_for(key)
	local hash = 0
	for i = 1, #key do
		hash = (hash * 31 + key:byte(i)) % 1000003
	end
	return HUES[hash % #HUES + 1]
end

-- One override per grey icon, for every category with named entries.
local function colour_greys(opts)
	local overrides = vim.deepcopy(opts)
	for _, category in ipairs({ "extension", "file", "filetype" }) do
		overrides[category] = overrides[category] or {}
		for _, name in ipairs(MiniIcons.list(category)) do
			local glyph, hl = MiniIcons.get(category, name)
			if hl == "MiniIconsGrey" then
				overrides[category][name] = { glyph = glyph, hl = hue_for(name) }
			end
		end
	end
	-- Files it doesn't know at all share one colour here; the tab bar picks
	-- one per extension instead (lua/plugins/bufferline.lua).
	overrides.default = { file = { hl = "MiniIconsAzure" } }
	return overrides
end

return {
	"nvim-mini/mini.icons",
	lazy = true,
	opts = {},
	hue_for = hue_for,
	init = function()
		package.preload["nvim-web-devicons"] = function()
			require("mini.icons").mock_nvim_web_devicons()
			return package.loaded["nvim-web-devicons"]
		end
	end,
	config = function(_, opts)
		local icons = require("mini.icons")
		icons.setup(opts)
		icons.setup(colour_greys(opts))
	end,
}
