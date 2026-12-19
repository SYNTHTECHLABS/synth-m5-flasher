#!/usr/bin/env bash
# Offline checks: server behaviour, shell/python syntax, vendored file integrity.
set -u
cd "$(dirname "$0")/.."
fail=0; ok(){ echo "ok    $1"; }; bad(){ echo "FAIL  $1"; fail=1; }
t=$(mktemp -d); trap 'kill $pid 2>/dev/null; rm -rf "$t"' EXIT
port=$((37900 + RANDOM % 90))
mkdir -p "$t/b"; : > "$t/b/StickS3-test.bin"; : > "$t/b/notes.txt"
SYNTH_M5_FLASHER_PORT=$port SYNTH_M5_BACKUPS="$t/b" node src/server.cjs >"$t/log" 2>&1 & pid=$!
for _ in $(seq 1 30); do curl -fs -o /dev/null "http://127.0.0.1:$port/" && break; sleep .2; done
code(){ curl -s -o /dev/null -w '%{http_code}' "$@"; }
[ "$(code http://127.0.0.1:$port/)" = 200 ] && ok "index served" || bad "index served"
[ "$(code -H 'Host: evil.example' http://127.0.0.1:$port/)" = 403 ] && ok "foreign Host header rejected" || bad "foreign Host header"
[ "$(code -X POST http://127.0.0.1:$port/)" = 403 ] && ok "POST rejected" || bad "POST rejected"
[ "$(code --path-as-is http://127.0.0.1:$port/../src/server.cjs)" = 404 ] && ok "no path traversal" || bad "path traversal"
[ "$(code http://127.0.0.1:$port/server.cjs)" = 404 ] && ok "server source not served" || bad "server source served"
curl -s -D - -o /dev/null http://127.0.0.1:$port/ | grep -qi "content-security-policy: default-src 'none'" && ok "CSP header" || bad "CSP header"
curl -s http://127.0.0.1:$port/backups | grep -q '"StickS3-test.bin"' && ok "backups listed" || bad "backups listed"
curl -s http://127.0.0.1:$port/backups | grep -q 'notes.txt' && bad "non-.bin listed" || ok "only .bin listed"
python3 -m py_compile terminal/usbbridge.py && ok "usbbridge.py compiles" || bad "usbbridge.py"; rm -rf terminal/__pycache__
for f in bin/m5flasher terminal/*.sh; do bash -n "$f" && ok "bash -n $f" || bad "bash -n $f"; done
grep -q "type=\"module\"" public/index.html && node -e "
const s=require('fs').readFileSync('public/index.html','utf8').match(/<script type=\"module\">([\s\S]*)<\/script>/)[1];
require('fs').writeFileSync(process.argv[1],s)" "$t/page.mjs" && node --check "$t/page.mjs" && ok "page script parses" || bad "page script"
[ $fail = 0 ] && echo "ALL TESTS PASSED" || { echo "SOME TESTS FAILED"; exit 1; }
