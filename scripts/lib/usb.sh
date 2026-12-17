# Sourced by the scripts that read or write the USB.

# Exit unless $1 is a mount point, so that files are never written to
# or read from an empty directory left where the USB is not mounted.
require_usb_mount() {
    local usb="$1"
    if [ -z "$usb" ]; then
        echo "Error: Specify the USB mount point: make <target> USB=/path/to/usb" >&2
        exit 1
    fi
    if ! mountpoint -q "$usb"; then
        echo "Error: '$usb' is not a mount point. Is the USB mounted?" >&2
        exit 1
    fi
}
