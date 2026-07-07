Linux mounting tool for ProRail BV. Supports `mount`, `fusermount` and `ewfmount`. Easy overview of active mounts and safe unmounting. Tested on Tsurugi Linux 26.03.

### pmount
![pmount](screenshots/pmount.png)

### pmount -ls example
![list](screenshots/list.png)

### Additional info
The tool is specifically made for ProRail BV so it only checks specific directories containing `/ProRail`.

To mount a device named `/dev/sda1` you just type `sda1` and the tool will add the `/dev/` prefix manually.

`mounting` (regular and EWF) and `closing mounts` requires root/sudo privilege.