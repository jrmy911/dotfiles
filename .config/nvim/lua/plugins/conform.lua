return {
	"stevearc/conform.nvim",
	opts = {},
	config = function()
		require("conform").setup({
			format_on_save = {
				timeout_ms = 5000,
				lsp_format = "fallback",
			},
			formatters_by_ft = {
				bicep = { "bicep" },
				lua = { "stylua" },
				go = { "gofmt" },
				terraform = { "terraform_fmt" },
				bash = { "shfmt" },
				ansible = { "ansible-lint" },
			},
			formatters = {
				bicep = {
					-- The built-in formatter passes the on-disk filename while also
					-- sending the unsaved buffer on stdin. Bicep ignores stdin, which
					-- can return stale or empty output during BufWritePre. Format a
					-- temporary .bicep file populated from stdin instead.
					command = "bash",
					args = {
						"-c",
						[[tmp=$(mktemp --suffix=.bicep); trap 'rm -f "$tmp"' EXIT; cat >"$tmp"; bicep format --stdout "$tmp"]],
					},
				},
				["clang-format"] = {
					prepend_args = { "-style=file", "-fallback-style=LLVM" },
				},
			},
		})

		vim.keymap.set("n", "<leader>f", function()
			require("conform").format({ bufnr = 0 })
		end)
	end,
}
