local M = {}

---@type table<string, vim.lsp.Config>
local servers = {
    -- Enable the following language servers.
    --  Nothing installs them for you: install each one yourself (see docs/language-servers.md)
    --  and record its version in lua/mosukiton/pins.lua so `:checkhealth mosukiton` can check it.
    --
    --  Add any additional override configuration in the following tables. Available keys are:
    --  - cmd (table): Override the default command used to start the server
    --  - filetypes (table): Override the default list of associated filetypes for the server
    --  - capabilities (table): Override fields in capabilities. Can be used to disable certain LSP features.
    --  - settings (table): Override the default settings passed when initializing the server.
    --        For example, to see the options for `lua_ls`, you could go to: https://luals.github.io/wiki/settings/
    lua_ls = require "mosukiton.lsp.lspconfig.lua_ls",
    basedpyright = {}, -- use lspconfig defaults
    clangd = {}, -- use lspconfig defaults
}

-- Exposed for `:checkhealth mosukiton`.
M.servers = servers

---@return nil
M.config = function()
    require("mosukiton.lsp.roslyn_debug").configure_lsp_logging()
    require("mosukiton.lsp.roslyn_debug").setup_commands()

    require ("mosukiton.lsp.lsp_attach")
    vim.diagnostic.config(require ("mosukiton.lsp.diagnostics-opts"))

    -- LSP servers and clients are able to communicate to each other what features they support.
    --  By default, Neovim doesn't support everything that is in the LSP specification.
    --  When you add blink.cmp, luasnip, etc. Neovim now has *more* capabilities.
    --  So, we create new capabilities with blink.cmp, and then broadcast that to the servers.
    local capabilities = require('blink.cmp').get_lsp_capabilities()

    local missing = {} ---@type string[]
    for server_name, server in pairs(servers) do
        -- This handles overriding only values explicitly passed
        -- by the server configuration above. Useful when disabling
        -- certain features of an LSP (for example, turning off formatting for ts_ls)
        server.capabilities = vim.tbl_deep_extend('force', {}, capabilities, server.capabilities or {})
        vim.lsp.config(server_name, server)

        -- Servers are installed outside Neovim, so only enable the ones that are on PATH.
        -- (Roslyn is enabled by roslyn.nvim below and installed as a .NET global tool.)
        local cmd = vim.lsp.config[server_name].cmd
        local exe = type(cmd) == "table" and cmd[1] or nil
        if exe and vim.fn.executable(exe) == 0 then
            table.insert(missing, ("%s (`%s`)"):format(server_name, exe))
        else
            vim.lsp.enable(server_name)
        end
    end

    if #missing > 0 then
        table.sort(missing)
        vim.schedule(function()
            vim.notify(
                "Language servers not found on PATH: " .. table.concat(missing, ", ")
                    .. "\nInstall them as described in docs/language-servers.md (in this config), "
                    .. "then check with :checkhealth mosukiton",
                vim.log.levels.WARN,
                { title = "LSP" }
            )
        end)
    end

    -- Merge our command/settings into roslyn.nvim's `roslyn` server config.
    -- The plugin enables the client and supplies root_dir, on_init, handlers, and
    -- commands; without the plugin, only the minimal `roslyn_ls` config exists.
    local roslyn = require("mosukiton.lsp.lspconfig.roslyn")
    vim.lsp.config("roslyn", roslyn)
    require("mosukiton.lsp.roslyn_solution_diagnostics").setup()
end

return M
