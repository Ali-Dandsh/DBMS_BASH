
#!/bin/bash

insert_into_table() {

    local table_name
    local table_path
    local metadata_file
    local rows_file
    local column_name
    local column_type
    local key
    local value
    local existing_row
    local existing_key
    local pk_index=-1
    local i
    local db

    local -a tables=()
    local -a column_names=()
    local -a column_types=()
    local -a values=()
    local -a row_values=()

    # 1: Check Zenity and database connection
    if ! command -v zenity &> /dev/null; then
        echo "Error: Zenity is not installed." >&2
        return 1
    fi

    if [[ -z "$CURRENT_DB_PATH" || ! -d "$CURRENT_DB_PATH" ]]; then
        zenity --error --text="No database is connected."
        return 1
    fi

    if [[ ! -r "$CURRENT_DB_PATH" || ! -x "$CURRENT_DB_PATH" ]]; then
        zenity --error --text="Cannot read database directory."
        return 1
    fi

    # 2: Get available tables
    for db in "$CURRENT_DB_PATH"/*/; do
        [[ -d "$db" && ! -L "$db" ]] && tables+=("$(basename "$db")")
    done

    if [[ ${#tables[@]} -eq 0 ]]; then
        zenity --info --text="No tables available."
        return 0
    fi

    # 3: Select table
    if ! table_name=$(zenity --list \
        --title="Insert Into Table" \
        --text="Select a table:" \
        --column="Table Name" "${tables[@]}"); then
        return 0
    fi

    if [[ -z "$table_name" ]]; then
        zenity --error --text="No table was selected."
        return 0
    fi

    table_path="$CURRENT_DB_PATH/$table_name"
    metadata_file="$table_path/Metadata"
    rows_file="$table_path/tableRows"

    if [[ ! -f "$metadata_file" || ! -f "$rows_file" ||
          ! -r "$metadata_file" || ! -r "$rows_file" || ! -w "$rows_file" ]]; then
        zenity --error --text="Table files are missing or inaccessible."
        return 1
    fi

    # 4: Read metadata
    while IFS=: read -r column_name column_type key; do
        [[ -z "$column_name" ]] && continue

        if [[ "$column_type" != "int" && "$column_type" != "str" ]]; then
            zenity --error --text="Unsupported datatype in Metadata."
            return 1
        fi

        column_names+=("$column_name")
        column_types+=("$column_type")

        if [[ "$key" == "PK" ]]; then
            if (( pk_index != -1 )); then
                zenity --error --text="Multiple primary keys are not supported."
                return 1
            fi
            pk_index=$((${#column_names[@]} - 1))
        fi
    done < "$metadata_file"

    if [[ ${#column_names[@]} -eq 0 ]]; then
        zenity --error --text="No columns found in Metadata."
        return 1
    fi

    # 5: Enter values
    for ((i=0; i<${#column_names[@]}; i++)); do

        if ! value=$(zenity --entry \
            --title="Insert Row" \
            --text="Enter value for '${column_names[$i]}' (${column_types[$i]}):"); then
            return 0
        fi

        if [[ -z "${value//[[:space:]]/}" ]]; then
            zenity --error --text="Value cannot be empty."
            return 1
        fi

        if [[ "$value" == *"|"* || "$value" == *"\\"* || "$value" == *[[:cntrl:]]* ]]; then
            zenity --error --text="The characters | and \\ are not allowed in a value."
            return 1
        fi

        if [[ "${column_types[$i]}" == "int" && ! "$value" =~ ^(0|-?[1-9][0-9]{0,14})$ ]]; then
            zenity --error --text="'${column_names[$i]}' must contain an integer (up to 15 digits, no leading zeros)."
            return 1
        fi

        values+=("$value")
    done

    # 6: Check primary key uniqueness
    if (( pk_index >= 0 )); then
        while IFS= read -r existing_row; do
            [[ -z "$existing_row" ]] && continue
            IFS='|' read -r -a row_values <<< "$existing_row"

            if [[ "${row_values[$pk_index]-}" == "${values[$pk_index]}" ]]; then
                zenity --error --text="Primary key value already exists."
                return 1
            fi
        done < "$rows_file"
    fi

    # 7: Insert row
    if ((${#values[@]} > 0)); then
        local IFS='|'
        if ! printf '%s\n' "${values[*]}" >> "$rows_file"; then
            zenity --error --text="Failed to insert row."
            return 1
        fi
    fi

    zenity --info --title="Insert Into Table" \
        --text="A new row was inserted successfully into '$table_name'."
    return 0
}
