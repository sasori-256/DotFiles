# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Apply Changes

**macOS (nix-darwin):**
```bash
nh darwin switch
```
`nh` が自動で nix-output-monitor を使って出力を整形する。dry-run 確認は `nh darwin switch --dry-run`。

**Linux (Arch + standalone home-manager):**
```bash
nh home switch
```
`homeConfigurations."$USER@$(hostname)"` が選ばれる。初回（Nix 未導入）は `./setup-arch.sh` を実行する。nixos.org の公式インストーラ（デーモン方式）で Nix を入れて `/etc/nix/nix.conf` を設定し、home-manager の初回 switch まで行い、ログインシェルを `/usr/bin/zsh` に変える。再実行しても安全。

- Nix は mac と同じ上流版に揃える。pacman の `nix` も Determinate 版も使わない
- 前提として `/nix` を btrfs サブボリューム `@nix` にしておく（スクリプトが `findmnt` で確認し、違えば止まる）。`@` の中にあると snapper のスナップショットが膨らみ、`@` を差し替えて巻き戻したときに `/nix` だけ過去に戻って home-manager の世代と食い違う

**Windows:**
```powershell
.\setup-windows.ps1   # Scoop/Winget インストール + シンボリックリンク
.\setup-nvim.ps1      # Neovim (nvim-windows/) のリンクのみ
```

## Architecture

設定ファイル本体はリポジトリルートに置き、各 OS のツールがそこへリンクを張る構造。

```
DotFiles/
├── nvim-windows/        # Windows 専用 Neovim 設定（LazyVim ベース）
├── wezterm/             # WezTerm 設定（Windows/macOS 共用）
├── herdr/               # herdr 設定と自前プラグイン（nvim-nav）
├── starship.toml        # Starship 設定（Windows/macOS 共用）
├── powershell/          # PowerShell プロファイル
├── fonts/moralerspace/  # カスタムフォントの Nix derivation
├── setup-windows.ps1
├── setup-arch.sh        # Arch: Nix 導入 + home-manager 初回 switch
└── system/              # Nix 設定（macOS + Linux）
    ├── flake.nix
    ├── _common/home/        # macOS/Linux 共用の home-manager 設定
    │   ├── default.nix      # 共用モジュールの imports
    │   ├── packages.nix     # home.packages（CLI ツール）
    │   └── programs/        # neovim(NixVim), git, zsh, ssh, starship, wezterm 等
    ├── darwin/
    │   ├── _common/
    │   │   ├── system.nix       # Homebrew casks、macOS defaults
    │   │   └── home/
    │   │       ├── default.nix  # darwin の home エントリポイント（_common/home を import）
    │   │       └── programs/    # macOS 専用: linearmouse, orca
    │   └── <hostname>/
    │       ├── system.nix       # マシン固有の nix-darwin 設定
    │       └── home.nix         # マシン固有の home-manager 設定
    └── linux/                   # Arch など非 NixOS。standalone home-manager
        ├── _common/home/default.nix  # Linux の home エントリポイント（_common/home を import）
        └── <hostname>/home.nix       # マシン固有設定（stateVersion もここ）
```

### 重要な設計上の決定

**`system/_common/` vs `system/{darwin,linux}/_common/`**: OS をまたいで使える設定は `system/_common/home/` に置く。パスなど OS で値が変わるだけのものは `pkgs.stdenv.hostPlatform.isDarwin` で分岐して共用側に残す（例: `ssh.nix` / `zsh.nix` の 1Password agent socket、`git.nix` の `op-ssh-sign`、`typst.nix` のパッケージディレクトリ）。そのアプリ自体が片方の OS にしか無いもの（linearmouse、Orca）だけを OS 別ディレクトリに置く。

**Linux は NixOS ではなく standalone home-manager**: Arch の system 層（pacman、systemd、ログインシェル）は Nix 管理外。flake の `mkHome` が `homeConfigurations` を作り、darwin と同じ `mkHomeShared`（nixvim、allowUnfree、moralerspace overlay）を共有する。

**`df-root`**: `system/flake.nix` からリポジトリルートへの参照。`fonts/moralerspace` など `system/` 外のファイルを Nix で参照するために使う。

**`mkOutOfStoreSymlink`**: `wezterm/`, `starship.toml`, `herdr/config.toml` のリンクに使用。通常の `home.file` は Nix ストア経由のコピーになり read-only になるため、書き換えが必要なファイルが壊れる。`mkOutOfStoreSymlink` はリポジトリへの直接シンボリックリンクを作るのでこの問題を回避できる。

**CLI ツールは Nix、GUI アプリは Homebrew casks**: `darwin/_common/system.nix` に casks、`darwin/_common/home/packages.nix` に CLI ツールと分離している。

**macOS の Neovim は NixVim**: `nvim-windows/` (LazyVim) は Windows 専用。macOS は `system/_common/home/programs/neovim/` で宣言的に管理し（関心事ごとのファイルを `default.nix` の `imports` で束ねる nixvim モジュール）、`mason` や `lazy-lock.json` は不要。

## 新しいマシンを追加する

**Linux**: `system/linux/<hostname>/home.nix` を作成し、`flake.nix` に追加:
```nix
homeConfigurations."<username>@<hostname>" = mkHome {
  hostname = "<hostname>";
  username = "<username>";
};
```

**macOS**:

1. `system/darwin/<hostname>/system.nix` を作成
2. `system/darwin/<hostname>/home.nix` を作成
3. `system/flake.nix` の outputs に追加:
```nix
darwinConfigurations.<hostname> = mkDarwinSystem {
  hostname = "<hostname>";
  username = "<username>";
};
```

## 新しいプログラムを追加する

- **パッケージのみ**: `system/_common/home/packages.nix` の `home.packages` に追加
- **macOS/Linux 共用の home-manager モジュール**: `system/_common/home/programs/<name>.nix` を作成し、`system/_common/home/default.nix` の `imports` に追加
- **macOS 固有の home-manager モジュール**: `system/darwin/_common/home/programs/<name>.nix` を作成し、`darwin/_common/home/default.nix` の `imports` に追加
- **GUI アプリ**: `system/darwin/_common/system.nix` の `homebrew.casks` に追加

## Homebrew の運用

**cask の更新は `nh darwin switch` から切り離してある**（`onActivation.upgrade = false`）。

`upgrade = true` だと nix-darwin が `brew bundle` に `--no-upgrade` を付けなくなり、switch のたびに古い cask を全部ダウンロードし直す。cask が 20 個を超えると「毎回どれかが古い」状態になり、activation が数百 MB のダウンロード待ちで数分固まる。しかも `nh` は activation の stderr をバッファして失敗時にしか出さないため、画面は `Activating configuration` のまま無反応に見える。

| やりたいこと | 方法 |
|---|---|
| cask を新規インストール | `system.nix` の `homebrew.casks` に足して `nh darwin switch .`（`--no-upgrade` が抑えるのは既存の更新だけ） |
| cask をまとめて更新 | `brew upgrade --cask` を手で叩く |
| 個別の cask を更新 | 各アプリの自前の更新機構に任せる（Discord / VS Code / Firefox / Obsidian / 1Password / Raycast はすべて持っている） |
| ダウンロードキャッシュの掃除 | `brew cleanup --prune=all`（`cleanup = "none"` なので自動では減らない。放置すると 10 GB 超になる） |

**formula は入れない。** `/opt/homebrew/bin` は `home.sessionPath` で PATH に通してあるが、これは `brew` 自体をデバッグ用に叩くため。`home.sessionPath` は PATH の**先頭**に足すので、`brew install <formula>` すると Nix 側の CLI ツールを黙って上書きする。CLI ツールは `home/packages.nix` に足すこと。

### Xcode

Xcode は Nix 管理外。App Store アプリから手で入れる（`homebrew.masApps` は一度試したが、初回ダウンロードが activation の中で走って固まるのでやめた）。

**入れた直後は、switch より先にライセンス同意を済ませること。** `xcode-select` を明示設定していないと macOS は `/Applications/Xcode.app` があればそちらを優先するので、`/usr/bin/git` などが Xcode 経由になる。ライセンス未同意だと git が失敗し、Homebrew の `autoUpdate` がそれを叩くので activation が次のエラーで落ちる:

```
Homebrew bundle...
Error: You have not agreed to the Xcode license. Please resolve this by running:
  sudo xcodebuild -license accept
```

インストール後の初回手順:

```bash
sudo xcode-select -s /Applications/Xcode.app
sudo xcodebuild -license accept
xcodebuild -runFirstLaunch
xcodebuild -downloadPlatform iOS   # iOS シミュレータランタイム
```

インストールを途中で止めて中途半端な `Xcode.app` が残った場合も同じエラーになる。そのときは `sudo rm -rf /Applications/Xcode.app` で Command Line Tools に戻す（`xcode-select -p` が `/Library/Developer/CommandLineTools` になればよい）。

### `brew bundle` の fetch 失敗

```
`brew bundle` failed! Failed to fetch discord, notion, obsidian, ...
```

これは「全部失敗した」という意味では**ない**。`brew bundle` は更新対象をまとめて 1 回の `brew fetch` 子プロセスに渡すので、1 個でも失敗するとメッセージには渡した名前が全部並ぶ（`Library/Homebrew/bundle/installer.rb`）。だいたいはベンダー CDN 側の一時的な失敗なので、まず再実行する。どの cask が原因か知りたいときは手で叩く:

```bash
brew bundle --file="$(grep -o "/nix/store/[^']*-Brewfile" /run/current-system/activate)" --verbose
```

## activation が遅いときの調べ方

`nh` は activation の出力を隠すので、切り分けには activation スクリプトを直接叩いて各行にタイムスタンプを付ける（現在の世代の再適用なので冪等）:

```bash
sudo /run/current-system/activate 2>&1 | perl -MTime::HiRes=time -ne 'BEGIN{$|=1;$s=time} printf "%6.2fs  %s", time-$s, $_'
```

更新が何もない状態でのベースライン（2026-08 実測、hirasaka46）:

| フェーズ | 実測 |
|---|---|
| eval + build (`nix build .#darwinConfigurations.<host>.system`) | 約 10s |
| activation スクリプト全体 | 約 6.5s |
| └ Homebrew | 1.5s |
| └ home-manager | 1.2s |
| └ nix-daemon 再起動 | 0.13s |

これより大幅に遅ければ Homebrew の cask 更新を疑う。なお `reloading nix-daemon... / waiting for nix-daemon` は毎回必ず出る。`nix.buildMachines` 未設定だと `/etc/nix/machines` が両側とも存在せず `diff` が終了コード 2 を返すため、nix-darwin 側の条件式が常に成立するせい。実測 0.13s なので無視してよい。

## テーマ

全ツールで **Catppuccin Frappe** に統一している。新しいツールを追加する際もこのテーマに合わせる。

## ターミナル（WezTerm + herdr）

ペインとタブの管理は herdr（`herdr/config.toml`、`mkOutOfStoreSymlink` でリンク）に任せ、WezTerm は外枠だけにしている。

- **WezTerm**: 標準のキーバインドを使う（Leader なし）。`wezterm/keybinds.lua` には上書き分だけを置く。Ctrl+Tab / Ctrl+Shift+Tab は Alt+Tab / Alt+Shift+Tab に変換して herdr に渡す（Windows では OS が Alt+Tab を取るため）。タブバーはタブが 1 つのときは隠れる。WezTerm 自身のタブは ⌘1〜9（Windows は Ctrl+Shift+1〜9）
- **herdr**: prefix は `Ctrl+q`。主なキー:

| キー | 動作 |
|---|---|
| `Alt + n/t/s/k` | ペイン移動（Tomisuke 配列）。Neovim の分割とも連携（下記） |
| `Alt + Tab` / `Alt + Shift + Tab` / `Alt + 1..9` | タブ移動 |
| `prefix + n/t/s/k` | herdr のペインだけを移動 |
| `prefix + \|` | ペインを縦に分割 |
| `prefix + a` | 新しいタブで Claude Code を開く |
| `prefix + Ctrl + g` | lazygit をポップアップで開く |

**Neovim との移動連携**: `herdr/plugins/nvim-nav/` は aimdevlee/herdr-nvim-nav を取り込んで改造したもの（取り込み元と変更点は同ディレクトリの README）。`system/_common/home/programs/herdr.nix` が、C の補助プログラムを Nix でビルドして適用時に `~/.local/share/herdr/plugins/nvim-nav/` へコピーし `herdr plugin link` する（herdr は登録時にリンクを解決するため、Nix ストアへのリンクでは更新に追従しない）。転送するキーと Neovim のキーは `neovim/lib.nix` の方向表から生成する。herdr 側の `alt+n/t/s/k` → `nvim-nav.*` の割り当ては `herdr/config.toml` に手で書いている。Neovim のウィンドウのリサイズは `Alt + Shift + n/t/s/k`。
