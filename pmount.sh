#!/bin/bash

# Product of ProRail BV
# Author: Chris Zuidervaart

show_help() {
    echo ""
    echo "Product of ProRail BV"
    echo "Author: Chris Zuidervaart"
    echo ""
    echo "Options:"
    echo "  -h            help menu"
    echo "  -ls           list disks"
    echo "  -exit         unmount all mounted disks"
    echo "  -ewf [E01 FILE] [PATH]    expert witness format mounting"
    echo ""
    echo "Mode (optional):"
    echo "  rw    read-write"
    echo "  ro    read-only"
    echo ""
    echo "Example:"
    echo "  pmount -ls"
    echo "  sudo pmount /dev/sda1 /mnt/example"
    echo "  sudo pmount /dev/sdb2 /mnt/example rw"
    echo "  sudo pmount -ewf /mnt/example.E01 /mnt/ewf_example"
    echo ""
}

case "$1" in
    -h|--help)
        show_help
        ;;
    -ls)
        echo ""
        echo "[*] ACTIVE DISKS:"
        lsblk
        echo ""
        echo "[*] ACTIVE MOUNTS:"
        df -h | grep "/dev*" 2>/dev/null || echo "-"
        echo ""
        echo "[*] ACTIVE EWFMOUNTS:"
        mount | grep ewf 2>/dev/null || echo "-"
        echo ""
        ;;
    -ewf)
        if [ "$EUID" -ne 0 ]; then
            echo "Error: EWF must be executed as root/sudo"
            exit 1
        fi
        if [ -n "$2" ] && [ -n "$3" ]; then
            if [ ! -f "$2" ]; then
                echo "$2: no such file or directory"
                exit 1
            fi
            if [ ! -d "$3" ]; then
                echo "$3: no such file or directory"
                exit 1
            fi
            echo "ewf mounting $2 to $3"
            ewfmount "$2" "$3"
            if [ $? -eq 0 ]; then
                echo "EWF mount succesful! RAW image can be found in: $3/ewf1"
            else
                echo "EWF mount failed!"
            fi
        else
            echo "invalid arguments"
        fi
        ;;
    -exit|-stop)
        if [ "$EUID" -ne 0 ]; then
            echo "Error: Exit/stop must be executed as root/sudo"
            exit 1
        fi
        echo "Syncing data..."
        sync
        
        echo "Searching for active regular mounts under /mnt/ProRail..."
        REGULAR_MOUNT=false
        
        for active_mount in $(findmnt -n -o TARGET --raw | grep "/mnt/ProRail" | tac); do
            echo "Unmounting: $active_mount"
            umount -l "$active_mount" 2>/dev/null
            REGULAR_MOUNT=true
        done

        if [ "$REGULAR_MOUNT" = false ]; then
            echo "No active regular mounts found under /mnt/ProRail."
        else
            echo "Disks unmounted successfully."
        fi
        
        echo "Unmounting EWF..."
        EWF_FOUND=false
        for map in /mnt/*; do
            if [ -d "$map" ] && findmnt "$map" >/dev/null 2>&1; then
                fusermount -u -z "$map" 2>/dev/null
                if [ $? -eq 0 ]; then
                    echo "Unmounted EWF: $map"
                    EWF_FOUND=true
                fi
            fi
        done
        if [ "$EWF_FOUND" = false ]; then
            echo "No active EWF mounts found."
        fi
        echo "Finished!"
        ;;
    "")
        show_help
        ;;
    *)
        if [ "$EUID" -ne 0 ]; then
            echo "Error: mount must be executed as root/sudo"
            exit 1
        fi
        if [ -n "$1" ] && [ -n "$2" ]; then
            MOUNT_MODE="ro"
            if [ "$3" = "rw" ]; then
                MOUNT_MODE="rw"
            fi
            if [ ! -d "$2" ]; then
                echo "$2: no such directory"
                exit 1
            fi
            echo "Mounting $1 to $2 ($MOUNT_MODE)..."
            mount -o "$MOUNT_MODE" "$1" "$2"
            if [ $? -eq 0 ]; then
                echo "Mounted succesfully!"
            else
                echo "Mounting failed."
            fi
        else
            echo "Error: invalid syntax"
            show_help
        fi
        ;;
esac