-- Follow the current Omarchy theme.
--
-- Each Omarchy theme ships a neovim.lua written as a LazyVim plugin spec:
-- one or more colorscheme plugin specs plus a LazyVim spec naming the
-- colorscheme. Themes without their own colorscheme get one generated from
-- the aether.nvim template. This reads that spec and applies it with
-- vim.pack instead of lazy.nvim, and re-applies it when the theme changes.

local M = {}

local state_dir = vim.fn.expand("~/.local/state/omarchy/current")
local spec_path = state_dir .. "/theme/neovim.lua"
local colors_path = state_dir .. "/theme/colors.toml"

local fallback = "tokyonight-night"
local applied_key

local function read_first_line(path)
    local f = io.open(path, "r")
    if not f then return nil end
    local line = f:read("*l")
    f:close()
    return line
end

-- "light" or "dark" from colors.toml, nil if missing.
local function theme_mode()
    local f = io.open(colors_path, "r")
    if not f then return nil end
    for line in f:lines() do
        local mode = line:match('^%s*mode%s*=%s*"(%a+)"')
        if mode then
            f:close()
            return mode
        end
    end
    f:close()
end

-- Turn a lazy.nvim spec into a vim.pack spec.
local function pack_spec(spec)
    local repo = type(spec) == "string" and spec or spec[1]
    if type(repo) ~= "string" or not repo:find("/") then return nil end
    local name = type(spec) == "table" and spec.name or nil
    return {
        src = "https://github.com/" .. repo,
        name = name,
        version = type(spec) == "table" and (spec.branch or spec.tag) or nil,
    }, repo, name
end

-- Module name lazy.nvim would guess for a plugin's setup().
local function main_module(repo, name)
    if name then return name end
    local base = repo:match("/(.+)$")
    return (base:gsub("%.nvim$", ""):gsub("%-nvim$", ""):gsub("^nvim%-", ""))
end

-- Parse the theme's neovim.lua into { plugins, setups, colorscheme }.
local function load_theme()
    local ok, specs = pcall(dofile, spec_path)
    if not ok or type(specs) ~= "table" then return nil end

    local result = { plugins = {}, setups = {} }
    local function add(spec)
        local pspec, repo, name = pack_spec(spec)
        if not pspec then return end
        if repo == "LazyVim/LazyVim" then
            if type(spec) == "table" and type(spec.opts) == "table" then
                result.colorscheme = spec.opts.colorscheme
            end
            return
        end
        if type(spec) == "table" then
            for _, dep in ipairs(spec.dependencies or {}) do add(dep) end
        end
        table.insert(result.plugins, pspec)
        if type(spec) == "table" and type(spec.opts) == "table" then
            table.insert(result.setups, { module = main_module(repo, name), opts = spec.opts })
        end
    end
    for _, spec in ipairs(specs) do add(spec) end
    return result
end

local function set_colorscheme(name)
    return pcall(vim.cmd.colorscheme, name)
end

function M.apply()
    local theme = load_theme()

    vim.o.background = theme_mode() == "light" and "light" or "dark"

    if theme and theme.colorscheme then
        local ok = pcall(vim.pack.add, theme.plugins, { confirm = false })
        if ok then
            for _, s in ipairs(theme.setups) do
                local has, mod = pcall(require, s.module)
                if has and type(mod) == "table" and mod.setup then
                    pcall(mod.setup, s.opts)
                end
            end
            if set_colorscheme(theme.colorscheme) then
                return theme.colorscheme
            end
        end
        vim.notify("omarchy theme: could not load " .. theme.colorscheme ..
            ", using " .. fallback, vim.log.levels.WARN)
    end

    set_colorscheme(fallback)
    return fallback
end

local function current_key()
    return (read_first_line(state_dir .. "/theme.generation") or "") ..
        ":" .. (read_first_line(state_dir .. "/theme.name") or "")
end

-- Re-apply when `omarchy-theme-set` swaps the theme. It replaces the theme
-- directory and then writes theme.name, so wait for the writes to settle.
function M.watch()
    local handle = vim.uv.new_fs_event()
    local timer = vim.uv.new_timer()
    if not handle or not timer then return end
    handle:start(state_dir, {}, function()
        timer:stop()
        timer:start(300, 0, vim.schedule_wrap(function()
            local key = current_key()
            if key == applied_key then return end
            applied_key = key
            M.apply()
        end))
    end)
end

function M.setup()
    applied_key = current_key()
    local scheme = M.apply()
    M.watch()
    return scheme
end

return M
