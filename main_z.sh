
#!/bin/bash

# ==========================================
#      Bash DBMS - Main Application
# ==========================================

# 1. Define project root
PROJECT_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
cd "$PROJECT_ROOT" || exit 1

run_terminal_mode() {
    echo "$1" >&2

    if [[ ! -f "$PROJECT_ROOT/main.sh" ]]; then
        echo "Error: main.sh not found, cannot switch to terminal mode." >&2
        exit 1
    fi

    echo "Switching to terminal mode..." >&2
    exec bash "$PROJECT_ROOT/main.sh" || exit 1
}

# 2. Zenity needs a graphical session
if [[ -z "${DISPLAY:-}" && -z "${WAYLAND_DISPLAY:-}" ]]; then
    run_terminal_mode "No graphical display was found."
fi

# 3. Load shared helpers
if [[ ! -f "$PROJECT_ROOT/utils/common.sh" ]]; then
    echo "Error: required file not found: utils/common.sh" >&2
    exit 1
fi

if ! source "$PROJECT_ROOT/utils/common.sh"; then
    echo "Error: could not load shared helpers." >&2
    exit 1
fi

# 4. Check the menu directory
if [[ ! -d "$PROJECT_ROOT/menu" ]]; then
    echo "Error: required directory not found: menu" >&2
    exit 1
fi

# Offer installation only when a graphical session is available; decline/failure falls back.
ensure_zenity || run_terminal_mode "Zenity is not available."

if ! source "$PROJECT_ROOT/menu/ui.sh"; then
    echo "Error: could not load the user interface helpers." >&2
    exit 1
fi

ui_initialize

if [[ "$UI_MODE" == "terminal" ]]; then
    run_terminal_mode "The Zenity interface could not be initialized."
fi

trap ui_cleanup EXIT

# 5. Check project directories (databases are stored as directories in DB_DATA)
if ! setup_db_data "$PROJECT_ROOT/DB_DATA"; then
    zenity --error \
        --title="Bash DBMS" \
        --text="Cannot prepare the DB_DATA directory. Check its permissions."
    exit 1
fi

CURRENT_DB=""
CURRENT_DB_PATH=""

# 6. Load database operations
source "$PROJECT_ROOT/menu/create_db.sh"
source "$PROJECT_ROOT/menu/list_db.sh"
source "$PROJECT_ROOT/menu/connect_db.sh"
source "$PROJECT_ROOT/menu/drop_db.sh"

# 7. Load tables menu
source "$PROJECT_ROOT/menu/tables_menu.sh"


# ==========================================
# Main Menu
# ==========================================

main_menu() {

    local option

    while true; do

        option=$(zenity --list \
            --title="Welcome to Bash DBMS" \
            --text="Welcome to our Bash-DBMS!\nChoose a database operation:" \
            --column="Main Menu" \
            "Create Database" \
            "List Databases" \
            "Connect To Database" \
            "Drop Database" \
            "Exit")

        # Handle Cancel / closing the window
        [[ $? -ne 0 ]] && break

        case "$option" in

            "Create Database")
                create_db
                ;;

            "List Databases")
                list_db
                ;;

            "Connect To Database")
                if connect_db; then
                    tables_menu
                fi
                ;;

            "Drop Database")
                drop_db
                ;;

            "Exit")
                zenity --info \
                    --title="Bash DBMS" \
                    --text="See you later, Goodbye!"
                break
                ;;

        esac

    done
}

# ==========================================
# Start Application
# ==========================================

main_menu
exit 0
