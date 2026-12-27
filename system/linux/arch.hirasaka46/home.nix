{ lib, pkgs, ... }:

let
  # Mac (hirasaka46) からこのマシンへ入るための鍵。秘密鍵は 1Password にある。
  authorizedKeys = pkgs.writeText "authorized_keys" ''
    ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEj8oAWoj+mjjGQOYfyMvvp3KK6W+5mvk8ZL3ydujvYY Arch-Desktop
  '';
in
{
  home.stateVersion = "26.05";

  # home.file だと /nix/store へのシンボリックリンクになり、sshd の StrictModes が
  # リンク先の /nix/store（グループ書き込み可の 1775）を見て鍵を拒否する。
  # そのため実ファイルとしてコピーする。手で足した行は switch のたびに消える。
  home.activation.sshAuthorizedKeys = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run install -D -m 600 ${authorizedKeys} "$HOME/.ssh/authorized_keys"
  '';
}
