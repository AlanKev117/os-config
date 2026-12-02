# ── MX Keys § ↔ ` remap ─────────────────────────────────────────────
# macOS treats the MX Keys as ISO, so the key next to 1 types §.
# These functions manage a hidutil swap and the LaunchAgent that keeps it applied.
#
# Product ID resolution order: function arg → $MXKEYS_PID → 0xb35b
# Find yours with: hidutil list | grep -i "mx keys"
: ${MXKEYS_PID:=0xb35b}

_mxk_label=com.local.mxkeys-backtick
_mxk_plist=~/Library/LaunchAgents/$_mxk_label.plist
# Repo copy of the plist, resolved relative to this file when it is sourced
_mxk_repo_plist=${${(%):-%x}:A:h:h}/launchagents/$_mxk_label.plist
_mxk_map='{"UserKeyMapping":[{"HIDKeyboardModifierMappingSrc":0x700000064,"HIDKeyboardModifierMappingDst":0x700000035},{"HIDKeyboardModifierMappingSrc":0x700000035,"HIDKeyboardModifierMappingDst":0x700000064}]}'

_mxk_pid() {
  local pid=${1:-$MXKEYS_PID}
  if [[ ! $pid =~ '^(0x[0-9a-fA-F]+|[0-9]+)$' ]]; then
    print -u2 "mxk: invalid product id '$pid' (use hex like 0xb35b or decimal)"
    return 1
  fi
  print -- $pid
}

_mxk_domain() { print -- "gui/$(id -u)" }

# Install the LaunchAgent from the repo, enable it at login and start it
mxk-install() {
  local pid; pid=$(_mxk_pid "$1") || return 1
  if [[ ! -f $_mxk_repo_plist ]]; then
    print -u2 "mxk: plist not found at $_mxk_repo_plist"
    return 1
  fi
  launchctl bootout "$(_mxk_domain)/$_mxk_label" 2>/dev/null
  mkdir -p ~/Library/LaunchAgents
  cp "$_mxk_repo_plist" "$_mxk_plist" || return 1
  plutil -replace ProgramArguments.3 -string "{\"ProductID\":$pid}" "$_mxk_plist" || return 1
  echo "mxk: installed $_mxk_plist (ProductID $pid)"
  mxk-enable && mxk-start
}

# Enable at login
mxk-enable() {
  launchctl enable "$(_mxk_domain)/$_mxk_label" && echo "mxk: enabled at login"
}

# Disable at login
mxk-disable() {
  launchctl disable "$(_mxk_domain)/$_mxk_label" && echo "mxk: disabled at login"
}

# Start the agent now; optional PID rewrites the plist first
mxk-start() {
  if [[ -n $1 ]]; then
    local pid; pid=$(_mxk_pid "$1") || return 1
    plutil -replace ProgramArguments.3 -string "{\"ProductID\":$pid}" "$_mxk_plist" || return 1
    echo "mxk: agent now targets ProductID $pid"
    launchctl bootout "$(_mxk_domain)/$_mxk_label" 2>/dev/null
  fi
  if launchctl print "$(_mxk_domain)/$_mxk_label" &>/dev/null; then
    launchctl kickstart -k "$(_mxk_domain)/$_mxk_label"
  else
    launchctl bootstrap "$(_mxk_domain)" "$_mxk_plist"
  fi && echo "mxk: agent started"
}

# Stop the agent now (does not undo the remap — use mxk-reset)
mxk-stop() {
  launchctl bootout "$(_mxk_domain)/$_mxk_label" 2>/dev/null \
    && echo "mxk: agent stopped" || echo "mxk: agent was not running"
}

# Remove the remap from the keyboard
mxk-reset() {
  local pid; pid=$(_mxk_pid "$1") || return 1
  hidutil property --matching "{\"ProductID\":$pid}" --set '{"UserKeyMapping":[]}' >/dev/null \
    && echo "mxk: remap cleared on $pid"
  launchctl print "$(_mxk_domain)/$_mxk_label" &>/dev/null \
    && echo "mxk: note — agent is running and will re-apply within 10s (run mxk-stop)"
}

# Apply the remap now (until reboot or reconnect)
mxk-apply() {
  local pid; pid=$(_mxk_pid "$1") || return 1
  hidutil property --matching "{\"ProductID\":$pid}" --set "$_mxk_map" >/dev/null \
    && echo "mxk: remap applied on $pid"
}

# Show agent state, the plist's target and the live mapping
mxk-status() {
  local pid; pid=$(_mxk_pid "$1") || return 1
  echo "plist target: $(plutil -extract ProgramArguments.3 raw "$_mxk_plist" 2>/dev/null)"
  launchctl print-disabled "$(_mxk_domain)" | grep -q "\"$_mxk_label\" => disabled" \
    && echo "at login:     disabled" || echo "at login:     enabled"
  launchctl print "$(_mxk_domain)/$_mxk_label" &>/dev/null \
    && echo "running:      yes" || echo "running:      no"
  echo "live mapping on $pid:"
  hidutil property --matching "{\"ProductID\":$pid}" --get UserKeyMapping
}
