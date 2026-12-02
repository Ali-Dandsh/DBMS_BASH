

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

    # 4: Display dbs and let the user select one
    if ! db_name=$(zenity --list \
        --title="Connect to Database" \
        --text="Select a database:" \
        --column="Database Name" \
        "${databases[@]}"); then
        return 2
    fi

    # 5: cancel
    if [[ -z "$db_name" ]]; then
        return 2
    fi

    # 6: Verify selected dbs
    if [[ ! -d "$DB_DATA_DIR/$db_name" ]]; then
        zenity --error --text="Selected database does not exist."
        return 1
    fi

    if [[ ! -r "$DB_DATA_DIR/$db_name" || ! -x "$DB_DATA_DIR/$db_name" ]]; then
        zenity --error --text="You don't have permission to access this database."
        return 1
    fi

    # 7: Save the current database name and path
    CURRENT_DB="$db_name"
    CURRENT_DB_PATH="$DB_DATA_DIR/$db_name"

    zenity --info \
        --title="Connection Successful" \
        --text="Connected to database: $CURRENT_DB"

    echo "Current Database: $CURRENT_DB"

    return 0
}

