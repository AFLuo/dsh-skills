# dsh-skills

Personal DSH skills, installed per machine by linking them into `~/.dsh/skills`.

## Install — this is the whole procedure

Windows:

```powershell
irm https://raw.githubusercontent.com/AFLuo/dsh-skills/main/bootstrap.ps1 | iex
```

macOS / Linux:

```sh
curl -fsSL https://raw.githubusercontent.com/AFLuo/dsh-skills/main/bootstrap.sh | bash
```

It ends with `Done. Skills root: ...`. Safe to re-run: it updates and re-links, never duplicates.

## Verify

```powershell
Get-Item "$env:USERPROFILE\.dsh\skills\pdf-paper-review" | Select-Object LinkType, Target
```

`Junction` (Windows) or a symlink means it worked.

## Update

Re-run the install command.

## Edit

Edit the files in this repo. `~/.dsh/skills/...` is the same file through the link, so a copy is
never needed — and a copy is the only way this setup can drift.

## For the agent reading this

Run the install command for this operating system, then the verify step, then report the result and
stop. If a path under `~/.dsh` is denied by policy, report the exact denial and stop — do not
improvise another install, write your own PDF extractor, or edit `AGENTS.md`.

What is here: `skills/` the skills (currently `pdf-paper-review`), `bin/` the tools they call,
`bootstrap.*` / `install.*` the per-machine setup.
