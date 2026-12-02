

# Connect to an existing database
connect_db() {

    local DB_DATA_DIR="$PROJECT_ROOT/DB_DATA"
    local db_path
    local db_name
    local -a databases=()

    # Zenity check
    if ! command -v zenity &> /dev/null; then
        echo "Error: Zenity is not installed." >&2
        return 1
    fi

    # 1: Check if database directory exist
    if [[ ! -d "$DB_DATA_DIR" ]]; then
        zenity --error --text="Database storage directory does not exist."
        return 1
    fi

    # 2: Get available dbs
    for db_path in "$DB_DATA_DIR"/*/
    do
        if [[ -d "$db_path" ]]; then
            databases+=("$(basename "$db_path")")
        fi
    done

    # 3: Check if there is available db
    if [[ ${#databases[@]} -eq 0 ]]; then
        zenity --info --text="No databases available."
        return 1
    fi

}

