#!/usr/bin/env bash
# Runs swaks inside the container against its own ports.
# Usage: ./smoke-test.sh you@example.com 'your-password' other@example.com
set -u
C=${CONTAINER:-mailserver}
USER_ADDR=$1 PASS=$2 OTHER=$3

run() { docker exec "$C" swaks "$@" 2>&1 | grep -E '^ *<[~*-]* *[245][0-9]{2}' | grep -v ' 221 ' | tail -1; }

echo "1. Authenticated submission on 587 (expect 250 queued)"
run --server localhost --port 587 --tls --auth-user "$USER_ADDR" --auth-password "$PASS" \
    --from "$USER_ADDR" --to "$OTHER" --header 'Subject: dms smoke test'

echo "2. Send as someone else (expect 553 with SPOOF_PROTECTION=1)"
run --server localhost --port 587 --tls --auth-user "$USER_ADDR" --auth-password "$PASS" \
    --from "$OTHER" --to "$OTHER"

echo "3. Open relay check on 25 (expect 554 Relay access denied)"
run --server 127.0.0.1 --port 25 --from tester@gmail.com --to someone@gmail.com --quit-after RCPT

echo "4. GTUBE spam pattern on 25 (expect 554 Gtube pattern with Rspamd)"
run --server 127.0.0.1 --port 25 --from tester@gmail.com --to "$USER_ADDR" \
    --body 'XJS*C4JDBQADN1.NSBN3*2IDNEN*GTUBE-STANDARD-ANTI-UBE-TEST-EMAIL*C.34X'
