# Seamline (working name)
Live cricket scores: an Android app (`app/`, Flutter) and the PHP server with its admin panel (`server/`, for cPanel).

- The app reads only our server, or its own sample matches when no server is set. The data provider's key stays on the server.
- `server/`: upload to cPanel, open the site, follow the installer. Cron runs `cron.php` every minute.
- `tests/`: server tests (`python3 tests/t.py`, `php tests/unit.php`). App tests run on GitHub Actions.

Flags: circle-flags (MIT). Type: Figtree (OFL). The ball: rendered for this app with Blender (tool/ball.py). No team, league or board logos are used.
