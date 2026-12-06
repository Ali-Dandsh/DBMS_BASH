#!/bin/bash

# Reuse the dialog adapter in terminal mode.
if ! source "$PROJECT_ROOT/menu/ui.sh"; then
    echo "Error: could not load terminal dialog handling." >&2
    return 1
fi

UI_MODE="terminal"
UI_STATE_FILE=""
