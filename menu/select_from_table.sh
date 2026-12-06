

# Flow:
# 1. checking Zenity available and active database.
# 2. It discovers the available tables, lets the user choose one, and validates its files.
# 3. It read table Metadata, then ask to display all columns or selected columns?
# 4. It optionally ask for WHERE ([column] <operator> [value] for filtering).
# 5. It use AWK to apply the WHERE condition, build the result in temp file.
# 6. It display the result in Zenity window, then remove temp file.

select_from_table() {

    local table_path
    local metadata_file
    local rows_file
    local table_name
    local column_name
    local column_type
    local column_key
    local extra_field
    local column_mode
    local selected_output
    local selected_names_csv=""
    local selected_indexes_csv=""
    local existing_name
    local where_column=""
    local where_type=""
    local where_operator=""
    local where_value=""
    local where_index=0
    local temp_result_file
    local question_status
    local i

    local -a tables=()
    local -a column_names=()
    local -a column_types=()
    local -a selected_columns=()
    local -a selected_indexes=()
    local -a checklist_options=()
    local -a operator_options=()

    # 1: Check if Zenity is installed
    if ! command -v zenity &> /dev/null; then
        echo "Error: Zenity is not installed." >&2
        return 1
    fi

    # 2: Check if a database is connected
    if [[ -z "$CURRENT_DB" || -z "$CURRENT_DB_PATH" || ! -d "$CURRENT_DB_PATH" ]]; then
        zenity --error \
            --title="Select From Table" \
            --text="No database is connected."
        return 1
    fi

    # 3: Get available tables
    for table_path in "$CURRENT_DB_PATH"/*/
    do
        if [[ -d "$table_path" && ! -L "$table_path" ]]; then
            tables+=("$(basename "$table_path")")
        fi
    done

    if [[ ${#tables[@]} -eq 0 ]]; then
        zenity --info \
            --title="Select From Table" \
            --text="No tables are available in '$CURRENT_DB'."
        return 0
    fi

    # 4: Choose a table
    if ! table_name=$(zenity --list \
        --title="Select From Table" \
        --text="Choose a table from '$CURRENT_DB':" \
        --column="Table Name" \
        "${tables[@]}"); then
        return 0
    fi

    if [[ -z "$table_name" ]]; then
        return 0
    fi

    table_path="$CURRENT_DB_PATH/$table_name"
    metadata_file="$table_path/Metadata"
    rows_file="$table_path/tableRows"

    # 5: Validate the selected table
    if [[ ! -d "$table_path" || -L "$table_path" ]]; then
        zenity --error --text="The selected table no longer exists."
        return 1
    fi

    if [[ ! -f "$metadata_file" || ! -r "$metadata_file" ]]; then
        zenity --error \
            --text="The Metadata file is missing or cannot be read."
        return 1
    fi

    if [[ ! -f "$rows_file" || ! -r "$rows_file" ]]; then
        zenity --error \
            --text="The tableRows file is missing or cannot be read."
        return 1
    fi

    # 6: Read and validate column information from Metadata
    while IFS=: read -r column_name column_type column_key extra_field || [[ -n "$column_name" ]]
    do

        # Ignore completely empty lines
        if [[ -z "$column_name" && -z "$column_type" && -z "$column_key" && -z "$extra_field" ]]; then
            continue
        fi

        if [[ ! "$column_name" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]]; then
            zenity --error --text="Invalid column name in Metadata."
            return 1
        fi

        if [[ "$column_type" != "int" && "$column_type" != "str" ]]; then
            zenity --error \
                --text="Unsupported datatype for column '$column_name'."
            return 1
        fi

        if [[ -n "$column_key" && "$column_key" != "PK" ]]; then
            zenity --error \
                --text="Invalid key definition for column '$column_name'."
            return 1
        fi

        if [[ -n "$extra_field" ]]; then
            zenity --error --text="Invalid Metadata format."
            return 1
        fi

        # Check for duplicate column names
        for existing_name in "${column_names[@]}"
        do
            if [[ "$existing_name" == "$column_name" ]]; then
                zenity --error \
                    --text="Duplicate column name '$column_name' in Metadata."
                return 1
            fi
        done

        column_names+=("$column_name")
        column_types+=("$column_type")

    done < "$metadata_file"

    if [[ ${#column_names[@]} -eq 0 ]]; then
        zenity --error --text="No valid columns were found in Metadata."
        return 1
    fi

    # 7: Check if the table contains records
    if [[ ! -s "$rows_file" ]]; then
        zenity --info \
            --title="Empty Table" \
            --text="Table '$table_name' has no records yet."
        return 0
    fi

    # 8: Choose all columns or specific columns
    if ! column_mode=$(zenity --list --radiolist \
        --title="Select Columns" \
        --text="Display all columns or choose specific columns?" \
        --column="Select" \
        --column="Option" \
        --print-column=2 \
        TRUE "All Columns" \
        FALSE "Choose Specific Columns"); then
        return 0
    fi

    if [[ "$column_mode" == "All Columns" ]]; then

        for ((i=0; i<${#column_names[@]}; i++))
        do
            selected_columns+=("${column_names[$i]}")
            selected_indexes+=("$((i+1))")
        done

    elif [[ "$column_mode" == "Choose Specific Columns" ]]; then

        for column_name in "${column_names[@]}"
        do
            checklist_options+=(FALSE "$column_name")
        done

        if ! selected_output=$(zenity --list --checklist \
            --title="Choose Columns" \
            --text="Select one or more columns to display:" \
            --column="Select" \
            --column="Column Name" \
            --print-column=2 \
            --separator="|" \
            "${checklist_options[@]}"); then
            return 0
        fi

        if [[ -z "$selected_output" ]]; then
            zenity --error --text="You must select at least one column."
            return 1
        fi

        IFS='|' read -r -a selected_columns <<< "$selected_output"

        # Convert selected names into their field positions
        for column_name in "${selected_columns[@]}"
        do
            for ((i=0; i<${#column_names[@]}; i++))
            do
                if [[ "$column_name" == "${column_names[$i]}" ]]; then
                    selected_indexes+=("$((i+1))")
                    break
                fi
            done
        done

        if [[ ${#selected_indexes[@]} -ne ${#selected_columns[@]} ]]; then
            zenity --error --text="One or more selected columns could not be validated."
            return 1
        fi

    else
        zenity --error --text="Invalid column selection."
        return 1
    fi

    # Prepare comma-separated lists for AWK
    selected_names_csv=$(IFS=,; echo "${selected_columns[*]}")
    selected_indexes_csv=$(IFS=,; echo "${selected_indexes[*]}")

    # 9: Ask whether to use a WHERE condition
    if zenity --question \
        --title="WHERE Condition" \
        --ok-label="Yes" \
        --cancel-label="No" \
        --text="Do you want to filter the records using a WHERE condition?"
    then

        # Choose the condition column
        if ! where_column=$(zenity --list \
            --title="WHERE Column" \
            --text="Choose the column for your condition:" \
            --column="Column Name" \
            "${column_names[@]}"); then
            return 0
        fi

        if [[ -z "$where_column" ]]; then
            return 0
        fi

        # Find the field number and datatype
        for ((i=0; i<${#column_names[@]}; i++))
        do
            if [[ "${column_names[$i]}" == "$where_column" ]]; then
                where_index=$((i+1))
                where_type="${column_types[$i]}"
                break
            fi
        done

        if [[ $where_index -eq 0 ]]; then
            zenity --error --text="Invalid WHERE column."
            return 1
        fi

        # Choose comparison operators according to datatype
        if [[ "$where_type" == "int" ]]; then
            operator_options=(TRUE "=" FALSE "!=" FALSE ">" FALSE ">=" FALSE "<" FALSE "<=")
        else
            operator_options=(TRUE "=" FALSE "!=")
        fi

        if ! where_operator=$(zenity --list --radiolist \
            --title="WHERE Operator" \
            --text="Choose a comparison operator:" \
            --column="Select" \
            --column="Operator" \
            --print-column=2 \
            "${operator_options[@]}"); then
            return 0
        fi

        if [[ -z "$where_operator" ]]; then
            return 0
        fi

        # Enter the comparison value
        if ! where_value=$(zenity --entry \
            --title="WHERE Value" \
            --text="Enter the value to compare with '$where_column':"); then
            return 0
        fi

        # Validate integer values
        if [[ -z "${where_value//[[:space:]]/}" ]]; then
            zenity --error --text="The comparison value cannot be empty."
            return 1
        fi

        if [[ "$where_type" == "int" && ! "$where_value" =~ ^(0|-?[1-9][0-9]{0,14})$ ]]; then
            zenity --error \
                --text="The value for '$where_column' must be an integer (up to 15 digits, no leading zeros)."
            return 1
        fi

        # Pipe is reserved as the table field separator
        if [[ "$where_value" == *"|"* || "$where_value" == *"\\"* || "$where_value" == *[[:cntrl:]]* ]]; then
            zenity --error \
                --text="The characters | and \\ are not allowed in a value."
            return 1
        fi

    else
        question_status=$?

        if [[ $question_status -ne 1 ]]; then
            zenity --error --text="Could not display the WHERE question."
            return 1
        fi
    fi

    # 10: Create a temporary file for the query result
    if ! temp_result_file=$(mktemp); then
        zenity --error --text="Could not create a temporary result file."
        return 1
    fi

    {
        printf "Database: %s\n" "$CURRENT_DB"
        printf "Table: %s\n\n" "$table_name"
    } > "$temp_result_file"

    # 11: Filter rows and project the selected columns using AWK
    if ! awk -F '[|]' \
        -v total_columns="${#column_names[@]}" \
        -v selected_indexes="$selected_indexes_csv" \
        -v selected_names="$selected_names_csv" \
        -v where_index="$where_index" \
        -v where_type="$where_type" \
        -v where_operator="$where_operator" \
        -v where_value="$where_value" '

        # Compare one field with the requested condition
        function matches(actual, operator, expected, datatype) {

            if (datatype == "int") {
                actual = actual + 0
                expected = expected + 0
            } else {
                actual = actual ""
                expected = expected ""
            }

            if (operator == "=")  return actual == expected
            if (operator == "!=") return actual != expected
            if (operator == ">")  return actual > expected
            if (operator == ">=") return actual >= expected
            if (operator == "<")  return actual < expected
            if (operator == "<=") return actual <= expected

            return 0
        }

        BEGIN {
            projection_count = split(selected_indexes, projection, ",")
            split(selected_names, headers, ",")

            # Print column headings
            for (i = 1; i <= projection_count; i++) {
                printf "%-20s", headers[i]
            }
            printf "\n"

            # Print separator line
            for (i = 1; i <= projection_count; i++) {
                printf "%-20s", "--------------------"
            }
            printf "\n"
        }

        {
            if ($0 == "") {
                next
            }

            # Skip malformed records
            if (NF != total_columns) {
                malformed++
                next
            }

            # Apply WHERE condition if provided
            if (where_index > 0 &&
                !matches($(where_index), where_operator, where_value, where_type)) {
                next
            }

            matched++

            # Display only selected columns
            for (i = 1; i <= projection_count; i++) {
                printf "%-20s", $(projection[i])
            }
            printf "\n"
        }

        END {
            if (matched == 0) {
                print "No matching rows found."
            }

            printf "\nRows displayed: %d\n", matched

            if (malformed > 0) {
                printf "Warning: %d malformed row(s) were skipped.\n", malformed
            }
        }

    ' "$rows_file" >> "$temp_result_file"; then

        rm -f -- "$temp_result_file"
        zenity --error --text="An error occurred while reading table records."
        return 1
    fi

    # 12: Display the SELECT result
    zenity --text-info \
        --title="SELECT Result - $table_name" \
        --filename="$temp_result_file" \
        --width=800 \
        --height=500

    rm -f -- "$temp_result_file"
}



