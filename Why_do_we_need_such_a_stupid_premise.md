# Why do we need such a "stupid" premise?

`scdaemon` is the part of GPG that talks to smart cards such as the YubiKey. The scripts write their own configuration for it. This is why.

## scdaemon.conf

```
disable-ccid
pcsc-shared
```

By default, `scdaemon` can access the card reader directly through its own CCID driver. The system's smart card service, `pcscd`, manages the same reader, and when both try to use it the YubiKey can freeze or become unavailable.

`disable-ccid` turns off the built-in driver, so `scdaemon` goes through `pcscd`. `pcsc-shared` stops it from locking the card, so other programs that use `pcscd`, such as `ykman`, can still access the YubiKey.
