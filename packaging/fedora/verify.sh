#!/usr/bin/env bash
set -euxo pipefail
mkdir -p /work/dist/fedora
cat /etc/fedora-release
test "$(rpm -E '%{fedora}')" = 45

# This project's locally built RPM is unsigned. Verify the published SHA-256
# and RPM's internal digests without changing Fedora's system verification policy.
(cd /work/dist && sha256sum -c -- *.rpm.sha256)
rpmkeys --checksig --nosignature /work/dist/*.rpm

# Resolve runtime dependencies using only the package's own Requires first.
dnf -y --setopt=install_weak_deps=False install /work/dist/*.rpm
rpm -qi clash-party-cfw-icons-bin
rpm -q --requires clash-party-cfw-icons-bin
# The upstream post-install script sets the sandbox/core setuid permissions.
rpm -V --nomode clash-party-cfw-icons-bin
test -x /usr/bin/clash-party
cfw_binary="$(readlink -f /usr/bin/clash-party)"
cfw_install_dir="$(dirname "$cfw_binary")"
test "$(stat -c '%a' "$cfw_install_dir/chrome-sandbox")" = 4755
for core in mihomo mihomo-alpha mihomo-smart; do
    test "$(stat -c '%u:%a' "$cfw_install_dir/resources/sidecar/$core")" = 0:4755
done
grep -Fx 'Name=Clash Party' /usr/share/applications/mihomo-party.desktop
ldd "$cfw_binary" | tee /work/dist/fedora/ldd.log
if grep -q 'not found' /work/dist/fedora/ldd.log; then
    exit 1
fi

dnf -y --setopt=install_weak_deps=False install xorg-x11-server-Xvfb xorg-x11-xauth python3-pillow shadow-utils util-linux
python3 - <<'PYTHON'
from PIL import Image
expected = Image.open('/work/build/icon.png').convert('RGBA')
actual = Image.open('/usr/share/icons/hicolor/256x256/apps/mihomo-party.png').convert('RGBA')
assert expected.size == actual.size and expected.tobytes() == actual.tobytes(), 'Desktop icon differs'
print('Verified classic blue gradient desktop icon')
PYTHON

# Verify startup in a temporary user profile; a container has no desktop tray.
useradd -m tester
install -dm700 -o tester -g tester /tmp/fedora-runtime
# Use a previous-version profile so the headless test exercises mode migration.
runuser -u tester -- mkdir -p /home/tester/.config/mihomo-party
printf 'showWindow: true\n' | runuser -u tester -- tee /home/tester/.config/mihomo-party/config.yaml > /dev/null
set +e
timeout --kill-after=5s 25s xvfb-run -a runuser -u tester -- env XDG_RUNTIME_DIR=/tmp/fedora-runtime /usr/bin/clash-party --no-sandbox --disable-gpu > /work/dist/fedora/startup.log 2>&1
startup_status=$?
set -e
if [[ $startup_status != 124 && $startup_status != 0 ]]; then
    cat /work/dist/fedora/startup.log
    exit "$startup_status"
fi
grep -F 'Core ready' /home/tester/.config/mihomo-party/logs/clash-party-*.log
dnf -y remove clash-party-cfw-icons-bin
test ! -e /usr/bin/clash-party
test ! -L /usr/bin/clash-party
test ! -L /usr/bin/mihomo-party
printf 'Fedora RPM install, icon, runtime, core startup and removal checks passed.\n'
