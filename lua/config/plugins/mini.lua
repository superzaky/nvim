return {
    {
        'nvim-mini/mini.nvim',
        version = false,
        config = function()
            require('mini.statusline').setup()

            -- Setup Startup Dashboard (similar to Emacs dashboard)
            local starter = require('mini.starter')
            starter.setup({
                header = "Welcome to Neovim",
                evaluate_single = true,
                items = {
                    -- 9 Recent Files (matches your Emacs dashboard-items)
                    starter.sections.recent_files(9, false),
                    -- 9 Recent Projects (requires project.nvim above)
                    starter.sections.telescope(),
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
