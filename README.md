# guix-on-android-qemu

Run GNU Guix System (with Sway and Emacs) on an Android phone, using QEMU inside Termux. No root and no unlocked bootloader needed.

## Status

Experimental. Written from one real setup session. Each step says whether it was verified. Steps marked "unverified" have not been re-run from a clean start yet.

## What you get

- Guix System 1.5.0 (AArch64) as a virtual machine started from Termux
- Software emulation only (there is no KVM without root), so everything is slow: on the tested phone, about 3 seconds of input lag and roughly 3 to 4 minutes from login to Emacs (rough estimates, not benchmarks)
- A Sway desktop that starts Emacs automatically at login

## Tested on

Android 13, Snapdragon 778G, 8 GB RAM, 128 GB storage. Termux installed from F-Droid.

## Image source

The official Guix 1.5.0 AArch64 QEMU image from https://guix.gnu.org/en/download/ (file: guix-system-vm-image-1.5.0.aarch64-linux.qcow2, about 1.2 GB, from https://ftp.gnu.org/gnu/guix/). The Guix project marks the AArch64 image as experimental.

## Before you start

- Storage is the main cost. Keep at least 4 GB free in Termux's storage: the image file grows as you use it, and was 3.8 GB after the full setup described here.
- Every command below is a single line. Paste it into Termux and press Enter.

## Step 1: Install Termux and QEMU

Install Termux from F-Droid (https://f-droid.org), not from Google Play. Open it and run:

```
pkg update -y && pkg install -y qemu-system-aarch64-headless
```

Check that QEMU and its UEFI firmware are there:

```
qemu-system-aarch64 --version; ls -l "$PREFIX/share/qemu/edk2-aarch64-code.fd"
```

You should see a version line and the firmware file listed.

Verification: the package name `qemu-system-aarch64-headless` and the firmware path were verified on the tested phone. A run from a completely fresh Termux has not been repeated (unverified).

## Step 2: Download the image

```
cd ~ && curl -L -o guix-system-aarch64.qcow2 https://ftp.gnu.org/gnu/guix/guix-system-vm-image-1.5.0.aarch64-linux.qcow2
```

curl shows its own progress meter. The file is about 1.2 GB. The name `guix-system-aarch64.qcow2` is the one the launcher scripts in the next steps expect.

Check the file arrived:

```
ls -lh ~/guix-system-aarch64.qcow2
```

Verification: the image name and URL come from the official download listing. The exact download command is unverified.

## Next steps

Launcher script, first boot and Sway + Emacs setup are coming in the next commits.

## Authors

Written by Claude (Anthropic). Co-author: @iuuuuuua053ui-art.
