{
	description = "telehand - Telegram from the command line, and a chat command that asks Claude";

	inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

	outputs = { self, nixpkgs }:
	let
		inherit (nixpkgs) lib;
		systems = [ "x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin" ];
		forAllSystems = f: lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
	in {
		# `nix build`, `nix run`, `nix profile install`.
		packages = forAllSystems (pkgs: rec {
			telehand = pkgs.callPackage ./nix/package.nix { };
			default = telehand;
		});

		apps = forAllSystems (pkgs: rec {
			telehand = {
				type = "app";
				program = lib.getExe self.packages.${pkgs.stdenv.hostPlatform.system}.telehand;
				meta.description = "Telegram from the command line";
			};
			default = telehand;
		});

		# For a NixOS or home-manager config: `nixpkgs.overlays = [ telehand.overlays.default ]`
		# and then `pkgs.telehand`.
		overlays.default = final: _prev: {
			telehand = final.callPackage ./nix/package.nix { };
		};

		# `services.telehand`: the command, and the chat command as a service.
		nixosModules.default = import ./nix/module.nix self;

		checks = forAllSystems (pkgs: {
			telehand = self.packages.${pkgs.stdenv.hostPlatform.system}.telehand;
		});

		formatter = forAllSystems (pkgs: pkgs.nixfmt);
	};
}
