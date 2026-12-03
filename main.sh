#!/usr/bin/bash
PROJECT_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
   
   if ! find "$PROJECT_ROOT/menu" -type f -exec chmod u+x {} +; then
   echo "Failed to set execute permissions on project scripts." >&2
   exit 1
   fi

cd "$PROJECT_ROOT" || exit 1

CURRENT_DB=""
CURRENT_DB_PATH=""

source "$PROJECT_ROOT/menu/connect_db.sh"
source "$PROJECT_ROOT/menu/tables_menu.sh"
source "$PROJECT_ROOT/menu/create_table.sh"
source "$PROJECT_ROOT/menu/list_tables.sh"
source "$PROJECT_ROOT/menu/select_from_table.sh"


#This Is The Main Menu That enters The User to Menu Or Query

echo "--------------------------------------------------------------"
echo "Welcome To our Bash-DBMS. please choose Your Interactive Mode:"
echo "--------------------------------------------------------------"

select way in Menu "SQL Query" exit
do
   case $way in
    "exit")
       echo "See you later, Goodbye!"
       break
       ;;
    "SQL Query")
      echo "instructions: you can write the following SQL queries: "
      echo "For databases, CREATE, LIST, CONNECT and DROP"
      echo "For tables, CREATE, LIST, DROP, SELECT, INSERT, UPDATE and DELETE"
      cd sql_query || exit 1
      break
       ;;
    "Menu")
      echo "List Mode ON, please select an option"
      echo ""
      cd menu || exit 1
      echo "Available Options: "
      select option in "Create DataBase" "List Available DataBases" "Connect To DataBase" "Drop DataBase" "Back"
      do
         case $option in
           "Back")
            cd ..
            break
            ;;
           "Create DataBase")
            echo "Create DB"
            echo ""
            source ./create_db.sh
            create_db
            ;;
           "List Available DataBases")
            echo "List DB"
            echo ""
            source ./list_db.sh
            list_db
            ;;
           "Connect To DataBase")
            echo "Conn To DB"
            echo ""
            if connect_db.sh; then
               tables_menu
            fi
            ;;
           "Drop DataBase")
            echo "Drop DB"
            echo ""
            source ./drop_db.sh
            drop_db
            ;;
         *)
          echo "Invalid Option"
           ;;
         esac
      done
       ;;
    *)
     echo UnKnown Input
      ;;
    esac
done
