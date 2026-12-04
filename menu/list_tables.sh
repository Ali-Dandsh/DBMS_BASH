
list_tables() {

    local table_path
    local -a tables=()

    # 1: Check if Zenity is installed
    if ! command -v zenity &> /dev/null; then
        echo "Error: Zenity is not installed." >&2
        return 1
    fi

    # 2: Check if a database is connected
    if [[ -z "$CURRENT_DB" || -z "$CURRENT_DB_PATH" || ! -d "$CURRENT_DB_PATH" ]]; then
        zenity --error \
            --title="List Tables" \
            --text="No database is connected."
        return 1
    fi

    # 3: Get all table directories
    for table_path in "$CURRENT_DB_PATH"/*/
    do
        if [[ -d "$table_path" ]]; then
            tables+=("$(basename "$table_path")")
        fi
    done

    # 4: Check if the database contains tables
    if [[ ${#tables[@]} -eq 0 ]]; then
        zenity --info \
            --title="List Tables" \
            --text="No tables found in database: $CURRENT_DB"
        return 0
    fi

    # 5: Display table names
    printf '%s\n' "${tables[@]}" | zenity --text-info \
        --title="Tables in Database: $CURRENT_DB" \
        --width=400 \
        --height=300
}
