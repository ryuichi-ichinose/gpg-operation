#!/bin/bash
set -e

. "$(dirname "$0")/../lib/usb.sh"

: "${GPG_FPR:?Error: GPG_FPR is not set.}"
: "${GPG_RAMDISK_DIR:?Error: GPG_RAMDISK_DIR is not set.}"

TARGET_USB="${1:-}"
require_usb_mount "$TARGET_USB"

# New validity period for the subkeys (e.g. 1y, 2y, 6m). Defaults to 1 year.
EXPIRE="${2:-1y}"

export GNUPGHOME="$GPG_RAMDISK_DIR"
BACKUP_DIR="${TARGET_USB}/gpg_backup"

# 1. Ensure the primary secret key has been imported by 'make import-keys'.
# It is required to re-sign the subkey bindings with the new expiration.
PRIMARY_SECRET=$(gpg --with-colons --list-secret-keys "$GPG_FPR" 2>/dev/null |
    awk -F: '$1 == "sec" { print $15; exit }')
if [ "$PRIMARY_SECRET" != "+" ]; then
    echo "Error: Primary secret key for $GPG_FPR is not available in $GNUPGHOME."
    echo "Run 'make import-keys USB=...' first."
    exit 1
fi

# 2. Collect all non-revoked subkeys with their secret status.
# '*' is not used because it skips subkeys that have already expired.
mapfile -t SUBKEYS < <(
    gpg --with-colons --with-subkey-fingerprints --list-secret-keys "$GPG_FPR" 2>/dev/null |
    awk -F: '$1 == "ssb" { want = ($2 != "r"); secret = $15 } $1 == "fpr" && want { print $10, secret; want = 0 }'
)

if [ "${#SUBKEYS[@]}" -eq 0 ]; then
    echo "Error: No non-revoked subkeys found for $GPG_FPR."
    exit 1
fi

# The subkey secrets are exported back to the USB below, so they must be
# real keys, not stubs pointing to a card.
SUBKEY_FPRS=()
for entry in "${SUBKEYS[@]}"; do
    read -r fpr secret <<< "$entry"
    if [ "$secret" != "+" ]; then
        echo "Error: Secret subkey $fpr is not available in $GNUPGHOME."
        echo "Run 'make import-keys USB=...' first."
        exit 1
    fi
    SUBKEY_FPRS+=("$fpr")
done

# 3. Extend expiration of all subkeys at once
echo "=> Extending ${#SUBKEY_FPRS[@]} subkey(s) to expire in $EXPIRE..."
gpg --quick-set-expire "$GPG_FPR" "$EXPIRE" "${SUBKEY_FPRS[@]}"

# 4. Write the updated keys back to the USB
echo "=> Exporting updated keys back to the USB..."
gpg --armor --export "$GPG_FPR" > "$BACKUP_DIR/public.asc"
gpg --armor --export-secret-subkeys "$GPG_FPR" > "$BACKUP_DIR/subkeys_secret.asc"

sync
echo "------------------------------------------------"
echo "Update complete. Verify the new expiration dates:"
gpg --list-keys "$GPG_FPR"
echo "------------------------------------------------"
echo "※ NOTE: Don't forget to run 'make import-keys-to-host' to update your host PC as well."
