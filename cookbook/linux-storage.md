# Linux: disks and storage

Disk full, disk added, disk grown.

[All pages](README.md)

## Disk full

### Find which filesystem is full

🟩 **Read-only check** · Linux host · bash

```bash
df -hT
df -i
```

> If `df -h` has room but writes still fail, look at `df -i`. Running out of inodes means millions of tiny files.

### Find the folder that grew

🟩 **Read-only check** · Linux host · bash

```bash
sudo du -xh --max-depth=2 / 2>/dev/null | sort -rh | head -20
```

### Find deleted files still holding space

🟩 **Read-only check** · Linux host · bash

```bash
sudo lsof +L1
```

> When `df` says full but `du` can't find it, a process is holding a deleted file open. Restart that process.

### Free space safely

🟧 **Change** · Linux host · bash

```bash
sudo journalctl --vacuum-size=200M
sudo apt-get clean
```

> On RHEL-family: `sudo dnf clean all`.

## Grow a disk after resizing it in the cloud

### Check the disk, partition and filesystem

🟩 **Read-only check** · Linux host · bash

```bash
lsblk -f
```

Expect: The disk shows its new size and the partition still shows the old one.

### Grow the partition, then the filesystem

🟧 **Change** · Linux host · bash

```bash
sudo growpart /dev/nvme0n1 1
sudo resize2fs /dev/nvme0n1p1
df -h /
```

> That's for ext4. For XFS, replace the second line with `sudo xfs_growfs /`. Get the disk name and partition number from `lsblk` first. `growpart` is in `cloud-guest-utils` (Debian, Ubuntu) or `cloud-utils-growpart` (RHEL).

### Grow an LVM volume to use all free space

🟧 **Change** · Linux host · bash

```bash
sudo pvresize /dev/nvme1n1
sudo lvextend -r -l +100%FREE /dev/vg0/data
```

> `-r` grows the filesystem too. Shrinking isn't the reverse of this, and XFS can't shrink at all.

## Add a disk

### Is the new disk really empty

🟩 **Read-only check** · Linux host · bash

```bash
lsblk -f
sudo wipefs -n /dev/nvme1n1
```

Expect: No output from `wipefs`. If it lists a filesystem, stop: this disk isn't empty.

### Format and mount it

🟧 **Change** · Linux host · bash

```bash
sudo mkfs.ext4 /dev/nvme1n1
sudo mkdir -p /data
sudo mount /dev/nvme1n1 /data
```

> **Formatting erases the disk.** Run the check above first, on the same disk name.

### Mount it at every boot

🟧 **Change** · Linux host · bash

```bash
UUID=$(sudo blkid -s UUID -o value /dev/nvme1n1)
echo "UUID=$UUID /data ext4 defaults,nofail 0 2" | sudo tee -a /etc/fstab
sudo findmnt --verify
sudo mount -a
```

> Keep `nofail`. Without it, a missing disk stops the machine from booting.

---

_Status: draft, 2026-12-22. Syntax-checked; most recipes run on Ubuntu 24.04. The dnf, disk-resizing and boot recipes were not run._
