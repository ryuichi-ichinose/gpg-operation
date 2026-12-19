# Sourced by the scripts that use the YubiKey through gpg.

# Write scdaemon.conf to $GNUPGHOME. Exit if scdaemon is not installed:
# many distributions ship it separately from gnupg.
setup_scdaemon() {
    local path
    path="$(gpgconf --list-components | awk -F: '$1 == "scdaemon" { print $3 }')"
    if [ ! -x "$path" ]; then
        echo "Error: scdaemon not found${path:+ at '$path'}. Install it: see Dependencies in README.md." >&2
        exit 1
    fi

    # Access the card through pcscd, shared with other programs.
    cat <<EOF > "$GNUPGHOME/scdaemon.conf"
disable-ccid
pcsc-shared
EOF
}
