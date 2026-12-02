local parsers = {
	"json",
	"javascript",
	"typescript",
	"tsx",
	"yaml",
	"html",
	"css",
	"prisma",
	"markdown",
	"markdown_inline",
	"svelte",
	"graphql",
	"bash",
	"lua",
	"vim",
	"dockerfile",
	"gitignore",
	"query",
	"vimdoc",
	"c",
	"c_sharp",
	"angular",
}

return {
	"nvim-treesitter/nvim-treesitter",
	branch = "main",
	lazy = false,
	build = ":TSUpdate",
	dependencies = {
		{ "windwp/nvim-ts-autotag", opts = {} },
	},
	config = function()
		vim.treesitter.language.register("c_sharp", "cs")

		local treesitter = require("nvim-treesitter")
		treesitter.install(parsers)

		vim.api.nvim_create_autocmd("FileType", {
			group = vim.api.nvim_create_augroup("UserTreesitter", { clear = true }),
			callback = function(args)
				local lang = vim.treesitter.language.get_lang(vim.bo[args.buf].filetype)
				if not lang then
					return
				end
				local ok, loaded = pcall(vim.treesitter.language.add, lang)
				if not ok or not loaded then
					return
				end

				vim.treesitter.start(args.buf, lang)
				if vim.treesitter.query.get(lang, "indents") then
					vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
				end
			end,
		})

		local selection = { buffer = nil, nodes = {} }
		local function show_node(node)
			local start_row, start_col, end_row, end_col = node:range()
			if end_col == 0 and end_row > start_row then
				end_row = end_row - 1
				end_col = #vim.api.nvim_buf_get_lines(0, end_row, end_row + 1, false)[1]
			end

			vim.cmd("normal! \27")
			vim.api.nvim_win_set_cursor(0, { start_row + 1, start_col })
			vim.cmd("normal! v")
			vim.api.nvim_win_set_cursor(0, { end_row + 1, math.max(end_col - 1, 0) })
		end

		local function grow_selection()
			local buffer = vim.api.nvim_get_current_buf()
			if selection.buffer ~= buffer or vim.api.nvim_get_mode().mode == "n" then
				selection = { buffer = buffer, nodes = {} }
			end

			local current = selection.nodes[#selection.nodes]
			if not current then
				local ok, parser = pcall(vim.treesitter.get_parser, buffer)
				if not ok or not parser then
					return
				end
				parser:parse()
			end
			local node = current and current:parent() or vim.treesitter.get_node()
			if node then
				table.insert(selection.nodes, node)
				show_node(node)
			end
		end

		vim.keymap.set({ "n", "x" }, "<C-space>", grow_selection, { desc = "Expand Treesitter selection" })
		vim.keymap.set("x", "<BS>", function()
			if selection.buffer == vim.api.nvim_get_current_buf() and #selection.nodes > 1 then
				table.remove(selection.nodes)
				show_node(selection.nodes[#selection.nodes])
			end
		end, { desc = "Shrink Treesitter selection" })
	end,
}
