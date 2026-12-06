
#!/bin/bash

delete_from_table() {

    local table_name
    local table_path
    local metadata_file
    local rows_file
    local temp_file
    local column_name
    local column_type
    local condition_column
    local condition_type
    local condition_value
    local operator
    local line
    local i
    local index=-1
    local deleted=0
    local matched
    local db
    local -a tables=()
    local -a column_names=()
    local -a column_types=()
    local -a fields=()

    # 1: Check Zenity and database connection
    if ! command -v zenity &> /dev/null; then
        echo "Error: Zenity is not installed." >&2
        return 1
    fi

    if [[ -z "$CURRENT_DB_PATH" || ! -d "$CURRENT_DB_PATH" ]]; then
        zenity --error --text="No database is connected."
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
        --title="Delete From Table" \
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
    done < "$metadata_file"

    if [[ ${#column_names[@]} -eq 0 ]]; then
        zenity --error --text="No columns found in Metadata."
        return 1
    fi

    # 5: Choose deletion mode
    local mode
    if ! mode=$(zenity --list --radiolist \
        --title="Delete Rows" \
        --text="Choose deletion method:" \
        --column="Select" --column="Method" --print-column=2 \
        TRUE "Delete All Rows" \
        FALSE "Delete Using WHERE"); then
        return 0
    fi

    # 6: Delete all rows
    if [[ "$mode" == "Delete All Rows" ]]; then

        if ! zenity --question --title="Confirm Delete" \
            --text="Are you sure you want to delete ALL rows from '$table_name'?"; then
            return 0
        fi

        if ! : > "$rows_file"; then
            zenity --error --text="Failed to clear table data."
            return 1
        fi

        zenity --info --text="All rows deleted successfully."
        return 0
    fi

    # 7: Select condition column
    if ! condition_column=$(zenity --list \
        --title="WHERE Condition" \
        --text="Select a column:" \
        --column="Column Name" "${column_names[@]}"); then
        return 0
    fi

    for ((i=0; i<${#column_names[@]}; i++)); do
        if [[ "${column_names[$i]}" == "$condition_column" ]]; then
            index=$i
            condition_type="${column_types[$i]}"
            break
        fi
    done

    if (( index < 0 )); then
        zenity --error --text="Invalid column."
        return 1
    fi

    # 8: Choose operator
    if [[ "$condition_type" == "int" ]]; then
        operator=$(zenity --list \
            --title="Operator" \
            --text="Choose comparison operator:" \
            --column="Operator" "=" "!=" ">" "<" ">=" "<=") || return 0
    else
        operator=$(zenity --list \
            --title="Operator" \
            --text="Choose comparison operator:" \
            --column="Operator" "=" "!=") || return 0
    fi

    if [[ -z "$operator" ]]; then
        zenity --error --text="No operator was selected."
        return 1
    fi

    # 9: Enter condition value
    if ! condition_value=$(zenity --entry \
        --title="WHERE Condition" \
        --text="Enter value for '$condition_column':"); then
        return 0
    fi

    if [[ -z "${condition_value//[[:space:]]/}" || "$condition_value" == *"|"* || "$condition_value" == *"\\"* || "$condition_value" == *[[:cntrl:]]* ]]; then
        zenity --error --text="Invalid condition value."
        return 1
    fi

    if [[ "$condition_type" == "int" && ! "$condition_value" =~ ^(0|-?[1-9][0-9]{0,14})$ ]]; then
        zenity --error --text="Condition value must be an integer (up to 15 digits, no leading zeros)."
        return 1
    fi

    # 10: Prepare temporary file
    temp_file=$(mktemp "$table_path/.tableRows.XXXXXX") || {
        zenity --error --text="Cannot create temporary file."
        return 1
    }

    # 11: Filter rows
    while IFS= read -r line || [[ -n "$line" ]]; do
        IFS='|' read -r -a fields <<< "$line"
        matched=0

        if [[ ${#fields[@]} -ne ${#column_names[@]} ]]; then
            rm -f -- "$temp_file"
            zenity --error --text="Invalid row format. No changes were saved."
            return 1
        fi

        local field="${fields[$index]}"

        if [[ "$condition_type" == "int" ]]; then
            if [[ ! "$field" =~ ^-?[0-9]+$ ]]; then
                rm -f -- "$temp_file"
                zenity --error --text="Invalid integer data found. No changes were saved."
                return 1
            fi

            case "$operator" in
                "=")  [[ "$field" == "$condition_value" ]] && matched=1 ;;
                "!=") [[ "$field" != "$condition_value" ]] && matched=1 ;;
                *)    awk -v a="$field" -v b="$condition_value" -v op="$operator" \
                      'BEGIN { if ((op==">" && a>b) || (op=="<" && a<b) || (op==">=" && a>=b) || (op=="<=" && a<=b)) exit 0; exit 1 }' && matched=1 ;;
            esac
        else
            case "$operator" in
                "=")  [[ "$field" == "$condition_value" ]] && matched=1 ;;
                "!=") [[ "$field" != "$condition_value" ]] && matched=1 ;;
            esac
        fi

        if (( matched )); then
            ((deleted++))
        else
            printf '%s\n' "$line" >> "$temp_file" || {
                rm -f -- "$temp_file"
                zenity --error --text="Failed to write temporary data."
                return 1
            }
        fi

    done < "$rows_file"

    # 12: Replace original file
    if ! cat "$temp_file" > "$rows_file"; then
        rm -f -- "$temp_file"
        zenity --error --text="Failed to update table data."
        return 1
    fi

    rm -f -- "$temp_file"

    zenity --info --title="Delete From Table" \
        --text="$deleted row(s) deleted successfully from '$table_name'."

    return 0
}
