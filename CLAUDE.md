@README.md

# Notes for agents

## Scope

- **Provide, don't install**: this repo holds the templates and checks them. No install scripts, symlinking, or
  provisioning logic. That belongs to whatever provisions the machine.
- **User level only**: nothing project-specific, no auto memory, no credentials or account data, and nothing tied to
  one machine or terminal (e.g. the Warp plugin). If a setting only makes sense on some machines, leave it out.
- **Neutral wording**: anyone may use these templates. Don't write in the first person or refer to one person's setup,
  employer, or field. Give the reason for a preference, and list it under "Making it yours" in the README.
- **Layout**: `global/` mirrors `~/.claude/` one-to-one. The only exception is `global/CLAUDE.user.md`, which deploys as
  `~/.claude/CLAUDE.md`. Never create a file named `CLAUDE.md`, or a `.claude/` directory, under `global/`, because
  Claude Code would load it as instructions for this repo. If you add another renamed file, update `installed_name` and
  `repo_name` in `check.sh`.

## Keeping the templates consistent

- Run `./check.sh` after every change, and `./check.sh --installed` to see how the live install has drifted.
- Every new file in `global/` must be reachable from `CLAUDE.user.md` (an `@import`) or from `settings.json` (a
  `~/.claude/...` path), or `check.sh` flags it as an orphan. A new external command used by a hook belongs in the
  README's requirements.
- Settings keys change between Claude Code releases. Before adding or changing a key, check its entry in the
  [settings reference](https://code.claude.com/docs/en/settings-reference) (scope, default, which models it applies
  to), and record any non-obvious choice under "Settings notes" in the README.
- `global/RTK.md` is vendored verbatim from `rtk init -g` (`~/.claude/RTK.md`). Refresh it by copying, not editing.
- `check.sh` is a dev tool, not deployed. Keep it read-only (scratch work goes in a temp dir), bash 3.2 compatible, and
  dependent on nothing but `bash` and `jq`.

## Status line (`global/statusline.sh`)

### Hard constraints

- **Single file**: the status line lives entirely in `statusline.sh`. Don't add helper scripts, config files, or
  dependencies beyond `bash` and `jq` (plus POSIX `awk`, `date`, `cksum`, `tr`).
- **Portability**: it must run on bash 3.2 (stock macOS), so no `mapfile`, `${var,,}`, associative arrays, or
  `printf '%(...)T'`. It must also work with mawk, gawk, BSD awk, and busybox awk, so no gawk-only functions like
  `strftime`. And it must work under Git Bash on Windows, where `jq.exe` emits `\r\n`, so always go through `jqr`.
- **Dates**: only through `fmt_epoch`, because GNU and busybox take `date -d @N` while BSD/macOS takes `date -r N`.
- **Speed**: the script runs on every status refresh, every 5s per terminal with `refreshInterval`, and process spawns
  are slow on Windows. Keep it to one `jq` call over the payload and one over the config file, and don't add more
  subprocesses lightly.
- **Output**: print with `printf '%s\n'`, not `echo -e`, because org and model names are untrusted text. Always exit 0.
  Line 2 is omitted when there's nothing to show.

### Data sources

- **stdin payload**: the [status line JSON](https://code.claude.com/docs/en/statusline). `rate_limits` (and each window
  inside it) can be absent: it's subscriber-only, it appears after the first API response, and a window is dropped once
  its `resets_at` passes. `context_window.used_percentage` can be `null`. Percentages can be floats, and `resets_at` is
  in epoch seconds.
- **Environment**: the host IP comes from `$SSH_CONNECTION` (`<client ip> <client port> <server ip> <server port>`),
  read with parameter expansion only. mosh sessions have it too: `mosh-server` passes it through from the SSH
  login that starts it (checked with mosh 1.4.0). Detecting a VM any other way would need extra subprocesses or
  platform-specific files, so a VM reached without SSH shows no IP.
- **Global config**: the login identity comes from `.oauthAccount` in the global config, resolved the way Claude Code
  does it (see the comment in the script). `claude-swap` resolves it the same way. Its `cswap run` sessions live under
  `.../claude-swap/sessions/<n>-<email>/` on Linux and `~/.claude-swap-backup/sessions/...` on macOS/Windows, which is
  why the `*claude-swap*` match works.

### Forecast state

The forecast keeps one history file per seat, at `${TMPDIR:-/tmp}/claude_statusline_5h_<accountUuid>_<orgUuid>`, shared
by every terminal on that seat. Each line is `<epoch> <resets_at> <pct>`. The rules:

- A point is appended only when the percentage rises within the current window. Usage is monotonic within a window, so
  this filters out stale payloads from idle terminals.
- Points from another window (a different `resets_at`) are dropped.
- The file is pruned to the last 10 minutes, plus the newest older point, which serves as the 10-minutes-ago baseline.

Writes go through a per-PID temp file and `mv`. Losing a point to a race is harmless.

### Testing

`check.sh` runs a basic smoke test. Beyond that, pipe in sample payloads with `HOME` and `TMPDIR` pointed at a scratch
directory, so the real login and history files stay untouched. Seed the history file directly to exercise the
forecast. For bash 3.2 and busybox, run it in `docker run --rm -i bash:3.2` after `apk add jq`. macOS `date -r` and
Windows Git Bash haven't been tested on real machines.
