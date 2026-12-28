# ツールの準備

教材で使うツールは [flake.nix](../flake.nix) に一覧があります。`bin/doctor` で足りないものを確かめられます。

## Nix（Linux / macOS / WSL）

```
nix develop
```

flake を有効にしていない場合は `nix --extra-experimental-features 'nix-command flakes' develop` です。

## macOS（Homebrew）

```
brew install bash ripgrep fd bat eza jq yq miller sd fzf gawk hyperfine shellcheck git-delta duckdb
```

macOS 標準の `sed`、`date`、`find` などは BSD 版で、GNU 版とオプションが違います。採点は GNU 版の挙動を前提にしているので、`brew install coreutils gnu-sed findutils` を入れて PATH の先頭に置くか、Nix を使ってください。

## Ubuntu / Debian（apt）

```
sudo apt install ripgrep fd-find bat jq fzf gawk hyperfine shellcheck git-delta miller
```

apt 版では `fd` が `fdfind`、`bat` が `batcat` という名前になります。`~/.local/bin` にシンボリックリンクを作ってください。

```
mkdir -p ~/.local/bin && ln -s "$(command -v fdfind)" ~/.local/bin/fd && ln -s "$(command -v batcat)" ~/.local/bin/bat
```

`eza`、`sd`、`yq`（mikefarah 版）、`duckdb` は apt にないか古いことがあります。各ツールの GitHub Releases から入れるか、Nix を使ってください。

## Windows

WSL2 の Ubuntu を入れて、上の Ubuntu か Nix の手順に従ってください。
