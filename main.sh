#!/usr/bin/bash

# Launcher: the application lives in main_z.sh
exec bash "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/main_z.sh" "$@"
