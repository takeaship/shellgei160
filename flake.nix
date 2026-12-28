{
  description = "AIエージェントと学ぶ現代のシェル作業 — 教材用の開発環境";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { nixpkgs, ... }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin" ];
      forAll = f: nixpkgs.lib.genAttrs systems (s: f nixpkgs.legacyPackages.${s});
    in {
      devShells = forAll (pkgs: {
        default = pkgs.mkShell {
          packages = with pkgs; [
            bashInteractive coreutils gnused gnugrep gawk findutils diffutils git
            ripgrep fd bat eza jq yq-go miller sd fzf hyperfine shellcheck delta duckdb
            file
            (if stdenv.hostPlatform.isLinux then glibc.bin else libiconv) # iconv
          ];
        };
      });
    };
}
