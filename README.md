# GPG & YubiKey Operation Guide

Scripts that generate GPG keys, back them up to USB, and move the subkeys to a YubiKey.

> **Disclaimer:** These scripts handle sensitive keys. Read them before use, and test your hardware with [device_test.md](device_test.md) first. Only tested on **Fedora Linux**; reports from other distributions are welcome. Use at your own risk.

## Dependencies

```bash
# Fedora 43+ (on older Fedora and RHEL, omit gnupg2-scdaemon: gnupg2 includes it)
sudo dnf install -y gnupg2 gnupg2-scdaemon pcsc-lite yubikey-manager expect pcsc-tools
# Debian / Ubuntu
sudo apt-get install -y gnupg2 scdaemon pcscd yubikey-manager expect pcsc-tools

sudo systemctl enable --now pcscd.socket   # smart card daemon
```

`expect` answers `gpg` prompts. `pcsc-tools` is optional (card reader check).

## Configuration

```bash
cp example.env .env   # then fill in the values; leave GPG_FPR empty for now
```

## Initial Setup

```bash
make generate-primary-key USB=/path/to/usb   # certify-only primary key
```

**Stop here:** copy the fingerprint (FPR) printed on the screen into `GPG_FPR` in `.env`. The next steps need it.

```bash
make add-subkeys USB=/path/to/usb            # sign + encrypt subkeys, expire in 1 year
make cleanup                                 # wipe the RAM disk
```

## Move Subkeys to the YubiKey

Moving is **irreversible**: the keys cannot be extracted from the card. The keyring in the RAM disk keeps only stubs that point to the card. `subkeys_secret.asc` on the USB is not deleted and stays as the backup, so keep the USB offline and safe.

```bash
make setup-yubikey                  # set card slots to ed25519 / cv25519
make import-keys USB=/path/to/usb   # load keys from USB into the RAM disk
make move-subkeys-to-card
make cleanup
```

On the daily-use PC, import the public key and the stubs. The stubs let gpg know that the secret subkeys are on the YubiKey; no secret key is copied to the PC. Give `~/.gnupg` the same `scdaemon.conf` as the scripts first, so gpg and `ykman` can share the YubiKey (see [gpg_workarounds.md](gpg_workarounds.md)).

```bash
mkdir -p -m 700 ~/.gnupg
printf 'disable-ccid\npcsc-shared\n' >> ~/.gnupg/scdaemon.conf   # once; keeps existing settings
gpgconf --kill scdaemon                                          # apply it
make import-keys-to-host USB=/path/to/usb
gpg --armor --export $GPG_FPR | xclip -sel clip # copy public key for GitHub / key server
```

## Yearly Renewal

Extends all non-revoked subkeys. The primary key has no expiration.

```bash
make import-keys USB=/path/to/usb
make extend-key-limit USB=/path/to/usb   # default 1 year; EXPIRE=2y to change
make cleanup
make import-keys-to-host USB=/path/to/usb
```

Then re-upload the public key.

## SSH (FIDO2)

The `ed25519-sk` secret key is generated inside the YubiKey and **cannot be exported or backed up**. If the YubiKey is lost, the key is gone. The key handle (a reference, not a secret) and the public key are written to `~/.ssh/`.

```bash
make generate-ssh-key
```

The key handle is also stored on the YubiKey, so on a new computer, load it from there:

```bash
cd ~/.ssh && ssh-keygen -K   # writes id_ed25519_sk_rk and id_ed25519_sk_rk.pub
```

## Switching YubiKeys

The stubs in `~/.gnupg/private-keys-v1.d/` still point to the old card's serial number, so they must be rewritten for the new one.

```bash
gpgconf --kill all                                     # with the new YubiKey plugged in
gpg --card-status                                      # confirm it is recognized
gpg-connect-agent "scd serialno" "learn --force" /bye  # re-point stubs to this card; deletes nothing
```

## Backup Layout (`gpg_backup/` on the USB)

```
gpg_backup/
├── primary_secret.asc
├── public.asc
├── revoke.asc
└── subkeys_secret.asc
```

- `primary_secret.asc`: Primary secret key. The most critical file: anyone holding it can certify and revoke in your name. Keep it offline with extreme care.
- `subkeys_secret.asc`: Secret subkeys for daily sign / encrypt. The only copy outside the YubiKey.
- `public.asc`: Public key (primary + subkeys). Safe to distribute.
- `revoke.asc`: Revocation certificate, used to invalidate the key if it is lost or compromised. Its `-----BEGIN` line starts with `:` so an accidental import does nothing; remove the `:` to use it.

## Multiple Backup USBs

Make `gpg_backup/` a git repository and clone it to every backup USB. Commit after each change, pull it into the other USBs, and check them regularly with `git fsck --full`. See [usb_sync_with_git.md](usb_sync_with_git.md).
