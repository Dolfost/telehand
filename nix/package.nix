{ lib, writers, python3Packages }:

# One file of Python, so a writer is all the build there is: it checks the
# script with flake8 and wraps it with its libraries.
(writers.writePython3Bin "telehand" {
	# cryptg: the AES of file transfers in C; Telethon's own is Python, and
	# slow on a small machine.
	libraries = with python3Packages; [ telethon cryptg ];
	# The module's docstring comes before the imports, and its lines are
	# written to be read, not to fit 79 columns; operators start a line.
	flakeIgnore = [ "E501" "W503" ];
} (builtins.readFile ../telehand.py)).overrideAttrs {
	meta = {
		description = "Telegram from the command line, and a chat command that asks Claude";
		homepage = "https://github.com/Dolfost/telehand";
		license = lib.licenses.asl20;
		mainProgram = "telehand";
		platforms = lib.platforms.unix;
	};
}
