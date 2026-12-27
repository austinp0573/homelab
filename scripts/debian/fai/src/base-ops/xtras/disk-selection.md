# change the disk selection

the installer runs `srv/fai/config/hooks/partition.DEFAULT.sh` before partitioning. it lists the disks, skips the ones it must never touch, and picks the largest one left. the first disk listed wins a tie.

make these edits in that file, or in a variant's copy if only some machines need them. then rebuild the ISO with the existing NFSROOT. keep the existing checks, since they protect the Ventoy and USB disks.

## check the choice without installing

boot `Rescue system (no installation)`. once it asks for `<RETURN>`, press `Alt+F2` for a shell. pressing Enter on the first screen reboots. list the disks:

```bash
lsblk -d -o NAME,SIZE,TRAN,RM,RO,SERIAL,MODEL
```

the rescue system mounts the disks read-only, and the hook skips mounted disks. unmount them, then run the hook by itself. it only prints and remembers its choice, it does not write to a disk:

```bash
umount -R /target
. /var/lib/fai/config/hooks/partition.DEFAULT.sh
```

## use the smallest disk

replace this line:

```bash
        if (( SIZE > best_size )); then
```

with this one:

```bash
        if (( best_size == 0 || SIZE < best_size )); then
```

## prefer nvme

this picks the largest nvme disk, or the largest other disk if there is no nvme. add it above the `if (( SIZE > best_size ))` line:

```bash
        # an nvme disk always beats any other disk
        [[ "$best_disk" == nvme* && "$NAME" != nvme* ]] && continue
        [[ "$best_disk" != nvme* && "$NAME" == nvme* ]] && best_size=0
```

## never use one disk

add this above the `eligible+=` line:

```bash
        # never erase this disk
        [[ "$(lsblk -dno SERIAL "/dev/$NAME")" == '<SERIAL (disk to protect, from lsblk)>' ]] && continue
```

## only use one disk

add this above the `eligible+=` line. the install stops with an error if the disk is missing:

```bash
        # only ever erase this disk
        [[ "$(lsblk -dno SERIAL "/dev/$NAME")" == '<SERIAL (disk to erase, from lsblk)>' ]] || continue
```

notes

- use serial numbers, not names like `sda` or `nvme0n1`. names can change between boots.
- a serial only fits one machine, so keep that edit in a variant.
- `disklist=` on the GRUB `linux` line does not work here. the hook overwrites it.
