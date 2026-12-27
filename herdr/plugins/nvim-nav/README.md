# nvim-nav

herdr のペインと Neovim の分割ウィンドウを、同じキーで行き来するための herdr プラグイン + Neovim モジュール。

## 取り込み元

- [aimdevlee/herdr-nvim-nav](https://github.com/aimdevlee/herdr-nvim-nav) の `ec047fd6d8d0269d54a34e9405af28d8aad4c8f0`（2026-08-02）
- ライセンス: MIT（`LICENSE` は上流のまま）
- 上流の更新は追わない前提。herdr の更新で動かなくなったら自分で直す

## 上流からの変更点

| ファイル | 変更 |
|---|---|
| `nvim-nav.c`（元 `herdr-nvim-nav.c`） | Neovim に転送するキーを `ctrl+h/j/k/l` 固定から、ビルド時の `-DKEY_LEFT` などで指定する形にした |
| `herdr-plugin.toml` | id を `nvim-nav` にした。`[[build]]` を削除（Nix でビルドする） |
| `lua/nvim-nav/init.lua`（元 `lua/herdr-nvim-nav/init.lua`） | tmux 対応（vim-tmux-navigator 連携）を削除。ノーマル以外のモード（ビジュアル・挿入・端末）にもキーを割り当てる `modes` を追加。挿入モードで押したら挿入を抜けてから移動する |

## 仕組み

1. herdr の `[[keys.command]]` で `alt+n` などを `nvim-nav.left` などのアクションに割り当てる
2. アクションは `nvim-nav` バイナリを起動する。フォーカス中のペインで Neovim が動いていれば（Neovim が書くマーカーファイルで判定）、同じキーを Neovim に転送する。いなければ herdr のペインを移動する
3. Neovim 側はそのキーで分割ウィンドウを移動し、端に着いたら herdr のソケットに隣のペインへの移動を頼む

## 配置（Nix）

`system/_common/home/programs/herdr.nix` が次を行う。

- `nvim-nav.c` を、`system/_common/home/programs/neovim/lib.nix` の方向表から作ったキーでビルドする
- ビルドしたバイナリとマニフェストを、`~/.local/share/herdr/plugins/nvim-nav/` に実ファイルとしてコピーし、未登録なら `herdr plugin link` する（herdr は登録時にシンボリックリンクを解決して実体のパスを記録するので、Nix ストアへのリンクのままだと更新のたびにずれる）
- Neovim 側のモジュールを nixvim のプラグインとして読み込み、同じ方向表からキーを割り当てる

herdr 側のキー割り当て（`herdr/config.toml` の `[[keys.command]]`）は手で書く。
