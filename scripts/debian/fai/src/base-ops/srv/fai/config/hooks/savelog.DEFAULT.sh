#!/bin/bash
# add a login warning if a package or script failed during the install

if [ "$(< "$LOGDIR/task_error")" -gt 0 ] || grep -q 'unknown packages are removed' "$LOGDIR/software.log"; then
    echo 'WARNING: the fai install had errors, see /var/log/fai/localhost/last/error.log' >> "$target/etc/motd"
fi
