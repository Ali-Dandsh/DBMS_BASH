
create_table() {

    local table_name
    local table_path
    local num_columns
    local column_name
    local column_type
    local existing_name
    local primary_key=""
    local i

    local -a column_names=()
    local -a column_types=()

    # 1: Check if Zenity is installed
    if ! command -v zenity &> /dev/null; then
        echo "Error: Zenity is not installed." >&2
        return 1
    fi

    # 2: Check if a database is connected
    if [[ -z "$CURRENT_DB" || -z "$CURRENT_DB_PATH" || ! -d "$CURRENT_DB_PATH" ]]; then
        zenity --error \
            --title="Create Table" \
            --text="No database is connected."
        return 1
    fi

    # 3: Check database permissions
    if [[ ! -r "$CURRENT_DB_PATH" || ! -w "$CURRENT_DB_PATH" || ! -x "$CURRENT_DB_PATH" ]]; then
        zenity --error \
            --title="Create Table" \
            --text="You don't have permission to create tables in this database."
        return 1
    fi

    # 4: Enter table name
    if ! table_name=$(zenity --entry \
        --title="Create Table" \
        --text="Enter the new table name:"); then
        return 0
    fi

    # 5: Validate table name
    if [[ -z "$table_name" ]]; then
        zenity --error --text="Table name cannot be empty."
        return 1
    fi

    if [[ ! "$table_name" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]]; then
        zenity --error \
            --text="Invalid table name. Use letters, numbers and underscores only. The name must start with a letter or underscore."
        return 1
    fi

    table_path="$CURRENT_DB_PATH/$table_name"

    # 6: Check if table already exists
    if [[ -e "$table_path" || -L "$table_path" ]]; then
        zenity --error \
            --text="Table '$table_name' already exists."
        return 1
    fi

}