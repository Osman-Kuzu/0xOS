#!/usr/bin/env bash
# v14 tek-tus build (TTY'den: sudo bash /media/sf_0xOS/run-v14.sh)
set -x
exec > /tmp/v14-build.log 2>&1
mkdir -p /media/sf_0xOS
mount -t vboxsf 0xOS /media/sf_0xOS 2>/dev/null || true
ls -la /media/sf_0xOS/build-0xOS.sh /media/sf_0xOS/ship-iso.sh
echo "=== start $(date) ==="
bash /media/sf_0xOS/clean-vm.sh || true
bash /media/sf_0xOS/build-0xOS.sh
RC=$?
echo "=== build rc=$RC $(date) ==="
if [ "$RC" = "0" ]; then
  bash /media/sf_0xOS/ship-iso.sh
  echo "=== ship done $(date) ==="
else
  echo "=== BUILD FAIL rc=$RC ==="
fi
touch /tmp/v14-build.done
