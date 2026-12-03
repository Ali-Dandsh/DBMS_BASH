
#!/bin/bash

# Create a new database
create_db() {

    local DB_DATA_DIR="$PROJECT_ROOT/DB_DATA"
    local db_name
    local db_path

    # 1: Check Zenity
    if ! command -v zenity &> /dev/null; then
        echo "Error: Zenity is not installed." >&2
        return 1
    fi

    # 2: Check database storage directory
    if [[ ! -d "$DB_DATA_DIR" ]]; then
        zenity --error \
            --title="Error" \
            --text="Database storage directory does not exist."
        return 1
    fi

    # 3: Check write permission
    if [[ ! -w "$DB_DATA_DIR" ]]; then
        zenity --error \
            --title="Permission Error" \
            --text="You don't have permission to create databases."
        return 1
    fi

    # 4: Ask the user to enter database name
    while true
    do
        if ! db_name=$(zenity --entry \
            --title="Create Database" \
            --text="Enter the new database name:"); then
            return 2
        fi

        # 5: Check if the name is empty
        if [[ -z "$db_name" ]]; then
            zenity --error \
                --title="Invalid Name" \
                --text="Database name cannot be empty."
            continue
        fi

        # 6: Validate database name
        if [[ ! "$db_name" =~ ^[a-zA-Z][a-zA-Z0-9_]*$ ]]; then
            zenity --error \
                --title="Invalid Name" \
                --text="Invalid database name.

Use letters, numbers and underscores.
The name must start with a letter."
            continue
        fi

        # 7: Set database path
        db_path="$DB_DATA_DIR/$db_name"

        # 8: Check if database already exists
        if [[ -e "$db_path" ]]; then
            zenity --error \
                --title="Database Exists" \
                --text="Database '$db_name' already exists.

Please enter another name."
            continue
        fi

        # 9: Create database directory
        if mkdir -- "$db_path"; then

            zenity --info \
                --title="Database Created" \
                --text="Database '$db_name' created successfully."

            echo "Database '$db_name' created successfully."

            return 0

        else
            zenity --error \
                --title="Creation Failed" \
                --text="Could not create database '$db_name'."
            return 1
        fi

    done
}

