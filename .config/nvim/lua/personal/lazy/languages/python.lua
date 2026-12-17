local last_pid
local python_exe = vim.fn.exepath("python")
local lsps = { "ty", "basedpyright", "pyright", "pyrefly" }
local lsp = "ty"

vim.api.nvim_create_user_command("PythonLsp", function()
    vim.ui.select(lsps, { prompt = "Select LSP" }, function(selected)
        if not selected or selected == lsp then
            vim.notify(string.format("Already using LSP `%s`", lsp), vim.log.levels.INFO)
            return
        end
        if vim.fn.executable(selected) == 0 then
            vim.notify(string.format("LSP `%s` is not installed", selected), vim.log.levels.ERROR)
            return
        end
        vim.lsp.enable(lsp, false)
        for _, client in ipairs(vim.lsp.get_clients({ name = lsp })) do
            client:stop()
        end
        lsp = selected
        vim.lsp.enable(lsp)
        vim.notify(string.format("Enabled LSP `%s`", lsp), vim.log.levels.INFO)
    end)
end, { desc = "Switch Python LSP" })

return {
    {
        "nvim-treesitter/nvim-treesitter",
        opts = { install = { "python" } },
    },
    {
        "williamboman/mason.nvim",
        opts = { install = { "ty" } },
    },
    {
        "neovim/nvim-lspconfig",
        opts = { enable = { "ty" }, attach = { "basedpyright", "pyright", "pyrefly" } },
    },
    {
        "mfussenegger/nvim-dap",
        opts = function(_, opts)
            local adapters = {
                python = function(callback)
                    if vim.fn.executable("debugpy") == 0 then
                        vim.notify("`debugpy` is not installed", vim.log.levels.ERROR)
                        return
                    end
                    callback({
                        args = { "-m", "debugpy.adapter" },
                        command = python_exe,
                        options = { source_filetype = "python" },
                        type = "executable",
                    })
                end,
                ["python-attach"] = function(callback, config)
                    if vim.fn.executable("debugpy") == 0 then
                        vim.notify("`debugpy` is not installed", vim.log.levels.ERROR)
                        return
                    end
                    if config.pid == "" then return end
                    last_pid = config.pid
                    local inject = config.inject
                    if inject then
                        if Util.platform == "Linux" then
                            if vim.trim(vim.fn.system("cat /proc/sys/kernel/yama/ptrace_scope")) == "1" then
                                vim.notify("Run `pdb inject` and try again", vim.log.levels.ERROR)
                                return
                            end
                            vim.fn.system("cat /proc/" .. config.pid .. "/maps | grep -q debugpy")
                        elseif Util.platform == "macOS" then
                            vim.fn.system("vmmap" .. config.pid .. " | grep -q debugpy")
                        elseif Util.platform == "Windows" then
                            local cmd =
                                "powershell -NoProfile -NonInteractive -Command '(Get-Process -Id %d).Modules'| grep -q debugpy"
                            vim.fn.system({ "bash", "-c", string.format(cmd, config.pid) })
                        else
                            vim.notify("Couldn't detect platform", vim.log.levels.ERROR)
                            return
                        end
                        inject = vim.v.shell_error ~= 0
                    end

                    if inject then
                        local output = vim.fn.system({
                            python_exe,
                            "-m",
                            "debugpy",
                            "--listen",
                            config.host .. ":" .. config.port,
                            "--pid",
                            tostring(config.pid),
                        })
                        if vim.v.shell_error ~= 0 then
                            vim.notify("Injection failed: " .. output, vim.log.levels.ERROR)
                            return
                        end
                    end
                    callback({ type = "server", host = config.host, port = config.port })
                end,
            }
            local launch_config = {
                {
                    name = "Launch: Panel",
                    module = "panel",
                    args = {
                        "serve",
                        "${file}",
                        "--dev",
                        "--unused-session-lifetime=100",
                        "--check-unused-sessions=500",
                    },
                },
                { name = "Launch: File", program = "${file}" },
                { name = "Launch: Bokeh", module = "bokeh", args = { "serve", "${file}" } },
            }

            local launch_default = {
                type = "python",
                request = "launch",
                justMyCode = "false",
                cwd = "${fileDirname}",
                console = "integratedTerminal",
            }

            local attach_config = {
                {
                    name = "Attach: Waiting",
                    inject = false,
                    pid = function() return vim.trim(vim.fn.system("lsof -i :5678 -sTCP:LISTEN -t")) end,
                },
                {
                    name = "Attach: Process",
                    inject = true,
                    pid = function()
                        local options = { "Panel App :5006", "Select a Process" }
                        if last_pid then table.insert(options, 1, "Last Process") end

                        local actions = {
                            ["Last Process"] = function() return last_pid end,
                            ["Panel App :5006"] = function()
                                local pid = vim.fn.system("lsof -i :5006 -sTCP:LISTEN -t")
                                if vim.v.shell_error ~= 0 then
                                    vim.notify("No PID for port 5006", vim.log.levels.ERROR)
                                end
                                return vim.trim(pid)
                            end,
                            ["Select a Process"] = function()
                                return require("dap.utils").pick_process({
                                    filter = "python",
                                    label = function(proc)
                                        local tokens = vim.split(proc.name, "%s+")

                                        local function should_shorten(tok)
                                            return tok:match("[Pp]ython[%d%.]*$")
                                                or tok:match("%.py$")
                                                or tok:find("^/home/")
                                        end

                                        for i, tok in ipairs(tokens) do
                                            if should_shorten(tok) and tok:find("/") then
                                                tokens[i] = "…/" .. vim.fn.fnamemodify(tok, ":t")
                                            end
                                        end

                                        return string.format("id=%d cmd=%s", proc.pid, table.concat(tokens, " "))
                                    end,
                                })
                            end,
                        }

                        local option = Util.selector(options, "Select method", "Manual")
                        local action = actions[option]
                        return action and action() or vim.trim(option)
                    end,
                },
            }
            local attach_default = {
                type = "python-attach",
                request = "attach",
                port = 5678,
                host = "127.0.0.1",
                pathMappings = { { localRoot = vim.fn.getcwd(), remoteRoot = vim.fn.getcwd() } },
                justMyCode = "false",
            }

            -- Merge configurations
            local configurations = {}
            for _, config in ipairs(launch_config) do
                table.insert(configurations, vim.tbl_deep_extend("keep", config, launch_default))
            end
            for _, config in ipairs(attach_config) do
                table.insert(configurations, vim.tbl_deep_extend("keep", config, attach_default))
            end
            opts.python = { adapters = adapters, configurations = configurations }
        end,
    },
    {
        "nvim-neotest/neotest",
        -- dependencies = { "nvim-neotest/neotest-python" },
        dependencies = { { "hoxbro/neotest-python", branch = "dap_sys_monitoring" } },
        opts = {
            ["neotest-python"] = {
                dap = { justMyCode = false, console = "integratedTerminal" },
                runner = "pytest",
                python = python_exe,
                -- pytest_discover_instances = true,
                args = function(_, position)
                    local elems = vim.split(position.path, package.config:sub(1, 1), { plain = true })
                    return (vim.tbl_contains(elems, "ui") and { "--ui", "-vv" }) or { "-vv" }
                end,
                is_test_file = function(file_path)
                    if not vim.endswith(file_path, ".py") then return false end
                    local elems = vim.split(file_path, package.config:sub(1, 1), { plain = true })
                    local file_name = elems[#elems]
                    return vim.startswith(file_name, "test") and not vim.tbl_contains(elems, "node_modules")
                end,
            },
        },
    },
}
