
#!/bin/bash

# Get project root directory
PROJECT_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1

# Check Zenity
if ! command -v zenity &> /dev/null; then
    echo "Error: Zenity is not installed." >&2
    exit 1
fi

# Check project folders
for dir in "$PROJECT_ROOT/menu" "$PROJECT_ROOT/sql_query" "$PROJECT_ROOT/DB_DATA"; do
    if [[ ! -d "$dir" ]]; then
        zenity --error --title="Error" --text="Missing directory: $dir"
        exit 1
    fi
done

# Load menu functions
source "$PROJECT_ROOT/menu/create_db.sh"
source "$PROJECT_ROOT/menu/list_db.sh"
source "$PROJECT_ROOT/menu/connect_db.sh"
source "$PROJECT_ROOT/menu/drop_db.sh"

# Main Menu
while true; do

    way=$(zenity --list \
        --title="Bash DBMS" \
        --text="Welcome to Bash DBMS. Choose your mode:" \
        --column="Available Modes" \
        "Database Menu" "SQL Query" "Exit")

    # Handle Cancel
    [[ $? -ne 0 ]] && break

    case "$way" in

        "Database Menu")
            while true; do

                option=$(zenity --list \
                    --title="Database Management" \
                    --text="Choose an operation:" \
                    --column="Database Operations" \
                    "Create Database" \
                    "List Databases" \
                    "Connect To Database" \
                    "Drop Database" \
                    "Back")

                [[ $? -ne 0 ]] && break

                case "$option" in
                    "Create Database")
                        create_db
                        ;;
                    "List Databases")
                        list_db
                        ;;
                    "Connect To Database")
                        connect_db
                        ;;
                    "Drop Database")
                        drop_db
                        ;;
                    "Back")
                        break
                        ;;
                esac

            done
            ;;

        "SQL Query")
            zenity --info \
                --title="SQL Query" \
                --text="SQL Query mode will start here."

            # Add your SQL Query function here later
            ;;

        "Exit")
            if zenity --question \
                --title="Exit" \
                --text="Are you sure you want to exit?"; then
                zenity --info --title="Goodbye" \
                    --text="Thank you for using Bash DBMS!"
                break
            fi
            ;;

    esac
done

exit 0
