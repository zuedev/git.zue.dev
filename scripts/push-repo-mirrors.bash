#!/bin/bash

# This script pushes the repository mirrors to their respective remote URLs if they are defined in the .gitinfo file.

LOCK_FILE=/var/lock/push-repo-mirrors.lock

exec 9>"$LOCK_FILE"
if ! flock --nonblock 9; then
  echo "Another instance is already running. Exiting."
  exit 1
fi

for repository in /repositories/*; do
  echo "Processing repository: $(basename "$repository")"

  cd /repositories/$(basename "$repository")

  gitinfoExists=$(git ls-tree HEAD -- .gitinfo 2>/dev/null)

  echo "gitinfoExists: $gitinfoExists"

  # does gitinfo exist?
  if [ -z "$gitinfoExists" ]; then
    echo "No .gitinfo found for $(basename "$repository"). Skipping."
    continue
  fi

  gitinfoContents=$(git cat-file -p @:.gitinfo)

  echo "gitinfoContents: $gitinfoContents"

  # extract mirrors from gitinfo (json format)
  mirrors=$(echo "$gitinfoContents" | jq -r '.mirrors[]')

  echo "Extracted mirrors: $mirrors"

  # push to each mirror
  while IFS= read -r mirror; do
    [ -z "$mirror" ] && continue
    # Match the whole host: the token is sent to it, and .gitinfo may not be ours.
    case "$mirror" in
      https://github.com/* | github.com/*)
        # do we have a /run/secrets/github_token defined?
        if [ ! -f /run/secrets/github_token ]; then
          echo "/run/secrets/github_token not found. Skipping push to $mirror."
          continue
        fi

        GITHUB_TOKEN=$(cat /run/secrets/github_token)

        mirror_host="${mirror#https://}"
        echo "Pushing to GitHub mirror: $mirror"
        git push --mirror "https://x-access-token:$GITHUB_TOKEN@$mirror_host" 2>&1 | sed "s/$GITHUB_TOKEN/[REDACTED]/g" || echo "Failed to push to $mirror"
        ;;
      https://gitlab.com/* | gitlab.com/*)
        # do we have a /run/secrets/gitlab_token defined?
        if [ ! -f /run/secrets/gitlab_token ]; then
          echo "/run/secrets/gitlab_token not found. Skipping push to $mirror."
          continue
        fi

        GITLAB_TOKEN=$(cat /run/secrets/gitlab_token)

        mirror_host="${mirror#https://}"
        echo "Pushing to GitLab mirror: $mirror"
        git push --mirror "https://oauth2:$GITLAB_TOKEN@$mirror_host" 2>&1 | sed "s/$GITLAB_TOKEN/[REDACTED]/g" || echo "Failed to push to $mirror"
        ;;
      https://codeberg.org/* | codeberg.org/*)
        # do we have a /run/secrets/codeberg_token defined?
        if [ ! -f /run/secrets/codeberg_token ]; then
          echo "/run/secrets/codeberg_token not found. Skipping push to $mirror."
          continue
        fi

        CODEBERG_TOKEN=$(cat /run/secrets/codeberg_token)

        mirror_host="${mirror#https://}"
        echo "Pushing to Codeberg mirror: $mirror"
        git push --mirror "https://x-access-token:$CODEBERG_TOKEN@$mirror_host" 2>&1 | sed "s/$CODEBERG_TOKEN/[REDACTED]/g" || echo "Failed to push to $mirror"
        ;;
      *)
        echo "Unknown mirror type: $mirror. Skipping."
        ;;
    esac
  done <<< "$mirrors"
done