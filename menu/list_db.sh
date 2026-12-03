#!/bin/bash
# List all available databases
list_db() {

    local DB_DATA_DIR="$PROJECT_ROOT/DB_DATA"
    local -a databases=()

    # 1: Check Zenity and database directory
    if ! command -v zenity &> /dev/null; then
        echo "Error: Zenity is not installed." >&2
        return 1
    fi

    if [[ ! -d "$DB_DATA_DIR" || ! -r "$DB_DATA_DIR" ]]; then
        zenity --error --title="Error" \
            --text="Database directory does not exist or cannot be read."
        return 1
    fi

    # 2: Get database directories
    for db in "$DB_DATA_DIR"/*/; do
        [[ -d "$db" ]] && databases+=("$(basename "$db")")
    done

    # 3: Check if databases exist
    if [[ ${#databases[@]} -eq 0 ]]; then
        zenity --info --title="Databases" \
            --text="No databases found."
        return 0
    fi

    # 4: Display databases
    zenity --list \
        --title="Available Databases" \
        --text="All databases in the system:" \
        --column="Database Name" \
        "${databases[@]}"

    return 0
}
