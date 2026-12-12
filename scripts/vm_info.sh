#!/bin/bash

# ==========================================
# INFORMASI VIRTUAL MACHINE
# Project Akhir Sistem Operasi Kelompok 9
# ==========================================

# Koneksi ke Libvirt
LIBVIRT_URI="qemu:///system"

# Memeriksa apakah perintah virsh tersedia
if ! command -v virsh &> /dev/null; then
    echo "Perintah virsh tidak ditemukan."
    echo "Pastikan Libvirt sudah terpasang."
    exit 1
fi

# Memeriksa koneksi ke Libvirt
if ! virsh -c "$LIBVIRT_URI" uri &> /dev/null; then
    echo "Tidak dapat terhubung ke Libvirt."
    echo "Periksa layanan Libvirt dan hak akses pengguna."
    exit 1
fi

# Mengambil daftar seluruh Virtual Machine
DAFTAR_VM=$(virsh -c "$LIBVIRT_URI" list --all --name)

# Memeriksa apakah terdapat Virtual Machine
echo "======= INFORMASI VIRTUAL MACHINE ======="
echo "Koneksi Libvirt : $LIBVIRT_URI"

if [ -z "$DAFTAR_VM" ]; then
    echo "Belum ada Virtual Machine yang terdaftar."
    exit 0
fi

# Mengubah satuan memori dari KiB menjadi MiB dan GiB
konversi_memori() {
    local memori_kib="$1"

    awk -v memori="$memori_kib" 'BEGIN {
        mib = memori / 1024
        gib = mib / 1024
        printf "%.0f MiB (%.2f GiB)", mib, gib
    }'
}

# Menghitung jumlah Virtual Machine
JUMLAH_VM=0

# Menampilkan informasi setiap Virtual Machine
while IFS= read -r NAMA_VM; do

    # Melewati baris kosong
    [ -z "$NAMA_VM" ] && continue

    # Mengambil informasi Virtual Machine
    INFORMASI_VM=$(virsh -c "$LIBVIRT_URI" dominfo "$NAMA_VM" 2>/dev/null)

    if [ -z "$INFORMASI_VM" ]; then
        echo "Gagal mengambil informasi: $NAMA_VM"
        continue
    fi

    # Mengambil status Virtual Machine
    STATUS_VM=$(echo "$INFORMASI_VM" | awk -F: '
        /State:/ {
            sub(/^[[:space:]]+/, "", $2)
            print $2
        }
    ')

    # Mengambil jumlah Virtual CPU (vCPU)
    JUMLAH_CPU=$(echo "$INFORMASI_VM" | awk -F: '
        /CPU\(s\):/ {
            gsub(/[[:space:]]/, "", $2)
            print $2
        }
    ')

    # Mengambil alokasi memori maksimum
    MEMORI_MAKSIMUM=$(echo "$INFORMASI_VM" | awk -F: '
        /Max memory:/ {
            gsub(/[[:space:]A-Za-z]/, "", $2)
            print $2
        }
    ')

    # Mengambil penggunaan memori
    MEMORI_TERPAKAI=$(echo "$INFORMASI_VM" | awk -F: '
        /Used memory:/ {
            gsub(/[[:space:]A-Za-z]/, "", $2)
            print $2
        }
    ')

    # Menampilkan informasi Virtual Machine
    echo ""
    echo "------------------------------------------"
    echo "Nama Virtual Machine : $NAMA_VM"
    echo "Status               : ${STATUS_VM:-Tidak diketahui}"
    echo "Jumlah Virtual CPU  : ${JUMLAH_CPU:-Tidak diketahui}"

    if [ -n "$MEMORI_MAKSIMUM" ]; then
        echo "Memori Maksimum      : $(konversi_memori "$MEMORI_MAKSIMUM")"
    else
        echo "Memori Maksimum      : Tidak diketahui"
    fi

    if [ -n "$MEMORI_TERPAKAI" ]; then
        echo "Memori Terpakai      : $(konversi_memori "$MEMORI_TERPAKAI")"
    else
        echo "Memori Terpakai      : Tidak tersedia"
    fi

    ((JUMLAH_VM++))

done <<< "$DAFTAR_VM"

echo "------------------------------------------"
echo "Total Virtual Machine: $JUMLAH_VM"
echo "=========================================="