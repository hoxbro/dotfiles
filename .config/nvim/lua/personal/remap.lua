-- Global settings
vim.keymap.set("i", "<C-c>", "<Esc>", { desc = "Exit Insert Mode" })
vim.keymap.set("n", "Q", "<nop>")
vim.keymap.set({ "n", "x" }, "M", "Q", { desc = "Toggle Multicursor" })
vim.keymap.set("n", "<C-V>", "<C-v>", { desc = "V-Block Mode" })

-- Better movement
vim.keymap.set("v", "J", ":m '>+1<CR>gv=gv", { desc = "Go Down A Line" })
vim.keymap.set("v", "K", ":m '<-2<CR>gv=gv", { desc = "Go Up A Line" })
vim.keymap.set("n", "J", "mzJ`z", { desc = "Join Lines" })
vim.keymap.set("n", "<C-d>", "<C-d>zz", { desc = "Scroll Down" })
vim.keymap.set("n", "<C-u>", "<C-u>zz", { desc = "Scroll Up" })
vim.keymap.set("n", "N", "Nzzzv", { desc = "Get Previous Search Item" })
vim.keymap.set("n", "n", "nzzzv", { desc = "Get Next Search Item" })
vim.keymap.set("v", "<", "<gv", { desc = "Keep Visual After Dedent" })
vim.keymap.set("v", ">", ">gv", { desc = "Keep Visual After Indent" })
vim.keymap.set("n", "<C-j>", "<cmd>cnext<CR>zz", { desc = "Go To Next Quickfix Item" })
vim.keymap.set("n", "<C-k>", "<cmd>cprev<CR>zz", { desc = "Go To Previous Quickfix Item" })

-- Bypassing the yank register and clipboard support
vim.keymap.set("x", "p", [["_dP]], { desc = "Paste without yanking" })
vim.keymap.set({ "n", "v" }, "<leader>d", [["_d]], { desc = "Delete without yanking" })
vim.keymap.set("n", "<leader>D", [["_D]], { desc = "Delete without yanking" })
vim.keymap.set("n", "<leader>c", [["_c]], { desc = "Change without yanking]" })
vim.keymap.set("i", "<A-v>", "<C-r>0", { desc = "Paste in insertmode", noremap = true, silent = true })

-- Diagnostic keymaps
vim.keymap.set("n", "<leader>m", vim.diagnostic.open_float, { desc = "Show Diagnostic Error Messages" })
vim.keymap.set("n", "<leader>q", vim.diagnostic.setloclist, { desc = "Open Diagnostic Quickfix List" })

-- Replace keymaps
local function get_replace_config()
    if vim.bo.buftype == "quickfix" then
        return "cdo s/", "/gc"
    else
        return "%s/", "/gI"
    end
end

local function get_visual_pattern()
    local _, ls, cs = unpack(vim.fn.getpos("v"))
    local _, le, ce = unpack(vim.fn.getpos("."))
    if cs == ce and le == ls then -- v-line
        local line = vim.api.nvim_get_current_line()
        ce = string.len(line)
        cs = string.find(line, "%S") or ce
    end
    if cs == ce then return nil end
    if ls > le or (ls == le and cs > ce) then
        ls, le, cs, ce = le, ls, ce, cs
    end
    local pattern = table.concat(vim.api.nvim_buf_get_text(0, ls - 1, cs - 1, le - 1, ce))
    return vim.fn.substitute(vim.fn.escape(pattern, "^$.*\\/~[]"), "\n", "\\n", "g")
end

vim.keymap.set("n", "<leader>r", function()
    local pattern = vim.fn.expand("<cword>")
    local cmd, flags = get_replace_config()
    vim.api.nvim_input("<Esc>:" .. cmd .. pattern .. "/" .. pattern .. flags .. string.rep("<Left>", #flags))
end, { desc = "Find And Replace Word" })

vim.keymap.set("v", "<leader>r", function()
    local pattern = get_visual_pattern()
    if not pattern then return end
    local cmd, flags = get_replace_config()
    vim.api.nvim_input("<Esc>:" .. cmd .. pattern .. "/" .. pattern .. flags .. string.rep("<Left>", #flags))
end, { desc = "Find And Replace Highlighted Text" })

-- Language Server
vim.keymap.set(
    "n",
    "<leader>ch",
    function() vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled()) end,
    { desc = "Inlay Hints" }
)
vim.keymap.set("n", "<leader>ci", require("personal.util.virtual_text").virtual_to_inline_text)
vim.keymap.set(
    "n",
    "<leader>cl",
    function() vim.lsp.codelens.enable(not vim.lsp.codelens.is_enabled()) end,
    { desc = "CodeLens" }
)

-- Built-ins
vim.keymap.set("n", "<leader>cp", vim.lsp.document_color.color_presentation, { desc = "Color Presentation" })
vim.keymap.set("n", "<leader>u", function()
    vim.cmd.packadd("nvim.undotree")
    require("undotree").open({
        command = math.floor(vim.api.nvim_win_get_width(0) / 6) .. "vnew",
    })
end, { desc = "Undotree" })

-- Advanced keymaps
vim.keymap.set(
    "n",
    "<leader>x",
    '<cmd>silent ![ -x "%" ] && chmod u-x "%" || chmod u+x "%"<CR>',
    { desc = "Toggle Executable Bit" }
)

vim.keymap.set("n", "<leader>tw", function() vim.wo.wrap = not vim.wo.wrap end, { desc = "Toggle text wrap" })

-- Here because of muscle memory
local ny = function() vim.notify("just use normal yank") end
vim.keymap.set("v", "<leader>y", ny)
vim.keymap.set("n", "<leader>Y", ny)
vim.keymap.set("n", "<Leader>y", ny)

-- Window navivgation for terminal
vim.keymap.set("t", "<C-w>j", function() vim.cmd.wincmd("j") end, { desc = "Terminal window down" })
vim.keymap.set("t", "<C-w>h", function() vim.cmd.wincmd("h") end, { desc = "Terminal window left" })
vim.keymap.set("t", "<C-w>k", function() vim.cmd.wincmd("k") end, { desc = "Terminal window up" })
vim.keymap.set("t", "<C-w>l", function() vim.cmd.wincmd("l") end, { desc = "Terminal window down" })

-- Changed files to quickfix
vim.keymap.set("n", "<leader>gl", function()
    local base = vim.fn.system("git rev-parse --abbrev-ref origin/HEAD"):gsub("^origin/", ""):gsub("%s+$", "")
    local diff = vim.fn.systemlist("git diff --unified=0 " .. base .. "...HEAD")
    if vim.v.shell_error ~= 0 then
        vim.notify("Failed to get changed files", vim.log.levels.ERROR)
        return
    end
    local items = {}
    local current_file = nil
    local current_hunk = nil
    for _, line in ipairs(diff) do
        local file = line:match("^%+%+%+ b/(.+)")
        if file then
            current_file = file
        elseif current_file then
            local lnum = line:match("^@@ %S+ %+(%d+)")
            if lnum then
                current_hunk = { filename = current_file, lnum = tonumber(lnum) }
                table.insert(items, current_hunk)
            elseif current_hunk and not current_hunk.text then
                local added = line:match("^%+(.+)")
                if added then current_hunk.text = added end
            end
        end
    end
    vim.fn.setqflist({}, " ", { title = "Changed from " .. base, items = items })
    vim.cmd.copen()
end, { desc = "Git changed files to quickfix" })
