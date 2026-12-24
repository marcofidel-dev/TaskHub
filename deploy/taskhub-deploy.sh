#!/usr/bin/env bash
# Se instala en el VPS como /usr/local/sbin/taskhub-deploy (root).
# Recibe por stdin un .tar.gz con backend/app.jar y frontend/, respalda la
# version actual, publica la nueva y vuelve atras si la API no responde.
set -Eeuo pipefail
umask 027

# Define: SERVICE JAR_PATH WEB_ROOT DB_NAME HEALTH_URL [HEALTH_CODE]
# shellcheck source=/dev/null
source "${TASKHUB_CONF:-/etc/taskhub-deploy.conf}"
: "${SERVICE:?}" "${JAR_PATH:?}" "${WEB_ROOT:?}" "${DB_NAME:?}" "${HEALTH_URL:?}"
HEALTH_CODE="${HEALTH_CODE:-401}"   # sin token, la API sana responde 401
BACKUPS="${BACKUPS:-/var/backups/taskhub}"
KEEP="${KEEP:-5}"
HEALTH_TRIES="${HEALTH_TRIES:-45}"

for c in rsync curl pg_dump runuser flock; do
  command -v "$c" >/dev/null || { echo "Falta instalar: $c"; exit 1; }
done

exec 9>"${LOCK_FILE:-/run/taskhub-deploy.lock}"
flock -n 9 || { echo "Ya hay un despliegue en curso"; exit 1; }

[[ -f $JAR_PATH && -f $WEB_ROOT/index.html ]] ||
  { echo "JAR_PATH o WEB_ROOT no apuntan a la version actual"; exit 1; }

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

echo "1/5 Recibiendo la version"
tar -xzf - -C "$tmp" --no-same-owner --no-same-permissions
[[ -s $tmp/backend/app.jar && -s $tmp/frontend/index.html ]] || { echo "Paquete incompleto"; exit 1; }
[[ -z $(find "$tmp" ! -type f ! -type d) ]] || { echo "Paquete con enlaces: rechazado"; exit 1; }

echo "2/5 Respaldando base de datos, JAR y web"
backup="$BACKUPS/$(date +%Y%m%d-%H%M%S)"
install -d -m 700 "$BACKUPS" "$backup"
runuser -u postgres -- pg_dump -Fc "$DB_NAME" > "$backup/db.dump"
cp -a "$JAR_PATH" "$backup/app.jar"
cp -a "$WEB_ROOT" "$backup/web"

jar_owner=$(stat -c %U:%G "$JAR_PATH"); jar_mode=$(stat -c %a "$JAR_PATH")
web_owner=$(stat -c %U:%G "$WEB_ROOT")

healthy() {
  local code
  for ((i = 0; i < HEALTH_TRIES; i++)); do
    code=$(curl -s -o /dev/null -m 5 -w '%{http_code}' "$HEALTH_URL" || true)
    [[ $code == "$HEALTH_CODE" ]] && return 0
    sleep 2
  done
  echo "La API respondio '$code'; se esperaba $HEALTH_CODE"
  return 1
}

rollback() {
  trap - ERR
  set +e
  echo "FALLO: restaurando la version anterior"
  systemctl stop "$SERVICE"
  cp -a "$backup/app.jar" "$JAR_PATH"
  rsync -a --delete --exclude=/.well-known "$backup/web/" "$WEB_ROOT/"
  systemctl start "$SERVICE"
  if healthy; then echo "Version anterior restaurada"; else echo "ATENCION: revisa journalctl -u $SERVICE"; fi
  echo "La base de datos no se toco al volver atras. Copia: $backup/db.dump"
  exit 1
}
trap rollback ERR

echo "3/5 Publicando el backend"
systemctl stop "$SERVICE"
cp "$tmp/backend/app.jar" "$JAR_PATH"
chown "$jar_owner" "$JAR_PATH"; chmod "$jar_mode" "$JAR_PATH"
systemctl start "$SERVICE"

echo "4/5 Comprobando la API"
healthy || rollback

echo "5/5 Publicando el frontend"
# Los assets anteriores se conservan 30 dias: una pestana abierta o un index.html
# en cache todavia los pide, y sin ellos la pagina queda en blanco.
sync_web=(rsync -rpI --chown="$web_owner" "--chmod=D755,F644")
[[ ! -d $tmp/frontend/assets ]] || "${sync_web[@]}" "$tmp/frontend/assets" "$WEB_ROOT/"
"${sync_web[@]}" --delete --exclude=/.well-known --exclude=/assets "$tmp/frontend/" "$WEB_ROOT/"
[[ ! -d $WEB_ROOT/assets ]] || find "$WEB_ROOT/assets" -type f -mtime +30 -delete

trap - ERR
find "$BACKUPS" -mindepth 1 -maxdepth 1 -type d -name '20*' | sort -r | tail -n +"$((KEEP + 1))" | xargs -r rm -rf --
echo "Despliegue correcto. Copia de la version anterior: $backup"
