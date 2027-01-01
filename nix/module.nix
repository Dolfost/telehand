# NixOS module for telehand: the command for everyone, and `telehand listen`,
# the chat command that asks Claude, as a service of one user. Import
# `telehand.nixosModules.default` and set `services.telehand.enable = true;`
# and `services.telehand.user`.
#
# The service does not start until that user has signed in, once, by hand:
# `telehand login` (it asks for the phone number and the codes Telegram
# sends), then `systemctl start telehand`. It runs `claude -p` as that user,
# so Claude Code has to be signed in for them too (`claude`, once), and on
# the service's PATH: see `claude.package`.
self:
{ config, lib, pkgs, ... }:

let
	cfg = config.services.telehand;
	home = config.users.users.${cfg.user}.home;
	inherit (lib) mkEnableOption mkIf mkOption types;
in
{
	options.services.telehand = {
		enable = mkEnableOption "telehand, and its chat command that asks Claude";

		package = mkOption {
			type = types.package;
			default = self.packages.${pkgs.stdenv.hostPlatform.system}.default;
			defaultText = lib.literalExpression "telehand.packages.\${pkgs.stdenv.hostPlatform.system}.default";
			description = "The telehand package. It is also added to the system packages.";
		};

		user = mkOption {
			type = types.str;
			example = "alice";
			description = ''
				The user the service runs as: whose Telegram sessions
				(~/.config/telehand) and whose Claude Code login it uses.
			'';
		};

		listen = mkOption {
			type = types.bool;
			default = true;
			description = "Run `telehand listen`. Off, there is only the command.";
		};

		public = mkOption {
			type = types.str;
			default = ".c";
			description = "The word that starts a question answered in the chat, for everyone there.";
		};

		private = mkOption {
			type = types.str;
			default = ".cc";
			description = "The word that starts a question answered in Saved Messages; the message itself is deleted.";
		};

		answer = mkOption {
			type = types.enum [ "reply" "edit" ];
			default = "reply";
			description = ''
				How a public answer is posted: `reply`, a message of its own in
				reply to the question, or `edit`, into the question's message,
				under it.
			'';
		};

		claude = {
			package = mkOption {
				type = types.nullOr types.package;
				default = null;
				example = lib.literalExpression "pkgs.claude-code";
				description = ''
					Claude Code, put on the service's PATH. Left null, `claude`
					is looked for in the system's packages.
				'';
			};
			model = mkOption {
				type = types.nullOr types.str;
				default = null;
				example = "haiku";
				description = "The model that answers (`claude --model`); null is Claude Code's own default.";
			};
			web = mkOption {
				type = types.bool;
				default = true;
				description = ''
					Let Claude search the web and fetch pages for an answer. It
					has no other tools either way.
				'';
			};
			timeout = mkOption {
				type = types.ints.positive;
				default = 180;
				description = "Seconds an answer may take.";
			};
		};
	};

	config = mkIf cfg.enable {
		environment.systemPackages = [ cfg.package ];

		systemd.services.telehand = mkIf cfg.listen {
			description = "telehand: ask Claude from a Telegram chat";
			wantedBy = [ "multi-user.target" ];
			after = [ "network-online.target" ];
			wants = [ "network-online.target" ];
			unitConfig.ConditionPathExists = "${home}/.config/telehand/listen.session";
			path = lib.optional (cfg.claude.package != null) cfg.claude.package ++ [ "/run/current-system/sw" ];
			environment = {
				TELEHAND_PUBLIC = cfg.public;
				TELEHAND_PRIVATE = cfg.private;
				TELEHAND_ANSWER = cfg.answer;
				TELEHAND_TIMEOUT = toString cfg.claude.timeout;
				TELEHAND_WEB = if cfg.claude.web then "1" else "0";
			} // lib.optionalAttrs (cfg.claude.model != null) { TELEHAND_MODEL = cfg.claude.model; };
			serviceConfig = {
				User = cfg.user;
				ExecStart = "${lib.getExe cfg.package} listen";
				Restart = "always";
				RestartSec = 30;
			};
		};
	};
}
