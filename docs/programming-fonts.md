# Programming font trials

## Current setup

On 2026-12-14, WezTerm and the Zed editor returned to **Cascadia Code PL**.
Zed’s integrated terminal kept its existing BlexMono Nerd Font setting.

## OpenMono trial configuration

The settings and instructions below describe the trial. The WezTerm variables,
fallback and extra style rules were removed when restoring Cascadia.

As of 2026-12-02, OpenMono **1.001** is installed locally. The normal-width
trial felt too wide; the preferred trial width was **SemiCondensed**.

| App | Trial font | Where to edit |
| --- | --- | --- |
| WezTerm | OpenMono SemiCondensed, with OpenMono Nerd fallback for icons | `wezterm/wezterm.lua`: `font_family` and `font_stretch` |
| Zed editor | OpenMono SemiCondensed | `buffer_font_family` in `zed/settings.json` and the live settings |
| Zed terminal | BlexMono Nerd Font (existing choice) | `terminal.font_family` |

On this machine, `~/.config/wezterm/wezterm.lua` links to the repository.
Zed's `~/.config/zed/settings.json` is a separate file, so update its font field
and the repository copy together. Do not replace the live file with the repository
copy: they have other differences, including font size.

Font size, spacing, colours, opacity, and keybindings were retained. Cascadia Code PL
remains installed. No system-wide default font was changed.

## Try another family or width

In `wezterm/wezterm.lua`, edit:

```lua
local font_family = "OpenMono"
local font_stretch = "SemiCondensed"
```

Widths are `Normal`, `SemiCondensed`, `Condensed`, `ExtraCondensed`, and
`UltraCondensed`. These select actual font faces. Keep `cell_width = 1.0`;
squeezing terminal cells can misalign ligatures. The configuration applies
the family and stretch to regular, bold, italic, bold italic, and dim text.
Explicit style rules avoid the wrong width and an observed ExtraBold selection.
See [WezTerm font rules](https://wezterm.org/config/lua/config/font_rules.html)
and [cell width guidance](https://wezterm.org/config/lua/config/cell_width.html).

For Zed, use the width in the family name, for example:

```json
"buffer_font_family": "OpenMono SemiCondensed"
```

Other installed choices:

| Family | Use |
| --- | --- |
| OpenMono | Main family, 90 static faces across weights, widths, and italics |
| OpenMono Nerd | Four normal-width faces with terminal icons |
| OpenMono Kinky | More curved and tailed letterforms, with the same width choices |

For Kinky in WezTerm, set `font_family = "OpenMono Kinky"`; retain your stretch.
For Nerd, use `font_family = "OpenMono Nerd"` and `font_stretch = "Normal"`.
There is no SemiCondensed Nerd face in this release. The trial configuration
uses `wezterm.font_with_fallback`: SemiCondensed for text, then OpenMono Nerd for
missing glyphs such as terminal icons. Both faces follow the requested weight and
italic style. WezTerm's built-in fallbacks remain available after them. Powerline
and terminal icons were checked locally. See the
[OpenMono specimen and family guide](https://openmono.com/).

WezTerm normally reloads saved configuration automatically; `Ctrl+Shift+R` forces
a reload. Restart an app if it has not discovered newly installed fonts.
[WezTerm configuration](https://wezterm.org/config/files.html)

## Ligatures and alternate characters

The font's defaults are active. OpenMono's 55 coding ligatures use `calt`.
The following optional character variants are off by default:

| Feature | Character | Alternative |
| --- | --- | --- |
| `cv01` | `0` | Tall slash |
| `cv02` | `a` | Single-storey |
| `cv03` | `f` | Tailed |
| `cv04` | `g` | Double-storey |

Feature descriptions: [OpenMono](https://openmono.com/). Local font-table and
HarfBuzz checks confirmed these four switches in OpenMono and OpenMono Nerd.
Kinky has no `cv01`–`cv04` feature records; use that family directly for its shapes.
These are static fonts, not variable fonts with continuous axes.

Uncomment or edit the examples near the top of `wezterm/wezterm.lua`:

```lua
-- Disable coding ligatures:
config.harfbuzz_features = { "calt=0" }

-- Or enable selected alternates, retaining default ligatures:
config.harfbuzz_features = { "cv01=1", "cv02=1" }
```

Use one assignment, or combine tags in one table. Comment it out again to return
to defaults. Feature tags belong to a particular font; clear them when comparing
unrelated families. [WezTerm shaping controls](https://wezterm.org/config/font-shaping.html)

Zed's equivalent syntax is:

```json
"buffer_font_features": { "calt": false, "cv01": true }
```

Its current [settings reference](https://zed.dev/docs/reference/all-settings#buffer-font-features)
lists feature controls for **macOS and Windows**. Do not rely on those switches
working on Linux; use WezTerm for these experiments here. No Zed feature overrides
were added.

## Compare using the same text

```sh
cat ~/code/dotfiles/docs/font-specimen.txt
printf '\033[0mRegular 0O1lI agf -> != ===\n\033[1mBold 0O1lI agf -> != ===\n\033[0;3mItalic 0O1lI agf -> != ===\n\033[1;3mBold italic 0O1lI agf -> != ===\n\033[0;2mDim 0O1lI agf -> != ===\033[0m\n'
```

Open `docs/font-specimen.txt` in Zed too. Compare one setting at a time: family,
then width, then size/weight, then ligatures or alternates. The same point size
does not guarantee the same apparent size across fonts or displays.

To check which files WezTerm actually selected:

```sh
wezterm ls-fonts
wezterm ls-fonts --text '0O1lI agf -> != ===  '
fc-match -f '%{family}: %{style}\n%{file}\n' 'OpenMono SemiCondensed'
```

`fc-match` can return a substitute for a missing family, so inspect the filename.
`wezterm ls-fonts` also lists default rules after the explicit ones; the first
matching rule wins.

## Install and repeat on another machine

The existing download was used; it was not downloaded again:

- Archive: `~/Downloads/OpenMonoAll.zip`
- Extracted: `~/Downloads/OpenMonoAll/`
- Installed: `~/.local/share/fonts/openmono/`
- Installed contents: 184 TTF files plus the supplied licences and Nerd attribution.
- SHA-256: `9424ecc086150b9abefa7c8927b474f2b89d8d5685a5e067b89332809c230e66`

The checksum records this local archive; it is not an independently verified
publisher checksum. The extracted WOFF2 files are available for web work and were
not installed as desktop fonts. Font binaries are outside the dotfiles repository.

For future fonts on Linux, extract the archive, copy the chosen desktop TTF/OTF
files and licences into a family-specific directory under `~/.local/share/fonts/`,
then run `fc-cache -f` and verify with `fc-match`. Include regular, bold, italic,
and bold italic faces when available.

On macOS, install the same TTF files using
[Font Book](https://support.apple.com/guide/font-book/fntbk1000/mac).
On Windows, extract the archive, select the TTF files and use **Install**;
see [Microsoft's instructions](https://support.microsoft.com/en-us/windows/experience/personalization/manage-fonts-in-windows).

Use the same release, family, width, weight, and feature selections on each
machine. Sync the small configuration changes through dotfiles; install the fonts
on each client. SSH/tmux text is rendered by the local terminal, so a remote server
does not need the font. Check rendering on each platform before adjusting sizes.

## Return to Cascadia

If using the trial configuration, set these two WezTerm variables:

```lua
local font_family = "Cascadia Code PL"
local font_stretch = "Normal"
```

Comment out any experimental `config.harfbuzz_features` assignment. In both Zed
settings files, restore `"buffer_font_family": "Cascadia Code PL"` and remove any
experimental `buffer_font_features` field. Zed's terminal was left on BlexMono.

Complete pre-trial settings snapshots are in
`~/.local/state/font-trials/20261202-175635/`: `wezterm.lua`,
`zed-live-settings.json`, and `zed-dotfiles-settings.json`. Prefer the small family
edits above; copying a snapshot back also restores every other setting in that file.
