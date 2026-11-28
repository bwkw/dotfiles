# dotfiles

bwkw の Mac 用開発環境。セットアップ後は新しいターミナルで Node.js・pnpm・uv が使え、いつもの Git エイリアスや dotagents のスキルも読み込まれる。対象は Apple Silicon の Mac と zsh。

自分の環境に流用する場合は、先に Git の `user.name` と `user.email` を設定しておく。セットアップ時に未設定の項目があれば、bwkw の名前と GitHub の noreply アドレスで補う。

## 新しい Mac で始める

Git が使える端末では、次の1行で取得してセットアップできる。

```sh
git clone https://github.com/bwkw/dotfiles.git "$HOME/.dotfiles" && "$HOME/.dotfiles/setup.sh"
```

Git がまだ使えない場合は、GitHub の **Code → Download ZIP** から取得する。展開したフォルダをホームの `dotfiles` に移して、ターミナルで次を実行する。設定のリンク元になるので、そのフォルダを保管する。

```sh
/bin/bash ~/dotfiles/setup.sh
```

スクリプトは不足している Homebrew と mise を導入してから `mise bootstrap` を実行する。Homebrew が求める管理者パスワードや macOS の許可は画面で入力する。GitHub、AI ツール、AWS のログインは端末ごとに行う。導入後はこのリポジトリで診断を実行する。

```sh
mise run doctor
```

## 普段の使い方

| やりたいこと | 操作 |
| --- | --- |
| AI が作業中のブランチを見渡す | プロジェクトで `wt list`。新しい作業には `wt switch -c fix-ui`、PR のレビューには `wt switch pr:123` で移動する。[Worktrunk](https://worktrunk.dev/) |
| 変更前と変更後の画面を並べる | 例えば Vite なら、main と作業ブランチでそれぞれ `portless run pnpm exec vite` を実行し、表示された URL を開く。アプリ名が `web` なら `web.localhost` と `fix-ui.web.localhost` を同時に開ける。[Portless](https://github.com/vercel-labs/portless) |
| Mac のホームを共有せずにコードを試す | OrbStack を起動し、初回だけ `orb create --isolated --isolate-network ubuntu ai-sandbox` で Linux 環境を作る。次からは `orb -m ai-sandbox` で入る。[OrbStack](https://docs.orbstack.dev/machines/isolated) |

チームでも同じ URL を使うなら、そのプロジェクトで `pnpm add -DE portless` を実行し、既存の `dev` スクリプトを `portless run vite` などに変更する。以後は全員がいつもの `pnpm dev` で起動できる。

- **Ctrl-R** を押してコマンド履歴を検索する。文字を入力して絞り込み、Enter でコマンドラインに戻せる。
- **Ctrl-T** でカレントディレクトリ以下のファイルを検索し、選んだパスを入力中のコマンドに挿入する。例えば `git add ` に続けて押すと、空白を含むファイル名も選べる。候補は ripgrep が生成し、リポジトリの `.gitignore` を反映する。
- **`gd` / `git diff`** で変更行の中の差分も色分けして読む。Git のページャーが未設定なら delta を使う。`git --no-pager diff` で通常の出力に戻せる。

## 設定を変える

| ファイル | 管理するもの |
| --- | --- |
| `config/tools.toml` | Node.js・pnpm・uv・Portless のバージョン。グローバルの `~/.config/mise/conf.d/10-dotfiles.toml` にリンクする。プロジェクト側の指定が優先される |
| `mise.toml` | Homebrew の CLI、zsh の mise 有効化、dotagents の取得とセットアップ順 |
| `config/interactive.zsh`、`config/homebrew.zsh` | Git・npm・Cursor のエイリアス、ディレクトリ移動の `z`、Go・curl・psql・VS Code のパス。zsh の既存ファイルに管理ブロックを追加する |
| `scripts/configure-git.sh` | Git のユーザー名・メールと差分ページャーの初期値 |
| `scripts/install-apps.sh` | VS Code、Cursor、Warp、OrbStack、DBeaver、Chrome、Raycast、ChatGPT、Claude。すでにあるアプリはそのまま使う |

Git のグローバル ignore には Claude のローカル設定を1行追加する。SSH 鍵、ログイントークン、業務用のシェル関数やプロファイルは端末側で管理する。端末固有の mise 設定は `~/.config/mise/config.local.toml` に置ける。

[dotagents](https://github.com/bwkw/dotagents) は `~/private/dotagents` に取得し、同リポジトリのインストーラでスキルと hooks を導入する。編集中の変更があるチェックアウトはスキップする。Codex の hooks は初回に `/hooks` で信頼する。

## 再実行と確認

リポジトリのディレクトリで実行する。途中で止まった場合も原因を直して同じコマンドを再実行できる。

```sh
./setup.sh --dry-run       # Homebrew と mise の導入後に、適用予定を確認する
./setup.sh                 # 足りないものを導入して設定を反映する
mise bootstrap status      # mise の設定と現在の状態を照合する
```

プレビューでも、このリポジトリの設定を mise に信頼登録する。初回はまだ存在しない `10-dotfiles.toml` への警告が出ることがある。導入予定のバージョンは `config/tools.toml` から読み込まれ、各ツールの `would install` 行に表示される。

別の Mac で変更した設定を取り込む場合は、Git で取得した checkout 内で `git pull --ff-only && ./setup.sh` を実行する。ZIP から始めた場合は、更新版を同じ場所に展開して再実行する。

`mise run doctor` は新しいログインシェルで各 CLI の起動、Worktrunk の zsh 連携、OrbStack の隔離機能を確かめる。スキルの配置や hooks の接続状態は dotagents の `status` と `doctor` で調べる。

設定を変えたら `./tests/smoke.sh` を実行する。一時ホームで初回のプレビュー、既存設定の引き継ぎ、再実行、worktree の切り替えを確認できる。PR の macOS CI では `./tests/smoke.sh --with-tools` を使い、指定版のツールを新しい zsh で起動する。

[MIT ライセンス](LICENSE)で公開しています。[変更の提案](CONTRIBUTING.md)と[脆弱性の報告先](SECURITY.md)はこちらです。
