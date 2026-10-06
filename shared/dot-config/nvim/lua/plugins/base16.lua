return {
  "RRethy/base16-nvim",
  config = function()
    local ok, matugen = pcall(require, "matugen")
    if ok then
      matugen.setup()
      vim.cmd("colorscheme tokyonight-moon")
    end
  end,
}
