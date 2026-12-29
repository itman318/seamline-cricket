#!/bin/bash
# up.sh <port> <db> : fresh copy of the server on its own MariaDB database, not installed yet
P=$1; D=$2; R=/tmp/seam_$P; S=/tmp/seamdb/s.sock
if ! mariadb -S $S -e 'select 1' >/dev/null 2>&1; then
  mkdir -p /tmp/seamdb/d; chown -R mysql /tmp/seamdb; mariadb-install-db --user=mysql --datadir=/tmp/seamdb/d >/dev/null 2>&1
  (nohup mariadbd --no-defaults --user=mysql --datadir=/tmp/seamdb/d --socket=$S --port=3399 --bind-address=127.0.0.1 --pid-file=/tmp/seamdb/p >/tmp/seamdb/log 2>&1 &)
  for i in $(seq 30); do mariadb -S $S -e 'select 1' >/dev/null 2>&1 && break; sleep .4; done
fi
mariadb -S $S -e "DROP DATABASE IF EXISTS $D; CREATE DATABASE $D CHARACTER SET utf8mb4; CREATE USER IF NOT EXISTS 'sm'@'127.0.0.1' IDENTIFIED BY 'smpass'; GRANT ALL ON $D.* TO 'sm'@'127.0.0.1'; CREATE USER IF NOT EXISTS 'sm'@'localhost' IDENTIFIED BY 'smpass'; GRANT ALL ON $D.* TO 'sm'@'localhost'"
[ -f $R.pid ] && kill $(cat $R.pid) 2>/dev/null; mkdir -p $R; find $R -mindepth 1 -delete; cp -a /home/user/seam/server/. $R/
cat > /home/user/seam/tests/router.php <<'P'
<?php $p = parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH); if (preg_match('~^/(app|storage)(/|$)~', $p)) { http_response_code(403); exit; }
if ($p !== '/' && is_file($_SERVER['DOCUMENT_ROOT'] . $p) && !str_ends_with($p, '.php')) return false; $_SERVER['SCRIPT_NAME'] = '/index.php'; require $_SERVER['DOCUMENT_ROOT'] . '/index.php';
P
cd $R; PHP_CLI_SERVER_WORKERS=5 nohup php -d pdo_mysql.default_socket=$S -S 127.0.0.1:$P -t $R /home/user/seam/tests/router.php >/tmp/seam_$P.log 2>&1 &
echo $! > $R.pid; sleep .8
