Linux mounting tool for ProRail BV. Supports `mount`, `fusermount` and `ewfmount`. Easy overview of active mounts and safe unmounting. Tested on Tsurugi Linux 26.03.

```
Product of ProRail BV
Author: Chris Zuidervaart

Options:
  -h            help menu
  -ls           list disks
  -exit         unmount all mounted disks
  -ewf [E01 FILE] [PATH]    expert witness format mounting

Mode (optional):
  rw    read-write
  ro    read-only

Example:
  pmount -ls
  sudo pmount /dev/sda1 /mnt/example
  sudo pmount /dev/sdb2 /mnt/example rw
  sudo pmount -ewf /mnt/example.E01 /mnt/ewf_example
```