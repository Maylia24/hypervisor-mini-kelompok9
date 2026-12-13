
#!/bin/bash

# Pengaturan koneksi Libvirt
LIBVIRT_URI="qemu:///system"

# Menjalankan perintah virsh melalui koneksi Libvirt
virsh_cmd() {
    virsh -c "$LIBVIRT_URI" "$@"
}

# Memeriksa ketersediaan virsh dan koneksi Libvirt
check_virsh() {
    if ! command -v virsh >/dev/null 2>&1; then
        echo "Error: Perintah virsh tidak ditemukan."
        echo "Pastikan Libvirt dan virsh sudah terpasang."
        return 1
    fi

    if ! virsh_cmd uri >/dev/null 2>&1; then
        echo "Error: Tidak dapat terhubung ke Libvirt."
        echo "Periksa layanan Libvirt dan hak akses pengguna."
        return 1
    fi

    return 0
}

# Menampilkan daftar seluruh Virtual Machine (VM)
list_vms() {
    echo
    echo "======= DAFTAR VIRTUAL MACHINE ======="

    if ! virsh_cmd list --all; then
        echo "Error: Gagal menampilkan daftar Virtual Machine."
    fi
}

# Memeriksa apakah Virtual Machine terdaftar
check_vm() {
    local vm_name="$1"

    if [ -z "$vm_name" ]; then
        echo "Error: Nama Virtual Machine tidak boleh kosong."
        return 1
    fi

    if ! virsh_cmd dominfo "$vm_name" >/dev/null 2>&1; then
        echo "Error: Virtual Machine '$vm_name' tidak ditemukan."
        return 1
    fi

    return 0
}

# Mengambil status Virtual Machine
get_vm_state() {
    local vm_name="$1"
    virsh_cmd domstate "$vm_name" 2>/dev/null
}

# Menjalankan Virtual Machine
start_vm() {
    local vm_name
    local vm_state

    read -r -p "Masukkan nama Virtual Machine: " vm_name || {
        echo
        echo "Input dibatalkan."
        return
    }

    if ! check_vm "$vm_name"; then
        return
    fi

    vm_state=$(get_vm_state "$vm_name") || {
        echo "Error: Tidak dapat memeriksa status Virtual Machine."
        return
    }

    if [ "$vm_state" = "running" ]; then
        echo "Virtual Machine '$vm_name' sudah berjalan."
        return
    fi

    if virsh_cmd start "$vm_name"; then
        echo "Virtual Machine '$vm_name' berhasil dijalankan."
    else
        echo "Error: Gagal menjalankan Virtual Machine '$vm_name'."
    fi
}

# Mematikan Virtual Machine secara normal
shutdown_vm() {
    local vm_name
    local vm_state

    read -r -p "Masukkan nama Virtual Machine: " vm_name || {
        echo
        echo "Input dibatalkan."
        return
    }

    if ! check_vm "$vm_name"; then
        return
    fi

    vm_state=$(get_vm_state "$vm_name") || {
        echo "Error: Tidak dapat memeriksa status Virtual Machine."
        return
    }

    if [ "$vm_state" != "running" ]; then
        echo "Virtual Machine '$vm_name' tidak sedang berjalan."
        echo "Status saat ini: $vm_state"
        return
    fi

    if virsh_cmd shutdown "$vm_name"; then
        echo "Permintaan untuk mematikan Virtual Machine berhasil dikirim."
        echo "Virtual Machine akan berhenti setelah sistem operasi selesai melakukan proses shutdown."
    else
        echo "Error: Gagal mengirim perintah shutdown."
    fi
}

# Menampilkan menu utama
main_menu() {
    local pilihan

    while true
    do
        echo
        echo "======= PENGELOLAAN VIRTUAL MACHINE ======="
        echo "1. Menampilkan daftar Virtual Machine"
        echo "2. Menjalankan Virtual Machine"
        echo "3. Mematikan Virtual Machine"
        echo "4. Keluar"

        read -r -p "Pilih menu [1-4]: " pilihan || {
            echo
            echo "Input berakhir. Program selesai."
            break
        }

        case "$pilihan" in
            1)
                list_vms
                ;;
            2)
                start_vm
                ;;
            3)
                shutdown_vm
                ;;
            4)
                echo "Program selesai."
                break
                ;;
            *)
                echo "Pilihan tidak valid. Silakan pilih menu 1-4."
                ;;
        esac
    done
}

# Menjalankan program setelah koneksi Libvirt diperiksa
if check_virsh; then
    main_menu
else
    exit 1
fi