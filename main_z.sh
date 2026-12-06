
#!/bin/bash

# ==========================================
# Bash DBMS - Main Application
# ==========================================

# 1. Define project root
PROJECT_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1

# 2. Check Zenity
if ! command -v zenity &> /dev/null; then
    echo "Error: Zenity is not installed."
    exit 1
fi

# 3. Check project directories
for dir in menu sql_query DB_DATA; do
    if [[ ! -d "$PROJECT_ROOT/$dir" ]]; then
        zenity --error \
            --title="Bash DBMS" \
            --text="Required directory not found: $dir"
        exit 1
    fi
done

# 4. Load database operations
source "$PROJECT_ROOT/menu/create_db.sh"
source "$PROJECT_ROOT/menu/list_db.sh"
source "$PROJECT_ROOT/menu/connect_db.sh"
source "$PROJECT_ROOT/menu/drop_db.sh"

# 5. Load tables menu
source "$PROJECT_ROOT/menu/tables_menu.sh"


# ==========================================
# Database Menu
# ==========================================

database_menu() {

    local option

    while true; do

        option=$(zenity --list \
            --title="Bash DBMS - Database Menu" \
            --text="Choose a database operation:" \
            --column="Available Operations" \
            "Create Database" \
            "List Available Databases" \
            "Connect To Database" \
            "Drop Database" \
            "Back to Main Menu")

        # Handle Cancel
        [[ $? -ne 0 ]] && break

        case "$option" in

            "Create Database")
                create_db
                ;;

            "List Available Databases")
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

            "Back to Main Menu")
                break
                ;;

        esac

    done
}


# ==========================================
# SQL Query Mode
# ==========================================

sql_query_menu() {

    local option

    while true; do

        option=$(zenity --list \
            --title="Bash DBMS - SQL Query" \
            --text="Choose how to work with SQL queries:" \
            --column="Options" \
            "Open SQL Query Directory" \
            "Back to Main Menu") || break

        case "$option" in

            "Open SQL Query Directory")
                if [[ -d "$PROJECT_ROOT/sql_query" ]]; then
                    xdg-open "$PROJECT_ROOT/sql_query" &>/dev/null &
                else
                    zenity --error --text="SQL Query directory not found."
                fi
                ;;

            "Back to Main Menu")
                break
                ;;

        esac

    done
}


# ==========================================
# Main Menu
# ==========================================

main_menu() {

    local option

    while true; do

        option=$(zenity --list \
            --title="Welcome to Bash DBMS" \
            --text="Welcome to our Bash-DBMS!\nChoose your interactive mode:" \
            --column="Available Modes" \
            "Menu" \
            "SQL Query" \
            "Exit")

        # Handle Cancel
        [[ $? -ne 0 ]] && break

        case "$option" in

            "Menu")
                database_menu
                ;;

            "SQL Query")
                sql_query_menu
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


