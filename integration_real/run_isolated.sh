#!/usr/bin/env bash
# Runs the real-API integration tests against an ISOLATED API: a packaged sacco-fms-core jar on a
# throwaway database (migrations V1..V54) with the development-only OUTBOX one-time-code adapter.
# Never run it against a real installation. It creates and drops its own database and container and
# does not touch any other database.
#
# Requires: Docker with the sacco-fms-core Postgres container running, the packaged jar, node, flutter.
#   CORE=/path/to/sacco-fms-core PG=sacco-fms-core-postgres-1 NET=sacco-fms-core_default ./run_isolated.sh
set -euo pipefail
CORE="${CORE:-../../sacco-fms-core}"; PG="${PG:-sacco-fms-core-postgres-1}"; NET="${NET:-sacco-fms-core_default}"
DB=sacco_fms_http; NAME=sacco-http; ADMIN_PASS='Flut-Check-Pass-2026'
JAR="$(cd "$CORE" && pwd)/target/sacco-fms-core-0.1.0.jar"; DBP=$(grep '^DB_PASSWORD=' "$CORE/.env" | cut -d= -f2-); JW="$(openssl rand -hex 32)"   # a fresh throw-away secret: the application refuses the example secret that .env.example ships
docker rm -f $NAME >/dev/null 2>&1 || true
docker exec $PG psql -U sacco -d postgres -c "DROP DATABASE IF EXISTS $DB WITH (FORCE)" -c "CREATE DATABASE $DB OWNER sacco" >/dev/null
MSYS_NO_PATHCONV=1 docker run -d --name $NAME --network "$NET" -p 127.0.0.1:18080:8080 -v "$JAR":/app.jar:ro \
  -e DB_URL=jdbc:postgresql://postgres:5432/$DB -e DB_USER=sacco -e DB_PASSWORD="$DBP" -e JWT_SECRET="$JW" \
  -e BOOTSTRAP_TENANT_CODE=FLUT -e BOOTSTRAP_TENANT_NAME="Flutter Check Sacco" -e BOOTSTRAP_ADMIN_EMAIL=admin@flut.local -e BOOTSTRAP_ADMIN_PASSWORD="$ADMIN_PASS" \
  -e APP_MOBILE_OTP_OUTBOX_ALLOWED=true -e APP_MOBILE_ALLOW_UNVERIFIED_KEYS=true -e APP_MOBILE_NONPRODUCTION_ENVIRONMENT=true -e APP_MOBILE_MEMBER_TRANSFERS_ALLOWED=true -e EOD_SCHEDULER_ENABLED=false maven:3.9.11-eclipse-temurin-21 java -jar /app.jar >/dev/null
trap 'docker rm -f $NAME >/dev/null 2>&1; docker exec $PG psql -U sacco -d postgres -c "DROP DATABASE IF EXISTS $DB WITH (FORCE)" >/dev/null' EXIT
for i in $(seq 1 60); do sleep 4; curl -s http://127.0.0.1:18080/actuator/health | grep -q UP && break; done
for i in $(seq 1 30); do [ "$(docker exec $PG psql -U sacco -d $DB -Atc "select count(*) from app_users where email='admin@flut.local'")" = "1" ] && break; sleep 2; done
docker exec $PG psql -U sacco -d $DB -Atc "insert into app_users(id,tenant_id,email,password_hash,role,enabled) select gen_random_uuid(),tenant_id,'admin2@flut.local',password_hash,'TENANT_ADMIN',true from app_users where email='admin@flut.local'" >/dev/null
export SACCO_REAL_API=http://127.0.0.1:18080 SACCO_REAL_TENANT=FLUT SACCO_REAL_ADMIN=admin@flut.local SACCO_REAL_ADMIN_PASSWORD="$ADMIN_PASS" SACCO_REAL_DB=$DB SACCO_REAL_PG=$PG
node integration_real/seed_real_data.mjs
flutter test -j 1 integration_real/real_api_test.dart integration_real/financial_real_test.dart integration_real/hardware_real_test.dart integration_real/transfers_real_test.dart integration_real/financial_ui_real_test.dart
