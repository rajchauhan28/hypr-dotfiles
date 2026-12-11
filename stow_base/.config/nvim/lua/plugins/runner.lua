return {
  {
    "CRAG666/code_runner.nvim",
    dependencies = "nvim-lua/plenary.nvim",
    cmd = { "RunCode", "RunFile", "RunProject", "RunClose" },
    keys = {
      { "<leader>rr", "<cmd>RunCode<cr>", desc = "Run Code (Smart Detect)" },
      { "<leader>rf", "<cmd>RunFile<cr>", desc = "Run Single File" },
      { "<leader>rp", "<cmd>RunProject<cr>", desc = "Run Project" },
      { "<leader>rx", "<cmd>RunClose<cr>", desc = "Close Runner" },
    },
    config = function()
      require("code_runner").setup({
        mode = "toggleterm",
        focus = true,
        startinsert = false,
        term = {
          position = "float",
          size = 15,
        },
        -- `$end` expands to nothing; it stops code_runner appending the file path
        -- to commands that take none (cargo run, dotnet run).
        filetype = {
          python = "python3 -u",
          -- cargo run inside a Cargo project, single-file rustc otherwise
          rust = function()
            local root = vim.fs.root(0, "Cargo.toml")
            if root then
              return "cd " .. vim.fn.shellescape(root) .. " && cargo run $end"
            end
            return "cd $dir && rustc $fileName && $dir/$fileNameWithoutExt"
          end,
          c = "cd $dir && gcc $fileName -o $fileNameWithoutExt && $dir/$fileNameWithoutExt",
          cpp = "cd $dir && g++ $fileName -o $fileNameWithoutExt && $dir/$fileNameWithoutExt",
          cs = function()
            local root = vim.fs.root(0, function(name) return name:match("%.csproj$") ~= nil end)
            return (root and ("cd " .. vim.fn.shellescape(root) .. " && ") or "") .. "dotnet run $end"
          end,
          asm = "cd $dir && nasm -f elf64 $fileName -o $fileNameWithoutExt.o && ld $fileNameWithoutExt.o -o $fileNameWithoutExt && $dir/$fileNameWithoutExt",
          nasm = "cd $dir && nasm -f elf64 $fileName -o $fileNameWithoutExt.o && ld $fileNameWithoutExt.o -o $fileNameWithoutExt && $dir/$fileNameWithoutExt",
          javascript = "node",
          typescript = "npx ts-node",
          sh = "bash",
          lua = "lua",
          go = "go run",
        },
        project = {
          -- Users can create a `.code_runner.json` in their project root to override this per-project!
        },
      })
    end,
  },
}
