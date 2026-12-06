#!/usr/bin/bash

# ==========================================
# Bash DBMS - Terminal Mode
# ==========================================

# 1. Define project root
PROJECT_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
cd "$PROJECT_ROOT" || exit 1

# 2. Load shared helpers and terminal dialog handling
for file in utils/common.sh utils/zenity_fallback.sh; do
    if [[ ! -f "$PROJECT_ROOT/$file" ]]; then
        echo "Error: required file not found: $file" >&2
        exit 1
    fi
    if ! source "$PROJECT_ROOT/$file"; then
        echo "Error: could not load $file." >&2
        exit 1
    fi
done

# 3. Prepare database storage
if ! setup_db_data "$PROJECT_ROOT/DB_DATA"; then
    echo "Error: cannot prepare the DB_DATA directory. Check its permissions." >&2
    exit 1
fi

CURRENT_DB=""
CURRENT_DB_PATH=""

# 4. Load database operations
source "$PROJECT_ROOT/menu/create_db.sh"
source "$PROJECT_ROOT/menu/list_db.sh"
source "$PROJECT_ROOT/menu/connect_db.sh"
source "$PROJECT_ROOT/menu/drop_db.sh"
source "$PROJECT_ROOT/menu/tables_menu.sh"

# 5. Show the terminal menu
echo "--------------------------------------------------------------"
echo "Welcome To our Bash-DBMS (terminal mode)"
echo "Choose 0 or q to cancel a menu, or press Ctrl+D at a prompt."
echo "--------------------------------------------------------------"

PS3="Choose an operation (number): "
select option in "Create Database" "List Databases" "Connect To Database" "Drop Database" "Exit"; do
    if [[ "$REPLY" == "0" || "$REPLY" == "q" || "$REPLY" == "Q" ]]; then
        break
    fi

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
            break
            ;;
        *)
            echo "Invalid option."
            ;;
    esac
done

echo "See you later, Goodbye!"
exit 0
