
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


    # 7: Enter number of columns
    if ! num_columns=$(zenity --entry \
        --title="Create Table" \
        --text="How many columns do you want?" \
        --entry-text="3"); then
        return 0
    fi

    if [[ ! "$num_columns" =~ ^[1-9][0-9]*$ ]]; then
        zenity --error \
            --text="Please enter a valid positive integer."
        return 1
    fi

    # Limit the number of columns to 50
    if (( ${#num_columns} > 2 )) || (( num_columns > 50 )); then
        zenity --error \
            --text="The maximum number of columns is 50."
        return 1
    fi

    # 8: Collect column information
    for ((i=1; i<=num_columns; i++))
    do

        # Enter column name
        if ! column_name=$(zenity --entry \
            --title="Column $i" \
            --text="Enter column $i name:"); then
            return 0
        fi

        # Validate column name
        if [[ -z "$column_name" || ! "$column_name" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]]; then
            zenity --error \
                --text="Invalid column name."
            return 1
        fi

        # Check for duplicate column names
        for existing_name in "${column_names[@]}"
        do
            if [[ "$existing_name" == "$column_name" ]]; then
                zenity --error \
                    --text="Column '$column_name' already exists."
                return 1
            fi
        done

        # Choose column datatype
        if ! column_type=$(zenity --list --radiolist \
            --title="Column $i Datatype" \
            --text="Choose the datatype for '$column_name':" \
            --column="Select" \
            --column="Datatype" \
            --print-column=2 \
            TRUE "int" \
            FALSE "str"); then
            return 0
        fi

        if [[ -z "$column_type" ]]; then
            return 0
        fi

        # Save column information in arrays
        column_names+=("$column_name")
        column_types+=("$column_type")

    done

    # 9: Ask if the user wants a primary key
    if zenity --question \
        --title="Primary Key" \
        --text="Do you want to assign a primary key?"; then

        # Select the primary key column
        if ! primary_key=$(zenity --list \
            --title="Select Primary Key" \
            --text="Choose one column as the primary key:" \
            --column="Column Name" \
            "${column_names[@]}"); then
            return 0
        fi

        if [[ -z "$primary_key" ]]; then
            return 0
        fi

    fi

    # 10: Create table directory
    if ! mkdir -- "$table_path"; then
        zenity --error \
            --text="Failed to create table directory."
        return 1
    fi

    # 11: Create Metadata and tableRows files
    if ! touch -- "$table_path/Metadata" "$table_path/tableRows"; then
        rm -r -- "$table_path"

        zenity --error \
            --text="Failed to create table files."
        return 1
    fi

    # 12: Save column metadata
    if ! {
        for ((i=0; i<${#column_names[@]}; i++))
        do
            if [[ "${column_names[$i]}" == "$primary_key" ]]; then
                printf '%s:%s:PK\n' "${column_names[$i]}" "${column_types[$i]}"
            else
                printf '%s:%s\n' "${column_names[$i]}" "${column_types[$i]}"
            fi
        done
    } > "$table_path/Metadata"; then

        rm -r -- "$table_path"

        zenity --error \
            --text="Failed to save table metadata."
        return 1
    fi

    # 13: Display success message
    zenity --info \
        --title="Table Created Successfully" \
        --text="Table '$table_name' was created successfully in database '$CURRENT_DB'."
}