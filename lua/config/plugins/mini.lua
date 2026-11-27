return {
    {
        'nvim-mini/mini.nvim',
        version = false,
        config = function()
            require('mini.statusline').setup()

            local starter = require('mini.starter')

            -- Custom section: returns up to 9 most recent projects from project.nvim
            local function recent_projects(n)
                return function()
                    local ok, project_nvim = pcall(require, 'project_nvim')
                    if not ok then
                        return {}
                    end

                    local projects = project_nvim.get_recent_projects() or {}
                    local items = {}

                    -- project.nvim stores projects oldest-to-newest, so iterate backwards
                    for i = #projects, 1, -1 do
                        if #items >= n then
                            break
                        end

                        local path = projects[i]
                        -- Format as "folder_name (~/short/path)" for clean display
                        local folder = vim.fn.fnamemodify(path, ':t')
                        local short_path = vim.fn.fnamemodify(path, ':~')

                        table.insert(items, {
                            name = string.format('%s (%s)', folder, short_path),
                            action = function()
                                vim.cmd.cd(vim.fn.fnameescape(path))
                                require('telescope.builtin').find_files()
                            end,
                            section = 'Recent projects',
                        })
                    end

                    return items
                end
            end

            starter.setup({
                header = "Welcome to Neovim",
                evaluate_single = true,
                items = {
                    -- 9 Recent Files (matches your Emacs dashboard-items)
                    starter.sections.recent_files(9, false),
                    -- 9 Recent Projects directly on the dashboard
                    recent_projects(9),
                    -- Quick Actions (matches your [e] Open init.el & [r] Session shortcuts)
                    {
                        name = "Open init.lua",
                        action = "edit " .. vim.fn.stdpath("config") .. "/init.lua",
                        section = "Actions",
                    },
                    {
                        name = "Find Files",
                        action = "Telescope find_files",
                        section = "Actions",
                    },
                    {
                        name = "Quit",
                        action = "qall",
                        section = "Actions",
                    },
                },
                content_hooks = {
                    starter.gen_hook.adding_bullet(),
                    starter.gen_hook.aligning('center', 'center'),
                },
            })
        end,
    }
}
