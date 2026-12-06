
#!/bin/bash

drop_table() {

    local table_name
    local table_path
    local db
    local -a tables=()

    # 1: Check Zenity and database connection
    if ! command -v zenity &> /dev/null; then
        echo "Error: Zenity is not installed." >&2
        return 1
    fi

    if [[ -z "$CURRENT_DB_PATH" || ! -d "$CURRENT_DB_PATH" ]]; then
        zenity --error --title="Drop Table" --text="No database is connected."
        return 1
    fi

    # 2: Check database permissions
    if [[ ! -r "$CURRENT_DB_PATH" || ! -w "$CURRENT_DB_PATH" || ! -x "$CURRENT_DB_PATH" ]]; then
        zenity --error --text="You don't have permission to drop tables."
        return 1
    fi

    # 3: Get available tables
    for db in "$CURRENT_DB_PATH"/*/; do
        [[ -d "$db" && ! -L "$db" ]] && tables+=("$(basename "$db")")
    done

    if [[ ${#tables[@]} -eq 0 ]]; then
        zenity --info --title="Drop Table" --text="No tables available."
        return 0
    fi

    # 4: Select table
    if ! table_name=$(zenity --list \
        --title="Drop Table" \
        --text="Select a table to drop:" \
        --column="Table Name" "${tables[@]}"); then
        return 0
    fi

    if [[ -z "$table_name" ]]; then
        zenity --error --title="Drop Table" --text="No table was selected."
        return 0
    fi

    table_path="$CURRENT_DB_PATH/$table_name"

    # 5: Confirm deletion
    if ! zenity --question \
        --title="Confirm Drop" \
        --text="Are you sure you want to permanently delete '$table_name' and all its data?"; then
        return 0
    fi

    # 6: Delete table folder
    if rm -r -- "$table_path"; then
        zenity --info --title="Drop Table" \
            --text="Table '$table_name' dropped successfully."
        echo "Table '$table_name' dropped successfully."
        return 0
    else
        zenity --error --title="Drop Table" \
            --text="Failed to drop table '$table_name'."
        return 1
    fi
}
