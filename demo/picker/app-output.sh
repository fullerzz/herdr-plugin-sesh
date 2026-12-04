#!/bin/bash
# Print the synthetic terminal output behind each desktop demo `make` target.
set -euo pipefail
reset=$'\033[0m' bold=$'\033[1m' dim=$'\033[38;2;127;132;156m'
green=$'\033[38;2;166;227;161m' blue=$'\033[38;2;137;180;250m' mauve=$'\033[38;2;203;166;247m'
yellow=$'\033[38;2;249;226;175m'

# Stream numbered request lines so the recorder can tell which ones a preview shows.
serve() {
    local routes=(
        'GET    /v1/projects           200   12ms'
        'GET    /v1/projects/42        200    8ms'
        'POST   /v1/issues             201   31ms'
        'GET    /v1/issues?state=open  200   19ms'
        'PATCH  /v1/issues/118         200   24ms'
        'GET    /v1/milestones         200   11ms'
        'GET    /v1/labels             304    3ms'
        'DELETE /v1/labels/7           204   15ms'
        'GET    /v1/members/me         200    6ms'
        'POST   /v1/releases           422   17ms'
        'GET    /v1/releases/latest    200    9ms'
        'PUT    /v1/projects/42        200   28ms'
    )
    local pauses=(0.35 0.6 0.25 0.8 0.45 0.3 0.7 0.5) n=0 route status color
    printf '%s%s%s  %sdev server%s\n\n' "$bold$mauve" "$1" "$reset" "$dim" "$reset"
    printf '%s%s%s %sINF%s migrations up to date  version=42\n' "$dim" "$(date +%T)" "$reset" "$blue" "$reset"
    printf '%s%s%s %sINF%s listening on http://localhost:8080\n' "$dim" "$(date +%T)" "$reset" "$blue" "$reset"
    while :; do
        route=${routes[n % ${#routes[@]}]}
        status=${route:30:3}
        case "$status" in 2*) color=$green ;; 3*) color=$blue ;; *) color=$yellow ;; esac
        n=$((n + 1))
        printf '%s%s%s %sINF%s %s%s%s%s%s %sreq=%04d%s\n' "$dim" "$(date +%T)" "$reset" "$blue" "$reset" \
            "${route:0:30}" "$color" "$status" "$reset" "${route:33}" "$dim" "$n" "$reset"
        sleep "${pauses[n % ${#pauses[@]}]}"
    done
}

case "${1:?usage: app-output.sh <api|test|tokens>}" in
api) serve atlas-api ;;
test)
    for suite in routes/projects:8 routes/issues:12 board/columns:9 board/drag:6 auth/session:7 search/filters:5; do
        printf ' %s✓%s %stests/%s.spec (%s)%s\n' "$green" "$reset" "$dim" "${suite%%:*}" "${suite##*:}" "$reset"
    done
    printf '\n %sSuites%s  %s6 passed%s (6)\n %sTests%s   %s47 passed%s (47)\n %sTime%s    1.84s\n' \
        "$dim" "$reset" "$green" "$reset" "$dim" "$reset" "$green" "$reset" "$dim" "$reset"
    ;;
tokens)
    printf '%sdesign-system%s  %stoken build%s\n\n' "$bold$mauve" "$reset" "$dim" "$reset"
    for step in 'color.css      48 tokens' 'spacing.css    12 tokens' 'type.css       18 tokens'; do
        sleep 0.25
        printf ' %s✓%s built  %s\n' "$green" "$reset" "$step"
    done
    printf '\n %sready%s on http://localhost:6006\n' "$green" "$reset"
    exec sleep 86400
    ;;
*) echo "Unknown demo output: $1" >&2; exit 2 ;;
esac
