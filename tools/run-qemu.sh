#!/bin/bash

set -e

if [ $# -ne 2 ]; then
  echo "Usage: $0 <image> <kernel-src>" >&2
  exit 1
fi

qemuImage=$1
kernelSrc=$2
# checkout the target branch in kernelSrc before running
branch=$(git -C "$kernelSrc" branch --show-current)
bzImage=$kernelSrc/build-$branch/arch/x86/boot/bzImage

# Run on a throwaway qcow2 overlay so the base image stays untouched.
overlay=$(mktemp /tmp/qemu-XXXX.qcow2)
qemu-img create -f qcow2 -b "$qemuImage" -F raw "$overlay" -q
trap "rm -f $overlay" EXIT

qemu-system-x86_64 \
  -m 8G \
  -smp 10 \
  -kernel "$bzImage" \
  -append 'console=ttyS0 root=/dev/sda rw earlyprintk=serial net.ifnames=0 nokaslr security=selinux enforcing=0 slub_debug=P oops=panic no_hash_pointers kmsan.panic=1 panic_on_warn=1' \
  -drive file="$overlay",format=qcow2 \
  -net user,host=10.0.2.10,hostfwd=tcp:127.0.0.1:10021-:22 \
  -net nic,model=e1000 \
  -device bochs-display \
  -vga none \
  -enable-kvm \
  -nographic \
  -pidfile vm.pid \
  # -S s

# ctrl + A, X - exit  from QEMU
