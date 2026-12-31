# dotclaude

Starting templates for a user-level [Claude Code](https://code.claude.com/docs) setup, for when you provision a new
machine or VM and want the same Claude experience everywhere. It covers the global instructions, the settings, the
status line, and the files those depend on. It leaves out project-specific overrides, auto memory, and credentials.

This repo only provides the files and checks that they're consistent with each other. It doesn't install them: copy,
symlink, or template them in with whatever provisioning you already use.

## What's in it

Everything under `global/` maps onto the user config directory, `~/.claude/` (or `$CLAUDE_CONFIG_DIR` if set):

| Repo file                | Deploy to                 | What it is                                                         |
|--------------------------|---------------------------|--------------------------------------------------------------------|
| `global/CLAUDE.user.md`  | `~/.claude/CLAUDE.md`     | Global instructions: lookup discipline, compaction, output format  |
| `global/RTK.md`          | `~/.claude/RTK.md`        | RTK usage notes, imported by `CLAUDE.md` via `@RTK.md`             |
| `global/settings.json`   | `~/.claude/settings.json` | User settings: model, effort, privacy, RTK hook, status line       |
| `global/statusline.sh`   | `~/.claude/statusline.sh` | Status line script, referenced by `settings.json`                  |
| `check.sh`               | (not deployed)            | Consistency checks for the files above                             |

The CLAUDE.md template is the only file that's renamed. Claude Code loads any `CLAUDE.md` in a subdirectory as
project instructions as soon as it touches a file there, so a `global/CLAUDE.md` would hijack sessions working on this
repo.

## Requirements on the target machine

- **Claude Code**: the settings assume a current version (Opus 5.5, `modelSettings`, `autoCompactWindow`, `tui`).
- **bash** 3.2 or newer, and **jq**: for the status line. On Windows that means *Git Bash*.
- **[rtk](https://github.com/rtk-ai/rtk)**: the `PreToolUse` hook runs `rtk hook claude` on every Bash call, and
  `RTK.md` documents it. Without `rtk` on `PATH`, that hook fails on every Bash call. `rtk init -g` generates both
  the hook and `RTK.md`, so after deploying these templates you only need the binary.

## Making it yours

These are working defaults with opinions, not a neutral baseline. Fork the repo, or edit your copy, and check these
first:

- **Terminal formatting** (`global/CLAUDE.user.md`, *Terminal Responses Only*): replaces headings, bold, and italics
  with inline code, for terminals that show them as flat text. Delete the section if yours renders Markdown well.
- **Model and effort** (`global/settings.json`: `model`, `advisorModel`, `modelSettings`, `autoCompactWindow`):
  Opus with high effort. Pick what fits your plan and budget.
- **Privacy** (`env`): turns off telemetry, and with it automatic updates. See [Settings notes](#settings-notes).
- **RTK** (`hooks`, `global/RTK.md`): if you don't use it, remove the hook, `RTK.md`, and its import at the top of
  `CLAUDE.user.md`.
- **Appearance** (`theme`, `tui`, `statusLine`): a matter of taste.

## Checking consistency

```sh
./check.sh              # check the templates against each other
./check.sh --installed  # also show drift from the installed copy in ~/.claude (or $CLAUDE_CONFIG_DIR)
```

It checks that:

- `settings.json` is valid JSON and the shell scripts parse.
- Every `@import` in the CLAUDE.md template resolves to a file shipped in `global/`.
- Every `~/.claude/...` path in `settings.json` (status line, hook scripts) is shipped in `global/`.
- Nothing in `global/` is orphaned (unreferenced).
- The commands that `settings.json` runs are on `PATH` (a warning, since the checking machine isn't the target).
- The status line runs on a sample payload and prints two lines.

`--installed` is read-only. Drift in `settings.json` is normal, because Claude Code writes to it itself (`/model`,
`/effort`, `/autocompact`, plugin installs). Use the diff to decide what to fold back into the template.

## Settings notes

A few choices in `settings.json` that aren't obvious:

- **`CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC`**: turns off telemetry and error reporting, but also *auto-updates*,
  feature-flag fetching, and with it *Remote Control*. Update Claude Code yourself (`claude update`) on machines
  provisioned from this. `DISABLE_TELEMETRY` is redundant while it's set, and stays there in case it's removed.
- **Effort**: set per model under `modelSettings`. A top-level `effortLevel` in user settings is ignored for Opus 5.5,
  Sonnet 5.5, Haiku 5.5, Fable 5.2, and newer models.
- **`autoCompactWindow`**: set once at the top level, so it also covers models released later. Claude Code caps it at
  each model's context window. Unset, current 1M-context models compact near 400K tokens.
- **`advisorModel`**: Opus is the lowest advisor Claude Code accepts for an Opus 5.5 main model.

## Status line

```
🏢 Acme Corp (cswap)  |  📁 dotclaude @ 10.0.0.42  |  🟡 Context: 63%  |  🧠 Opus 5.5 (high)
🕒 5h: 40% (resets @ 01:58PM)  |  📅 7d: 13% (resets @ Mon 12:58PM)  |  💸 Overage @ 01:11PM
```

A [status line](https://code.claude.com/docs/en/statusline) for people working across several accounts, orgs, or
teams. Line 1:

- **Billing target**: who your tokens get billed to. This is the claude.ai organization of the active login, or *AWS
  Bedrock* / *Google Vertex AI* / *Microsoft Foundry* / *API key …abcd* when one of those is in use. Each org gets a
  stable color, and the dim suffix shows the config profile: `default` (`~/.claude`), `cswap` (a
  [claude-swap](https://github.com/realiti4/claude-swap) `cswap run` session), or `custom` (any other
  `CLAUDE_CONFIG_DIR`).
- **Directory**: the directory the session was launched in (its last path component). When you're on a remote
  machine or VM over SSH or mosh, it's followed by `@ <ip>`, the address you reached the machine on (from
  `$SSH_CONNECTION`, which mosh passes through from the SSH login it starts with). Local sessions show no IP. VMs you reach some other way (a local hypervisor console, some IDE remotes) don't set it.
- **Context**: how full the context window is, colored green below 60%, yellow below 80%, red above that.
- **Model**: the model in use, with the session's effort level dimmed after it, when the model supports effort.

Line 2 appears only for claude.ai Pro/Max/Team/Enterprise logins, after the session's first response:

- **5h / 7d**: how much of the rolling usage limits you've used, and when each resets.
- **Forecast**: when you'll hit the 5h limit at your current burn rate, measured over the last 10 minutes across every
  terminal on the same seat. It says `💸 Overage @ <time>` if extra usage is enabled on your account and
  `⛔ Limit @ <time>` otherwise. It says `💸 Safe` if the window resets before you'd run out.

`settings.json` already wires it in with `refreshInterval: 5`, which keeps the reset times and forecast current while a
session is idle. On Windows, keep forward slashes in `command`. To use the script on its own, copy just the
`statusLine` block.

### Multiple accounts

No setup is needed. The script reads the login from the same place Claude Code does: `$CLAUDE_CONFIG_DIR/.claude.json`
when `CLAUDE_CONFIG_DIR` is set, otherwise `~/.claude.json`. Each terminal therefore shows its own account. Account
management tools like `claude-swap` are optional. Its `cswap run` sessions set `CLAUDE_CONFIG_DIR` (and share your
`settings.json`, so the status line follows along), and the script only uses that path to print the `cswap` label.

### Customizing

To pin org colors, uncomment the `case "$ORG_NAME"` block in the script. To test a change without Claude Code, pipe in a
sample payload:

```sh
echo '{"model":{"display_name":"Opus"},"context_window":{"used_percentage":42},
       "rate_limits":{"five_hour":{"used_percentage":30,"resets_at":'$(($(date +%s)+3600))'}}}' \
  | bash global/statusline.sh
```
