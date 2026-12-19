# Viper GNOME first login

GNOME Shell 51.1 and the GNOME Wayland session are installed on Fedora 45
alongside KDE. Plasma Login remains the display manager. The packages in the
[shared runbook](../../docs/fedora-gnome.md) and Extension Manager are installed.
A full GNOME login and hardware checks are still pending.

## Before leaving KDE

- Save work and close Chromium completely. Check for background processes with
  `pgrep -x chromium-browse`.
- Finish or save work in tmux. Lingering is disabled and a server started inside
  WezTerm can exit at logout. See the [tmux notes](../../docs/fedora-gnome.md#tmux-and-lingering)
  if persistence is needed.
- Keep the existing Toshy installation. Xremap v16 lists GNOME 51 support and
  is enabled in GNOME settings. The overview binding is Ctrl+Shift+Space for
  Toshy's Cmd+Space mapping.
- Log out normally and select **GNOME** in Plasma Login. To return to KDE,
  log out and select **Plasma**. Leave the login manager unchanged.

## In GNOME

Before opening Chromium, run these checks from a fresh WezTerm window.

```sh
echo "$XDG_CURRENT_DESKTOP $XDG_SESSION_TYPE"
busctl --user list | grep -E '^(org.freedesktop.secrets|org.kde.kwalletd6) '
busctl --user --auto-start=no call org.kde.kwalletd6 /modules/kwalletd6 org.kde.KWallet isOpen s kdewallet
gnome-extensions info xremap@k0kubun.com
systemctl --user is-active toshy-config.service toshy-session-monitor.service
systemctl --user --failed
coredumpctl --since today list
```

- Compare with KDE, where `ksecretd` owns Secret Service and the wallet query
  returns `b true`. If either differs, keep Chromium closed and return to Plasma
  to review the [wallet setup](../chewy/desktop-wallet/README.md). Viper uses
  vendor PAM and Chromium launchers. Chewy's overrides have not been applied.
  Matching results alone do not pin Chromium's backend. For the first launch
  with all Chromium processes closed, use `chromium-browser --password-store=kwallet6`
  and verify existing sign-ins. Stop if prompted to create a replacement wallet.
- Confirm Xremap is active and both Toshy services are running. Test Cmd+Space,
  Cmd+Tab, Cmd+Shift+Tab, Cmd+backtick and Cmd+T in WezTerm.
- Set scaling for Viper's panel in Settings → Displays. Check brightness, audio,
  the file chooser, lock/unlock and suspend/resume.
- Compare failures with the KDE baseline. IMSettings reported an unsupported
  desktop and DrKonqi's crash pickup timed out under Plasma. Check timestamps
  before attributing either to GNOME.

Keep browser data, keyrings, logs and private backups out of this repository.
