# Pasang ulang cross-orchestrator

Pindahkan **cross-orchestrator.zip** ke folder Downloads di perangkat tujuan. Paket berisi skill, helper Ruby, 11 prompt role, dan routing dari perangkat asal. Panduan ini menggunakan terminal macOS atau Linux. Untuk Windows gunakan lingkungan WSL dengan CLI yang terpasang di WSL.

## 1. Siapkan perangkat

Jalankan `ruby -v`. Gunakan Ruby 3.x bila tersedia. Paket diuji di macOS dengan Ruby 2.6.10. Helper memakai pustaka standar Ruby. Siapkan juga `unzip` atau ekstrak ZIP lewat file manager.

Untuk menjalankan seluruh rute default, pasang dan login ke Codex CLI serta OMP. Pastikan OMP mengenali model `9router/builder-agent`. Siapkan kembali koneksi 9router di perangkat tujuan. Kredensial, konfigurasi provider, riwayat chat, dan role native di `~/.codex/agents` berada di luar paket. Gunakan helper CLI bila role native belum tersedia.

## 2. Instal dan periksa

Ekstrak sekali di folder kosong. Jika ZIP sudah diekstrak, buka terminal di folder yang berisi `install.rb` dan langsung jalankan dua perintah Ruby.

```sh
cd "$HOME/Downloads"
unzip cross-orchestrator.zip
cd cross-orchestrator
ruby install.rb
ruby install.rb --check
```

Cari keluaran **Verified 23 files, 11 roles. Changed 0.** pada pemeriksaan kedua. Status `missing` berarti executable belum ditemukan di PATH. Instal hanya runner yang akan digunakan.

| Komponen | Lokasi setelah instalasi |
|---|---|
| Skill dan helper | `~/.agents/skills/cross-orchestrator/` |
| Default model, effort, izin dan profil | `~/.agents/agents/routing.yaml` |
| Prompt per role | `~/.agents/agents/<role>.md` |

## 3. Uji tanpa memakai kuota model

```sh
dispatch="$HOME/.agents/skills/cross-orchestrator/dispatch.rb"
ruby "$dispatch" planner --dry-run
ruby "$dispatch" worker --dry-run
ruby "$dispatch" reviewer opencode --dry-run
```

Hasil yang diharapkan adalah planner melalui Codex dengan `gpt-6.2-sol`, worker melalui OMP dengan `9router/builder-agent`, dan reviewer melalui OpenCode dengan `9router/builder-agent` untuk satu panggilan. Dry-run hanya memeriksa resolusi lokal.

## 4. Jalankan dari chat

**Codex** — buka sesi baru dan ketik `$cross-orchestrator` bersama tugas. Jika skill belum muncul, minta parent membaca `~/.agents/skills/cross-orchestrator/SKILL.md` dan mengikuti instruksinya.

**OMP** — jalankan perintah ini lalu sebutkan nama skill dalam prompt.

```sh
omp --skill ~/.agents/skills/cross-orchestrator/SKILL.md
```

Contoh singkat untuk satu delegasi live yang memakai kuota:

```text
Gunakan cross-orchestrator. Delegasikan hanya ke worker.
Balas OK saja. Tanpa akses file.
```

Untuk menguji langsung dari terminal dan melihat token yang dilaporkan runner:

```sh
skill="$HOME/.agents/skills/cross-orchestrator"
report=$(mktemp -d)
printf '%s' 'Reply OK only.' | ruby "$skill/dispatch.rb" worker --usage-dir "$report"
ruby "$skill/usage.rb" "$report"
```

## 5. Pilih provider per tugas

Role yang tidak disebut mengikuti routing.yaml. Nama runner saja memilih model profil jika berbeda dari runner bawaan. Override hanya berlaku untuk permintaan itu.

```text
Gunakan cross-orchestrator.
Planner: Antigravity
Worker: 9router/builder-agent via OMP
Reviewer: OpenCode
Tester: Codex GPT-6-Luna

Implementasikan fitur login.
```

Antigravity memerlukan `agy`, OpenCode memerlukan `opencode` dengan provider yang sesuai, dan Claude memerlukan `claude` serta ID model eksplisit. Orca opsional untuk tab. Gunakan workspace aktif secara default. Untuk akses file langsung tambahkan `--workspace "$PWD"` dari root proyek pada helper Codex, OMP, OpenCode atau Antigravity. Akses mengikuti izin role. Lihat [Dispatch](skills/cross-orchestrator/DISPATCH.md), [pengujian](skills/cross-orchestrator/SMOKE-TEST.md), [bukti](skills/cross-orchestrator/EVIDENCE.md), dan [tab Orca](skills/cross-orchestrator/ORCA.md).

## 6. Instal ulang dan pemulihan

- Instalasi berulang melewati file identik. Jika ada konflik, installer berhenti sebelum menyalin. Tinjau daftar file, terutama routing.yaml. Untuk mengganti dengan versi paket, jalankan `ruby install.rb --update`. File yang berbeda dicadangkan di direktori yang dicetak sebagai Backup.
- Untuk memulihkan satu file, salin file dari direktori backup ke jalur relatif yang sama di `~/.agents/`. Misalnya, dari dalam folder backup jalankan `cp agents/routing.yaml ~/.agents/agents/routing.yaml` bila file itu tersedia.
- Jika model tidak tersedia, cek login dan daftar model pada runner tujuan. Sesuaikan profil atau role di routing.yaml. Setelah kustomisasi, `--check` akan melaporkan perbedaan terhadap ZIP. Gunakan dry-run untuk memeriksa rute aktif.
- Jika muncul opsi CLI yang tidak dikenali, cocokkan versi runner dengan opsi di `dispatch.rb`. Untuk tugas teks yang memerlukan skill, coba `--skills`. Pemeriksaan di atas tidak menguji izin workspace atau semua provider.

## 7. Pembaruan ZIP otomatis di macOS

Setelah instalasi di perangkat baru, aktifkan sekali dari Terminal.

```sh
ruby ~/.agents/skills/cross-orchestrator/package.rb --enable
```

LaunchAgent pengguna memeriksa perubahan setiap 30 detik selama login. ZIP disimpan di sebelah SKILL.md. Paket mencakup file .md, .rb, .yaml dan .yml di folder skill, routing.yaml dan prompt yang terdaftar. Simpan kredensial di luar file tersebut. Folder tersembunyi dan symlink dikecualikan. Jika sumber wajib hilang atau validasi gagal, ZIP terakhir dipertahankan.

Untuk memperbarui sekarang jalankan `ruby ~/.agents/skills/cross-orchestrator/package.rb`. Untuk menonaktifkan pemantau gunakan perintah yang sama dengan `--disable`. Periksa kegagalan di `~/Library/Logs/cross-orchestrator-zip.log`. Pembaruan manual memerlukan Ruby, zip dan unzip. Saat memasang ulang paket, gunakan install.rb di akar hasil ekstraksi.
