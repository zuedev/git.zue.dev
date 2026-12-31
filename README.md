# git.zue.dev

> Server configuration for my git server, powered by Docker.

## Abstract

This repository contains the necessary configuration files and instructions to set up an opinionated self-hosted git server using Docker. The server is designed to be secure, efficient, and easy to manage, allowing users to host their git repositories without relying on third-party services.

## Development

To start the development environment, run the following command:

```bash
docker compose -f docker-compose.dev.yaml up --build --remove-orphans --watch
```

## Themes

The dropdown at the top of the website switches between "Modern", the default, and "gitweb", which is gitweb's own look. The choice is saved in a cookie, so each visitor has their own. The modern theme is in `gitweb/theme_modern.html`, written with Tailwind CSS, which compiles it in the browser.

## Private repositories

Repositories are public on the website unless they have a password. Passwords are set in a `.env` file next to `docker-compose.yaml` on the server, one `repo=password` per line:

```bash
PRIVATE_REPOS='
secret-project=a long random password
clients=another long password
'
```

An entry also covers everything below it, so `clients` protects `clients/app` too. Passwords can't contain a single quote (`'`), because it ends the value.

Keep the file readable only by you (`chmod 600 .env`), and apply changes with `docker compose up -d gitweb`.

Private repositories are left out of the project list, and opening one directly asks for its password. Any username works. The password is for the website only; cloning and pushing still use SSH.

### Seeing every repository

Set an admin password in the same `.env` file, and apply it the same way:

```bash
ADMIN_PASSWORD='a long random password'
```

Then use the "Admin sign in" link at the top of any page (or open `/?login`) and enter it, with any username. The project list now includes private repositories, and they open without asking for their own passwords. You stay signed in for 30 days, or until you use the "sign out" link. Changing the password signs out every browser. Without `ADMIN_PASSWORD`, there is no link and no admin sign-in.

### Things to watch

- **Add the password before the first push.** Until then, the repository is public.
- **Check each new entry in a private browser window.** A misspelled repository name isn't detected, and leaves the real one public.
- **Use long random passwords.** Attempts are only slowed down, and anyone who guesses a repository's name can see that it exists.
- **Check the mirrors in `.gitinfo`.** They are still pushed to, so they need to be private as well.
- **Don't serve private repositories with cgit.** It ignores these passwords.
