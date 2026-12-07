# dsh-skills

Personal [DSH](https://github.com/deepseek-ai/deepseek-harness) skills and the small tools they
need, kept in one repo so every machine runs the same version.

| Path | What it is |
|---|---|
| `skills/pdf-paper-review/SKILL.md` | Skill: read and peer-review a PDF paper (extract → verify equations against page renders → house review format) |
| `bin/pdf2txt.py` | The extractor the skill calls (PyMuPDF, no other dependencies) |
| `install.ps1` / `install.sh` | Per-machine bootstrap: link the skills, install the tool, check the dependency |

## The whole model in four lines

1. DSH scans `~/.dsh/skills/<name>/SKILL.md` for personal skills, **watches** that directory, and
   **re-reads the body on every load**.
2. So "install on a machine" is only: make `~/.dsh/skills/...` be this repo's `skills/...`.
   The installer does that with a junction (Windows) or symlink (macOS/Linux).
3. Because it is a link, `git pull` *is* the update. No reinstall, no restart, no version pinning.
4. That is all. There is no global registry, no sync daemon, and nothing to put in `AGENTS.md`.

## Install on a new machine

Windows (PowerShell):

```powershell
$r = "$env:USERPROFILE\dsh-skills"
if (-not (Test-Path $r)) { git clone git@github.com:AFLuo/dsh-skills.git $r }
& "$r\install.ps1"
```

macOS / Linux:

```sh
r="$HOME/dsh-skills"
[ -d "$r/.git" ] || git clone git@github.com:AFLuo/dsh-skills.git "$r"
"$r/install.sh"
```

The installer is idempotent and non-destructive: an existing real directory is moved aside
(`*.bak-<timestamp>`), never deleted.

If PowerShell refuses to run the script (`...因为在此系统上禁止运行脚本`), call it per-invocation
without touching the machine policy:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "$env:USERPROFILE\dsh-skills\install.ps1"
```

## Update

```powershell
git -C "$env:USERPROFILE\dsh-skills" pull
```

The running session picks the new skill body up on its next load. (`install.ps1` also pulls, so
re-running it is equivalent.)

## Edit

Edit the file in this repo — `~/.dsh/skills/...` is the same file through the link. Commit, push,
then `pull` on the other machines.

## Why not a plugin, and why not an `AGENTS.md` rule

- `~/.dsh/AGENTS.md` is itself per-machine and agent-mediated. A rule that says "install this"
  means every client must notice, ask for network, write outside its sandbox, and choose to act —
  and when it fails, it fails silently. This repo *is* the AGENTS.md of the toolchain.
- A plugin bundle would be the right answer for distributing to other people. For one person's
  machines it costs a DSH version dependency (bundles must match the running release) to replace a
  six-line installer.

## Requirements

- `python` (or `python3`) with PyMuPDF — `pip install pymupdf`. The installer checks and offers to
  install it.
- PowerShell 5.1+ or any POSIX shell.
