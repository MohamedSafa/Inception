# User documentation

## What the stack provides

| Service   | What it does for you |
|-----------|----------------------|
| nginx     | The web server. It is the only door in, on `https://msafa.42.fr` (port 443). |
| wordpress | The WordPress website and its admin panel (runs PHP with php-fpm). |
| mariadb   | The database that stores posts, pages, users and settings. |

## Start and stop

Run these commands from the project root:

| Command      | Effect |
|--------------|--------|
| `make`       | Build and start everything. |
| `make down`  | Stop everything. The website data is kept. |
| `make up`    | Start again after `make down`. |
| `make fclean`| Delete everything, **including the website and database data**. |

## Access the website

1. Make sure `/etc/hosts` has the line `127.0.0.1   msafa.42.fr`.
2. Open `https://msafa.42.fr` in a browser.
3. The browser warns about the certificate. This is normal: the certificate is
   self-signed. Accept the risk and continue. The connection is still encrypted.

## Access the administration panel

1. Open `https://msafa.42.fr/wp-admin` (or `https://msafa.42.fr/wp-login.php`).
2. Log in with the administrator name (`WP_ADMIN_USER` in `srcs/.env`) and the
   administrator password (`secrets/wp_admin_password.txt`).
3. The second user (`WP_USER`) is an author. It can write posts, but cannot change
   the site settings.

## Credentials

| What | Where |
|------|-------|
| User names, emails, domain, database name | `srcs/.env` |
| MariaDB root password | `secrets/db_root_password.txt` |
| MariaDB WordPress user password | `secrets/db_password.txt` |
| WordPress admin password | `secrets/wp_admin_password.txt` |
| WordPress second user password | `secrets/wp_user_password.txt` |

These files are not in git. Keep them private. To change a password after the first
install, change it in WordPress (Users → Profile) or in MariaDB. Changing the file
alone does not update an existing install.

## Check that the services run

```
docker ps                        # 3 containers: nginx, wordpress, mariadb, all "Up"
docker logs --tail 20 nginx      # also: wordpress, mariadb
curl -k -I https://msafa.42.fr   # HTTP/1.1 200 OK
```

- `STATUS` must say `Up`, not `Restarting`.
- Only nginx shows a port: `0.0.0.0:443->7000/tcp`.
- `http://msafa.42.fr` (port 80) must fail: only HTTPS is allowed.
