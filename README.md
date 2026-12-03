*This project has been created as part of the 42 curriculum by msafa.*

# Inception

## Description

Inception is a system administration project. The goal is to build a small web
infrastructure with Docker, inside a virtual machine, from my own Dockerfiles.

The stack has 3 services. Each one runs in its own container:

| Service   | Role                                              | Port (internal) |
|-----------|---------------------------------------------------|-----------------|
| nginx     | The only entry point. HTTPS with TLSv1.2/TLSv1.3. | 443 → 7000      |
| wordpress | WordPress + php-fpm (FastCGI). No web server.     | 9000            |
| mariadb   | The WordPress database.                           | 3306            |

A browser connects to `https://msafa.42.fr` (port 443). nginx serves static files and
sends `.php` requests to php-fpm at `wordpress:9000`. php-fpm reads and writes the
database at `mariadb:3306`.

## Instructions

Requirements: a Linux VM with Docker, Docker Compose and `make`.

1. Add the domain to `/etc/hosts`:
   ```
   127.0.0.1   msafa.42.fr
   ```
2. Create `srcs/.env` (no passwords in it):
   ```
   DOMAIN_NAME=msafa.42.fr
   MARIADB_DATABASE=wordpress
   MARIADB_USER=<db user>
   MARIADB_HOST=mariadb
   WP_TITLE=<site title>
   WP_ADMIN_USER=<admin name, must not contain "admin">
   WP_ADMIN_EMAIL=<email>
   WP_USER=<second user>
   WP_USER_EMAIL=<email>
   ```
3. Create the secret files in `secrets/` (one password per file, no `KEY=` prefix):
   `db_root_password.txt`, `db_password.txt`, `wp_admin_password.txt`,
   `wp_user_password.txt`.
4. Build and start:
   ```
   make
   ```
5. Open `https://msafa.42.fr` and accept the self-signed certificate warning.

| Make rule | What it does |
|-----------|--------------|
| `make` / `make up` | Creates `/home/msafa/data/{mariadb,wordpress}`, builds the images and starts the stack. |
| `make down`  | Stops and removes the containers and the network. Data stays. |
| `make clean` | `down` + removes the 3 project images. Data stays. |
| `make fclean`| `clean` + removes the volumes and deletes `/home/msafa/data`. **All data is lost.** |
| `make re`    | `fclean`, then `make`. |

## Project description

### Use of Docker and sources

Every image is built from `alpine:3.23` (the penultimate stable Alpine). No ready-made
image (nginx, wordpress, mariadb) is pulled. Each service has `pull_policy: build` and an
explicit tag (`<service>:inception`), so Compose never pulls an official image.

```
Makefile
secrets/                     # passwords (git-ignored)
srcs/
  .env                       # non-secret config (git-ignored)
  docker-compose.yml
  requirements/
    mariadb/   Dockerfile, .dockerignore, conf/mariadb-server.cnf, tools/init.sh
    wordpress/ Dockerfile, .dockerignore, conf/www.conf, conf/php.ini, tools/setup.sh
    nginx/     Dockerfile, .dockerignore, conf/nginx.conf
```

### Main design choices

- **PID 1 is the real daemon.** Each entrypoint ends with `exec` (`mariadbd`,
  `php-fpm84 -F`) and nginx runs with `daemon off;`. No `tail -f` or infinite loops.
  `docker stop` sends SIGTERM straight to the daemon.
- **Idempotent setup.** `init.sh` and `setup.sh` check what already exists, so a restart
  does not reinstall anything. The wait for MariaDB is bounded (30 tries).
- **TLS certificate at build time.** nginx makes a self-signed certificate with
  `openssl` in the Dockerfile. The key is never in git. nginx needs no entrypoint script.
- **nginx listens on 7000 inside the container.** Compose maps VM port 443 to it
  (`"443:7000"`). `absolute_redirect off;` stops nginx from writing `:7000` in redirects.
- **php-fpm listens on `9000`, not `127.0.0.1:9000`**, so nginx (another container) can
  reach it. It is still private: wordpress publishes no port.
- **One password per secret file.** Each container reads only the secrets it needs.
- **2 WordPress users:** an administrator (name without "admin") and an author.

### Virtual Machines vs Docker

A VM emulates a full computer with its own kernel. It is heavy (GBs, slow to start) but
strongly isolated. A Docker container shares the host kernel and isolates only processes,
files and network with namespaces and cgroups. It is light (MBs, starts in seconds).
Here the VM is the host, and Docker runs one small container per service inside it.

### Secrets vs Environment Variables

Environment variables are easy to use but visible: `docker inspect`, `/proc/<pid>/environ`
and child processes can read them. They hold non-secret config (`srcs/.env`: domain,
user names, database name). Docker secrets are files mounted at `/run/secrets/<name>`,
only in the containers that declare them, and never in the image or in `inspect`. They
hold the passwords (`secrets/*.txt`). Both `.env` and `secrets/` are git-ignored.

### Docker Network vs Host Network

With `network_mode: host`, a container uses the host network directly: every port it
opens is open on the host, and there is no isolation. A user-defined bridge network
(`inception`) gives the containers a private network with built-in DNS, so they reach
each other by service name (`wordpress:9000`, `mariadb:3306`). Only nginx publishes a
port (443). MariaDB and php-fpm cannot be reached from outside.

### Docker Volumes vs Bind Mounts

A bind mount maps a host path directly into a container (`/host/path:/container/path`).
Docker does not manage it. A named volume is created and managed by Docker
(`docker volume ls`, `inspect`, `rm`). This project uses 2 named volumes (`mariadb`,
`wordpress`) with the `local` driver. `driver_opts` (`type: none`, `o: bind`,
`device: /home/msafa/data/<name>`) tell Docker where to store the data on the host.
They are still named volumes: Docker lists and manages them, and Compose refers to
them by name.

## Resources

- Docker official documentation: https://docs.docker.com/
- My own 42 webserv project: to understand the nginx configuration file and web server
  concepts (HTTP, server blocks, CGI)
- nginx official documentation: https://nginx.org/en/docs/
- WordPress / WP-CLI official documentation: https://developer.wordpress.org/cli/commands/
- PHP-FPM official documentation: https://www.php.net/manual/en/install.fpm.php
- MariaDB official documentation: https://mariadb.com/docs/

### AI usage

I used Claude (Anthropic) as a coach during the whole project:

- **Explanations:** Docker concepts (PID 1, FastCGI, TLS, named volumes, secrets,
  ports), and the meaning of each Dockerfile/config line.
- **Reviews and debugging:** reading my files and container logs, finding errors
  (typos, TLS error on `mariadb-admin ping`, PHP memory limit, the `:7000` redirect).
- **Written by the AI on request, then reviewed and explained line by line:** the
  trimmed `www.conf`, `nginx.conf`, the `clean`/`fclean`/`re` Makefile rules, parts of
  `setup.sh` (the `||` guards), and a first draft of this README and the docs.
- **Interactive learning pages:** Claude built interactive web pages (artifacts) that
  show how the services, network, volumes and ports connect, so I could understand the
  whole flow visually.
- **Notes and revision:** the same pages save my notes for each step (definition,
  issues, solution, what I learned), so I can remember them and revise when I want.
- **Subject compliance:** checking my project against the subject requirements and
  rules (base image, no `latest`, no passwords in files, PID 1, port 443 only, volumes).
- **Knowledge tests:** quizzes on my own code and evaluator-style deep questions, to
  prepare me for the defense.

## Evaluation commands

```sh
docker run --rm -it alpine:3.23 sh
docker run -it --name test alpine:3.23 sh   # touch /hello.txt, exit
docker start -ai test                       # ls /hello.txt -> exists
docker rm test
```
This starts a temporary container. `--rm` deletes it when you exit, so every file you create inside it is lost.

```sh
docker network ls
```
List the networks: inception uses the bridge driver.

```sh
docker exec -it mariadb mariadb -u root -p
SELECT user, host FROM mysql.user;
SELECT user_login FROM wordpress.wp_users;
```
Log in to MariaDB, then show the MariaDB users and the WordPress users.

**Change the nginx port on the VM (example: 443 -> 8443)**
1. In `srcs/docker-compose.yml`, change the left side: `"8443:7000"`.
2. Run `make up`.
3. Tell WordPress its new address:

   ```sh
   docker exec wordpress wp option update home "https://msafa.42.fr:8443" --path=/var/www/html --allow-root
   docker exec wordpress wp option update siteurl "https://msafa.42.fr:8443" --path=/var/www/html --allow-root
   ```

4. Test: `curl -kI https://msafa.42.fr:8443` and `docker port nginx`.

**Change the nginx port inside the container (example: 7000 -> 7001)**
1. In `srcs/requirements/nginx/conf/nginx.conf`: `listen 7001 ssl;`
2. In `srcs/docker-compose.yml`, change the right side: `"443:7001"`.
3. Run `make up` (it rebuilds the image).
4. Test: `curl -kI https://msafa.42.fr` and `docker port nginx`.

**Delete everything (containers, images, volumes, networks)**

```sh
docker stop $(docker ps -qa)
docker rm $(docker ps -qa)
docker rmi -f $(docker images -qa)
docker volume rm $(docker volume ls -q)
docker network rm $(docker network ls -q) 2>/dev/null
```
