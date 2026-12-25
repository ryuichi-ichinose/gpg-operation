#!/bin/bash
: "${GPG_RAMDISK_DIR:?Error: GPG_RAMDISK_DIR is not set.}"

if [ -d "$GPG_RAMDISK_DIR" ]; then
    # Stop gpg-agent and scdaemon first: the agent holds the secret keys in memory.
    gpgconf --homedir "$GPG_RAMDISK_DIR" --kill all
    # Use shred to securely wipe the files before removing them
    find "$GPG_RAMDISK_DIR" -type f -exec shred -u -n 3 {} +
    rm -rf "$GPG_RAMDISK_DIR"
    echo "=> Temporary directory ($GPG_RAMDISK_DIR) has been securely wiped."
else
    echo "=> Temporary directory not found, no cleanup needed."
fi