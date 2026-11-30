# Developer documentation

## Set up the environment from scratch

### Prerequisites

- A Linux VM (this project uses Alpine Linux) with `docker`, `docker compose` and `make`.
- Your user can run `docker` (member of the `docker` group).
- `/etc/hosts` has the line `127.0.0.1   msafa.42.fr`.

### Configuration files

1. `srcs/.env`: non-secret settings. All 3 services use these exact names:
   `DOMAIN_NAME`, `MARIADB_DATABASE`, `MARIADB_USER`, `MARIADB_HOST`, `WP_TITLE`,
   `WP_ADMIN_USER`, `WP_ADMIN_EMAIL`, `WP_USER`, `WP_USER_EMAIL`.
   `WP_ADMIN_USER` must not contain "admin" (the setup script stops if it does).
2. `secrets/`: one password per file, no `KEY=` prefix:

   | File | Mounted at | Used by |
   |------|-----------|---------|
   | `db_root_password.txt` | `/run/secrets/db_root_password` | mariadb |
   | `db_password.txt` | `/run/secrets/db_password` | mariadb, wordpress |
   | `wp_admin_password.txt` | `/run/secrets/wp_admin_password` | wordpress |
   | `wp_user_password.txt` | `/run/secrets/wp_user_password` | wordpress |

   Make them with `chmod 600`. Both `srcs/.env` and `secrets/` are in `.gitignore`.
   Check with `git status` before every commit.

## Build and launch

```
make            # mkdir /home/msafa/data/{mariadb,wordpress} + docker compose up -d --build
make down       # docker compose down
make clean      # down + remove the 3 images
make fclean     # clean + remove volumes + delete /home/msafa/data
make re         # fclean + make
```

The Makefile calls `docker compose -f srcs/docker-compose.yml`. Each service has
`build: requirements/<service>`, `image: <service>:inception` and `pull_policy: build`.

Start order: mariadb → wordpress → nginx (`depends_on`). `depends_on` sets only the
order. wordpress waits for MariaDB with a bounded `mariadb-admin ping` loop (30 tries).

What each container does at start:

- **mariadb** (`tools/init.sh`): checks env and secrets. On the first run, it creates
  the database and the user, and sets the root password. Then `exec mariadbd`.
- **wordpress** (`tools/setup.sh`): checks env and secrets, waits for MariaDB, then
  downloads WordPress, creates `wp-config.php`, installs the site and creates the
  second user (each step only if not done yet). Then `exec php-fpm84 -F`.
- **nginx**: no script. The certificate is made at build time.
  `CMD ["nginx", "-g", "daemon off;"]`.

## Manage containers and volumes

```
docker ps                                   # running containers and ports
docker logs -f wordpress                    # follow the logs of one service
docker exec -it wordpress sh                # open a shell in a container
docker exec -w /var/www/html wordpress wp user list --allow-root
docker exec -w /var/www/html wordpress wp option get siteurl --allow-root
docker compose -f srcs/docker-compose.yml build nginx   # rebuild one image
docker network ls                           # srcs_inception
docker volume ls                            # srcs_mariadb, srcs_wordpress
docker volume inspect srcs_wordpress        # shows device: /home/msafa/data/wordpress
```

After you change a Dockerfile, a script or a conf file, run `make up` again. It rebuilds
the images (`--build`).

Ports (change both ends together):

| Link | Listen side | Connect side |
|------|-------------|--------------|
| browser → nginx | compose `ports: "443:7000"` (left) | URL + WordPress `siteurl`/`home` |
| Docker → nginx | `listen 7000 ssl;` in `nginx.conf` | compose `ports:` (right) |
| nginx → php-fpm | `listen = 9000` in `www.conf` | `fastcgi_pass wordpress:9000;` |
| php-fpm → mariadb | `port=3306` in `mariadb-server.cnf` | `DB_HOST` in `wp-config.php`, ping in `setup.sh` |

## Where the data is stored

| Data | Named volume | In the container | On the host |
|------|--------------|------------------|-------------|
| Database | `mariadb` | `/var/lib/mysql` | `/home/msafa/data/mariadb` |
| Website files | `wordpress` | `/var/www/html` (wordpress and nginx) | `/home/msafa/data/wordpress` |

The volumes use the `local` driver with `type: none`, `o: bind`, `device:` set to the
host folder. The data survives `make down` and `make up`, and a container crash.
Only `make fclean` deletes it.

The files in the volumes belong to container users (root, mysql, nobody), so delete
them through a container (`make fclean` does this), not with `rm` as your user.
