# Mac OS assets

## Prerequirements

Run the `linux/shell/setup-omz.sh` script 

## UI custom defaults
You can simply run `custom_ui_defaults.sh` in an iTerm window to tweak and boost some hidden UI settings in Mac OS.

```bash
zsh macos/custom_ui_defaults.sh
```

## MX Keys backtick remap
macOS detects the Logitech MX Keys as an ISO keyboard, so the key next to `1` types `§` instead of `` ` ``. `macos/shell/mxkeys_remap.zsh` swaps the two keys with `hidutil`, and the `com.local.mxkeys-backtick` LaunchAgent in `macos/launchagents/` keeps the swap applied at login and every 10 seconds.

From the repo root, load the functions from `~/.zshrc`:

```bash
echo "source $(pwd)/macos/shell/mxkeys_remap.zsh" >> ~/.zshrc
source ~/.zshrc
```

Install the LaunchAgent, enable it at login and start it:

```bash
mxk-install          # defaults to ProductID 0xb35b
mxk-install 0xb369   # or pass another ProductID
```

Find your keyboard's ProductID with `hidutil list | grep -i "mx keys"`. Bluetooth and the Logi Bolt receiver can report different IDs.

| Command | What it does |
|---|---|
| `mxk-install [pid]` | Copy the plist to `~/Library/LaunchAgents`, then enable and start it |
| `mxk-enable` / `mxk-disable` | Turn the agent on or off at login |
| `mxk-start [pid]` / `mxk-stop` | Start or stop the agent now; a ProductID retargets the plist first |
| `mxk-apply [pid]` / `mxk-reset [pid]` | Apply or clear the remap directly (stop the agent before resetting) |
| `mxk-status [pid]` | Show the agent's state, its target and the live mapping |

Set `MXKEYS_PID` to change the default ProductID.