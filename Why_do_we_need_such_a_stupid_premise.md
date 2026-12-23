# Why do we need such a "stupid" premise?

GPG grew up as a program for a person typing at a terminal, and much of that remains. This is a list of the workarounds it forces on these scripts.

## Menus instead of commands

`gpg` can move a key to the card (`keytocard`) and set the card's key types (`key-attr`) only from interactive menus. `movetocard_subkeys.sh` and `setup_yubikey.sh` therefore use `expect` to wait for each prompt and type the answer. They depend on the wording and order of the prompts, so a GPG update can break them.

## Expired subkeys are skipped silently

`gpg --quick-set-expire <fpr> 1y '*'` looks like it extends every subkey. It skips those that have already expired and still reports success. `extend_key_limit.sh` therefore collects the subkey fingerprints and passes them explicitly.

## Two drivers for one card reader

`scdaemon`, the part of GPG that talks to smart cards, has its own card reader driver. The system's smart card service, `pcscd`, manages the same reader, and when both try to use it the YubiKey can become unavailable. The scripts write this `scdaemon.conf`:

```
disable-ccid
pcsc-shared
```

`disable-ccid` turns off the built-in driver, so `scdaemon` goes through `pcscd`. `pcsc-shared` stops it from locking the card, so other programs that use `pcscd`, such as `ykman`, can still access the YubiKey.

## Stubs tied to one card

After a key is moved to a YubiKey, GPG keeps a stub that records the card's serial number. With a second YubiKey holding the same key, GPG still asks for the first one until the stub is rewritten. See "Switching YubiKeys" in [README.md](README.md).

## What actually has to be protected

The real keys are stored on external devices such as USB drives, and keeping those safe is enough. The YubiKey only holds copies of the subkeys, so it is disposable: as long as the primary key on the USB survives, you can issue new subkeys and put them on another YubiKey. Keep `subkeys_secret.asc` too, since data already encrypted can only be read with the old encryption subkey.

The SSH key is the exception. It is generated inside the YubiKey and cannot be copied out, so losing the YubiKey loses the key. To keep access, create a key on a second YubiKey as well and register both public keys on your servers.
