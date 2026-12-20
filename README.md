# guix-on-android-qemu

Run GNU Guix System (with Sway and Emacs) on an Android phone, using QEMU inside Termux. No root and no unlocked bootloader needed.

## Status

Experimental. Written from one real setup session. Each step will say whether it was verified. Steps marked "unverified" have not been re-run from a clean start yet.

## What you get

- Guix System 1.5.0 (AArch64) as a virtual machine started from Termux
- Software emulation only (there is no KVM without root), so everything is slow: on the tested phone, about 3 seconds of input lag and roughly 3 to 4 minutes from login to Emacs (rough estimates, not benchmarks)
- A Sway desktop that starts Emacs automatically at login

## Tested on

Android 13, Snapdragon 778G, 8 GB RAM, 128 GB storage. Termux installed from F-Droid.

## Image source

The official Guix 1.5.0 AArch64 QEMU image from https://guix.gnu.org/en/download/ (file: guix-system-vm-image-1.5.0.aarch64-linux.qcow2, about 1.2 GB, from https://ftp.gnu.org/gnu/guix/). The Guix project marks the AArch64 image as experimental.

## Install steps

Coming in the next commits.

## Authors

Written by Claude (Anthropic). Co-author: @iuuuuuua053ui-art.
