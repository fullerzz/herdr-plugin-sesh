#!/bin/bash
# Storyboard: peek at a running space and switch, jump back, then create a configured space.
set -euo pipefail
export PATH="$HOME/.local/bin:$PATH"
cd "$HOME/picker-demo"
trap 'echo "Desktop storyboard failed at line $LINENO: $BASH_COMMAND" >&2' ERR
target=$(cua-driver call list_windows '{"app":"Herdr","on_screen_only":true}' | jq -ec '.windows[]|select(.layer==0 and .title=="Herdr")|{pid,window_id,session:"Preview"}')
expect() {
    for ((i=0; i<30; i++)); do
        if [[ $(hc read "$picker") == *"$1"* ]]; then return; fi
        sleep 0.1
    done
    echo "Desktop picker did not show $1" >&2
    hc read "$picker" >&2
    return 1
}
pointer() {
    cua-driver call "$1" "$(jq -c --argjson args "$2" '.+$args+{delivery_mode:"foreground"}' <<<"$target")" >/dev/null
}
open_picker() {
    herdr-app "do" mod.open '{"name":"sesh"}' >/dev/null
    for ((i=0; i<30; i++)); do
        if picker=$(hc ls --label sesh=picker --json | jq -er '.terminals[]|select(.state=="live")|.address'); then return; fi
        sleep 0.1
    done
    echo 'Desktop picker did not open' >&2
    return 1
}
type_filter() {
    local i
    for ((i=0; i<${#1}; i++)); do hc keys "$picker" "${1:i:1}" >/dev/null; sleep 0.07; done
}
shown_space() {
    for ((i=0; i<40; i++)); do
        focused=$(herdr-app ls | jq -er '.spaces[]|select(.active)|.name') || focused=
        [[ "$focused" == "$1" ]] && break
        sleep 0.1
    done
    [[ "$focused" == "$1" ]]
    # The picker stays open until a configured space has all of its panes.
    for ((i=0; i<100; i++)); do
        if hc ls --label sesh=picker --json | jq -e 'all(.terminals[]; .state!="live")' >/dev/null; then return; fi
        sleep 0.1
    done
    echo 'Desktop picker did not close' >&2
    return 1
}
# A whole request line on one preview row means the preview is wide enough not to wrap it.
whole_request='INF [A-Z]+ +/v1/[^ ]+ +[0-9]{3} +[0-9]+ms req=[0-9]{4}'
total=$(jq length app-catalog.json)
api=$(herdr-app ls | jq -er '.spaces[]|select(.name=="atlas-api")|.tabs[0].terminals[0].terminal')
cua-driver call set_agent_cursor_enabled "$(jq -c '{session,enabled:false}' <<<"$target")" >/dev/null
sleep 0.5

# Peek at the API server from atlas-web, then switch to it.
open_picker
expect "$total workspaces"
expect 'last: route-cache'
sleep 0.8
type_filter api
expect " 2/$total workspaces"
sleep 0.2
hc keys "$picker" ctrl+j >/dev/null
expect 'PREVIEW [ctrl+o] · atlas-api'
sleep 0.45
hc keys "$picker" ctrl+o >/dev/null
expect 'PANE [ctrl+o] · atlas-api'
expect 'req='
if hc read "$picker" | grep -Eq "$whole_request"; then echo 'Request lines fit before the divider moved' >&2; exit 1; fi
sleep 0.7
# These window-local pixels are calibrated to the fixed font, frame and sidebar.
cua-driver call get_window_state "$(jq -c '.+{max_image_dimension:0,screenshot_out_file:"/tmp/app-before-drag.png"}' <<<"$target")" >/dev/null
pointer drag '{"from_x":778,"from_y":445,"to_x":596,"to_y":445,"duration_ms":450,"steps":18}'
for ((i=0; i<30; i++)); do
    if hc read "$picker" | grep -Eq "$whole_request"; then break; fi
    sleep 0.1
done
hc read "$picker" | grep -Eq "$whole_request"
sleep 0.3
# The preview starts at the top of the terminal, so its first request is never newer than
# the terminal's. Only the wheel can move it ahead; requests that arrive meanwhile cannot.
first_request() { awk 'match($0, /req=[0-9]+/) && !seen++ { print substr($0, RSTART + 4, RLENGTH - 4) }'; }
scrolled() {
    local shown top
    shown=$(hc read "$picker" | first_request)
    top=$(hc read "$api" | first_request)
    if [[ -z "$shown" || -z "$top" ]]; then echo 'No request line to compare' >&2; exit 1; fi
    ((10#$shown > 10#$top))
}
if scrolled; then echo 'Preview was scrolled before the wheel moved' >&2; exit 1; fi
for ((i=0; i<6; i++)); do
    pointer scroll '{"direction":"down","by":"line","amount":1,"x":1030,"y":390}'
    if scrolled; then break; fi
done
scrolled
sleep 0.7
# hc holds injected keys for a few seconds after pointer input, so press a real Enter.
pointer press_key '{"key":"return"}'
shown_space atlas-api
sleep 0.9

# Jump straight back with the sesh-last mod.
herdr-app "do" mod.open '{"name":"sesh-last"}' >/dev/null
shown_space atlas-web
sleep 0.6

# Create design-system from its configured workspace: a shell beside its dev server.
open_picker
expect 'last: atlas-api'
sleep 0.4
type_filter des
expect " 1/$total workspaces"
expect 'PREVIEW [ctrl+o] · design-system'
sleep 0.7
hc keys "$picker" enter >/dev/null
shown_space design-system
panes=$(herdr-app ls | jq -r '.spaces[]|select(.name=="design-system")|.tabs[]|select(.active)|.terminals[].terminal')
[[ $(wc -l <<<"$panes") -eq 2 ]]
# The build prints its last line once, so read the pane instead of waiting for new output.
for ((i=0; i<50; i++)); do
    if [[ $(hc read "$(tail -1 <<<"$panes")") == *'ready on http://localhost:6006'* ]]; then break; fi
    sleep 0.1
done
[[ $(hc read "$(tail -1 <<<"$panes")") == *'ready on http://localhost:6006'* ]]
sleep 1.5
