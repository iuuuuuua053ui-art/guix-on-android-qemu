# guix-on-android-qemu

Run GNU Guix System (with Sway and Emacs) on an Android phone, using QEMU inside Termux. No root and no unlocked bootloader needed.

## Status

Experimental. Written from one real setup session. Each step says whether it was verified. Steps marked "unverified" have not been re-run from a clean start yet. The "Verification status" section near the end lists them all together.

The author deleted the original working image after writing this guide, so the guide was never re-tested against it. The first full run from a fresh Termux will be the first real test.

## What you get

- Guix System 1.5.0 (AArch64) as a virtual machine started from Termux
- Software emulation only (there is no KVM without root), so everything is slow: on the tested phone, about 3 seconds of input lag and roughly 3 to 4 minutes from login to Emacs (rough estimates, not benchmarks)
- A Sway desktop that starts Emacs automatically at login

## Tested on

Android 13, Snapdragon 778G, 8 GB RAM, 128 GB storage. Termux installed from F-Droid.

## Image source

The official Guix 1.5.0 AArch64 QEMU image from https://guix.gnu.org/en/download/ (file: guix-system-vm-image-1.5.0.aarch64-linux.qcow2, about 1.2 GB, from https://ftp.gnu.org/gnu/guix/). The Guix project marks the AArch64 image as experimental.

## Before you start

- Storage is the main cost. Keep at least 4 GB free in Termux's storage: the image file grows as you use it, and was 3.8 GB after the full setup described here. A backup (Step 7) needs another copy of that file.
- Every command below is a single line. Paste it into Termux (or into the guest's console, where a step says so) and press Enter.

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

curl shows its own progress meter. The file is about 1.2 GB. The name `guix-system-aarch64.qcow2` is the one the launcher script in the next step expects.

Check the file arrived:

```
ls -lh ~/guix-system-aarch64.qcow2
```

Verification: the image name and URL come from the official download listing. The exact download command is unverified.

## Step 3: Create the launcher and boot

Create a launcher script. This writes a file called `start-guix` in your Termux home folder: a first line naming the shell, then the QEMU command:

```
printf '%s\n' '#!/data/data/com.termux/files/usr/bin/bash' 'qemu-system-aarch64 -M virt -cpu max -m 2048 -smp 2 -nographic -bios "$PREFIX/share/qemu/edk2-aarch64-code.fd" -drive "file=$HOME/guix-system-aarch64.qcow2,if=virtio,format=qcow2" -netdev user,id=net0 -device virtio-net-pci,netdev=net0' > ~/start-guix
```

Check it:

```
cat ~/start-guix
```

What the options mean:

- `-M virt`: a generic ARM virtual machine board
- `-cpu max`: emulate the most capable CPU QEMU offers (it is all software emulation)
- `-m 2048 -smp 2`: 2 GB of RAM and 2 CPU cores for the guest
- `-nographic`: use your Termux window as the guest's serial console (there is no graphical screen yet)
- `-bios ...edk2-aarch64-code.fd`: the UEFI firmware the image boots from
- `-drive ...`: the image file as the guest's disk
- `-netdev user ... -device virtio-net-pci`: simple NAT networking; the guest can reach the internet, and the host is reachable from the guest at 10.0.2.2

Before a long run, open the Termux notification and tap "Acquire wakelock" so Android does not put Termux to sleep.

Start the VM:

```
sh ~/start-guix
```

This takes over the Termux window until the VM shuts down. Expect more than a minute before the login prompt appears. These messages are normal on the first boot:

- "Image type X64 can't be loaded on AARCH64 UEFI system" and Tpm2/Tcg2 "Not Found" lines from the firmware
- A GRUB menu that boots "GNU Guix 1.5.0" by itself after 5 seconds
- "Please wait while gathering entropy to generate the key pair; this may take time..."
- `fsck.fat` reporting and fixing invalid entries on the EFI partition (the image ships with a small error there; it is repaired automatically)

When you see `gnu login:`, type `root` and press Enter. The root account has no password on this image.

To confirm you are in Guix System, run:

```
guix --version; uname -a; guix system describe
```

On the tested phone this printed Guix 1.5.0, Linux 6.17.12-gnu aarch64, and "Generation 1" with label "GNU Guix 1.5.0".

Shut the VM down cleanly (always do this, never just close Termux):

```
halt
```

Wait for "reboot: Power down" and the Termux prompt to return. Do not use Ctrl+A then X: it kills QEMU abruptly and can corrupt the image.

Verification: the QEMU command, the boot messages, the root login and the clean `halt` were verified on the tested phone. The tested phone used a hand-written file of 279 bytes whose first line is the shell line shown above. The one-liner above was checked in a Linux shell (not in Termux): it produces a 279-byte file with the same SHA-256 hash as that original file. It has not been run in Termux itself (unverified).

## Step 4: Add the graphical screen

The VM can show a graphical screen over VNC, viewed with an Android VNC app on the same phone. Create a second launcher, `start-guix-gui`. It is the first launcher without `-nographic`, plus a virtual graphics card, USB keyboard and pointer, and a VNC server:

```
printf '%s\n' '#!/data/data/com.termux/files/usr/bin/bash' 'qemu-system-aarch64 -M virt -cpu max -m 2048 -smp 2 -bios "$PREFIX/share/qemu/edk2-aarch64-code.fd" -drive "file=$HOME/guix-system-aarch64.qcow2,if=virtio,format=qcow2" -netdev user,id=net0 -device virtio-net-pci,netdev=net0 -device virtio-gpu-pci -device qemu-xhci -device usb-kbd -device usb-tablet -vnc 127.0.0.1:0 -serial mon:stdio' > ~/start-guix-gui
```

Check it:

```
cat ~/start-guix-gui
```

What the new options mean:

- `-device virtio-gpu-pci`: a virtual graphics card
- `-device qemu-xhci -device usb-kbd -device usb-tablet`: a virtual USB controller with a keyboard and a pointer that works with touch
- `-vnc 127.0.0.1:0`: a VNC server on port 5900, reachable only from the phone itself
- `-serial mon:stdio`: keeps your Termux window as the guest's text console while the graphical screen exists

Install AVNC (a VNC viewer) from F-Droid. Open it and add a server:

- Name: localhost
- Address: localhost
- Port: 5900
- No username or password

Start the VM (acquire the wakelock first):

```
sh ~/start-guix-gui
```

The Termux window shows the text console, as before. Wait for `gnu login:` there and log in as `root`. Then open AVNC and connect to the localhost entry to see the graphical screen.

Shut down the same way as before: type `halt` in the Termux console and wait for "reboot: Power down".

Boot messages scroll away in this mode and cannot be scrolled back. To keep a copy of them while booting, start it like this instead:

```
sh ~/start-guix-gui 2>&1 | tee ~/guix-boot.txt
```

Verification: the VNC setup and AVNC entry were verified on the tested phone. The tested phone's original file was 379 bytes. The one-liner above was checked in a Linux shell (not in Termux): it produces a 379-byte file with the same SHA-256 hash as that original file. It has not been run in Termux itself (unverified). What the stock image shows on the graphical screen is also unverified.

## Step 5: Reconfigure to Sway and Emacs

The stock image boots into Guix System "generation 1" with the XFCE desktop. This step builds "generation 2": the same system with XFCE and its login manager removed, and Sway, swaybg, fuzzel and emacs-pgtk added. The configuration file for this is `config-sway.scm` in this repository. It loads the image's own `/etc/config.scm` and changes it, so do not edit `/etc/config.scm`.

Everything in this step runs inside the VM, as root, on the text console. Start the VM with the first launcher (acquire the wakelock first) and log in as `root`:

```
sh ~/start-guix
```

Get the configuration file into the VM:

```
wget -O /root/config-sway.scm https://raw.githubusercontent.com/iuuuuuua053ui-art/guix-on-android-qemu/main/config-sway.scm
```

Check what arrived:

```
cat /root/config-sway.scm
```

You should see the same text as `config-sway.scm` in this repository.

Ask Guix what it would build and download, without doing it:

```
guix system build /root/config-sway.scm --dry-run
```

Then reconfigure:

```
guix system reconfigure /root/config-sway.scm
```

On the tested phone this took over an hour (the exact time was not recorded), downloaded about 16 MB, built a few small items, installed the bootloader entry and exited with code 0. Keep the wakelock on and do not close Termux while it runs. It prints little for long stretches; silence does not by itself mean it is stuck.

Check the result:

```
guix system describe
```

You should see "Generation 2". Generation 1 is still there, and you can pick it from the GRUB menu at boot if you ever need to go back.

Never run `guix system reconfigure /etc/config.scm`: that is the stock configuration and would switch back to XFCE.

Shut down cleanly:

```
halt
```

Known problem: downloads can drop. On the tested phone, the emacs-pgtk package (about 66 MiB) failed twice, partway through its download inside the VM, and Guix does not resume a partial download. The cause is unknown. Running the same reconfigure command again may work. A workaround existed (download the package on the Termux side, serve it to the VM over HTTP at 10.0.2.2, and build with `--substitute-urls`), but the exact commands were not recorded, so it is not documented here yet.

Verification: a reconfigure from an earlier version of this configuration (same content, without the comments in the repository copy) succeeded on the tested phone and produced generation 2. That earlier file (`config-sway3.scm`) lived only inside the image that was later deleted, so it was never compared with the committed copy. The text committed here, with its comments, has not been run. Whether `wget` exists on the stock generation 1 image, whether HTTPS downloads work from it, and the raw GitHub URL above have not been tested (unverified).

## Step 6: Sway config, autostart, first graphical login

This step makes Sway (with Emacs) start by itself when you log in on the graphical screen. It creates three small files in the home folder of the `guest` user. The `guest` account comes with the image: empty password, member of the groups wheel, netdev, audio and video, and passwordless `sudo`.

Why the graphical screen and not the text console: Sway needs a "seat", the permission to use the screen and input devices. Only the login on the graphical screen (tty1) gets one. The serial console login has none, so Sway cannot start there.

Start the VM with the graphical launcher (acquire the wakelock first):

```
sh ~/start-guix-gui
```

In the Termux window, wait for `gnu login:` and log in as `guest` (empty password: just press Enter). The files are created here, as `guest`, not as root.

The Sway config. Alt is the modifier key. Alt+d opens the launcher menu (fuzzel), Alt+Shift+e is meant to quit Sway, and Emacs starts with Sway:

```
mkdir -p ~/.config/sway && printf '%s\n' 'set $mod Mod1' 'bindsym $mod+d exec fuzzel' 'bindsym $mod+Shift+e exit' 'exec emacs' > ~/.config/sway/config
```

The start script. It tells Sway to use software rendering (the VM has no real graphics hardware), then replaces the shell with Sway and saves Sway's messages to `sway-start.log`:

```
printf '%s\n' '#!/bin/sh' 'WLR_RENDERER=pixman WLR_NO_HARDWARE_CURSORS=1 exec sway > "$HOME/sway-start.log" 2>&1' > ~/start-sway && chmod 755 ~/start-sway
```

The autostart rule. It runs the start script only for a login on tty1:

```
printf '%s\n' '# autostart sway on tty1 (login shells only)' 'if [ "$(tty)" = /dev/tty1 ]; then ~/start-sway; fi' > ~/.profile
```

The stock `~/.bash_profile` already reads `~/.profile`, so nothing else is needed. Check the three files:

```
cat ~/.config/sway/config ~/start-sway ~/.profile
```

Now restart the VM so the graphical screen shows a login prompt. Shut down cleanly:

```
sudo halt
```

Wait for "reboot: Power down", then start it again:

```
sh ~/start-guix-gui
```

Open AVNC and connect to the localhost entry. When a `gnu login:` prompt appears on the AVNC screen (this is tty1), log in as `guest`. Sway starts, and Emacs opens in it. On the tested phone this took roughly 3 to 4 minutes (the author's estimate, not a measurement).

What you will see: Emacs filling the screen, probably with black bars above and below it (Sway's virtual screen does not have the same shape as the phone screen). Alt+d opens fuzzel, a program launcher.

Known issues on the tested phone:

- Input lag of about 3 seconds. The cause was never measured. The Sway log has many libinput "your system is too slow" messages.
- Alt+Shift+e did nothing over AVNC. The cause is unknown. To leave Sway, shut the VM down from the Termux console with `sudo halt`.
- Black bars above and below the screen (cosmetic, not fixed).
- Messages like "<nil> <mouse-1> is undefined" in Emacs's bottom line, probably from touches (unverified).
- Harmless warnings in `~/sway-start.log` (no output config for Virtual-1, Xwayland fallback, xkbcomp, missing cursor shapes).
- The system profile on the tested phone has no `dbus-run-session`, `mako`, `swayidle` or `swaylock`. Sway and Emacs started without them.

Verification: the contents of the three files, and the automatic start of Sway and Emacs at the tty1 login, were verified on the tested phone (Emacs 30.2). The one-liners above that create the files are unverified, though the exact byte sizes of the start script and `.profile` (96 bytes each) match the tested phone's files. Whether the stock `guest` account already has its own `~/.profile` that this would overwrite is unverified.

## Step 7: Back up the image, and restore it

The whole system lives in one file, `guix-system-aarch64.qcow2`. A backup is a plain copy of that file, made while the VM is off. A copy made while the VM runs can be corrupt, so shut down cleanly first (`halt` or `sudo halt`, then wait for "reboot: Power down").

Cost: the copy is the same size as the image (3.8 GB on the tested phone), so it doubles what the image uses. Decide where the copy goes before you start. Putting it in Android's shared storage means it survives uninstalling Termux, which deletes everything in Termux's own home folder (see the unverified note below).

Give Termux access to shared storage (it asks for permission, once):

```
termux-setup-storage
```

Make the backup. This writes the checksums of the three files, copies them with the checksum list into a folder in shared storage, then checks the copies against the list:

```
cd ~ && sha256sum guix-system-aarch64.qcow2 start-guix start-guix-gui > sha256.txt && mkdir -p ~/storage/shared/guix-backup && cp guix-system-aarch64.qcow2 start-guix start-guix-gui sha256.txt ~/storage/shared/guix-backup/ && cd ~/storage/shared/guix-backup && sha256sum -c sha256.txt
```

Each line should end in `OK`. Copying and checking 3.8 GB takes a while (on the tested phone, checking the backup took about 9 to 15 seconds, and the copy itself longer). If any line says FAILED, the copy is bad: do not rely on it.

To restore after a fresh Termux install (Step 1 first, to get QEMU back): copy the three files back to the home folder and check them there:

```
cd ~/storage/shared/guix-backup && cp guix-system-aarch64.qcow2 start-guix start-guix-gui sha256.txt ~/ && cd ~ && sha256sum -c sha256.txt
```

Shared storage does not keep the "executable" mark on files, so start the launchers with `sh ~/start-guix-gui` (as this guide does everywhere), not `~/start-guix-gui`.

Verification: on the tested phone, a backup of the image and the two launchers into shared storage, with a checksum list verified by `sha256sum -c` (three OK), was made. The one-liners above are rebuilt from notes and have not been run as written (unverified). The restore was NEVER tested: Termux was uninstalled to test it, but the author then deleted the backup image without running the restore. Whether a shared-storage backup survives a Termux uninstall intact was not confirmed either (the files were present afterwards, but the image was not booted from them).

## Troubleshooting and notes

- Slow everything: expected. There is no KVM without root, so QEMU emulates the CPU in software. Waiting is the only fix known here.
- Pasted logs look scrambled: the serial console redraws long lines. This is harmless; the text is fine.
- `udevd: no sender credentials received, message ignored` during boot: seen on the tested phone. Probably harmless inside a VM (unverified).
- `fsck.fat` repairing `/EFI` entries at first boot: the stock image ships with this small error and it is repaired automatically.
- "Image type X64 can't be loaded on AARCH64 UEFI system" and Tpm2/Tcg2 "Not Found": normal firmware messages.
- Sway will not start from the text console login: only the graphical (tty1) login has a seat. See Step 6.
- Download dropped during `guix system reconfigure`: run it again; see the known problem in Step 5.
- A script says "Permission denied": start it with `sh script-name`, or run `chmod +x script-name` first.
- The image file grew: expected, since a qcow2 grows as the guest writes data. It was 3.8 GB after the full setup here.
- Never stop the VM with Ctrl+A then X or by closing Termux. Use `halt`.
- Do not run `guix system reconfigure /etc/config.scm`: it goes back to XFCE.

## Verification status

This guide was written from one real setup session and has not been re-run from a clean start. The original working image was deleted afterwards, so it can no longer be used to check anything. Items below are unverified, grouped by step.

- Step 1: a run from a fresh Termux.
- Step 2: the exact download command; that the file needs no unpacking or renaming; that it is exactly the 1.5.0 release file (the tested phone's image was probably that file, not confirmed); no checksum of the download was compared against an official one.
- Steps 3 and 4: the launcher one-liners were checked in a Linux shell against the hashes of the original files (they match), but have not been run in Termux; what the stock image shows on the graphical screen.
- Step 5: the committed `config-sway.scm` with its comments (an earlier version with the same content succeeded, but that file was never compared with this one); `wget` on the stock image; HTTPS from the guest; the raw GitHub URL; the workaround for dropped downloads (not documented).
- Step 6: the `printf` one-liners for the three files (their sizes match); whether the stock `guest` account already has a `~/.profile`; the cause of the input lag; why Alt+Shift+e does nothing over AVNC.
- Step 7: the backup and restore one-liners as written; the restore itself (never run); that a backup survives a Termux uninstall and then boots.
- Overall: the complete guide from a fresh Termux and a fresh image, start to finish.

Until that full run is done, treat this as notes from one working setup, not a tested recipe.

## Authors

Written by Claude (Anthropic). Co-author: @iuuuuuua053ui-art.
