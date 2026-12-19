# Keeping Backup USBs in Sync with Git

Make `gpg_backup/` a Git repository and clone it to every backup USB. Sync USB to USB only: never push it to a server, because every commit contains your secret keys.

```bash
A=/run/media/$USER/KEYS_A/gpg_backup   # USB with the latest keys
B=/run/media/$USER/KEYS_B/gpg_backup   # USB to update
```

## Create the Repository and Clone It

```bash
cd "$A"
git init -b main
git add -A
git commit -m "Initial key backup"

cd "$(dirname "$B")"
git clone "$A" gpg_backup   # repeat on each USB
```

## Sync After Every Update

After a `make` target writes to `$A`, commit there and pull into every other USB.

```bash
cd "$A"
git add -A
git commit -m "Extend subkey expiration"

cd "$B"
git pull --ff-only "$A" main   # repeat on each USB
```

##  Check Regularly

```bash
cd "$A"
git fsck --full
```

Run it on every USB, for example at each yearly renewal.

## 4. Replace USBs Before They Fail

USB drives wear out. Assume any of them can fail, and replace them in turn: clone a new USB from a healthy one, check it with `git fsck --full`, then retire the old one.
