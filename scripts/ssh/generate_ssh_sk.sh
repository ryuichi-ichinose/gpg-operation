#!/bin/bash
set -e

# Check environment variables (identity is maintained as global state)
: "${SSH_KEY_EMAIL:?Error: Environment variable SSH_KEY_EMAIL is not set.}"

SSH_DIR="$HOME/.ssh"
mkdir -p -m 700 "$SSH_DIR"

echo "Configuration Check (FIDO2 SSH):"
echo "  Email (Comment): $SSH_KEY_EMAIL"
echo "  Output Directory: $SSH_DIR"
echo "----------------------------------------"
read -p "Press Enter to begin key generation..."

# The 'resident' option stores the key handle on the YubiKey itself, so a new
# PC loads it with ssh-keygen -K: no copy of the files is needed.
echo "=> Generating ed25519-sk SSH key on the YubiKey..."
echo "Note: Touch the YubiKey when it flashes. You will also be prompted for your PIN."

# ssh-keygen will prompt for confirmation if the output file already exists.
ssh-keygen -t ed25519-sk -O resident -C "$SSH_KEY_EMAIL" -f "$SSH_DIR/id_ed25519_sk"

echo "=> Generation complete."

echo "----------------------------------------"
echo "Register the following public key in your server's ~/.ssh/authorized_keys file:"
cat "$SSH_DIR/id_ed25519_sk.pub"
echo "----------------------------------------"
