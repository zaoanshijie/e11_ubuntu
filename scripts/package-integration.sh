#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
[[ ${1:-} =~ ^integration-v[0-9]+\.[0-9]+\.[0-9]+-rc[0-9]+$ ]] || exit 2
notes=docs/release-notes/$1.md
test -s "$notes"
mkdir public-kit
files=(LICENSE THIRD-PARTY-NOTICES.md docs/STATUS.md "$notes" docs/16-integration.md
       docs/uboot-rc{5,5-tests,6}.md docs/system-mac{,-rc5,-rc6}.md
       tools/e11_mac_audit.py tools/check_android_gmac.py tools/e11_bt_stage.py
       tools/e11_lan_trial.py tools/test_system_mac.py dts/e11-bt-lab.dtso
       scripts/build-bt-{lab,local}.sh scripts/check-bt-local.sh scripts/e11-bt-pio.patch)
for f in "${files[@]}"; do test -f "$f" && test ! -L "$f" || exit 3; done
git -c core.autocrlf=false archive -o public-kit/E11-integration.zip HEAD -- "${files[@]}"
python3 - "${files[@]}" <<'PY'
import sys,zipfile
with zipfile.ZipFile('public-kit/E11-integration.zip') as z:
    if z.testzip() or sorted(n for n in z.namelist() if not n.endswith('/')) != sorted(sys.argv[1:]):
        raise SystemExit('invalid release inventory')
PY
cp "$notes" public-kit/notes.md
(cd public-kit && sha256sum E11-integration.zip > SHA256SUMS && sha256sum -c SHA256SUMS)
