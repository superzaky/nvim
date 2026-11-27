return {
    "ahmedkhalf/project.nvim",
    dependencies = { "nvim-telescope/telescope.nvim" },
    config = function()
        require("project_nvim").setup({
            -- Automatically detects root via LSP, or falls back to pattern matching
            detection_methods = { "lsp", "pattern" },
            -- Matches Git repos as well as your Emacs .project files
            patterns = { ".git", ".project", ".dir-locals.el", "Makefile", "package.json" },
        })

        -- Load the Telescope extension
        require("telescope").load_extension("projects")

        -- Keymap: <Space>pp to switch projects (similar to M-m p p)
        vim.keymap.set("n", "<leader>pp", function()
            require("telescope").extensions.projects.projects({})
        end, { desc = "Switch Project" })
    end
}
