vim.filetype.add({
	extension = {
		agda = "agda",
		lagda = "lagda",
	}
})

local pack_dir = vim.fn.stdpath("data") .. "/site/pack/plugins/start/"

local repos = {
	["agda-vim"] = "https://github.com/derekelkins/agda-vim.git",
	["nvim-agda"] = "https://github.com/ashinkarov/nvim-agda.git",
}

for name, url in pairs(repos) do
	local path = pack_dir .. name
	if vim.fn.isdirectory(path) == 0 then
		vim.notify(name .. " not found. Downloading via git...", vim.log.levels.INFO)
		vim.fn.system({ "git", "clone", "--depth", "1", url, path })
		vim.cmd("packadd " .. name)
	end
end

vim.api.nvim_create_autocmd("FileType", {
	pattern = "agda",
	callback = function(args)
		-- Close floating goal popups opened by \,
		local function close_agda_popups()
			for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
				if vim.api.nvim_win_get_config(win).relative ~= "" then
					pcall(vim.api.nvim_win_close, win, true)
				end
			end
		end

		vim.keymap.set("n", "<Esc>", function()
			close_agda_popups()
			vim.cmd("nohlsearch")
		end, { buffer = args.buf, silent = true, desc = "Close Agda popup" })

		vim.keymap.set("n", "<LocalLeader>h", close_agda_popups, {
			buffer = args.buf,
			silent = true,
			desc = "Hide Agda popup",
		})

		-- Replace standalone '?' with '{!   !}' before running AgdaLoad
		local function expand_question_holes()
			local lines = vim.api.nvim_buf_get_lines(args.buf, 0, -1, false)
			local changed = false

			for i, line in ipairs(lines) do
				local code, comment = line:match("^(.-)(%-%-.*)$")
				code = code or line
				comment = comment or ""

				if not code:find("{!", 1, true) then
					local padded = " " .. code .. " "
					local replaced = padded:gsub("([%s%(%{%[;=])%?([%s%)%}%];,])", "%1{!   !}%2")
					local updated = replaced:sub(2, -2) .. comment
					if updated ~= line then
						lines[i] = updated
						changed = true
					end
				end
			end

			if changed then
				vim.api.nvim_buf_set_lines(args.buf, 0, -1, false, lines)
			end
		end

		vim.keymap.set("n", "<LocalLeader>l", function()
			expand_question_holes()
			vim.cmd("AgdaLoad")
		end, { buffer = args.buf, silent = true, desc = "Expand holes and load Agda" })
	end,
})
