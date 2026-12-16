-- Leader keys (must be set before plugins/keymaps)
vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- ============================================================================
-- Options
-- ============================================================================
vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.signcolumn = "yes"
vim.opt.cursorline = true
vim.opt.scrolloff = 8

vim.opt.expandtab = true
vim.opt.shiftwidth = 2
vim.opt.tabstop = 2
vim.opt.smartindent = true
vim.opt.wrap = true
vim.opt.linebreak = true
vim.opt.breakindent = true

vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.hlsearch = true

vim.opt.splitright = true
vim.opt.splitbelow = true
vim.opt.undofile = true
vim.opt.clipboard = "unnamedplus"
vim.opt.updatetime = 250
vim.opt.timeoutlen = 300
vim.opt.termguicolors = true

-- Experimental Neovim 0.13 UI2 (no "Press ENTER" prompts, buffer-based pager via g<, cmdline highlighting)
require("vim._core.ui2").enable()

-- Multicursors (nightly) default to the yellow search colour, and search matches
-- paint over them. Give search matches no background (yellow underline instead) so
-- the magenta multicursors (same as the terminal cursor) stay visible on top
local function set_search_hl()
	vim.api.nvim_set_hl(0, "MCursor", { fg = "#000000", bg = "#d55fde" })
	vim.api.nvim_set_hl(0, "Search", { fg = "#e5c07b", underline = true, sp = "#e5c07b" })
	vim.api.nvim_set_hl(0, "CurSearch", { fg = "#e5c07b", bold = true, underline = true, sp = "#e5c07b" })
end
set_search_hl()
vim.api.nvim_create_autocmd("ColorScheme", { callback = set_search_hl })

-- Built-in Neovim 0.12 autocompletion
vim.opt.autocomplete = true
vim.opt.complete = { "o", ".", "w", "b", "u" }
vim.opt.completeopt = { "menuone", "noselect", "popup", "fuzzy" }

-- Diagnostics: gutter signs + underline only (no inline text, nothing that shifts lines).
-- Read the message with `gl`; `]d` / `[d` also pop it up in a float when jumping.
vim.diagnostic.config({
	virtual_text = false,
	virtual_lines = false,
	severity_sort = true,
	float = { border = "rounded", source = true },
	jump = {
		on_jump = function(diagnostic, bufnr)
			if diagnostic then
				vim.diagnostic.open_float({ bufnr = bufnr, scope = "cursor", focus = false })
			end
		end,
	},
})

-- ============================================================================
-- Plugins (built-in vim.pack)
-- ============================================================================
vim.api.nvim_create_autocmd("PackChanged", {
	callback = function(ev)
		if ev.data.spec.name == "nvim-treesitter" and ev.data.kind == "update" then
			if not ev.data.active then
				vim.cmd.packadd("nvim-treesitter")
			end
			vim.cmd("TSUpdate")
		end
	end,
})

local gh = function(repo)
	return "https://github.com/" .. repo
end

vim.pack.add({
	gh("olimorris/onedarkpro.nvim"),
	gh("nvim-tree/nvim-web-devicons"),
	{ src = gh("nvim-treesitter/nvim-treesitter"), version = "main" },
	gh("stevearc/oil.nvim"),
	gh("ibhagwan/fzf-lua"),
	gh("lewis6991/gitsigns.nvim"),
	gh("folke/which-key.nvim"),
	gh("neovim/nvim-lspconfig"),
	gh("mason-org/mason.nvim"),
	gh("mason-org/mason-lspconfig.nvim"),
	gh("stevearc/conform.nvim"),
	gh("MagicDuck/grug-far.nvim"),
}, { confirm = false })

vim.api.nvim_create_user_command("PackUpdate", function()
	vim.pack.update()
end, { desc = "Update vim.pack plugins" })

-- ============================================================================
-- Plugin Setup
-- ============================================================================
vim.cmd.colorscheme("onedark_dark")

require("nvim-web-devicons").setup()

-- Auto-install missing Treesitter parsers on FileType and enable highlighting
local ts = require("nvim-treesitter")
local ts_installing = {}
vim.api.nvim_create_autocmd("FileType", {
	group = vim.api.nvim_create_augroup("user.treesitter", { clear = true }),
	callback = function(ev)
		local lang = vim.treesitter.language.get_lang(ev.match)
		if not lang then
			return
		end
		if not vim.treesitter.language.add(lang) then
			if not ts_installing[lang] and vim.tbl_contains(ts.get_available(), lang) then
				ts_installing[lang] = true
				ts.install({ lang }):await(function()
					ts_installing[lang] = nil
					vim.schedule(function()
						if vim.api.nvim_buf_is_valid(ev.buf) then
							pcall(vim.treesitter.start, ev.buf, lang)
						end
					end)
				end)
			end
			return
		end
		pcall(vim.treesitter.start, ev.buf, lang)
	end,
})

-- File explorer (edit directories like normal buffers)
require("oil").setup({
	view_options = { show_hidden = true },
	keymaps = {
		["<Esc>"] = { "actions.close", mode = "n" },
		["<C-h>"] = false,
		["<C-l>"] = false,
	},
})

-- Fuzzy finder
local fzf = require("fzf-lua")
fzf.setup({
	winopts = { preview = { layout = "vertical" } },
})
fzf.register_ui_select()

-- Git gutter signs
require("gitsigns").setup()

-- Project-wide search & replace (ripgrep powered, edit results like a buffer)
require("grug-far").setup({})

-- Keymap popup helper
local wk = require("which-key")
wk.setup({
	delay = 0,
	spec = {
		{ "<leader>f", group = "Find" },
		{ "<leader>c", group = "Code" },
		{ "<leader>g", group = "Git" },
		{ "<leader>s", group = "Search & replace" },
		{ "<leader>x", group = "Diagnostics list" },
	},
})

-- ============================================================================
-- LSP & Formatting
-- ============================================================================
vim.lsp.config("lua_ls", {
	settings = {
		Lua = {
			runtime = { version = "LuaJIT" },
			workspace = {
				checkThirdParty = false,
				library = { vim.env.VIMRUNTIME },
			},
		},
	},
})

-- `ty` already reports syntax errors, so tell ruff not to
vim.lsp.config("ruff", {
	init_options = {
		settings = { showSyntaxErrors = false },
	},
})

require("mason").setup()
require("mason-lspconfig").setup({
	ensure_installed = { "ty", "ruff", "lua_ls", "stylua" },
	automatic_enable = {
		exclude = { "stylua" },
	},
})

vim.api.nvim_create_autocmd("LspAttach", {
	group = vim.api.nvim_create_augroup("user.lsp", { clear = true }),
	callback = function(ev)
		local client = vim.lsp.get_client_by_id(ev.data.client_id)
		if not client then
			return
		end

		-- Let `ty` handle Python hover docs instead of `ruff`
		if client.name == "ruff" then
			client.server_capabilities.hoverProvider = false
		end

		if client:supports_method("textDocument/completion") then
			vim.lsp.completion.enable(true, client.id, ev.buf, { autotrigger = false })
		end

		local map = function(keys, func, desc)
			vim.keymap.set("n", keys, func, { buffer = ev.buf, desc = desc })
		end
		map("gd", function()
			fzf.lsp_definitions({ jump1 = true })
		end, "Go to definition")
		map("gD", vim.lsp.buf.declaration, "Go to declaration")
		map("grr", function()
			fzf.lsp_references()
		end, "References")
		map("gri", function()
			fzf.lsp_implementations({ jump1 = true })
		end, "Implementations")
		map("grt", function()
			fzf.lsp_typedefs({ jump1 = true })
		end, "Type definition")
	end,
})

require("conform").setup({
	formatters_by_ft = {
		lua = { "stylua" },
		python = { "ruff_organize_imports", "ruff_format" },
	},
	format_on_save = {
		timeout_ms = 1000,
		lsp_format = "fallback",
	},
})

-- ============================================================================
-- Keymaps & QoL Autocmds
-- ============================================================================
-- Move between splits
for _, key in ipairs({ "h", "j", "k", "l" }) do
	vim.keymap.set("n", "<C-" .. key .. ">", "<C-w>" .. key, { desc = "Go to " .. key .. " split" })
end

-- `<Esc>` clears search highlight, multicursors (nightly) and closes floating popups
local mc_ns = vim.api.nvim_create_namespace("nvim.multicursor")
vim.keymap.set("n", "<Esc>", function()
	vim.cmd.nohlsearch()
	vim.api.nvim_buf_clear_namespace(0, mc_ns, 0, -1)
	if vim.api.nvim_win_get_config(0).relative ~= "" then
		pcall(vim.api.nvim_win_close, 0, false)
		return
	end
	for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
		if vim.api.nvim_win_get_config(win).relative ~= "" then
			pcall(vim.api.nvim_win_close, win, false)
		end
	end
end, { desc = "Clear search highlight / close floats" })

-- `<Esc>` closes transient panels (help, quickfix, mason, checkhealth, pack)
vim.api.nvim_create_autocmd("FileType", {
	group = vim.api.nvim_create_augroup("user.close_with_esc", { clear = true }),
	pattern = { "help", "qf", "man", "checkhealth", "lspinfo", "mason", "nvim-pack", "gitsigns-blame", "grug-far" },
	callback = function(ev)
		vim.keymap.set("n", "<Esc>", "<cmd>close<cr>", { buffer = ev.buf, silent = true, desc = "Close window" })
	end,
})
vim.keymap.set("n", "<leader>e", function()
	if vim.bo.filetype == "oil" then
		require("oil").close()
	else
		require("oil").open()
	end
end, { desc = "File explorer (Oil)" })
vim.keymap.set("n", "-", "<cmd>Oil<cr>", { desc = "Open parent directory (Oil)" })

-- Find / Search (fzf-lua)
vim.keymap.set("n", "<leader><space>", fzf.files, { desc = "Find files" })
vim.keymap.set("n", "<leader>/", fzf.live_grep, { desc = "Live grep" })
vim.keymap.set("n", "<leader>,", fzf.buffers, { desc = "Switch buffer" })
vim.keymap.set("n", "<leader>ff", fzf.files, { desc = "Find files" })
vim.keymap.set("n", "<leader>fg", fzf.live_grep, { desc = "Live grep" })
vim.keymap.set("n", "<leader>fb", fzf.buffers, { desc = "Buffers" })
vim.keymap.set("n", "<leader>fr", fzf.oldfiles, { desc = "Recent files" })
vim.keymap.set("n", "<leader>fh", fzf.helptags, { desc = "Help tags" })
vim.keymap.set("n", "<leader>fk", fzf.keymaps, { desc = "Keymaps" })
vim.keymap.set("n", "<leader>fd", fzf.diagnostics_workspace, { desc = "Workspace diagnostics" })
vim.keymap.set("n", "<leader>fs", fzf.lsp_document_symbols, { desc = "Document symbols" })
vim.keymap.set("n", "<leader>f.", fzf.resume, { desc = "Resume last picker" })

-- Code / Diagnostics / Git
vim.keymap.set("n", "gl", vim.diagnostic.open_float, { desc = "Line diagnostics" })
vim.keymap.set("n", "<leader>cd", vim.diagnostic.open_float, { desc = "Line diagnostics" })
vim.keymap.set("n", "<leader>xx", function()
	vim.diagnostic.setqflist({ open = true })
end, { desc = "Workspace diagnostics list (quickfix)" })
vim.keymap.set("n", "<leader>xb", function()
	vim.diagnostic.setloclist({ open = true })
end, { desc = "Buffer diagnostics list" })
vim.keymap.set({ "n", "v" }, "<leader>cf", function()
	require("conform").format({ async = true, lsp_format = "fallback" })
end, { desc = "Format buffer" })
vim.keymap.set("n", "<leader>gs", fzf.git_status, { desc = "Git status" })
vim.keymap.set("n", "<leader>gc", fzf.git_commits, { desc = "Git commits" })
vim.keymap.set("n", "<leader>gb", "<cmd>Gitsigns blame_line<cr>", { desc = "Git blame line" })
vim.keymap.set("n", "<leader>gp", "<cmd>Gitsigns preview_hunk<cr>", { desc = "Preview git hunk" })
vim.keymap.set("n", "]h", "<cmd>Gitsigns next_hunk<cr>", { desc = "Next git hunk" })
vim.keymap.set("n", "[h", "<cmd>Gitsigns prev_hunk<cr>", { desc = "Previous git hunk" })

-- Keep visual selection after indenting so `>` / `<` can be spammed
vim.keymap.set("x", ">", ">gv", { desc = "Indent and reselect" })
vim.keymap.set("x", "<", "<gv", { desc = "Dedent and reselect" })

-- Search & replace (grug-far)
vim.keymap.set("n", "<leader>sr", function()
	require("grug-far").open()
end, { desc = "Search & replace (project)" })
vim.keymap.set("n", "<leader>sw", function()
	require("grug-far").open({ prefills = { search = vim.fn.expand("<cword>") } })
end, { desc = "Replace word under cursor (project)" })
vim.keymap.set("n", "<leader>sf", function()
	require("grug-far").open({ prefills = { paths = vim.fn.expand("%") } })
end, { desc = "Search & replace (current file)" })
vim.keymap.set("x", "<leader>sr", function()
	require("grug-far").with_visual_selection()
end, { desc = "Replace selection (project)" })

-- Popup completion navigation (<Tab>/<S-Tab> cycle, <CR> confirms if selected)
vim.keymap.set("i", "<Tab>", function()
	return vim.fn.pumvisible() == 1 and "<C-n>" or "<Tab>"
end, { expr = true })
vim.keymap.set("i", "<S-Tab>", function()
	return vim.fn.pumvisible() == 1 and "<C-p>" or "<S-Tab>"
end, { expr = true })
vim.keymap.set("i", "<CR>", function()
	if vim.fn.pumvisible() == 1 and vim.fn.complete_info({ "selected" }).selected ~= -1 then
		return "<C-y>"
	end
	return "<CR>"
end, { expr = true })

-- Highlight yanked text briefly
vim.api.nvim_create_autocmd("TextYankPost", {
	group = vim.api.nvim_create_augroup("user.yank", { clear = true }),
	callback = function()
		vim.hl.hl_op()
	end,
})

-- Terminal resume (OSC 7577): autosave a per-instance session and report `nvim -S <file>`
do
	local token = vim.env.OSC7577_TOKEN
	vim.env.OSC7577_TOKEN = nil

	if token then
		local tui_pid = vim.uv.os_getppid()
		local dir = vim.fn.stdpath("state") .. "/sessions"
		vim.fn.mkdir(dir, "p", "0700")

		local session = string.format("%s/%d-%d.vim", dir, os.time(), tui_pid)

		-- Prune session files untouched for >30 days
		local cutoff = os.time() - 30 * 86400
		for name, kind in vim.fs.dir(dir) do
			if kind == "file" and name:match("%.vim$") then
				local p = dir .. "/" .. name
				local st = vim.uv.fs_stat(p)
				if st and math.max(st.mtime.sec, st.atime.sec) < cutoff then
					os.remove(p)
				end
			end
		end

		local function send_osc7577(extra)
			local body = string.format("pid=%d:time=%d:%s", tui_pid, os.time(), extra)
			local mac = vim.fn.sha256(body .. ":" .. token)
			io.stderr:write("\27]7577;", body, ":mac=", mac, "\27\\")
			io.stderr:flush()
		end

		local reported = false
		local function save_and_report()
			-- Reuse the session file passed via `nvim -S <file>` once Startup has sourced it
			if not reported and vim.v.this_session ~= "" and vim.startswith(vim.v.this_session, dir .. "/") then
				session = vim.v.this_session
			end
			-- Skip transient UI runs (git commit/rebase) unless already resumed from a session
			local ft = vim.bo.filetype
			if not reported and vim.v.this_session == "" and (ft == "gitcommit" or ft == "gitrebase") then
				return
			end
			local ok = pcall(vim.cmd, "silent! mksession! " .. vim.fn.fnameescape(session))
			if ok and not reported then
				local argv = table.concat({
					vim.base64.encode("nvim"),
					vim.base64.encode("-S"),
					vim.base64.encode(session),
				}, ",")
				send_osc7577("argv=" .. argv)
				reported = true
			end
		end

		local group = vim.api.nvim_create_augroup("user.osc7577", { clear = true })
		vim.api.nvim_create_autocmd(
			{ "VimEnter", "BufEnter", "BufWritePost", "WinNew", "WinClosed", "TabEnter", "DirChanged" },
			{
				group = group,
				callback = function()
					vim.schedule(save_and_report)
				end,
			}
		)
		vim.api.nvim_create_autocmd("VimLeavePre", {
			group = group,
			callback = function()
				-- SIGHUP / closed terminal disconnects the TUI and triggers :qa! with v:exiting == 1
				if vim.v.dying == 0 and vim.v.exiting == 0 and reported then
					send_osc7577("clear=1")
					os.remove(session)
				end
			end,
		})
	end
end
