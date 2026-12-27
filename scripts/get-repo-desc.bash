#!/bin/bash

# This script extracts the repository description from the .gitinfo file and writes it to the repository's description file.

REPO_ROOT="${REPO_ROOT:-/repositories}"
LOCK_FILE=/var/lock/get-repo-desc.lock

exec 9>"$LOCK_FILE"
if ! flock --nonblock 9; then
  echo "Another instance is already running. Exiting."
  exit 1
fi

# Repositories can be nested (group/repo), so look for directories with a HEAD file and don't search inside them.
while IFS= read -r -d '' repository; do
  name="${repository#"$REPO_ROOT"/}"
  echo "Processing repository: $name"

  cd "$repository" || continue

  gitinfoExists=$(git ls-tree HEAD -- .gitinfo 2>/dev/null)

  echo "gitinfoExists: $gitinfoExists"

  # does gitinfo exist?
  if [ -z "$gitinfoExists" ]; then
    echo "No .gitinfo found for $name. Blanking description."
    echo "" > "$repository/description"
    continue
  fi

  gitinfoContents=$(git cat-file -p @:.gitinfo)

  echo "gitinfoContents: $gitinfoContents"

  # extract description from gitinfo (json format)
  description=$(echo "$gitinfoContents" | grep -oP '"description":\s*"\K[^"]+')

  echo "Extracted description: $description"

  # write description to repository description file
  echo "$description" > "$repository/description"
done < <(find "$REPO_ROOT" -mindepth 1 -type d -exec test -f '{}/HEAD' \; -print0 -prune)
