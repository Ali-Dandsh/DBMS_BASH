#!/usr/bin/bash
#This Is The Main Menu That enters The User to Menu Or Query
echo "Welcome To Bash DBMS ENTER Your Interactive Mode"
select way in Menu "SQL Query" exit
do
   case $way in
    "exit")
       echo "Goodbye !."
       break
       ;;
    "SQL Query")
      echo "welcom in SQL QUERY"
      cd sql_query || exit 1
      break
       ;;
    "Menu")
      echo "welcom in menu Mode "
      echo ""
      cd menu || exit 1
      echo "Select The Option You Need From This Menu :"
      select option in "Create DataBase" "List DataBase" "Connect To DataBase" "Drop DataBase" "Back"
      do
         case $option in
           "Back")
            cd ..
            break
            ;;
           "Create DataBase")
            echo "Create BD"
            echo ""

            ;;
           "List DataBase")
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
          echo "Invaild Option"
           ;;
         esac
      done
       ;;
    *)
     echo UnKnown Input
      ;;
    esac
done
