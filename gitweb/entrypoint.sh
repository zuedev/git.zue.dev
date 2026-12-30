#!/bin/sh
set -e

# Keep git from looking for settings in /root, which the gitweb user can't read.
export HOME=/var/empty

# Run gitweb as its own user, on a socket only nginx can use. -c is how many
# requests can run at once, and -f sends gitweb's errors to the nginx log.
rm -f /run/gitweb.sock
spawn-fcgi -s /run/gitweb.sock -M 0600 -U nginx -u gitweb -- /usr/bin/fcgiwrap -c 8 -f

# Only gitweb needs the passwords.
unset PRIVATE_REPOS ADMIN_PASSWORD

exec nginx -g 'daemon off;'
