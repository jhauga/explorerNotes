#!/bin/sh
# Runs install.ps1 from a Unix-style shell on Windows: Git Bash, MSYS2, Cygwin or WSL.
#   sh install.sh [-Quiet]
set -eu

unsupported() {
    echo "Explorer Note runs only on Windows 11, version 22H2 or newer. There is no macOS or Linux version." >&2
    exit 1
}

script="$(cd "$(dirname "$0")" && pwd)/install.ps1"

case "$(uname -s)" in
    MINGW* | MSYS* | CYGWIN*)
        script="$(cygpath -w "$script")"
        ;;
    Linux)
        grep -qi microsoft /proc/version 2>/dev/null || unsupported
        script="$(wslpath -w "$script")"
        case "$script" in
            \\\\*)
                echo "This copy is inside WSL's own file system. Clone the project to a Windows drive, such as under /mnt/c, and run this there." >&2
                exit 1
                ;;
        esac
        ;;
    *)
        unsupported
        ;;
esac

exec powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$script" "$@"
