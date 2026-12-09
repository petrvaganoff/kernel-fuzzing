#!/bin/bash

set -e

if [ $# -ne 2 ]; then
  echo "Usage: $0 <image> <bzImage>" >&2
  exit 1
fi

qemuImage=$1
bzImage=$2

qemu-system-x86_64 \
  -m 8G \
  -smp 10 \
  -kernel "$bzImage" \
  -append 'console=ttyS0 root=/dev/sda rw earlyprintk=serial net.ifnames=0 nokaslr security=selinux enforcing=0 slub_debug=P oops=panic no_hash_pointers kmsan.panic=1' \
  -drive file="$qemuImage",format=raw \
  -net user,host=10.0.2.10,hostfwd=tcp:127.0.0.1:10021-:22 \
  -net nic,model=e1000 \
  -device bochs-display \
  -vga none \
  -enable-kvm \
  -nographic \
  -pidfile vm.pid \
  # -S s

# ctrl + A, X - exit  from QEMU
