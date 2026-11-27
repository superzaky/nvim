return {
    "mfussenegger/nvim-dap",
    dependencies = {
        "mfussenegger/nvim-dap-python",
        "rcarriga/nvim-dap-ui",
        "nvim-neotest/nvim-nio",
    },
    config = function()
        local dap = require("dap")
        local dapui = require("dapui")
        local dap_python = require("dap-python")

        -- 1. Setup Python Path based on OS
        local python_path = ""
        if vim.fn.has("win32") == 1 then
            python_path = "C:/Users/z.huraibi/AppData/Local/Programs/Python/Python313/python.exe"
        else
            python_path = vim.fn.stdpath("data") .. "/mason/packages/debugpy/venv/bin/python"
        end
        dap_python.setup(python_path)

        -- 2. Setup .NET Adapter (netcoredbg)
        dap.adapters.coreclr = {
            type = 'executable',
            -- Mason installs it to a 'bin' folder usually, but check your Mason install
            --   command = vim.fn.stdpath("data") .. '/mason/bin/netcoredbg' .. (vim.fn.has("win32") == 1 and ".exe" or ""),
            command = "C:\\projects\\netcoredbg\\netcoredbg.exe",
            args = { '--interpreter=vscode' },
            options = {
                detached = false
            }
        }

        -- Track build state to prevent double execution loops
        local pending_rebuild = false

        -- Helper function to Build, Capture Errors, and Debug
        local function start_build()
            print("Building project...")
            
            -- Clear previous quickfix list
            vim.fn.setqflist({})
            
            vim.fn.jobstart("dotnet build /property:GenerateFullPaths=true /consoleloggerparameters:NoSummary", {
                stdout_buffered = true,
                stderr_buffered = true,
                on_stdout = function(_, data)
                    if data then
                        for _, line in ipairs(data) do
                            -- Parse build error lines into Neovim Quickfix window
                            if line:match("error CS") or line:match("Build FAILED") then
                                vim.fn.setqflist({}, 'a', { lines = { line } })
                            end
                        end
                    end
                end,
                on_exit = function(_, code)
                    if code == 0 then
                        print("Build successful! Starting debugger...")
                        dap.continue()
                    else
                        print("Build FAILED. Opening Quickfix window with errors...")
                        vim.cmd("copen") -- Open Quickfix list automatically on build failure
                    end
                end
            })
        end

        local function build_and_debug()
            local session = dap.session()
            if session then
                print("Terminating existing debug session...")
                pending_rebuild = true
                dap.terminate()
            else
                start_build()
            end
        end

        -- 3. Trigger rebuild automatically once session fully terminates
        dap.listeners.after.event_terminated["rebuild_on_terminate"] = function()
            if pending_rebuild then
                pending_rebuild = false
                -- 500ms delay gives Windows filesystem time to release DLL file locks
                vim.defer_fn(function()
                    start_build()
                end, 500)
            end
        end

        dap.listeners.after.event_exited["rebuild_on_terminate"] = function()
            if pending_rebuild then
                pending_rebuild = false
                vim.defer_fn(function()
                    start_build()
                end, 500)
            end
        end

        -- 4. Debugging Keymaps
        vim.keymap.set('n', '<F5>', build_and_debug, { desc = "Debug: Build and Start/Restart" })
        
        vim.keymap.set('n', '<F4>', function()
            pending_rebuild = false
            dap.terminate()
            dapui.close()
        end, { desc = "Debug: Stop and Close UI" })

        vim.keymap.set('n', '<leader>dc', function() dap.continue() end, { desc = "Debug: Continue" })
        vim.keymap.set('n', '<F10>', function() dap.step_over() end, { desc = "Debug: Step Over" })
        vim.keymap.set('n', '<F11>', function() dap.step_into() end, { desc = "Debug: Step Into" })
        vim.keymap.set('n', '<leader>b', function() dap.toggle_breakpoint() end, { desc = "Debug: Toggle Breakpoint" })
        
        -- REPL & Hover Keymaps
        vim.keymap.set('n', '<leader>dr', function() dap.repl.toggle() end, { desc = "Debug: Toggle REPL" })
        vim.keymap.set('n', '<leader>di', function() require("dap.ui.widgets").hover() end, { desc = "Debug: Hover Info" })
        vim.keymap.set('n', '<leader>de', function() require("dapui").eval() end, { desc = "Debug: Evaluate Under Cursor" })
        
        -- 5. UI Setup
        dapui.setup()
        
        -- 6. Automate Opening/Closing Windows
        dap.listeners.after.event_initialized["dapui_config"] = function()
            dapui.open()
        end

        dap.listeners.before.event_terminated["dapui_config"] = function()
            dapui.close()
        end
        dap.listeners.before.event_exited["dapui_config"] = function()
            dapui.close()
        end

        -- 7. Custom Python Configurations
        dap.configurations.python = {
            {
                type = 'python',
                request = 'launch',
                name = "Launch file",
                program = "${file}",
                pythonPath = python_path,
            },
            {
                -- Corporate Attach
                type = 'python',
                request = 'attach',
                name = "Attach (Windows Port 5678)",
                connect = {
                    host = '127.0.0.1',
                    port = 5678,
                },
                pathMappings = {
                    {
                        localRoot = vim.fn.getcwd(),
                        remoteRoot = ".",
                    },
                },
            }
        }

        -- 8. Custom .NET Configurations (Robust Windows Path Handling)
        dap.configurations.cs = {
            {
                type = "coreclr",
                name = "Launch - netcoredbg",
                request = "launch",
                args = {}, 
                program = function()
                    local cwd = vim.fn.getcwd()
                    local function to_win(path)
                        return path:gsub("/", "\\")
                    end

                    local paths_to_check = {
                        cwd .. '\\YOUR_APP_NAME_HERE\\bin\\Debug\\net11.0\\YOUR_APP_NAME_HERE.dll',
                        cwd .. '\\bin\\Debug\\net11.0\\YOUR_APP_NAME_HERE.dll'
                    }

                    for _, p in ipairs(paths_to_check) do
                        local win_path = to_win(p)
                        if vim.fn.filereadable(win_path) == 1 then
                            return win_path
                        end
                    end

                    return to_win(vim.fn.input('Path to DLL: ', cwd .. '\\bin\\Debug\\net11.0\\', 'file'))
                end,
                cwd = function()
                    return vim.fn.getcwd():gsub("/", "\\")
                end,
                stopAtEntry = false,
                justMyCode = true,
                symbolOptions = {
                    searchMicrosoftSymbolServer = false,
                    searchNuGetOrgSymbolServer = false,
                    moduleFilter = {
                        mode = "loadAllButExcluded",
                        excludedModules = {}
                    }
                },
                env = function()
                    local cwd = vim.fn.getcwd()
                    local content_root = cwd

                    -- Smart layout processing logic to stop path double-appending loops
                    if not cwd:match("YOUR_APP_NAME_HERE") then
                        content_root = cwd .. "\\YOUR_APP_NAME_HERE"
                    end

                    content_root = content_root:gsub("/", "\\")

                    return {
                        ASPNETCORE_ENVIRONMENT = "Development",
                        ASPNETCORE_URLS = "https://localhost:44320",
                        ASPNETCORE_CONTENTROOT = content_root,
                    }
                end,
            },
        }
    end,
}
