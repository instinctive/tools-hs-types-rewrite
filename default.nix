let
  pkgs = import <nixpkgs> {};

  # myLibSrc = pkgs.fetchFromGitHub {
  #   owner = "your-github-username";
  #   repo = "your-repo-name";
  #   rev = "some-commit-sha-or-tag";
  #   sha256 = "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";
  # };

  hsPkgs = pkgs.haskellPackages.override {
    overrides = self: super: {
      finite-table = self.callCabal2nix "finite-table" /home/charles/g/table {};
    };
  };
in
  hsPkgs.developPackage {
    root = ./.;
    source-overrides = {};
    modifier = drv:
      pkgs.haskell.lib.addBuildTools drv (with hsPkgs; [
        cabal-install
        ghcid
        hlint
      ]);
  }

# let
#   pkgs = import <nixpkgs> {};
# in
#   pkgs.haskellPackages.developPackage {
#     root = ./.;
#     modifier = drv:
#       pkgs.haskell.lib.addBuildTools drv (with pkgs.haskellPackages; [
#         cabal-install
#         ghcid
#         hlint
#       ]);
#   }
