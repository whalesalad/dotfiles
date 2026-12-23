# Fedora GNOME alongside KDE

Manual replay runbook, recorded 2026-11-06. Verified on Chewy with Fedora 44,
GNOME 50.6, Plasma 6.8.2 and an existing Toshy installation. [Viper](../hosts/viper/gnome.md) has GNOME 51 installed
on Fedora 45 and still needs a login test. Niri remains a Chewy experiment.

## Packages and login manager

Preview the transaction first, then repeat without `--assumeno` after reviewing it:

```sh
sudo dnf install --assumeno gnome-shell gnome-session-wayland-session \
  gnome-control-center gnome-settings-daemon gnome-keyring nautilus \
  gnome-extensions-app xdg-desktop-portal-gnome xdg-desktop-portal-gtk
```

These are Fedora repository packages. GNOME pulls in GDM and other dependencies;
do not enable GDM or replace the existing login manager as part of this setup.
Check before and after with `readlink -f /etc/systemd/system/display-manager.service`.
On Chewy, Plasma Login remained active. Do not copy the observed dependency count
as a guarantee: review the current transaction on each host.

Install Extension Manager separately (the packaged Extensions app manages installed
extensions; Extension Manager also browses and installs them):

```sh
flatpak install flathub com.mattjakeman.ExtensionManager
```

Review its runtime download and permissions. This uses the existing Flathub remote;
GNOME Platform 50 was required on Chewy. Do not add a starter extension bundle.

## Preserve existing Toshy

Do not reinstall Toshy or replace `~/.config/toshy/toshy_config.py` or its preferences
SQLite database. Existing mappings already produce Alt-Tab for Cmd-Tab and
Ctrl-Shift-Space for GNOME's Cmd-Space launcher.

Use Extension Manager to install **Xremap**, UUID `xremap@k0kubun.com`, from
<https://extensions.gnome.org/extension/5060/xremap/>. Check that the extension
explicitly supports the installed GNOME major version. Version 16 supports GNOME
50 and was tested on Chewy. This extension supplies focused-window information to
Toshy; it is not a second keymapper. Its upstream project is
<https://github.com/xremap/xremap-gnome>.

Alternatively, download the tested GNOME-50 archive for inspection:

```sh
curl --fail --location \
  'https://extensions.gnome.org/download-extension/xremap@k0kubun.com.shell-extension.zip?version_tag=76494' \
  --output /tmp/xremap-gnome50.zip
unzip -p /tmp/xremap-gnome50.zip metadata.json
# Only if UUID, version and shell-version match expectations and it isn't installed:
gnome-extensions install /tmp/xremap-gnome50.zip
```

Enable it from within GNOME using Extension Manager, or:

```sh
gnome-extensions enable xremap@k0kubun.com
```

A new extension may require another GNOME login before it is discovered. Do not
force-install an older incompatible extension or disable GNOME's version checks.
Toshy's bundled installer can fall back to an older GNOME version; that fallback
was deliberately avoided here.

Inspect before changing the launcher binding:

```sh
gsettings get org.gnome.shell.keybindings toggle-overview
# Chewy had no existing binding; preserve any existing bindings on another host.
gsettings set org.gnome.shell.keybindings toggle-overview "['<Control><Shift>space']"
```

Keep the normal GNOME app switcher: `switch-applications` includes Alt-Tab,
`switch-windows` is unbound, and `switch-group` includes Alt-Above_Tab.
Those settings already matched on Chewy; no rewrite was needed.

## Host display settings

Use the host's GNOME Settings display panel. Do not copy Chewy's panel identity,
rotation or scale to Viper. Chewy's reviewed `monitors.xml` is under
`hosts/chewy/home/.config/` and gives a rotated 1200x1920 panel, 150% scale,
1280x800 logical desktop. GNOME confirmed that configuration after login.

Chewy also enabled `scale-monitor-framebuffer` in
`org.gnome.mutter experimental-features` for fractional scaling. Inspect the
existing list and add only that entry if required; preserve other entries.
Do not blindly replace the list, and do not apply obsolete scaling flags to a
future GNOME release without checking its installed schema.

## KDE logout cleanup when lingering is enabled

Observed failure: KDE stopped its workspace but left `graphical-session.target`
active. GNOME's initializer aborted with "A graphical session is already running!".
The desktop portal could keep that target needed through its Requisite dependency.
The initial PropagatesStopTo workaround passed once but later collided with a
portal verify-active job. The replacement runs a guarded cleanup service after
Plasma becomes inactive, using a separate replace-mode stop transaction:

```sh
cd ~/code/dotfiles
install -Dm644 desktop/gnome/systemd/user/plasma-workspace.target.d/session-cleanup.conf \
  ~/.config/systemd/user/plasma-workspace.target.d/session-cleanup.conf
install -Dm644 desktop/gnome/systemd/user/desktop-session-cleanup.service \
  ~/.config/systemd/user/desktop-session-cleanup.service
systemctl --user daemon-reload
systemctl --user show plasma-workspace.target -p OnSuccess
```

On Chewy, the user journal confirmed that Plasma stopped, the cleanup service
finished, and the graphical target stopped before GNOME started. The guard
skipped cleanup when GNOME was already active. Review the workaround separately
on Viper. Stopping the graphical target inside a working desktop ends the session.

## tmux and lingering

Lingering preserves the user manager, not an arbitrary process tree attached to
a terminal service. If desired, enable it for the current account:

```sh
sudo loginctl enable-linger "$(id -un)"
loginctl show-user "$(id -un)" -p Linger
```

This creates a per-user marker under `/var/lib/systemd/linger/`, starts the user
manager at boot and retains it after logout. For a NEW tmux server, start it in
an independent scope, for example:

```sh
systemd-run --user --scope --unit=tmux-work tmux -L work new-session -s work
```

The separate socket avoids attaching to an existing server still owned by a
terminal's service. Ordinary `tmux attach` does not move an existing server.
Chewy's existing server and descendants were migrated live into a transient
`tmux-persistent.scope`; that was a one-time runtime rescue, not a persistent
unit or automatic setup for future servers. Neither method preserves processes
across a reboot. See <https://www.freedesktop.org/software/systemd/man/latest/loginctl.html>.

### Persistent local Zsh sessions

Oh My Zsh loads [desktop-session.zsh](../zsh/desktop-session.zsh) from this
repository's custom directory. To update an existing local shell, run
`source ~/code/dotfiles/zsh/desktop-session.zsh`.

The hook checks the systemd user environment before commands, at most once
every five seconds per shell. It copies selected display and desktop variables
and skips SSH sessions. It can select a GCR, ssh-agent or WezTerm socket under
the runtime directory if the existing socket is unset or uses a recognized path.
It leaves custom agent paths and credential-store selection alone.

## Verify and recover

Save work, log out normally, select GNOME, and test display, Cmd-Space, Cmd-Tab,
Cmd-Shift-Tab, Cmd-backtick, WezTerm editing, locking, suspend and audio.

```sh
gnome-extensions info xremap@k0kubun.com
systemctl --user --failed
journalctl --user -u toshy-config.service -n 40 --no-pager
```

If desktop switching leaves Toshy using the previous desktop, first verify that
`systemctl --user show-environment` has the CURRENT desktop and display values.
Avoid importing values from an old tmux shell. On Chewy, the Toshy importer
waits for the environment import to finish before restarting the bridges and
keymapper. To install the override with the same Toshy service names, run

```sh
cd ~/code/dotfiles
override=app-Toshy_Import_Vars@autostart.service.d/refresh.conf
install -Dm644 "desktop/gnome/systemd/user/$override" "$HOME/.config/systemd/user/$override"
systemctl --user daemon-reload
```

For Chewy's Niri setup, install the Mako drop-in in the
[experiment runbook](../hosts/chewy/experimental/README.md). It prevents
D-Bus from starting Mako under GNOME even when a Niri startup link exists.

Old crash-report popups are not proof of new crashes: compare timestamps with
`coredumpctl list`. Chewy had no new core dumps during the successful GNOME login.
The KDE-only tablet service was a separate failure, handled by Chewy's host drop-in.

No battery comparison has been measured. Improved battery life under GNOME is a
user observation pending comparable workload/brightness measurements.

Changing Chromium's keyring backend can affect encrypted cookies and saved
logins. Chewy uses [KDE Wallet across desktops](../hosts/chewy/desktop-wallet/README.md)
on Fedora 45. The KDE-to-GNOME login test preserved the browser session.
Keep this configuration host-specific. Avoid deleting profiles, copying
credential databases or weakening password storage during troubleshooting.

## Rollback and public-repository boundary

Back up destination files and record existing gsettings values before applying.
To undo a local drop-in, remove only that added file and reload user units.
Restore saved settings/files rather than removing KDE or uninstalling shared dependencies.

Keep cookie databases, browser profiles, keyrings, credentials, full dconf dumps,
Toshy preferences, runtime logs, crash dumps, private backups and full machine
inventories out of this public repository. Track only reviewed configuration and
manual replay instructions. Hostnames in this runbook are short labels, not
remote-access details. Nothing here installs remotely or changes Viper automatically.
