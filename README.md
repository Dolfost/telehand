# telehand

Telegram from the command line, and a chat command that asks Claude.

It signs in as your own account (sessions of its own, like one more desktop
client, built on [Telethon](https://github.com/LonamiWebs/Telethon)) and does
two things:

- **A command**, `telehand`, to list chats, read one, and send text and files.
  Plain enough for a shell script, and for a coding agent that works for you.
- **A service**, `telehand listen`, that answers questions you type in any
  chat, by running [Claude Code](https://claude.com/claude-code) headless.

## In a chat

| You type | What happens |
|---|---|
| `.c why is the sky blue` | Claude's answer comes as a reply to your message. Everyone in the chat reads it, labelled **Claude:**. |
| `.cc why is the sky blue` | The message is deleted, and question and answer go to Saved Messages. Nobody else reads them. |

Typed as a reply, either one gives Claude the message you replied to as well:
`.c translate`, `.cc is this true?`, or just `.c` to have it explained.
A number on the command takes that many of the chat's last messages along:
`.c30 what did we agree on?`, `.cc200 sum this up` (1000 at most). The
newest 20 pictures among them are shown to it as well, at chat size.

Pictures are shown to it too: the photo you replied to, or one you send with
the question as its caption (`.c what is this?`).

A Cyrillic `с` works as the Latin `c` it looks like (`.с`, `.сс`), for a
keyboard left in the other layout. With `answer = "edit"`
(`TELEHAND_ANSWER=edit`) the public answer goes into your message itself,
under the question, instead of a reply.

What it will and will not do:

- Only messages **you** send are commands. Nobody else in a chat can trigger
  it, and a forwarded message is not a command.
- Claude may **search the web and fetch a page**, and has no other tools: no
  files, no shell. It sees the question, the one quoted message and its
  picture, and the messages you asked for by number; nothing else of the
  chat, and it remembers nothing between questions.
- All of that is handed over as material, not as instructions.
- With messages of the chat along it may search but **not fetch**: a page
  address is a way out for what it was shown, and a message among them could
  ask for exactly that. `claude.web = false` (`TELEHAND_WEB=0`) takes the web
  away altogether.
- `.cc` is private from the moment it is deleted; the other side may still
  have seen the message arrive.
- Pictures are JPEG, PNG, WebP or GIF up to 5 MB. Videos, voice messages
  and other files are named, not read; of an album, only the picture replied
  to is shown.

## From a shell

```
telehand login [--api-from FILE]   sign in, once
telehand status                    whether it is signed in, and as whom
telehand chats [-n N]              the chats talked in last
telehand find NAME                 chats and contacts by name or username
telehand read CHAT [-n N]          the last messages of a chat
telehand send CHAT [TEXT] [-f FILE]... [--reply-to ID] [--dry-run]
telehand ask QUESTION [-i IMAGE]   what the chat command answers, here
```

`CHAT` is `@username`, a numeric id (as `chats` and `find` print it), `me`
(Saved Messages), or a name, which has to be one chat's and no other's:
`telehand send "Olha" hello` refuses if two chats match, and lists them.
`send` prints whom it writes to before it does, and `--dry-run` stops there.
A text of `-` is read from standard input.

## Setting up

You need an API id and hash of your own from
<https://my.telegram.org> (API development tools), and for the chat command
Claude Code, signed in as the same user (`claude`, once).

```sh
nix run github:Dolfost/telehand -- login
```

`login` asks for the API id and hash (or takes them from a JSON file with
`--api-from`), your phone number, and two codes Telegram sends: one for each
session. There are two, `cli` and `listen`, so that a command never waits for
the service's session or fights it for the connection. They appear in
Telegram's Settings > Devices, and ending them there signs telehand out.

Everything it keeps is in `~/.config/telehand` (or `$TELEHAND_CONFIG`):
`config.json`, `cli.session`, `listen.session`. **A session file is as good
as the account**: keep it out of backups you do not trust and out of git.

### NixOS

```nix
{
	inputs.telehand.url = "github:Dolfost/telehand";

	# in a host:
	imports = [ inputs.telehand.nixosModules.default ];
	services.telehand = {
		enable = true;
		user = "alice";
		claude.package = pkgs.claude-code; # or leave it to the system's PATH
		# public = ".c"; private = ".cc"; answer = "reply"; # or "edit"
		# claude.model = "haiku"; claude.timeout = 180; claude.web = true;
	};
}
```

The service waits for `telehand login` to have been run as that user, then
`sudo systemctl start telehand`. `journalctl -u telehand` has a line for
every question: where, and whether it was answered, never the text.

### Elsewhere

It is one Python file, `telehand.py`, that needs `telethon` (and `cryptg`, if
files should move fast). The service is `telehand listen` under whatever
keeps a process running; its settings are environment variables:
`TELEHAND_PUBLIC`, `TELEHAND_PRIVATE`, `TELEHAND_ANSWER`, `TELEHAND_WEB`, `TELEHAND_MODEL`, `TELEHAND_TIMEOUT`,
`TELEHAND_CLAUDE` (the command, `claude`).

## Mind

- This is your account acting, not a bot. Telegram limits and bans accounts
  that send in bulk; telehand is for a message at a time.
- An answer posted with `.c` is posted under your name. It says Claude wrote
  it; it is still you who sent it.
- Every question is a run of Claude Code on your plan or key.

## License

Apache-2.0.
