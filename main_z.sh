
#!/bin/bash

# ==========================================
#      Bash DBMS - Main Application
# ==========================================

# 1. Define project root
PROJECT_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
cd "$PROJECT_ROOT" || exit 1

# 2. Check project directory and select the available UI
if [[ ! -d "$PROJECT_ROOT/menu" ]]; then
    echo "Error: required directory not found: menu" >&2
    exit 1
fi

if ! source "$PROJECT_ROOT/menu/ui.sh"; then
    echo "Error: could not load the user interface helpers." >&2
    exit 1
fi

if ! source "$PROJECT_ROOT/utils/common.sh"; then
    echo "Error: could not load shared helpers." >&2
    exit 1
fi

ui_initialize
trap ui_cleanup EXIT

if [[ "$UI_MODE" == "terminal" ]]; then
    echo "Zenity is unavailable or no graphical display was detected; using the terminal interface." >&2
fi

# 3. Check project directories (databases are stored as directories in DB_DATA)
if ! mkdir -p "$PROJECT_ROOT/DB_DATA"; then
    zenity --error \
        --title="Bash DBMS" \
        --text="Cannot create the DB_DATA directory."
    exit 1
fi

CURRENT_DB=""
CURRENT_DB_PATH=""

# 4. Load database operations
source "$PROJECT_ROOT/menu/create_db.sh"
source "$PROJECT_ROOT/menu/list_db.sh"
source "$PROJECT_ROOT/menu/connect_db.sh"
source "$PROJECT_ROOT/menu/drop_db.sh"

# 5. Load tables menu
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
