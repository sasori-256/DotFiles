{ pkgs, ... }:

{
  home.packages = with pkgs; [
    sl
    gti
    typst
    texlivePackages.haranoaji
    texlivePackages.haranoaji-extra
  ];

  # Arch デスクトップへ Tailscale 経由で入る。HostName は MagicDNS の短縮名
  # （tailnet のドメインを公開リポジトリに書かないため）。
  # IdentitiesOnly = true なので、1Password エージェントのどの鍵を使うかを
  # 公開鍵ファイルで指定する必要がある。
  programs.ssh.settings.arch = {
    HostName = "arch";
    User = "sasori-256";
    IdentityFile = "~/.ssh/arch-desktop.pub";
  };
  home.file.".ssh/arch-desktop.pub".text = ''
    ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEj8oAWoj+mjjGQOYfyMvvp3KK6W+5mvk8ZL3ydujvYY Arch-Desktop
  '';

  home.sessionVariables.TYPST_FONT_PATHS =
    "${pkgs.texlivePackages.haranoaji.tex}/fonts/opentype/public/haranoaji"
    + ":"
    + "${pkgs.texlivePackages.haranoaji-extra.tex}/fonts/opentype/public/haranoaji-extra";
}
