{
  config,
  lib,
  pkgs,
  df-root,
  ...
}:

let
  inherit (import ./neovim/lib.nix { inherit lib; }) dir;

  # Alt + the Tomisuke direction keys move across herdr panes and Neovim splits.
  # herdr catches the chord; the nvim-nav action forwards the same chord to
  # Neovim when it owns the pane, so both sides must agree on it.
  herdrKey = d: "alt+${dir.${d}}";
  nvimKey = d: "<M-${dir.${d}}>";

  nvimNavSrc = df-root "herdr/plugins/nvim-nav";

  nvimNavAction = pkgs.stdenv.mkDerivation {
    pname = "herdr-nvim-nav";
    version = "0.1.0";
    src = nvimNavSrc;
    buildPhase = ''
      $CC -O2 -Wall -Wextra \
        -DKEY_LEFT='"${herdrKey "left"}"' \
        -DKEY_DOWN='"${herdrKey "down"}"' \
        -DKEY_UP='"${herdrKey "up"}"' \
        -DKEY_RIGHT='"${herdrKey "right"}"' \
        -o nvim-nav nvim-nav.c
    '';
    installPhase = ''
      install -Dm755 nvim-nav $out/nvim-nav
      install -Dm644 herdr-plugin.toml $out/herdr-plugin.toml
    '';
  };

  pluginDir = "${config.xdg.dataHome}/herdr/plugins/nvim-nav";
in
{
  home.file.".config/herdr/config.toml".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/DotFiles/herdr/config.toml";

  # `herdr plugin link` records the resolved path, so a link to the store would
  # go stale on every rebuild. Copy real files to a stable path and link that.
  home.activation.herdrNvimNav = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run mkdir -p ${pluginDir}
    run install -m755 ${nvimNavAction}/nvim-nav ${pluginDir}/nvim-nav
    run install -m644 ${nvimNavAction}/herdr-plugin.toml ${pluginDir}/herdr-plugin.toml
    if ! grep -qs '"${pluginDir}"' ${config.xdg.configHome}/herdr/plugins.json; then
      run ${pkgs.herdr}/bin/herdr plugin link ${pluginDir}
    fi
  '';

  programs.nixvim = {
    extraPlugins = [
      (pkgs.vimUtils.buildVimPlugin {
        pname = "nvim-nav";
        version = "0.1.0";
        src = nvimNavSrc;
      })
    ];
    extraConfigLua = ''
      require("nvim-nav").setup({
        keymaps = {
          left = { "${nvimKey "left"}" },
          down = { "${nvimKey "down"}" },
          up = { "${nvimKey "up"}" },
          right = { "${nvimKey "right"}" },
        },
      })
    '';
  };
}
