#!/bin/bash
# sourced by fai before task_partition; sets disklist to the largest eligible internal disk

_abort_disk_select() {
    echo "partition.DEFAULT.sh: $*" >&2
    lsblk -o NAME,TYPE,TRAN,RM,RO,SIZE,LABEL,MOUNTPOINT >&2
    if declare -F die >/dev/null 2>&1; then
        die "$*"
    fi
    return 1 2>/dev/null || exit 1
}

_select_largest_internal_disk() {
    local line
    local best_disk=""
    local best_size=0
    local -a eligible=()

    # -d: whole disks only, -n: no header, -b: size in bytes, -P: KEY="VAL" pairs
    while IFS= read -r line; do
        local NAME="" TYPE="" TRAN="" RM="" RO="" SIZE=""
        eval "$line"

        [[ "$TYPE" == "disk" ]] || continue

        # skip virtual, optical, floppy, and network block devices
        case "$NAME" in
            zram*|ram*|fd*|sr*|nbd*|rbd*|mtd*) continue ;;
        esac

        # require numeric non-zero size; skip read-only, removable, and usb disks
        [[ "$SIZE" =~ ^[0-9]+$ ]] && (( SIZE > 0 )) || continue
        [[ "$RO" == "0" ]] || continue
        [[ "$RM" == "0" ]] || continue
        [[ "$TRAN" != "usb" ]] || continue

        # skip any disk holding ventoy partitions
        if lsblk -no LABEL,PARTLABEL "/dev/$NAME" 2>/dev/null | grep -Eqw 'VTOYEFI|Ventoy'; then
            continue
        fi

        # skip any disk with mounted partitions or mounted device-mapper holders (including /dev/mapper/ventoy)
        if lsblk -no MOUNTPOINT "/dev/$NAME" 2>/dev/null | grep -q '[^[:space:]]'; then
            continue
        fi

        eligible+=("${NAME}:${SIZE}")

        if (( SIZE > best_size )); then
            best_size="$SIZE"
            best_disk="$NAME"
        fi
    done < <(lsblk -dnbP -o NAME,TYPE,TRAN,RM,RO,SIZE)

    if [[ -z "$best_disk" ]]; then
        _abort_disk_select "no eligible internal disk found"
        return 1
    fi

    disklist="$best_disk"
    export disklist
    echo "partition.DEFAULT.sh: eligible=(${eligible[*]}) selected disklist=${disklist} (${best_size} bytes)"
}

_select_largest_internal_disk
unset -f _select_largest_internal_disk _abort_disk_select
