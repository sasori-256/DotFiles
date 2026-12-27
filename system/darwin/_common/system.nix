{ pkgs, username, ... }:

{
  # Disable nix-darwin manual generation to avoid upstream bug:
  # "nixos-render-docs manual html: error: --toc-depth has been removed, …"
  # (nix-darwin still passes --toc-depth, which was removed in newer nixpkgs)
  documentation.enable = false;
  # darwin-uninstaller は内部で nix-darwin を再評価しており、
  # そこでは documentation.enable のデフォルトが true になるため、
  # 上の設定だけでは darwin-manual-html のビルドを止められない。
  # uninstaller 自体を無効化して再帰評価を回避する。
  system.tools.darwin-uninstaller.enable = false;

  environment.systemPackages = with pkgs; [
  ];

  system = {
    # Rosetta 2 を未インストールなら入れる（x86_64 macOS バイナリ実行のため）
    activationScripts.extraActivation.text = ''
      if ! /usr/bin/arch -x86_64 /usr/bin/true 2>/dev/null; then
        echo "Installing Rosetta 2..."
        /usr/sbin/softwareupdate --install-rosetta --agree-to-license
      fi
    '';

    primaryUser = username;

    stateVersion = 4;

    defaults = {
      # Finder
      finder = {
      };

      # Dock
      dock = {
      };

      # Global settings
      NSGlobalDomain = {
      };

      # Control Center
      controlcenter = {
      };

      # Trackpad
      trackpad = {
      };

      # Menu shortcuts for all applications
      CustomUserPreferences.NSGlobalDomain.NSUserKeyEquivalents = {
        # azooKey's "いい感じ変換" takes Ctrl+S even when disabled, swallowing
        # single Ctrl+S presses in Japanese input mode. Move it to ⌃⌥⌘S (⌃⌥S is
        # Raycast's bottom-right quarter).
        "いい感じ変換" = "^~@s";
        "いい感じ変換（無効/バックエンドなし）" = "^~@s";
      };
    };
  };

  nix = {
    settings = {
      experimental-features = "nix-command flakes";
      extra-platforms = [ "x86_64-darwin" ];
      substituters = [ "https://devenv.cachix.org" ];
      trusted-users = [
        "root"
        "${username}"
      ];
      trusted-public-keys = [
        "devenv.cachix.org-1:w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw="
      ];
    };
    package = pkgs.nix;

    # Garbage Collection of Nix
    gc = {
      automatic = true;
      interval = {
        Day = 7;
      };
      options = "--delete-older-than 30d";
    };
  };

  nixpkgs = {
    config.allowUnfree = true;
    hostPlatform = "aarch64-darwin";
  };

  environment.variables = {
    EDITOR = "nvim";
  };

  ids.gids.nixbld = 350;

  security.pam.services.sudo_local.touchIdAuth = true;

  programs.zsh.enable = true;
  users.users.${username}.shell = pkgs.zsh;

  # Homebrew for GUI installation
  homebrew = {
    enable = true;
    onActivation = {
      # 最新バージョンのHomebrewでcleanupにforce、force-cleanupが必要になったため、いったんオフ
      cleanup = "none";
      autoUpdate = true;
      # true だと brew bundle に --no-upgrade が付かず、switch のたびに
      # 古い cask を全部ダウンロードし直す（24 casks あるのでほぼ毎回発生し、
      # activation が数百 MB のダウンロード待ちになる）。
      # cask 側の自動更新に任せ、まとめて上げたいときは `brew upgrade --cask`。
      upgrade = false;
    };
    taps = [
      "stablyai/orca"
    ];
    casks = [
      "linearmouse"
      "raycast"
      "visual-studio-code"
      "1password"
      "wezterm"
      "brave-browser"
      "claude"
      "azookey"
      "github"
      "orbstack"
      "windows-app"
      "tailscale-app"
      "moonlight"
      "obsidian"
      "zoom"
      "stablyai/orca/orca"
      "android-studio"
      "xquartz"
    ];
  };
}
