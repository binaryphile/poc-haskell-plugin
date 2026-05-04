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

        # Shared API package — the ABI contract
        # Built ONCE. Both plugin and host depend on this exact derivation.
        pluginApi = hsPkgs.callCabal2nix "plugin-api" ./shared {};

        # Plugin — depends on shared API, produces .so via foreign-library
        plugin = hsPkgs.callCabal2nix "example-plugin" ./plugin {
          plugin-api = pluginApi;
        };

        # Host — depends on shared API, loads plugins via dlopen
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
            binutils  # nm
          ];
        };
      });
}
