return {
    "stevearc/conform.nvim",
    cmd = { "ConformInfo" },
    event = { "BufWritePre" },
    keys = {
        {
            "<leader>f",
            function() require("conform").format({ async = true }) end,
            desc = "Format Code",
            mode = { "n", "x" },
        },
    },
    dependencies = {
        {
            "williamboman/mason.nvim",
            opts = { install = { "eslint_d", "prettierd", "ruff", "shfmt", "stylua", "tombi", "zizmor" } },
        },
        {
            "neovim/nvim-lspconfig",
            opts = { enable = { "ruff", "stylua", "tombi", "zizmor" } },
        },
    },
    opts = {
        formatters_by_ft = {
            lua = { "stylua" },
            python = { "ruff_fix", "ruff_format", "injected" },
            javascript = { "prettierd", "eslint_d" },
            typescript = { "prettierd", "eslint_d" },
            javascriptreact = { "prettierd", "eslint_d" },
            typescriptreact = { "prettierd", "eslint_d" },
            html = { "prettierd" },
            rust = { "rustfmt" },
            css = { "prettierd" },
            markdown = { "prettierd", "injected" },
            json = { "prettierd" },
            jsonc = { "prettierd" },
            json5 = { "prettierd" },
            yaml = { "prettierd" },
            sh = { "shfmt" },
            bash = { "shfmt" },
            zsh = { "shfmt" },
            toml = { "tombi" },
            -- ["*"] = { "injected" },
        },
        format_on_save = {
            formatters = { "trim_whitespace", "trim_newlines" },
        },
        formatters = {
            rustfmt = { options = { nightly = true, default_edition = "2024" } },
            shfmt = { prepend_args = { "-i", "4" } },
            prettierd = { prepend_args = { "--single-quote=false" } },
        },
    },
}
