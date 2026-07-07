#!/bin/bash

# Product of ProRail BV
# Author: Chris Zuidervaart
# Updated: 6-jul-2026

show_logo() {
	# custom logo
	echo ""
	echo ' /$$$$$$$                                                /$$'
	echo '| $$__  $$                                              | $$'
	echo '| $$  \ $$ /$$$$$$/$$$$   /$$$$$$  /$$   /$$ /$$$$$$$  /$$$$$$'
	echo '| $$$$$$$/| $$_  $$_  $$ /$$__  $$| $$  | $$| $$__  $$|_  $$_/'
	echo '| $$____/ | $$ \ $$ \ $$| $$  \ $$| $$  | $$| $$  \ $$  | $$'
	echo '| $$      | $$ | $$ | $$| $$  | $$| $$  | $$| $$  | $$  | $$ /$$'
	echo '| $$      | $$ | $$ | $$|  $$$$$$/|  $$$$$$/| $$  | $$  |  $$$$/'
	echo '|__/      |__/ |__/ |__/ \______/  \______/ |__/  |__/   \___/'
	echo ""
    echo "Product of ProRail   |   Author: Chris Zuidervaart"
}

show_help() {
	# manpage
    echo ""
    echo "Options:"
    echo "  -close, -exit, -stop		unmount all mounts"
	echo "  -ewf [E01 FILE] [PATH]	expert witness format mounting"
    echo "  -h, --help, -? 		help menu"
    echo "  -ls           		list disks and mounts in /mnt/ProRail"
    echo ""
    echo "Mounting Modes (optional):"
    echo "  ro	read-only (default)"
    echo "  rw	read-write"
    echo ""
    echo "Examples:"
    echo "  pmount -ls"
    echo "  sudo pmount /dev/sda1 /mnt/example"
    echo "  sudo pmount sdb2 /mnt/example rw"
    echo "  sudo pmount -ewf /mnt/example.E01 /mnt/ewf_example"
    echo ""
}

CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/pmount"
CACHE_FILE="$CACHE_DIR/devices.cache"
NEW_COLOUR='\033[0;36m'
NC='\033[0m'

list_media() {
	# does cache file exit? else create it
	if [ ! -d "$CACHE_DIR" ]; then
		sudo mkdir -p "$CACHE_DIR"
		sudo chmod 777 "$CACHE_DIR"
	fi
	
	# read cache
	if [ -f "$CACHE_FILE" ]; then
		mapfile -t KNOWN_DEVICES < "$CACHE_FILE"
	else
		KNOWN_DEVICES=()
	fi
	
	CURRENT_DEVICES=()
	
	# print title
	echo ""
	printf "%-15s %-8s %-8s\n" "NAME" "SIZE" "VENDOR"
	printf "%-15s %-8s %-8s\n" "-----" "-----" "-----" 
	
	# loop through devices to compare with cache
	lsblk -e 7 -o NAME,SIZE,VENDOR | tail -n +2 | while read -r NAME SIZE VENDOR; do
		CLEAN_NAME=$(echo "$NAME" | tr -d '├└─│')		
		echo "$CLEAN_NAME" >> "$CACHE_DIR/current_run.tmp"
		
		IS_NEW=true
		for KNOWN in "${KNOWN_DEVICES[@]}"; do
			if [ "$CLEAN_NAME" == "$KNOWN" ]; then
				IS_NEW=false
				break
			fi
		done
		
		# calculate padding for special characters (tree hierarchy)
		if [[ "$NAME" == **─* ]]; then
			VISUAL_LENGTH=$((${#CLEAN_NAME} + 2))
		else
			VISUAL_LENGTH=${#NAME}
		fi
		
		SPACES_TO_ADD=$((15 - VISUAL_LENGTH))
		PADDING=""
		for ((i=0; i<SPACES_TO_ADD; i++)); do PADDING+=" "; done
	
		# print coloured
		if [ "$IS_NEW" = true ] && [ ${#KNOWN_DEVICES[@]} -gt 0 ]; then
			printf "${NEW_COLOUR}%s%s %-8s %-8s (NEW)${NC}\n" "$NAME" "$PADDING" "$SIZE" "$VENDOR"
		else
			printf "%s%s %-8s %-8s\n" "$NAME" "$PADDING" "$SIZE" "$VENDOR"
		fi
	done
		
	# active mounts
	# print title
	echo ""
	printf "%-15s %-8s %s\n" "ACTIVE MOUNTS" "SIZE" "MOUNTED ON"
	printf "%-15s %-8s %s\n" "-----" "-----" "-----"
	
	# loop through active mounts
	# df -h | grep "/mnt/ProRail" 2>/dev/null || echo "none"
	df -h --output=source,size,target | tail -n +2 | while read -r SOURCE SIZE TARGET; do
		
		# is mount ProRail mount?
		if [[ "$TARGET" == *"/mnt/ProRail"* ]]; then
			printf "%-15s %-8s %s\n" "$SOURCE" "$SIZE" "$TARGET"
		fi
	done
	
	# active EWF mounts
	printf "\nACTIVE EWF MOUNTS\n-----\n"
	mount | grep "type fuse" | awk '{print $3}' | grep "ewf"
	echo ""
	
	# update cache
	if [ -f "$CACHE_DIR/current_run.tmp" ]; then
		mv "$CACHE_DIR/current_run.tmp" "$CACHE_FILE"
	else
		> "$CACHE_FILE"
	fi
}

ewf_mount() {
    local_image="$1"
    local_ewfmount="$2" 
    
    # EWF tools installed?
    if ! command -v ewfmount &> /dev/null; then
        echo "Error: ewfmount not installed. Consider installing using: sudo apt install ewf-tools"
        exit 1
    fi
    
    # root/sudo privilege?
    if [ "$EUID" -ne 0 ]; then
        echo "Error: EWF mount must be executed as root/sudo"
        exit 1
    fi
    
    # EWF mounting logic
    if [ -n "$local_image" ] && [ -n "$local_ewfmount" ]; then
    
        # image file exists?       
        if [ ! -f "$local_image" ]; then
            echo "$local_image: no image found: no such file or directory"
            exit 1
        fi
        
        # mount file exists?
        if [ ! -d "$local_ewfmount" ]; then
            echo "$local_ewfmount: no such file or directory"
            exit 1
        fi
        
        # EWF Mounting...
        echo "ewf mounting $local_image to $local_ewfmount"
        ewfmount "$local_image" "$local_ewfmount"
        
        if [ $? -eq 0 ]; then
            echo "EWF mount succesful! RAW image can be found in: ${local_ewfmount%/}/ewf1"
        else
            echo "Error: EWF mount failed: unknown error during ewfmount."
        fi
    else
        echo "Error: invalid arguments."
    fi
}

regular_mount() {
	disk="$1"
	dir="$2"
	mode="$3"
	
	# root/sudo privilege?
	if [ "$EUID" -ne 0 ]; then
		echo "Error: mount must be executed as root/sudo"
		exit 1
	fi
	
	# parameter 1 & 2?
	if [ -n "$disk" ] && [ -n "$dir" ]; then
		
		# sanitize: add /dev/
		SRC_DISK="$1"
		if [[ "$SRC_DISK" != /* ]] && [ -b "/dev/$SRC_DISK" ]; then
			SRC_DISK="/dev/$SRC_DISK"
		fi
		
		# Mount mode
		MOUNT_MODE="ro"
		MOUNT_TEXT="read-only"
		if [ "$mode" = "rw" ]; then
			MOUNT_MODE="rw"
			MOUNT_TEXT="read-write"
		fi
		
		# disk exists?
		if [ ! -b "$SRC_DISK" ]; then
			echo "Error: device $SRC_DISK does not exist."
			exit 1
		fi
		
		# dir exists?
		if [ ! -d "$dir" ]; then
			echo "$dir: no such directory"
			exit 1
		fi
		
		# Mounting...
		echo "Mounting $SRC_DISK to $dir ($MOUNT_TEXT)..."
		mount -o "$MOUNT_MODE" "$SRC_DISK" "$dir"
		if [ $? -eq 0 ]; then
			echo "Mounted succesfully!"
		else
			echo "Mounting failed."
		fi
	else
		echo "Error: invalid syntax"
	fi
}

case "$1" in
    -h|--help|-?)
        show_help
        ;;
    -ls)
        list_media
        ;;
    -ewf)
		ewf_mount "$2" "$3"
        ;;
    -exit|-stop|-close)
		# root / sudo privilegge?
        if [ "$EUID" -ne 0 ]; then
            echo "Error: Exit/stop must be executed as root/sudo"
            exit 1
        fi
        
        # unmounting active mounts
        echo "Syncing data..."
        sync
        
        echo "Searching for active regular mounts under /mnt/ProRail..."
        REGULAR_MOUNT=false
        
        for active_mount in $(findmnt -n -o TARGET --raw | grep "/mnt/ProRail" | tac); do
            echo "- Unmounting: $active_mount"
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
                    echo "- Unmounted EWF: $map"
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
        show_logo
        show_help
        ;;
    *)
        regular_mount "$1" "$2" "$3"
        ;;
esac
