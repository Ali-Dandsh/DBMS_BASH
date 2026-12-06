#!/bin/bash

# ==========================================
# Shared helpers (sourced by both entry points)
# ==========================================

# Validate that Zenity is available.
# Used at the start of every menu function instead of repeating the check.
# Returns 0 if Zenity exists, 1 otherwise.
check_zenity() {

    if ! command -v zenity &> /dev/null; then
        echo "Error: Zenity is not installed." >&2
        return 1
    fi

    return 0
}


# Ask the user, then install Zenity with the system package manager.
# Returns 0 if Zenity is available at the end, 1 otherwise.
install_zenity() {

    local answer
    local -a update_cmd=()
    local -a install_cmd=()
    local -a as_root=()

    echo "Zenity is required by this application, but it is not installed."
    read -r -p "Do you want to install it now? (y/n): " answer || answer="n"

    if [[ ! "$answer" =~ ^[Yy]([Ee][Ss])?$ ]]; then
        echo "Zenity is required. Please install it and run the program again." >&2
        return 1
    fi

    # Pick the package manager of this system
    if command -v apt-get &> /dev/null; then
        update_cmd=(apt-get update)
        install_cmd=(apt-get install -y zenity)
    elif command -v dnf &> /dev/null; then
        install_cmd=(dnf install -y zenity)
    elif command -v yum &> /dev/null; then
        install_cmd=(yum install -y zenity)
    elif command -v pacman &> /dev/null; then
        install_cmd=(pacman -S --noconfirm zenity)
    elif command -v zypper &> /dev/null; then
        install_cmd=(zypper --non-interactive install zenity)
    else
        echo "Error: no supported package manager found. Install zenity manually." >&2
        return 1
    fi

    # Installing packages needs root privileges
    if [[ $EUID -ne 0 ]]; then
        if command -v sudo &> /dev/null; then
            as_root=(sudo)
        else
            echo "Error: root privileges are required to install zenity." >&2
            return 1
        fi
    fi

    echo "Installing zenity ..."

    if [[ ${#update_cmd[@]} -gt 0 ]]; then
        "${as_root[@]}" "${update_cmd[@]}" ||
            echo "Warning: package list update failed, trying to install anyway." >&2
    fi

    if ! "${as_root[@]}" "${install_cmd[@]}"; then
        echo "Error: failed to install zenity." >&2
        return 1
    fi

    if ! command -v zenity &> /dev/null; then
        echo "Error: zenity is still not available after the installation." >&2
        return 1
    fi

    echo "Zenity was installed successfully."
    return 0
}


# Make sure Zenity exists at startup, offering to install it when missing.
ensure_zenity() {

    command -v zenity &> /dev/null && return 0

    install_zenity
}


# Make sure the data directory exists and is usable.
# Usage: setup_db_data <directory>
setup_db_data() {

    local dir="$1"

    if [[ -z "$dir" ]]; then
        echo "Error: no data directory was given." >&2
        return 1
    fi

    # The path exists but is not a directory (for example a regular file)
    if [[ -e "$dir" && ! -d "$dir" ]]; then
        echo "Error: '$dir' exists but it is not a directory." >&2
        return 1
    fi

    # Create it when missing
    if [[ ! -d "$dir" ]]; then
        if ! mkdir -p -- "$dir"; then
            echo "Error: cannot create the directory '$dir'." >&2
            return 1
        fi
        echo "Data directory created: $dir"
    fi

    # Adjust permissions when the owner cannot read, write or enter it
    if [[ ! -r "$dir" || ! -w "$dir" || ! -x "$dir" ]]; then
        if ! chmod u+rwx -- "$dir"; then
            echo "Error: cannot adjust the permissions of '$dir'." >&2
            return 1
        fi
    fi

    if [[ ! -r "$dir" || ! -w "$dir" || ! -x "$dir" ]]; then
        echo "Error: '$dir' is still not accessible. Check its owner and permissions." >&2
        return 1
    fi

    return 0
}
