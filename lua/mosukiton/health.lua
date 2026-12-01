-- `:checkhealth mosukiton`: are the language servers installed, and at the versions in pins.lua?
-- Nothing in this config installs them; see docs/language-servers.md.
local M = {}

local health = vim.health
local pins = require("mosukiton.pins")

---Runs `cmd` and returns its first non-empty output line, or nil if it failed.
---@param cmd string[]
---@param timeout_ms? integer
---@return string?
local function first_line(cmd, timeout_ms)
    local ok, result = pcall(function()
        return vim.system(cmd, { text = true }):wait(timeout_ms or 10000)
    end)
    if not ok or result.code ~= 0 then
        return nil
    end
    for line in ((result.stdout or "") .. "\n" .. (result.stderr or "")):gmatch("[^\r\n]+") do
        line = vim.trim(line)
        if line ~= "" then
            return line
        end
    end
end

---True if `text` contains `version` as a whole version token ("3.19.2" doesn't match "3.19.20").
---@param text string
---@param version string
---@return boolean
local function has_version(text, version)
    for token in text:gmatch("%d+%.[%w%.%-]+") do
        if token == version then
            return true
        end
    end
    return false
end

---@param name string lspconfig server name
local function check_server(name)
    local pin = pins.language_servers[name]
    local ok, config = pcall(function()
        return vim.lsp.config[name]
    end)
    local cmd = ok and config and config.cmd
    local exe = type(cmd) == "table" and cmd[1] or (pin and pin.version_cmd[1])

    if not exe then
        health.warn(("%s: can't tell which executable it runs"):format(name))
        return
    end
    if vim.fn.executable(exe) == 0 then
        health.error(("%s: `%s` not found on PATH"):format(name, exe), {
            "Install it as described in docs/language-servers.md, then restart Neovim.",
        })
        return
    end

    local path = vim.fn.exepath(exe)
    if not pin then
        health.warn(("%s: %s (no version recorded in lua/mosukiton/pins.lua)"):format(name, path), {
            "Add an entry to `language_servers` in lua/mosukiton/pins.lua.",
        })
        return
    end

    local found = first_line(pin.version_cmd)
    if not found then
        health.warn(("%s: %s (couldn't read its version with `%s`)"):format(
            name, path, table.concat(pin.version_cmd, " ")))
    elseif not pin.version then
        health.ok(("%s: %s (%s; version managed by your package manager)"):format(name, path, found))
    elseif has_version(found, pin.version) then
        health.ok(("%s %s: %s"):format(name, pin.version, path))
    else
        health.warn(("%s: expected %s, found %q at %s"):format(name, pin.version, found, path), {
            "Reinstall the pinned version (docs/language-servers.md), or review the new release "
                .. "and update lua/mosukiton/pins.lua.",
        })
    end
end

local function check_roslyn()
    local expected = pins.roslyn_language_server
    if vim.fn.executable("roslyn-language-server") == 0 then
        health.error("roslyn: `roslyn-language-server` not found on PATH", {
            "dotnet tool install --global roslyn-language-server --version " .. expected,
            "Make sure the .NET global tools directory (~/.dotnet/tools) is on PATH.",
        })
        return
    end
    if vim.fn.executable("dotnet") == 0 then
        health.warn("roslyn: `dotnet` not found, so the installed version can't be checked")
        return
    end

    local result = vim.system({ "dotnet", "tool", "list", "--global" }, { text = true }):wait(30000)
    local installed = (result.stdout or ""):lower():match("roslyn%-language%-server%s+(%S+)")
    if not installed then
        health.warn("roslyn: not listed by `dotnet tool list --global`, so the version can't be checked")
    elseif installed == expected then
        health.ok(("roslyn-language-server %s: %s"):format(expected, vim.fn.exepath("roslyn-language-server")))
    else
        health.warn(("roslyn: expected %s, found %s"):format(expected, installed), {
            "dotnet tool update --global roslyn-language-server --version " .. expected,
        })
    end
end

function M.check()
    health.start("Language servers (installed outside Neovim)")
    local names = vim.tbl_keys(require("mosukiton.lsp.init").servers)
    table.sort(names)
    for _, name in ipairs(names) do
        check_server(name)
    end

    health.start("Roslyn (.NET global tool)")
    check_roslyn()
end

return M
