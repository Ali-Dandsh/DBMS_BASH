# Bash DBMS

A simple file-based Database Management System built using **Bash scripting and Zenity**. This project was developed to practice Linux shell scripting and understand the basic concepts of database management.

It allows users to create databases and tables, insert and retrieve records, update data, and delete records through a graphical or terminal interface.

## Features

- Create, list, connect to, and drop databases.
- Create and manage tables.
- Insert new records.
- Select all or specific columns.
- Filter records using `WHERE` conditions.
- Update one or all records.
- Delete selected or all records.
- Graphical interface using Zenity.
- Terminal interface with GUI fallback.

## Technologies Used

- Bash Scripting
- Linux
- Zenity
- AWK
- Git & GitHub

## Project Structure

```text
DBMS_BASH/
│
├── DB_DATA/       # Stores databases and tables
│
├── menu/          # Database and table operations
│
├── utils/         # Shared utilities and fallback
│
├── main.sh        # Terminal application
├── main_z.sh      # Graphical application
└── README.md
```

## Database Storage

The project stores everything directly in the file system.

Each database is a directory, and each table has two files:

- `Metadata`: Stores column names, data types, and primary key information.
- `tableRows`: Stores the actual records.

Example:

```text
DB_DATA/
└── Company/
    └── Employees/
        ├── Metadata
        └── tableRows
```

Example Metadata:

```text
id:int:PK
name:str
age:int
salary:int
```

Example tableRows:

```text
1|Ali|22|5000
2|Ahmed|25|6000
3|Mohamed|21|4500
```

Records are separated using the `|` delimiter.

## Installation

Clone the repository:

```bash
git clone https://github.com/Ali-Dandsh/DBMS_BASH.git
cd DBMS_BASH
```

Install Zenity:

**Fedora / Red Hat:**

```bash
sudo dnf install zenity
```

**Ubuntu / Debian:**

```bash
sudo apt install zenity
```

Make the main scripts executable:

```bash
chmod +x main.sh main_z.sh
```

## How to Run

**Graphical Interface:**

```bash
./main_z.sh
```

**Terminal Interface:**

```bash
./main.sh
```

## Main Functions

### Database Operations

| Function | Description |
|---|---|
| `create_db()` | Creates a new database. |
| `list_db()` | Displays available databases. |
| `connect_db()` | Connects to a selected database and sets the active database variables. |
| `drop_db()` | Deletes a database and its contents. |

<img width="958" height="588" alt="Screenshot 2026-12-06 200928" src="https://github.com/user-attachments/assets/f0533ba9-fe7e-4c2e-9c8f-82064fcdbec1" />





<img width="320" height="240" alt="Screenshot 2026-12-06 194656" src="https://github.com/user-attachments/assets/86ad28d6-aed8-4102-a6a5-c80727240971" />

### Table Operations

| Function | Description |
|---|---|
| `create_table()` | Creates a table and defines its columns and primary key. |
| `list_tables()` | Displays tables in the connected database. |
| `select_from_table()` | Retrieves records and supports column selection and filtering. |
| `insert_into_table()` | Inserts new records after validating their values. |
| `update_table()` | Updates all records or selected records using a condition. |
| `delete_from_table()` | Deletes all records or records matching a condition. |
| `drop_table()` | Deletes a table and its files. |

<img width="890" height="567" alt="image" src="https://github.com/user-attachments/assets/5d476019-0ede-495c-a71c-2b42ebc6f991" />





<img width="972" height="540" alt="Screenshot 2026-12-06 200405" src="https://github.com/user-attachments/assets/eec55151-675d-4643-96a1-f78298600927" />

### Helper Functions

| Function | Description |
|---|---|
| `tables_menu()` | Displays the available table operations. |
| `compare_integers()` | Compares integer values for UPDATE conditions. |
| `ui_initialize()` | Initializes the graphical or terminal interface. |
| `ui_cleanup()` | Removes temporary UI files. |
| `_ui_use_terminal()` | Switches the interface to terminal mode. |
| `_ui_print_text()` | Prints dialog text in the terminal. |
| `_ui_terminal_dialog()` | Handles terminal versions of graphical dialogs. |
| `zenity()` | Wraps Zenity and supports terminal fallback. |
| `check_zenity()` | Checks Zenity availability. |
| `install_zenity()` | Offers to install Zenity. |
| `ensure_zenity()` | Checks and prepares Zenity. |
| `setup_db_data()` | Prepares the database storage directory. |
| `run_terminal_mode()` | Starts the terminal application when needed. |

## Supported Data Types

The project currently supports:

- `int`: Integer values.
- `str`: String values.

It also supports an optional primary key for each table and validates its uniqueness during INSERT and UPDATE operations.

## Example Workflow

A typical workflow looks like this:

1. Create a database named `Company`.
2. Connect to the database.
3. Create an `Employees` table.
4. Insert employee records.
5. Select records using conditions.
6. Update employee information.
7. Delete records when needed.
8. Drop the table or database.

## Limitations

This is an educational project, so it does not include all features of a real DBMS.

- Only `int` and `str` data types are supported.
- Empty values and SQL `NULL` are not supported.
- The `|` character is reserved as a delimiter.
- Foreign keys and table relationships are not implemented.
- No transaction management or concurrent access control.
- It does not provide a complete SQL parser or database server.

## Contributors

Developed as a collaborative project to practice Bash scripting, Linux, file handling, and database management concepts.
-Ali Ahmed Abdalhamid Dandsh
-NourEldin Ebrahim Hammad
**GitHub Repository:**  
https://github.com/Ali-Dandsh/DBMS_BASH

---

*Bash DBMS – A simple way to explore database concepts using Bash.*
