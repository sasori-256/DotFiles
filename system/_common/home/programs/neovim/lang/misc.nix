{ pkgs, ... }:

# Languages with only a parser or an LSP server
{
  plugins = {
    treesitter.settings.ensure_installed = [
      "rust"
      "toml"
    ];

    lsp.servers = {
      dockerls.enable = true;
      sqls.enable = true;
      # nixvim has no default package for alloy_ls; nixpkgs ships it as alloy6
      alloy_ls = {
        enable = true;
        package = pkgs.alloy6;
        cmd = [
          "alloy6"
          "lsp"
        ];
      };
    };
  };

  extraConfigLua = ''
    vim.filetype.add({ extension = { als = "alloy" } })
  '';
}
