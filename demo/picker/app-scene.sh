#!/bin/bash
# Prepare real desktop spaces in the same synthetic repositories as the TUI.
set -euo pipefail
export PATH="$HOME/.local/bin:$PATH"
cd "$HOME/picker-demo"
for ((i=0; i<40; i++)); do
    if window=$(cua-driver call list_windows '{"app":"Herdr","on_screen_only":true}' | jq -ec '.windows[]|select(.layer==0 and .title=="Herdr")|{pid,window_id}'); then break; fi
    sleep 0.5
done
cua-driver call set_window_frame "$(jq -c '.+{x:85,y:64,width:1420,height:840}' <<<"$window")" | jq -e '.effect=="confirmed"' >/dev/null
./clear-banners.sh
cua-driver call bring_to_front "$window" | jq -e '.exact_window_effect|.verified and .unobstructed' >/dev/null
if herdr-app status | jq -e '.overlays|index("frame-welcome")!=null' >/dev/null; then
    # Close the first-run welcome panel at its X in the fixed-size guest window.
    cua-driver call get_window_state "$(jq -c '.+{session:"setup",max_image_dimension:0,screenshot_out_file:"/tmp/app-welcome.png"}' <<<"$window")" >/dev/null
    cua-driver call click "$(jq -c '.+{session:"setup",x:1015,y:147,delivery_mode:"foreground"}' <<<"$window")" >/dev/null
    cua-driver call set_agent_cursor_enabled '{"session":"setup","enabled":false}' >/dev/null
fi
for project in atlas-web atlas-api route-cache; do
    if ! herdr-app ls | jq -e --arg p "$HOME/projects/$project" '.spaces[]|select(.folder==$p)' >/dev/null; then
        herdr-app "do" space.new --name "$project" --folder "$HOME/projects/$project" >/dev/null
    fi
done
# Each terminal runs a `make` target, so its command line reads like project work.
target() { printf '%s:\n\t@~/picker-demo/desktop/app-output.sh %s\n' "$1" "$2"; }
target dev api > ~/projects/atlas-api/Makefile
target test test > ~/projects/atlas-web/Makefile
target dev tokens > ~/projects/design-system/Makefile
spaces=$(herdr-app ls)
terminal() { jq -er --arg n "$1" '.spaces[]|select(.name==$n)|.tabs[0].terminals[0].terminal' <<<"$spaces"; }
for project in atlas-api atlas-web; do hc send "$(terminal "$project")" clear >/dev/null; done
sleep 0.5
hc send "$(terminal atlas-api)" 'make dev' >/dev/null
hc send "$(terminal atlas-web)" 'make test' >/dev/null
# Visit the spaces through Sesh so the picker opens with a previous workspace.
for project in atlas-api route-cache atlas-web; do
    HERDR_SESH_BACKEND=app herdr-sesh connect "$project" >/dev/null
    sleep 1
done
# A mod's first load can delay the next overlay enough that the picker misses its first
# resize and stays blank. Load sesh-last here, well before the take, then come back.
herdr-app "do" mod.open '{"name":"sesh-last"}' >/dev/null
for ((i=0; i<40; i++)); do
    if herdr-app ls | jq -e '.spaces[]|select(.active)|.name=="route-cache"' >/dev/null; then break; fi
    sleep 0.1
done
herdr-app ls | jq -e '.spaces[]|select(.active)|.name=="route-cache"' >/dev/null
sleep 1
HERDR_SESH_BACKEND=app herdr-sesh connect atlas-web >/dev/null
sleep 1
herdr-app ls | jq -e '.spaces[]|select(.active)|.name=="atlas-web"' >/dev/null
# Let the request log outgrow the terminal, so its newest lines start below the preview's fold.
for ((i=0; i<90; i++)); do
    if [[ $(hc read "$(terminal atlas-api)") == *'req=0060'* ]]; then break; fi
    sleep 1
done
[[ $(hc read "$(terminal atlas-api)") == *'req=00'[6-9]* ]]
herdr-app status | jq -e '.overlays|length==0' >/dev/null
HERDR_SESH_BACKEND=app herdr-sesh list --json > app-catalog.json
jq -s -e 'map(map([.name,.source,.path])|sort) | .[0]==.[1]' catalog.json app-catalog.json >/dev/null
