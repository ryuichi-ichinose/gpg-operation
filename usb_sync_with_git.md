# Keeping Backup USBs in Sync with Git

Make `gpg_backup/` a Git repository and clone it to every backup USB. Sync USB to USB only: never push it to a server, because every commit contains your secret keys.

**Do not trust the hardware.** Any USB drive can fail or corrupt data without warning, so
**keep at least three USBs**, ideally of different brands. If one breaks, two are still left to check against each other.
**Check every USB regularly**, not only when you need it.
**Replace USBs on a schedule**, before they fail.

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

## Check Regularly

Remount the USB first. Otherwise, git may read the data from memory and not from the drive.

```bash
cd /                        # leave the USB, or it cannot be unmounted
DEV=$(findmnt -nvo SOURCE -T "$A")
udisksctl unmount -b "$DEV" # write everything to the drive and drop the cache
udisksctl mount -b "$DEV"

cd "$A"
git status --short          # must print nothing; commit your own changes first, or the last step discards them
git fsck --full             # verify the objects stored in git; stop here on any error
touch -- *                  # make git treat every file as changed, or the next step skips them
git checkout-index -f -a    # always apply the verified git state to the actual files (discards uncommitted changes)
```

Run it on every USB after each clone or pull, and at each yearly renewal.

## Replace USBs Before They Fail

USB drives wear out. Assume any of them can fail, and replace them in turn: clone a new USB from a healthy one, check it with `git fsck --full`, then retire the old one.
