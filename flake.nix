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
        ghc = hsPkgs.ghcWithPackages (p: [ p.unix ]);

        # Build plugin .so with raw ghc (Cabal foreign-library doesn't export FFI stubs)
        plugin = pkgs.stdenv.mkDerivation {
          name = "example-plugin";
          src = self;
          buildInputs = [ ghc ];
          buildPhase = ''
            ghc -dynamic -shared -fPIC \
              -ishared/src -iplugin/src \
              plugin/src/Plugin.hs \
              -o libplugin.so
          '';
          installPhase = ''
            mkdir -p $out/lib
            cp libplugin.so $out/lib/
          '';
        };

        # Build host with raw ghc
        host = pkgs.stdenv.mkDerivation {
          name = "plugin-host";
          src = self;
          buildInputs = [ ghc ];
          buildPhase = ''
            ghc -dynamic -rdynamic \
              -ishared/src -ihost/src \
              -package unix \
              host/src/Host.hs \
              -o plugin-host
          '';
          installPhase = ''
            mkdir -p $out/bin
            cp plugin-host $out/bin/
          '';
        };
      in {
        packages = {
          inherit plugin host;
          default = host;
        };

        devShells.default = pkgs.mkShell {
          buildInputs = [ ghc pkgs.binutils ];
        };
      });
}
