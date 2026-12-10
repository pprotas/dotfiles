rex.set("resume.trust.caffeinate", {
	command = { "caffeinate", "-d" },
	detect = true,
})

rex.set("resume.trust.lazygit", {
	command = { "lazygit" },
	flags = {
		["-p"] = { "keep", values = 1 },
		["--path"] = { "keep", values = 1 },
		["-f"] = { "keep", values = 1 },
		["--filter"] = { "keep", values = 1 },
		["-w"] = { "keep", values = 1 },
		["--work-tree"] = { "keep", values = 1 },
		["-g"] = { "keep", values = 1 },
		["--git-dir"] = { "keep", values = 1 },
		["-sm"] = { "keep", values = 1 },
		["--screen-mode"] = { "keep", values = 1 },
	},
	detect = true,
})

rex.set("resume.trust.lazygit-panel", {
	command = { "lazygit", { "status", "branch", "log", "stash" } },
	detect = true,
})

rex.set("resume.trust.nvim-session", {
	command = { "nvim", "-S", rex.match.under("~/.local/state/nvim/sessions") },
})

rex.set("resume.trust.nvim", {
	command = { "nvim" },
	detect = true,
})

rex.set("resume.trust.nvim-arg", {
	command = { "nvim", rex.match.any },
	detect = true,
})

rex.action({
	name = "open_in_nvim",
	title = "Open File in Floating Neovim",
	description = "Opens files in a floating Neovim pane in the current tab.",
	args = {
		files = "array",
		line = "integer?",
	},
	run = function(ctx, args)
		local files = args.files or {}
		if #files == 0 then
			error("files is required", 0)
		end

		local session_id = ctx.session_id
		if not session_id then
			local list, err = rex.call("session.list", {})
			if not list or not list.sessions or #list.sessions == 0 then
				error(err or "no Rex sessions available", 0)
			end
			session_id = list.sessions[1].session_id
		end

		local first = files[1]
		local stat_dir = rex.exec({ "test", "-d", first })
		local cwd
		if stat_dir and stat_dir.ok then
			cwd = first
		else
			cwd = first:match("^(.*)/[^/]+$") or os.getenv("HOME")
		end
		local basename = first:gsub("/+$", ""):match("([^/]+)$") or first
		local label = #files > 1 and string.format("nvim: %s (+%d)", basename, #files - 1) or ("nvim: " .. basename)

		local cmd = { "nvim" }
		if args.line and args.line > 0 then
			table.insert(cmd, "+" .. tostring(args.line))
		end
		table.insert(cmd, "--")
		for _, f in ipairs(files) do
			table.insert(cmd, f)
		end

		local res, err = rex.call("session.new_layer", {
			session_id = session_id,
			bounds = { 0.08, 0.08, 0.84, 0.84 },
			focus = true,
			layout = {
				block = {
					flavor = "com.superlogical.terminal.shell",
					label = label,
					options = {
						cwd = cwd,
						command = cmd,
					},
				},
			},
		})
		if not res then
			error(err or "failed to create floating pane", 0)
		end
		return { layer_id = res.layer_id, block_id = res.block_ids and res.block_ids[1] }
	end,
})
