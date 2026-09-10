return {
    {
        "neovim/nvim-lspconfig",
        dependencies = {
            "williamboman/mason.nvim",
            "williamboman/mason-lspconfig.nvim",
            "nvim-telescope/telescope.nvim",
            "hrsh7th/cmp-nvim-lsp", -- Required for capabilities
        },

        config = function()
            -- 1. Initialize Mason
            require("mason").setup()

            local lspconfig = require("lspconfig")
            
            -- 2. Setup Capabilities (for Autocomplete support)
            local capabilities = require('cmp_nvim_lsp').default_capabilities()

            -- 3. Setup Mason-LSPConfig with Handlers
            -- This is the "Magic" part for Windows: it automatically links Mason and Lspconfig
            require("mason-lspconfig").setup({
                ensure_installed = { 
                    "lua_ls", 
                    "bashls", 
                    "omnisharp", 
                    "angularls", 
                    "html", 
                    "cssls", 
                    "ts_ls" 
                },
                handlers = {
                    -- The first entry (without a key) is the default handler
                    function(server_name)
                        lspconfig[server_name].setup({
                            capabilities = capabilities,
                        })
                    end,

                    -- Specific configuration for Angular
                    ["angularls"] = function()
                        lspconfig.angularls.setup({
                            capabilities = capabilities,
                            -- This helps the LSP find the "root" of your Angular project
                            -- It looks for these files to realize it should start working
                            root_dir = lspconfig.util.root_pattern("angular.json", "project.json", "package.json"),
                            on_setup = function(new_config)
                                -- This is a common fix for AngularLS on some systems to ensure 
                                -- it handles templates correctly
                                new_config.settings = {
                                    angular = {
                                        suggest = {
                                            includeCompletionsWithSnippetText = true,
                                            includeAutomaticOptionalChainCompletions = true,
                                        }
                                    }
                                }
                            end,
                        })
                    end,

                    -- Specific configuration for HTML (Prevents fighting with Angular)
                    ["html"] = function()
                        lspconfig.html.setup({
                            capabilities = capabilities,
                            root_dir = function(fname)
                                local is_angular = lspconfig.util.root_pattern("angular.json", "project.json")(fname)
                                if is_angular then return nil end
                                return lspconfig.util.root_pattern("package.json", ".git")(fname)
                            end,
                        })
                    end,

                    -- Specific configuration for OmniSharp (VS Code parity setup)
                    ["omnisharp"] = function()
                        lspconfig.omnisharp.setup({
                            capabilities = capabilities,
                            -- On Windows, 'OmniSharp' (with capital O and S) is the standard cmd name
                            cmd = { "OmniSharp" }, 
                            root_dir = lspconfig.util.root_pattern("*.sln", "*.csproj", ".git"),
                            
                            -- Roslyn & Analysis settings for real-time background error reporting
                            enable_roslyn_analyzers = true,
                            organize_imports_on_format = true,
                            enable_import_completion = true,
                            analyze_open_documents_only = false, -- Analyzes whole project/solution like VS Code
                            enable_ms_build_load_projects_on_demand = false,

                            settings = {
                                FormattedFB = {
                                    enable = true,
                                },
                                RoslynExtensionsOptions = {
                                    enableDecompilationSupport = true,
                                    enableAnalyzersSupport = true,
                                    enableImportCompletion = true,
                                },
                            },
                        })
                    end,

                    -- Specific configuration for Lua
                    ["lua_ls"] = function()
                        lspconfig.lua_ls.setup({
                            capabilities = capabilities,
                            settings = {
                                Lua = {
                                    diagnostics = {
                                        globals = { "vim" },
                                    },
                                },
                            },
                        })
                    end,
                },
            })

            -- 4. LSP Keymaps & Autocommands (LspAttach)
            -- This triggers ONLY when a language server successfully connects to a buffer
            vim.api.nvim_create_autocmd('LspAttach', {
                callback = function(args)
                    local bufnr = args.buf
                    local client = vim.lsp.get_client_by_id(args.data.client_id)
                    local opts = { buffer = bufnr }
                    
                    -- Basic LSP Actions
                    vim.keymap.set('n', 'K', vim.lsp.buf.hover, opts)
                    vim.keymap.set('n', 'gd', vim.lsp.buf.definition, opts)
                    vim.keymap.set('n', '<leader>ca', vim.lsp.buf.code_action, opts)
                    vim.keymap.set('n', '<leader>rn', vim.lsp.buf.rename, opts)

                    -- Diagnostic Floating Box & Line Navigation Keymaps
                    vim.keymap.set('n', '<leader>e', vim.diagnostic.open_float, opts)
                    vim.keymap.set('n', '[d', vim.diagnostic.goto_prev, opts)
                    vim.keymap.set('n', ']d', vim.diagnostic.goto_next, opts)

                    -- Telescope LSP Pickers
                    local builtin = require('telescope.builtin')
                    vim.keymap.set('n', 'gr', builtin.lsp_references, opts)
                    vim.keymap.set('n', 'gi', builtin.lsp_implementations, opts)
                    vim.keymap.set('n', 'gs', builtin.lsp_document_symbols, opts)

                    -- Document Highlight Logic
                    if client and client.supports_method("textDocument/documentHighlight") then
                        local highlight_augroup = vim.api.nvim_create_augroup("lsp-highlight", { clear = false })
                        
                        vim.api.nvim_create_autocmd({ "CursorHold", "CursorHoldI" }, {
                            buffer = bufnr,
                            group = highlight_augroup,
                            callback = vim.lsp.buf.document_highlight,
                        })

                        vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI" }, {
                            buffer = bufnr,
                            group = highlight_augroup,
                            callback = vim.lsp.buf.clear_references,
                        })
                    end
                end,
            })

            -- 5. Diagnostic UI Configuration (Red Underlines, Virtual Text, & Gutter Signs)
            vim.diagnostic.config({
                virtual_text = {
                    prefix = '●',
                },
                signs = true,
                underline = true,
                update_in_insert = false,
                severity_sort = true,
            })

            -- 6. Set Highlight Colors
            vim.api.nvim_set_hl(0, "LspReferenceText", { bg = "#3e4452", underline = true })
            vim.api.nvim_set_hl(0, "LspReferenceRead", { bg = "#3e4452", underline = true })
            vim.api.nvim_set_hl(0, "LspReferenceWrite", { bg = "#3e4452", bold = true, underline = true })
        end
    }
}