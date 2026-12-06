
#!/bin/bash

# Update flow:
# 1. Check the database and select a table.
# 2. Read metadata and choose what to update.
# 3. Validate the new value and optional WHERE condition.
# 4. Update matching rows in a temporary file.
# 5. Check primary keys and replace the table data.
# 6. Report the result.


# Compare two integer strings without Bash arithmetic overflow.
# Result: -1 if first < second, 0 if equal, 1 if first > second.
compare_integers() {

    local a="$1"
    local b="$2"
    local sign_a=1
    local sign_b=1

    if [[ "$a" == -* ]]; then
        sign_a=-1
        a="${a#-}"
    fi

    if [[ "$b" == -* ]]; then
        sign_b=-1
        b="${b#-}"
    fi

    # Remove leading zeros
    a="${a#"${a%%[!0]*}"}"
    b="${b#"${b%%[!0]*}"}"

    [[ -z "$a" ]] && a="0"
    [[ -z "$b" ]] && b="0"

    [[ "$a" == "0" ]] && sign_a=1
    [[ "$b" == "0" ]] && sign_b=1

    if (( sign_a != sign_b )); then
        (( sign_a < sign_b )) && echo -1 || echo 1
        return
    fi

    local result=0

    if (( ${#a} < ${#b} )); then
        result=-1
    elif (( ${#a} > ${#b} )); then
        result=1
    elif [[ "$a" < "$b" ]]; then
        result=-1
    elif [[ "$a" > "$b" ]]; then
        result=1
    fi

    if (( sign_a == -1 )); then
        result=$((result * -1))
    fi

    echo "$result"
}


update_table() {

    local table_name
    local table_path
    local metadata_file
    local rows_file
    local db
    local column_name
    local column_type
    local key
    local condition_column
    local condition_type
    local condition_value
    local operator
    local update_column
    local update_type
    local new_value
    local condition_index=-1
    local update_index=-1
    local pk_index=-1
    local row
    local field
    local comparison
    local mode
    local matched
    local updated=0
    local temp_file
    local i
    local pk_value

    local -a tables=()
    local -a column_names=()
    local -a column_types=()
    local -a fields=()

    # Used to validate primary key uniqueness
    local -A seen_pk=()

    # 1. Check Zenity and database connection
    if ! command -v zenity &> /dev/null; then
        echo "Error: Zenity is not installed." >&2
        return 1
    fi

    if [[ -z "$CURRENT_DB" || ! -d "$CURRENT_DB_PATH" ]]; then
        zenity --error --text="No database is connected."
        return 1
    fi

    # 2. Get available tables
    for db in "$CURRENT_DB_PATH"/*/; do
        [[ -d "$db" && ! -L "$db" ]] &&
            tables+=("$(basename "$db")")
    done

    if [[ ${#tables[@]} -eq 0 ]]; then
        zenity --info --text="No tables found."
        return 0
    fi

    # 3. Select table
    table_name=$(zenity --list \
        --title="Update Table" \
        --text="Select a table:" \
        --column="Tables" "${tables[@]}") || return 0

    if [[ -z "$table_name" ]]; then
        zenity --error --text="No table was selected."
        return 0
    fi

    table_path="$CURRENT_DB_PATH/$table_name"
    metadata_file="$table_path/Metadata"
    rows_file="$table_path/tableRows"

    if [[ ! -f "$metadata_file" || ! -f "$rows_file" ||
          ! -r "$metadata_file" || ! -r "$rows_file" ||
          ! -w "$rows_file" ]]; then
        zenity --error --text="Invalid table files or insufficient permissions."
        return 1
    fi

    # 4. Read metadata
    while IFS=: read -r column_name column_type key; do

        [[ -z "$column_name" ]] && continue

        if [[ "$column_type" != "int" && "$column_type" != "str" ]]; then
            zenity --error --text="Unsupported column type: $column_type"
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
        zenity --error --text="No columns found in metadata."
        return 1
    fi

    # 5. Choose update mode
    mode=$(zenity --list \
        --title="Update Mode" \
        --text="Choose how you want to update the table:" \
        --column="Operation" \
        "Update All Rows" \
        "Update Using WHERE") || return 0

    if [[ "$mode" != "Update All Rows" && "$mode" != "Update Using WHERE" ]]; then
        return 0
    fi

    # 6. Select column to update
    update_column=$(zenity --list \
        --title="SET Column" \
        --text="Select the column you want to update:" \
        --column="Columns" "${column_names[@]}") || return 0

    for ((i=0; i<${#column_names[@]}; i++)); do
        if [[ "${column_names[$i]}" == "$update_column" ]]; then
            update_index=$i
            update_type="${column_types[$i]}"
            break
        fi
    done

    if (( update_index == -1 )); then
        zenity --error --text="Invalid update column."
        return 1
    fi

    # 7. Enter the new value
    new_value=$(zenity --entry \
        --title="New Value" \
        --text="Enter the new value for $update_column:") || return 0

    if [[ -z "${new_value//[[:space:]]/}" || "$new_value" == *"|"* ||
          "$new_value" == *"\\"* || "$new_value" == *[[:cntrl:]]* ]]; then
        zenity --error --text="Invalid value. Empty values, | and \\ are not allowed."
        return 1
    fi

    if [[ "$update_type" == "int" &&
          ! "$new_value" =~ ^(0|-?[1-9][0-9]{0,14})$ ]]; then
        zenity --error --text="New value must be an integer (up to 15 digits, no leading zeros)."
        return 1
    fi

    # 8. Prepare WHERE condition if requested
    if [[ "$mode" == "Update Using WHERE" ]]; then

        condition_column=$(zenity --list \
            --title="WHERE Condition" \
            --text="Select the condition column:" \
            --column="Columns" "${column_names[@]}") || return 0

        for ((i=0; i<${#column_names[@]}; i++)); do
            if [[ "${column_names[$i]}" == "$condition_column" ]]; then
                condition_index=$i
                condition_type="${column_types[$i]}"
                break
            fi
        done

        if (( condition_index == -1 )); then
            zenity --error --text="Invalid condition column."
            return 1
        fi

        if [[ "$condition_type" == "int" ]]; then
            operator=$(zenity --list \
                --title="WHERE Operator" \
                --column="Operators" "=" "!=" ">" "<" ">=" "<=") || return 0
        else
            operator=$(zenity --list \
                --title="WHERE Operator" \
                --column="Operators" "=" "!=") || return 0
        fi

        condition_value=$(zenity --entry \
            --title="WHERE Value" \
            --text="Enter the condition value:") || return 0

        if [[ -z "${condition_value//[[:space:]]/}" ||
              "$condition_value" == *"|"* ||
              "$condition_value" == *"\\"* ||
              "$condition_value" == *[[:cntrl:]]* ]]; then
            zenity --error --text="Invalid condition value."
            return 1
        fi

        if [[ "$condition_type" == "int" &&
              ! "$condition_value" =~ ^(0|-?[1-9][0-9]{0,14})$ ]]; then
            zenity --error --text="Condition value must be an integer (up to 15 digits, no leading zeros)."
            return 1
        fi

    elif [[ "$mode" == "Update All Rows" ]]; then

        if ! zenity --question \
            --title="Confirm Update" \
            --text="Are you sure you want to update ALL rows in $table_name?"; then
            return 0
        fi

    else
        return 0
    fi

    # 9. Create temporary file
    temp_file=$(mktemp "$table_path/.tableRows.XXXXXX") || {
        zenity --error --text="Could not create temporary file."
        return 1
    }

    # 10. Read and update rows
    while IFS= read -r row || [[ -n "$row" ]]; do

        [[ -z "$row" ]] && continue

        IFS='|' read -r -a fields <<< "$row"

        if [[ ${#fields[@]} -ne ${#column_names[@]} ]]; then
            rm -f -- "$temp_file"
            zenity --error --text="Invalid row format. Update cancelled."
            return 1
        fi

        # Validate integer fields
        for ((i=0; i<${#column_names[@]}; i++)); do
            if [[ "${column_types[$i]}" == "int" &&
                  ! "${fields[$i]}" =~ ^-?[0-9]+$ ]]; then
                rm -f -- "$temp_file"
                zenity --error --text="Invalid integer data in existing table rows."
                return 1
            fi
        done

        matched=0

        if [[ "$mode" == "Update All Rows" ]]; then
            matched=1
        else
            field="${fields[$condition_index]}"

            if [[ "$condition_type" == "int" ]]; then

                comparison=$(compare_integers "$field" "$condition_value")

                case "$operator" in
                    "=")  (( comparison == 0 )) && matched=1 ;;
                    "!=") (( comparison != 0 )) && matched=1 ;;
                    ">")  (( comparison > 0 )) && matched=1 ;;
                    "<")  (( comparison < 0 )) && matched=1 ;;
                    ">=") (( comparison >= 0 )) && matched=1 ;;
                    "<=") (( comparison <= 0 )) && matched=1 ;;
                esac

            else

                case "$operator" in
                    "=")  [[ "$field" == "$condition_value" ]] && matched=1 ;;
                    "!=") [[ "$field" != "$condition_value" ]] && matched=1 ;;
                esac

            fi
        fi

        if (( matched )); then
            fields[$update_index]="$new_value"
            ((updated++))
        fi

        # Check primary key uniqueness in the final result
        if (( pk_index != -1 )); then

            pk_value="${fields[$pk_index]}"

            if [[ -z "$pk_value" || ${seen_pk[$pk_value]+exists} ]]; then
                rm -f -- "$temp_file"
                zenity --error --text="Duplicate or empty primary key. Update cancelled."
                return 1
            fi

            seen_pk["$pk_value"]=1
        fi

        # Write updated or unchanged row
        if ! (IFS='|'; printf '%s\n' "${fields[*]}") >> "$temp_file"; then
            rm -f -- "$temp_file"
            zenity --error --text="Failed to write temporary table data."
            return 1
        fi

    done < "$rows_file"

    # 11. Replace original file safely
    if ! chmod --reference="$rows_file" "$temp_file" ||
       ! mv -f -- "$temp_file" "$rows_file"; then
        rm -f -- "$temp_file"
        zenity --error --text="Failed to update table."
        return 1
    fi

    # 12. Display result
    if (( updated == 0 )); then
        zenity --info --text="No rows were updated. No matching records found."
    else
        zenity --info --text="Successfully updated $updated row(s)."
    fi
}

