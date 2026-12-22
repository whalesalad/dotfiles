# update-brief

Run `update-brief` in a new Linux zsh session or `bin/update-brief` from the repo.
The summary puts security, firmware urgency and breaking changes first.
Use `--details` for individual packages, versions, notes and research links.
Use `--local` to skip AI and web research.

## How it works

Python 3.9+ scans cached DNF5 upgrades, simulated APT dist-upgrades, user and
system Flatpaks, and fwupd releases. It never applies updates or requests a
metadata refresh. Managers may maintain caches and logs. Stale metadata can
miss updates. DNF prefers the system cache, and its candidate list can differ
from a resolved transaction. APT reports proposed removals as warnings.

Source packages, shared DNF advisories and related Flatpak runtime extensions are grouped locally. Up to three
workers run concurrently, each researching up to eight groups. Workers use
local evidence first and search for release notes when needed. The CLI compiles
one report locally. Check cited sources before relying on AI migration advice.

- With `OPENROUTER_API_KEY` exported, the tool uses
  [GPT-4.1 Mini](https://openrouter.ai/openai/gpt-4.1-mini) and
  [Parallel fast search](https://openrouter.ai/docs/guides/features/server-tools/web-search).
  Each batch allows as many searches as groups. Model tokens and searches cost
  money. Keep the key in a private environment outside this repository.
- Otherwise it uses a signed-in Codex CLI with the account default model, low
  reasoning effort, live search and ephemeral read-only sessions. Search count
  is a prompt guideline on Codex. Account usage limits apply.
- Without either, it shows local metadata. A failed batch retains local
  advisories. Warnings, failed research and scan errors produce exit status 1.

Research sends group names, representative packages or device names, versions,
flags and advisory excerpts to the selected service. Web queries may reach
additional providers. These details can identify private software or hardware.
Reports and credentials are never written to the checkout by this tool.

Run offline tests with `python3 tests/update_brief_test.py`.
