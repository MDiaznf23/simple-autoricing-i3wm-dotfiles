#!/bin/bash
# Voice mode: runs voicewm and shows what it hears in one notification.   voice.sh start | stop
ID_FILE="${XDG_RUNTIME_DIR:-/tmp}/i3-voice.id"

say() {
    local old; old=$(cat "$ID_FILE" 2>/dev/null)
    notify-send -p -t "$3" ${old:+-r "$old"} "$1" "$2" > "$ID_FILE.new" && mv "$ID_FILE.new" "$ID_FILE"
}

case "$1" in
start)
    export LD_LIBRARY_PATH="/usr/local/lib:$LD_LIBRARY_PATH"
    rm -f "$ID_FILE"
    say "Voice mode" "Listening..." 0
    stdbuf -oL voicewm --verbose 2>&1 | while read -r line; do
        if [[ "$line" =~ Detected\ speech:\ \'(.*)\' ]] && [ -n "${BASH_REMATCH[1]// }" ]; then
            say "Detected" "${BASH_REMATCH[1]}" 0
        fi
    done
    ;;
stop)
    pkill -x voicewm
    [ -f "$ID_FILE" ] && say "Voice mode" "Stopped" 1500
    rm -f "$ID_FILE"
    ;;
esac
