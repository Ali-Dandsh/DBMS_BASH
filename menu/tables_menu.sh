
tables_menu() {

    local PS3="Tables Menu > "
    local option

    # check connection
    if [[ -z "$CURRENT_DB" || ! -d "$CURRENT_DB_PATH" ]]; then
        zenity --error --text="No database is connected."
        return 1
    fi

    echo "Connected Database: $CURRENT_DB"

    select option in "Create Table" "List Tables" "Select From Table" "Back to Database Menu"
    do
        case $option in

            "Create Table")
                create_table.sh
                ;;

            "List Tables")
                list_tables.sh
                ;;

            "Select From Table")
                select_from_table.sh
                ;;

            "Back to Database Menu")
                break
                ;;

            *)
                echo "Invalid Option"
                ;;
        esac
    done
}