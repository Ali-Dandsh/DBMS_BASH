
drop_db() {

    local DB_DATA_DIR="$PROJECT_ROOT/DB_DATA"
    local db_path
    local db_name
    local -a databases=()

    if ! command -v zenity &> /dev/null; then
        echo "Error: Zenity is not installed." >&2
        return 1
    fi

    # Check if database directory exists
    if [[ ! -d "$DB_DATA_DIR" ]]; then
        zenity --error --text="Database storage directory does not exist."
        return 1
    fi

    # Get available databases
    for db_path in "$DB_DATA_DIR"/*/
    do
        if [[ -d "$db_path" ]]; then
            databases+=("$(basename "$db_path")")
        fi
    done

    # Check if there are available databases
    if [[ ${#databases[@]} -eq 0 ]]; then
        zenity --info --text="No databases available."
        return 1
    fi

    # Display databases and select one
    if ! db_name=$(zenity --list \
        --title="Drop Database" \
        --text="Select the database you want to delete:" \
        --column="Database Name" \
        "${databases[@]}"); then
        return 0
    fi

    if [[ -z "$db_name" ]]; then
        return 0
    fi

    
    # Verify that the selected database still exists
    db_path="$DB_DATA_DIR/$db_name"

    if [[ ! -d "$db_path" ]]; then
        zenity --error --text="Selected database does not exist."
        return 1
    fi

    # Confirm deletion
    if ! zenity --question \
        --title="Confirm Database Deletion" \
        --text="Are you sure you want to permanently delete '$db_name'?"; then
        return 0
    fi

    # Delete the selected database
    if rm -r -- "$db_path"; then

        # Clear connection if active
        if [[ "$CURRENT_DB" == "$db_name" ]]; then
            CURRENT_DB=""
            CURRENT_DB_PATH=""
        fi

        zenity --info \
            --title="Database Deleted" \
            --text="Database '$db_name' was deleted successfully."

    else
        zenity --error \
            --title="Deletion Failed" \
            --text="Could not delete database '$db_name'."
        return 1
    fi
}
