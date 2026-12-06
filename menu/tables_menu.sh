
#!/bin/bash

# Load table operations
source "$PROJECT_ROOT/menu/create_table.sh"
source "$PROJECT_ROOT/menu/list_tables.sh"
source "$PROJECT_ROOT/menu/select_from_table.sh"
source "$PROJECT_ROOT/menu/drop_table.sh"
source "$PROJECT_ROOT/menu/insert_into_table.sh"
source "$PROJECT_ROOT/menu/update_table.sh"
source "$PROJECT_ROOT/menu/delete_from_table.sh"


tables_menu() {

    local option

    # 1: Check database connection
    if [[ -z "$CURRENT_DB" || -z "$CURRENT_DB_PATH" || ! -d "$CURRENT_DB_PATH" ]]; then
        zenity --error \
            --title="Tables Menu" \
            --text="No database is connected."
        return 1
    fi

    # 2: Check Zenity
    if ! command -v zenity &> /dev/null; then
        echo "Error: Zenity is not installed." >&2
        return 1
    fi

    # 3: Tables Menu
    while true; do

        option=$(zenity --list \
            --title="Tables Menu" \
            --text="Connected Database: $CURRENT_DB\nChoose an operation:" \
            --column="Available Operations" \
            "Create Table" \
            "List Tables" \
            "Select From Table" \
            "Insert Into Table" \
            "Update Table" \
            "Delete From Table" \
            "Drop Table" \
            "Back to Database Menu")

        # Handle Cancel
        [[ $? -ne 0 ]] && break

        case "$option" in

            "Create Table")
                create_table
                ;;

            "List Tables")
                list_tables
                ;;

            "Select From Table")
                select_from_table
                ;;

            "Insert Into Table")
                insert_into_table
                ;;

            "Update Table")
                update_table
                ;;

            "Delete From Table")
                delete_from_table
                ;;

            "Drop Table")
                drop_table
                ;;

            "Back to Database Menu")
                break
                ;;

        esac

    done
}
