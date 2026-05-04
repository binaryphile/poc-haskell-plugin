{
  description = "PoC: Dynamic Haskell plugin loading via dlopen";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = import nixpkgs { inherit system; };
        hsPkgs = pkgs.haskellPackages;
        hlib = pkgs.haskell.lib.compose;

        # Shared API package — the ABI contract
        pluginApi = hsPkgs.callCabal2nix "plugin-api" ./shared {};

        # Plugin — callCabal2nix doesn't parse foreign-library deps,
        # so we override to add plugin-api manually
        pluginBase = hsPkgs.callCabal2nix "example-plugin" ./plugin {};
        plugin = hlib.addBuildDepend pluginApi pluginBase;

        # Host — depends on shared API
        host = hsPkgs.callCabal2nix "plugin-host" ./host {
          plugin-api = pluginApi;
        };
      in {
        packages = {
          inherit pluginApi plugin host;
          default = host;
        };

        devShells.default = pkgs.mkShell {
          buildInputs = with pkgs; [
            hsPkgs.ghc
            cabal-install
            binutils
          ];
        };
      });
}
