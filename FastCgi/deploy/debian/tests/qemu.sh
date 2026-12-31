#!/bin/sh
set -eu
arch=$1
case "$arch" in
    arm64) emulator=qemu-system-aarch64; machine=virt; console=ttyAMA0 ;;
    amd64) emulator=qemu-system-x86_64; machine=q35; console=ttyS0 ;;
    *) exit 2 ;;
esac
mkdir /guest
tar -xf - -C /guest
truncate -s 1500M /disk.img
mkfs.ext4 -q -F -d /guest /disk.img
for phase in first second; do
    timeout -k 5 180 "$emulator" -accel tcg -machine "$machine" -cpu max -m 1024 -smp 2 \
        -display none -serial stdio -monitor none -nic none -no-reboot \
        -kernel /guest/boot/vmlinuz-* -initrd /guest/boot/initrd.img-* \
        -drive file=/disk.img,format=raw,if=none,id=root -device virtio-blk-pci,drive=root \
        -device virtio-rng-pci \
        -append "root=/dev/vda rw console=$console quiet panic=1 wcl.bootcheck=1" > /console.log 2>&1 || {
            tail -80 /console.log
            exit 1
        }
    cat /console.log
    grep -q "WCL-BOOT PASS $phase" /console.log
done
