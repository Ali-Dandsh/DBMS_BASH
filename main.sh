#!/usr/bin/bash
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
    "SQL Interpreter")
      echo "instructions: you can write the following SQL queries: "
      echo "For databases, CREATE, LIST, CONNECT and DROP"
      echo "For tables, CREATE, LIST, DROP, SELECT, INSERT, UPDATE and DELETE"
      cd sql_query || exit 1
      break
       ;;
    "List Mode")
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

            ;;
           "List DataBases")
            echo "List DB"
            echo ""

            ;;
           "Connect To DataBase")
            echo "Conn To DB"
            echo ""
            ;;
           "Drop DataBase")
            echo "Drop DB"
            echo ""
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
