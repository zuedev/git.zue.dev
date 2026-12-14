#!/bin/bash

# This script makes sure everything under /repositories is readable by other users.
#
# The cgit container mounts the same directory read-only and its CGI worker runs as an unprivileged user (nginx), which
# is "other" as far as the git user's files are concerned. cgit silently skips any repository it cannot open, so a repo
# that isn't world-readable simply never shows up on the site.
#
# Only entries that are actually missing permissions are touched, so this is quiet and cheap when nothing is wrong.

REPO_ROOT="${REPO_ROOT:-/repositories}"
LOCK_FILE=/var/lock/fix-repo-perms.lock

exec 9>"$LOCK_FILE"
if ! flock --nonblock 9; then
  echo "Another instance is already running. Exiting."
  exit 1
fi

# Directories need read + execute for others (005), files need read (004).
find "$REPO_ROOT" -type d ! -perm -005 -printf 'Fixing directory permissions: %p (%m)\n' -exec chmod o+rx {} +
find "$REPO_ROOT" -type f ! -perm -004 -printf 'Fixing file permissions: %p (%m)\n' -exec chmod o+r {} +
