# dsh-skills

Personal [DSH](https://github.com/deepseek-ai/deepseek-harness) skills and the small tools they
need, kept in one repo so every machine runs the same version.

| Path | What it is |
|---|---|
| `skills/pdf-paper-review/SKILL.md` | Skill: read and peer-review a PDF paper (extract → verify equations against page renders → house review format) |
| `bin/pdf2txt.py` | The extractor the skill calls (PyMuPDF, no other dependencies) |
| `bootstrap.ps1` / `bootstrap.sh` | One-shot: fetch this repo on a new machine, then install |
| `install.ps1` / `install.sh` | Per-machine: link the skills, install the tool, check the dependency |

## For an agent asked to install this

You are on a DSH machine and the user pasted this URL. Do exactly this, then report the result:

```powershell
irm https://raw.githubusercontent.com/AFLuo/dsh-skills/main/bootstrap.ps1 | iex
```

```sh
curl -fsSL https://raw.githubusercontent.com/AFLuo/dsh-skills/main/bootstrap.sh | bash
```

Rules: do not write your own PDF extractor; do not add anything to `AGENTS.md`; do not install a
plugin. If the script cannot write `~/.dsh`, say which path was denied and stop — do not improvise.

## The whole model in four lines

1. DSH scans `~/.dsh/skills/<name>/SKILL.md` for personal skills, **watches** that directory, and
   **re-reads the body on every load**.
2. So "install on a machine" is only: make `~/.dsh/skills/...` be this repo's `skills/...`.
   The installer does that with a junction (Windows) or symlink (macOS/Linux).
3. Because it is a link, `git pull` *is* the update. No reinstall, no restart, no version pinning.
4. That is all. There is no global registry, no sync daemon, and nothing to put in `AGENTS.md`.

## Install on a new machine

One command; it clones over **HTTPS** (public repo, so no GitHub credentials are needed), falls back
to a zip/tarball when `git` is missing, and then links everything:

```powershell
irm https://raw.githubusercontent.com/AFLuo/dsh-skills/main/bootstrap.ps1 | iex
```

```sh
curl -fsSL https://raw.githubusercontent.com/AFLuo/dsh-skills/main/bootstrap.sh | bash
```

Or by hand, if you prefer to read before running:

```powershell
git clone --depth 1 https://github.com/AFLuo/dsh-skills.git "$env:USERPROFILE\dsh-skills"
powershell -NoProfile -ExecutionPolicy Bypass -File "$env:USERPROFILE\dsh-skills\install.ps1"
```

```sh
git clone --depth 1 https://github.com/AFLuo/dsh-skills.git "$HOME/dsh-skills"
"$HOME/dsh-skills/install.sh"
```

The installer is idempotent and non-destructive: an existing real directory is moved aside
(`*.bak-<timestamp>`), never deleted.

If PowerShell refuses to run the script (`...因为在此系统上禁止运行脚本`), the `-ExecutionPolicy
Bypass` in the command above is what gets around it for that one invocation; it does not change the
machine's policy.

## Update

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "$env:USERPROFILE\dsh-skills\bootstrap.ps1"
```

`bootstrap` reuses the existing checkout and the installer pulls first, so this is both "update the
repo" and "re-sync the machine". A plain `git pull` is enough when only `SKILL.md` changed (the
harness re-reads the body on every load); re-run the installer when `bin/pdf2txt.py` changed, since
the tool is copied into `~/.dsh/bin`.

## Edit

Edit the file in this repo — `~/.dsh/skills/...` is the same file through the link. Commit, push
over SSH, then update the other machines.

## Why not a plugin, and why not an `AGENTS.md` rule

- `~/.dsh/AGENTS.md` is itself per-machine and agent-mediated. A rule that says "install this" means
  every client must notice, ask for network, write outside its sandbox, and choose to act — and when
  it fails, it fails silently. This repo *is* the AGENTS.md of the toolchain.
- A plugin bundle would be the right answer for distributing to other people. For one person's
  machines it costs a DSH version dependency (bundles must match the running release) to replace a
  six-line installer.

## Requirements

- `python` (or `python3`) with PyMuPDF — `pip install pymupdf`. The installer checks and offers to
  install it.
- Windows: PowerShell 5.1+. macOS/Linux: any POSIX shell.
- `git` is optional: the bootstrap falls back to an archive download (but then updates are manual).
