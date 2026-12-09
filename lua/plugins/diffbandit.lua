return {
  {
    "CoreyKaylor/diffbandit.nvim",
    cmd = {
      "DiffBandit",
      "DiffBanditBuffers",
      "DiffBanditFolderDiff",
      "DiffBanditGit",
      "DiffBanditGitCurrent",
      "DiffBanditCommitPanel",
      "DiffBanditGitMenu",
      "DiffBanditGitLog",
      "DiffBanditGitCommit",
      "DiffBanditGitCompare",
      "DiffBanditGitCheckout",
      "DiffBanditMerge",
      "DiffBanditClose",
      "DiffBanditLaunch",
    },
    opts = {},
    keys = {
      { "<leader>Gg", "<cmd>DiffBanditGit<cr>", desc = "Git Changes" },
      { "<leader>Gc", "<cmd>DiffBanditGitCurrent<cr>", desc = "Current File" },
      { "<leader>Gs", "<cmd>DiffBanditGit --staged<cr>", desc = "Staged Changes" },
      { "<leader>Gp", "<cmd>DiffBanditCommitPanel<cr>", desc = "Commit Panel" },
      { "<leader>Gm", "<cmd>DiffBanditGitMenu<cr>", desc = "Git Menu" },
      { "<leader>Gl", "<cmd>DiffBanditGitLog<cr>", desc = "Git Log" },
      { "<leader>GM", "<cmd>DiffBanditMerge %<cr>", desc = "Merge Conflict (current file)" },
      { "<leader>Gq", "<cmd>DiffBanditClose<cr>", desc = "Close" },
    },
  },

  {
    "folke/which-key.nvim",
    opts = {
      spec = {
        { "<leader>G", group = "diffbandit" },
      },
    },
  },
}
