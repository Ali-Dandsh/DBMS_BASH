#!/bin/bash

# Existing features call zenity(). This adapter keeps them unchanged and
# replaces dialogs with terminal prompts when Zenity is unavailable.
ui_initialize() {
    ZENITY_BIN="$(type -P zenity 2>/dev/null || true)"
    UI_STATE_FILE=""

    if [[ -n "$ZENITY_BIN" && ( -n "${DISPLAY:-}" || -n "${WAYLAND_DISPLAY:-}" ) ]]; then
        UI_STATE_FILE=$(mktemp "${TMPDIR:-/tmp}/bash-dbms-ui.XXXXXX") || UI_STATE_FILE=""
    fi

    if [[ -n "$UI_STATE_FILE" ]]; then
        UI_MODE="zenity"
    else
        UI_MODE="terminal"
    fi
}

ui_cleanup() {
    [[ -n "$UI_STATE_FILE" ]] && rm -f -- "$UI_STATE_FILE"
}

_ui_use_terminal() {
    UI_MODE="terminal"
    if [[ -n "$UI_STATE_FILE" ]]; then
        printf 'terminal\n' > "$UI_STATE_FILE" ||
            printf 'Warning: could not save terminal UI state.\n' >&2
    fi
}

_ui_print_text() {
    printf '%s\n' "${1//\\n/$'\n'}" >&2
}

_ui_terminal_dialog() {
    # Read the dialog options, then use Bash select/read for the equivalent prompt.
    local kind=""
    local title=""
    local text=""
    local entry_text=""
    local filename=""
    local separator="|"
    local print_column=1
    local answer
    local choice
    local selected_index
    local default_choice=0
    local index
    local result=""
    local -a args=()
    local -a options=()
    local -a choices=()
    local -A selected=()

    while (($#)); do
        case "$1" in
            --list) kind="list" ;;
            --radiolist) kind="radio" ;;
            --checklist) kind="checklist" ;;
            --entry) kind="entry" ;;
            --question) kind="question" ;;
            --info) kind="info" ;;
            --error) kind="error" ;;
            --text-info) kind="text-info" ;;
            --title=*) title="${1#*=}" ;;
            --title) title="$2"; shift ;;
            --text=*) text="${1#*=}" ;;
            --text) text="$2"; shift ;;
            --entry-text=*) entry_text="${1#*=}" ;;
            --entry-text) entry_text="$2"; shift ;;
            --filename=*) filename="${1#*=}" ;;
            --filename) filename="$2"; shift ;;
            --separator=*) separator="${1#*=}" ;;
            --separator) separator="$2"; shift ;;
            --print-column=*) print_column="${1#*=}" ;;
            --print-column) print_column="$2"; shift ;;
            --column|--width|--height|--timeout|--ok-label|--cancel-label)
                shift
                (($#)) && shift
                continue
                ;;
            --*=*|--*) ;;
            *) args+=("$1") ;;
        esac
        shift
    done

    [[ -n "$title" ]] && printf '\n%s\n' "$title" >&2
    [[ -n "$text" ]] && _ui_print_text "$text"

    case "$kind" in
        entry)
            if [[ -n "$entry_text" ]]; then
                printf 'Value [%s]: ' "$entry_text" >&2
            else
                printf 'Value: ' >&2
            fi
            IFS= read -r answer || return 1
            [[ -z "$answer" ]] && answer="$entry_text"
            printf '%s\n' "$answer"
            ;;
        question)
            printf 'Continue? [y/N]: ' >&2
            IFS= read -r answer || return 1
            [[ "$answer" == "y" || "$answer" == "Y" || "$answer" == "yes" ]]
            ;;
        list|radio)
            if [[ "$kind" == "radio" ]]; then
                for ((index=0; index+1<${#args[@]}; index+=2)); do
                    options+=("${args[$((index+1))]}")
                    if [[ "${args[$index]}" == "TRUE" && "$default_choice" -eq 0 ]]; then
                        default_choice=$((${#options[@]}))
                    fi
                done
            else
                options=("${args[@]}")
            fi
            ((${#options[@]})) || return 1

            local PS3="Choose a number (q cancels): "
            if [[ "$default_choice" -gt 0 ]]; then
                PS3="Choose a number (Enter keeps $default_choice, q cancels): "
            fi
            select choice in "${options[@]}"; do
                [[ "$REPLY" == "0" || "$REPLY" == "q" || "$REPLY" == "Q" ]] && return 1
                if [[ -z "$REPLY" && "$default_choice" -gt 0 ]]; then
                    choice="${options[$((default_choice-1))]}"
                    selected_index="$default_choice"
                else
                    selected_index="$REPLY"
                fi
                if [[ -n "$choice" ]]; then
                    if [[ "$kind" == "radio" && "$print_column" == "1" ]]; then
                        printf '%s\n' "${args[$(((selected_index-1)*2))]}"
                    else
                        printf '%s\n' "$choice"
                    fi
                    return 0
                fi
                printf 'Choose a valid option number.\n' >&2
            done
            return 1
            ;;
        checklist)
            for ((index=0; index+1<${#args[@]}; index+=2)); do
                printf '  %d) %s\n' "$((index/2+1))" "${args[$((index+1))]}" >&2
            done
            printf 'Choose numbers separated by commas (q cancels, Enter selects none): ' >&2
            IFS= read -r answer || return 1
            [[ "$answer" == "0" || "$answer" == "q" || "$answer" == "Q" ]] && return 1
            if [[ -n "$answer" ]]; then
                IFS=', ' read -r -a choices <<< "$answer"
                for index in "${choices[@]}"; do
                    if [[ ! "$index" =~ ^[0-9]+$ ]] ||
                       (( index < 1 || index > ${#args[@]}/2 )); then
                        printf 'Invalid selection.\n' >&2
                        return 1
                    fi
                    selected["$index"]=1
                done
            fi
            for ((index=0; index+1<${#args[@]}; index+=2)); do
                choice=$((index/2+1))
                if [[ ${selected[$choice]+yes} ]]; then
                    [[ -n "$result" ]] && result+="$separator"
                    if [[ "$print_column" == "1" ]]; then
                        result+="${args[$index]}"
                    else
                        result+="${args[$((index+1))]}"
                    fi
                fi
            done
            printf '%s\n' "$result"
            ;;
        info|error) ;;
        text-info)
            if [[ -n "$filename" ]]; then
                cat -- "$filename" >&2 || return 1
            else
                cat >&2
            fi
            ;;
        *)
            printf 'Unsupported terminal dialog: %s\n' "$kind" >&2
            return 1
            ;;
    esac
}

# Keep the fallback choice across command substitutions such as value=$(zenity ...).
zenity() {
    if [[ "$UI_MODE" == "terminal" || -s "$UI_STATE_FILE" ]]; then
        _ui_terminal_dialog "$@"
        return $?
    fi

    local error_file
    local status
    error_file=$(mktemp "${TMPDIR:-/tmp}/bash-dbms-error.XXXXXX") || {
        _ui_use_terminal
        _ui_terminal_dialog "$@"
        return $?
    }

    "$ZENITY_BIN" "$@" 2>"$error_file"
    status=$?
    if (( status == 0 )); then
        cat -- "$error_file" >&2
        rm -f -- "$error_file"
        return 0
    fi

    if [[ -s "$error_file" ]] || (( status >= 2 )); then
        cat -- "$error_file" >&2
        printf 'Zenity failed; using the terminal interface.\n' >&2
        _ui_use_terminal
        rm -f -- "$error_file"
        _ui_terminal_dialog "$@"
        return $?
    fi

    rm -f -- "$error_file"
    return "$status"
}
