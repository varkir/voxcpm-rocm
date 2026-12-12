# VoxCPM-ROCM

**Text-to-speech (TTS) VoxCPM2 di GPU AMD**, siap pakai dalam kontainer Podman (atau Docker),
lengkap dengan WebUI seperti [demo resmi di Hugging Face](https://huggingface.co/spaces/openbmb/VoxCPM-Demo):
ketik teks → jadi suara, desain suara dari deskripsi, kloning suara dari rekaman, dan training LoRA.

```bash
podman pull ghcr.io/varkir/voxcpm:rocm
```

- Model: [VoxCPM2](https://huggingface.co/openbmb/VoxCPM2) (2B parameter, audio 48 kHz, 30 bahasa
  termasuk **Bahasa Indonesia**, Inggris, Melayu, Jepang, dan lainnya)
- Diuji & dioptimalkan untuk: **AMD Radeon RX 6700 XT (12 GB, gfx1031)**, Linux + Podman rootless (`float16`, `MIOPEN_FIND_MODE=FAST`, `VOXCPM_OPTIMIZE=0`)
- Kecepatan: ±1,6 detik kerja untuk 1 detik suara (setelah pemanasan), VRAM ±6 GB
- Sumber Containerfile: branch [`docker-rocm`](https://github.com/varkir/VoxCPM/tree/docker-rocm/docker/rocm)
  di fork `varkir/VoxCPM` (diajukan ke upstream [`OpenBMB/VoxCPM`](https://github.com/OpenBMB/VoxCPM) lewat [PR #444](https://github.com/OpenBMB/VoxCPM/pull/444))

---

## Daftar isi

1. [Yang dibutuhkan](#1-yang-dibutuhkan)
2. [Siapkan folder & clone repo](#2-siapkan-folder--clone-repo)
3. [Ambil image](#3-ambil-image) — pull (cepat) atau build sendiri
4. [Unduh model (opsional)](#4-unduh-model-opsional)
5. [Jalankan](#5-jalankan) — cara mudah atau `podman run` manual
6. [Memakai WebUI](#6-memakai-webui)
7. [Teks panjang (buku, artikel)](#7-teks-panjang-buku-artikel) — satu file teks jadi satu file audio
8. [Menjalankan di background & otomatis saat boot](#8-menjalankan-di-background--otomatis-saat-boot)
9. [Training LoRA](#9-training-lora)
10. [Update, backup, dan pemulihan](#10-update-backup-dan-pemulihan)
11. [Pengaturan (environment variable)](#11-pengaturan-environment-variable)
12. [Masalah yang sering terjadi](#12-masalah-yang-sering-terjadi)

---

## 1. Yang dibutuhkan

| | |
|---|---|
| GPU | AMD Radeon RDNA2/RDNA3 dengan VRAM ≥ 8 GB (RX 6700 XT, 6800, 7800 XT, …) |
| OS | Linux dengan driver `amdgpu` (bawaan kernel). **ROCm tidak perlu dipasang di host** |
| Podman | versi 4 atau lebih baru (`podman --version`), atau Docker |
| Disk | ±25 GB kosong: image 18 GB + model 5 GB |
| RAM | 16 GB |

**Cek GPU terbaca dan user-mu boleh memakainya:**

```bash
ls -l /dev/kfd /dev/dri/renderD128
```

```bash
id -nG
```

Output `id -nG` harus berisi `video` dan `render`. Kalau belum, tambahkan lalu **logout dan login lagi**:

```bash
sudo usermod -aG video,render $USER
```

---

## 2. Siapkan folder & clone repo

Clone repo ini (semua folder kerja `models/`, `data/`, `data/voices/`, `lora/`, dan `output/` sudah tersedia otomatis di root repo, serta tetap dibuat otomatis oleh `run.sh` dan `build.sh`):

```bash
git clone https://github.com/varkir/voxcpm-rocm.git
cd voxcpm-rocm
chmod +x build.sh run.sh longform.sh
```

Struktur folder di root repo:

```
voxcpm-rocm/
├── README.md, AGENTS.md, LICENSE, .gitignore
├── run.sh, build.sh, longform.sh, longform.py
├── build/          ← otomatis di-clone saat ./build.sh atau ./run.sh pertama kali
├── models/         ← model yang diunduh (±5 GB) + cache MIOpen
├── data/           ← audio referensi & data training
│   └── voices/     ← preset suara siap pakai untuk WebUI
├── lora/           ← hasil training LoRA
└── output/         ← file suara hasil generate
```

---

## 3. Ambil image

Pilih **salah satu**.

### Cara A — pull dari GitHub (disarankan, ±7 GB download)

```bash
podman pull ghcr.io/varkir/voxcpm:rocm
```

Selesai, lanjut ke [langkah 4](#4-unduh-model-opsional).

### Cara B — build sendiri (±20–30 menit)

Cukup jalankan:

```bash
./build.sh
```

Script ini otomatis meng-clone kode VoxCPM + Containerfile ROCm ke folder `build/` (jika belum ada) dan membangun image lokal `ghcr.io/varkir/voxcpm:rocm` (`PUSH=0` secara bawaan, aman untuk semua PC).

Cek image sudah ada:

```bash
podman images ghcr.io/varkir/voxcpm
```

> Untuk memperbarui source `build/` sebelum build ulang: `UPDATE_BUILD=1 ./build.sh`.
> Pemilik repo: `PUSH=1 ./build.sh` sekaligus meng-upload ke `ghcr.io/varkir/voxcpm:rocm`
> (login sekali dulu dengan `podman login ghcr.io` memakai token GitHub berizin `write:packages`).

---

## 4. Unduh model (opsional)

Model diunduh otomatis saat pertama kali generate. Tapi lebih nyaman diunduh dulu, supaya generate
pertama tidak menunggu lama. Cukup **sekali**; semuanya tersimpan di folder `models/`.

```bash
podman run --rm -v ./models:/app/models ghcr.io/varkir/voxcpm:rocm \
  sh -c 'hf download openbmb/VoxCPM2 && hf download openai/whisper-large-v3-turbo && modelscope download --model iic/speech_zipenhancer_ans_multiloss_16k_base'
```

| Model | Ukuran | Fungsi |
|---|---|---|
| `openbmb/VoxCPM2` | ±4,7 GB | model TTS utama |
| `openai/whisper-large-v3-turbo` | ±1,6 GB | mengubah audio referensi jadi teks (untuk kloning) |
| `iic/speech_zipenhancer_ans_multiloss_16k_base` | ±20 MB | membersihkan noise audio referensi |

---

## 5. Jalankan

### Cara mudah

```bash
./run.sh
```

Script ini otomatis:
- meng-clone `build/` jika belum ada,
- membuat folder `models/`, `data/voices/`, `lora/`, `output/` jika belum ada,
- mendeteksi GPU AMD (termasuk **RX 6700 XT / gfx1031** → otomatis mengatur `HSA_OVERRIDE_GFX_VERSION=10.3.0`),
- menerapkan setelan optimal RDNA2 (`VOXCPM_DTYPE=float16`, `VOXCPM_OPTIMIZE=0`, `MIOPEN_FIND_MODE=FAST`, `AUTO_SPLIT_WORDS=150`),
- menjalankan WebUI di port `7770`.

Tekan `Ctrl+C` untuk berhenti.

### Cara manual (`podman run` lengkap)

```bash
podman run --rm -it \
  --name voxcpm \
  -p 7770:7770 \
  --shm-size 4g \
  --device /dev/kfd \
  --device /dev/dri \
  --group-add keep-groups \
  --security-opt label=disable \
  --security-opt apparmor=unconfined \
  -e HSA_OVERRIDE_GFX_VERSION=10.3.0 \
  -e VOXCPM_DTYPE=float16 \
  -e VOXCPM_OPTIMIZE=0 \
  -e MIOPEN_FIND_MODE=FAST \
  -e PORT=7770 \
  -e GRADIO_SERVER_PORT=7770 \
  -e TEXT_NUMBER_LANG=id \
  -e ASR_LANGUAGE=id \
  -v ./models:/app/models \
  -v ./data:/app/data \
  -v ./lora:/app/lora \
  -v ./output:/app/output \
  ghcr.io/varkir/voxcpm:rocm
```

Arti tiap baris:

| Baris | Artinya |
|---|---|
| `--rm -it` | hapus kontainer saat berhenti; tampilkan log di terminal, `Ctrl+C` untuk berhenti |
| `--name voxcpm` | nama kontainer, untuk `podman logs voxcpm` / `podman stop voxcpm` |
| `-p 7770:7770` | buka WebUI di port 7770 host |
| `--shm-size 4g` | memori bersama untuk PyTorch |
| `--device /dev/kfd --device /dev/dri` | **teruskan GPU AMD ke kontainer** |
| `--group-add keep-groups` | bawa grup `video`/`render` milikmu ke dalam kontainer, supaya GPU boleh dipakai |
| `--security-opt label=disable` | matikan label SELinux (aman diabaikan di Debian/Ubuntu) |
| `--security-opt apparmor=unconfined` | AppArmor (Debian/Ubuntu) bisa memblokir akses ke `/dev/kfd` |
| `-e HSA_OVERRIDE_GFX_VERSION=10.3.0` | **wajib untuk RX 6700/6750 XT (gfx1031)** dan RDNA2 lain selain RX 6800/6900. RX 7700/7800 XT: `11.0.0`. RX 6800/6900/7900: hapus baris ini |
| `-e VOXCPM_DTYPE=float16` | fp16 jauh lebih cepat di RDNA2 (RX 6700 XT) dibanding bf16 |
| `-e VOXCPM_OPTIMIZE=0` | matikan `torch.compile` agar tidak crash di gfx1031 |
| `-e PORT=7770 -e GRADIO_SERVER_PORT=7770` | WebUI mendengarkan di port 7770 |
| `-e TEXT_NUMBER_LANG=id` | angka dibaca dalam Bahasa Indonesia: `2026` → "dua ribu dua puluh enam" |
| `-e ASR_LANGUAGE=id` | Whisper menganggap audio referensi berbahasa Indonesia |
| `-v …:/app/…` | sambungkan 4 folder dari langkah 2 ke dalam kontainer |
| `ghcr.io/varkir/voxcpm:rocm` | image yang dijalankan |

**Jangan** tambahkan `--userns=keep-id`. Di Podman rootless, root di dalam kontainer sudah sama dengan
user-mu di host (file hasil tetap milikmu), dan `keep-id` membuat Podman menyalin ulang image 18 GB.

> **Opsional (custom network):** Jika ingin memakai network dan IP statis Podman sendiri, jalankan:
> `NETWORK=nama_network IP=10.x.x.x ./run.sh`

Log yang menandakan sudah siap:

```
[INFO] GPU: AMD Radeon RX 6700 XT (gfx1030), 12.0 GB
* Running on local URL:  http://0.0.0.0:7770
```

---

## 6. Memakai WebUI

Buka di browser: **`http://localhost:7770`** (atau `http://<ip-server>:7770` dari perangkat lain di jaringan yang sama).

> Generate **pertama** butuh 1–3 menit (memuat model + menyetel kernel GPU). Berikutnya hanya
> beberapa detik.

| Mode | Cara pakai |
|---|---|
| **TTS biasa** | isi *Target Text* saja → Generate |
| **Voice Design** | isi *Control Instruction* dengan deskripsi suara, mis. `Perempuan muda, suara lembut dan hangat, tempo santai` |
| **Controllable Cloning** | upload rekaman suara (5–15 detik) + boleh isi *Control Instruction* untuk mengatur emosi/tempo |
| **Ultimate Cloning** | upload rekaman + aktifkan *Ultimate Cloning Mode*. Transkrip diisi otomatis oleh Whisper; **periksa dan perbaiki** supaya persis sama dengan isi rekaman. Ini hasil paling natural |

**Voice preset (suara siap pakai)**

Simpan rekaman suara yang sering dipakai di folder `data/voices/`. Nama file menjadi nama preset:

```
data/voices/
├── en-george.mp3   ← rekaman 5–15 detik
├── en-george.txt   ← transkrip persis isi rekaman (opsional)
├── en-sam.mp3
└── id-ahmad.mp3
```

Di WebUI, pilih preset di dropdown **Voice preset** (di atas *Reference Audio*). Audio, *Ultimate Cloning Mode*,
dan transkripnya terisi otomatis. Kalau `.txt` belum ada, Whisper membuatkannya sekali dan menyimpannya; buka
file itu untuk memperbaiki kalau ada kata yang salah. Preset baru muncul setelah halaman WebUI di-refresh.

**Tips supaya Bahasa Indonesia terdengar natural**

- Matikan **Text Normalization** di UI. Normalizer bawaan hanya untuk Mandarin/Inggris dan akan
  membaca angka dalam bahasa Inggris. Angka sudah diurus oleh `TEXT_NUMBER_LANG=id`:
  `Rp 25.000` → "dua puluh lima ribu rupiah", `09.30` → "sembilan tiga puluh", `75,5%` → "tujuh puluh lima koma lima persen".
- Rekaman referensi: jernih, satu pembicara, tanpa musik, 5–15 detik.
- Whisper menulis angka di transkrip sebagai digit (`2026`, `75,5%`). Untuk *Ultimate Cloning*, ubah
  menjadi kata seperti yang benar-benar diucapkan di rekaman ("dua ribu dua puluh enam").
- Tulis singkatan dalam bentuk ucapannya (`dll.` → "dan lain-lain").
- Untuk suara narator tetap, latih LoRA dengan 10–30 menit rekaman bersih ([langkah 9](#9-training-lora)).
- Bahasa lain (Inggris, Melayu, Jepang, …) tetap bisa dipakai. Untuk teks Inggris, kosongkan
  `TEXT_NUMBER_LANG` dan `ASR_LANGUAGE` (`TEXT_NUMBER_LANG= ASR_LANGUAGE= ./run.sh`).

---

## 7. Teks panjang (buku, artikel)

Model hanya sanggup ±1.400 kata (±11 menit audio) dalam satu kali generate, dan hasil paling stabil di
50–200 kata. Teks yang lebih panjang otomatis dipotong, jadi **20 ribu kata pun tidak error**. Ada dua cara:

### Cara 1 — langsung di WebUI

Tempel teks sepanjang apa pun lalu klik **Generate**. Di belakang layar, teks di atas 150 kata dipotong per
paragraf, dibuat satu per satu dengan seed dan suara yang sama, lalu disambung. Hasilnya muncul di WebUI
**dan otomatis disimpan** sebagai `output/webui_<tanggal>_<jam>.wav` dan `.mp3`, jadi tetap ada walaupun
browser tertutup atau koneksi putus di tengah jalan. Pantau kemajuannya dengan:

```bash
podman logs -f voxcpm
```

Cocok untuk teks sampai beberapa ribu kata. Untuk buku (puluhan ribu kata, berjam-jam), pakai cara 2:
kalau WebUI di-restart di tengah jalan, cara 1 harus mengulang dari awal, sedangkan cara 2 bisa melanjutkan.

### Cara 2 — `longform.sh` (bisa dilanjutkan kalau terputus)

Script ini:

1. memotong teks per paragraf (paragraf pendek digabung sampai ±150 kata, paragraf panjang dipecah per kalimat),
2. membuat setiap potongan dengan **suara dan seed yang sama**,
3. menyimpan setiap potongan, jadi kalau terputus cukup jalankan perintah yang sama lagi dan potongan yang sudah jadi dilewati,
4. menyambung semuanya dengan jeda antar paragraf menjadi **satu file WAV dan MP3** di folder `output/`.

Script ini memakai WebUI yang sedang berjalan, jadi **jalankan WebUI dulu** ([langkah 5](#5-jalankan)).
Selama script bekerja, WebUI tetap bisa dibuka, tapi generate dari browser akan menunggu giliran.

**a. Siapkan teks.** Simpan sebagai file `.txt` (UTF-8) di folder `data/`, misalnya
`data/buku.txt`. Pisahkan paragraf dengan **baris kosong**.

**b. Cek pemotongan teks** (tanpa generate, beberapa detik saja):

```bash
./longform.sh buku.txt --dry-run
```

**c. Pilih suara**, salah satu:

- Dari deskripsi (voice design). Potongan pertama dibuat dari deskripsi, lalu 12 detik pertamanya
  dipakai sebagai referensi untuk semua potongan berikutnya, supaya suaranya tidak berubah-ubah:

  ```bash
  ./longform.sh buku.txt --voice "Laki-laki dewasa, suara hangat dan tenang, seperti pendongeng"
  ```

- Dari rekaman suara (kloning). Taruh rekaman 5–15 detik di folder `data/`:

  ```bash
  ./longform.sh buku.txt --ref narator.wav
  ```

- Paling natural (Ultimate Cloning): rekaman + transkrip persis isinya:

  ```bash
  ./longform.sh buku.txt --ref narator.wav --prompt-text "Selamat datang di cerita malam ini."
  ```

Hasil: `output/buku.wav` dan `output/buku.mp3`. Potongan tersimpan di `output/buku_parts/`;
hapus folder itu kalau hasil sudah oke.

**Perkiraan waktu** di RX 6700 XT: ±2–3 menit kerja untuk 1 menit audio. 10.000 kata (±1 jam 15 menit audio)
butuh sekitar 3 jam, 20.000 kata sekitar 6 jam. Jalankan di dalam `tmux` atau `screen` supaya tidak putus kalau
koneksi SSH terputus:

```bash
tmux new -s tts
```

Opsi lain (`--help` untuk semua):

| Opsi | Bawaan | |
|---|---|---|
| `--out NAMA` | nama file teks | nama file hasil |
| `--seed N` | `42` | ganti untuk variasi suara/intonasi lain |
| `--max-words N` | `150` | maksimal kata per potongan |
| `--pause DETIK` | `0.7` | jeda antar paragraf |
| `--format wav\|mp3\|both` | `both` | jenis file hasil |
| `--denoise` | mati | bersihkan noise rekaman referensi dulu |
| `--steps N` | `DIT_STEPS` kontainer, atau `10` | langkah difusi; lebih besar = lebih lambat, sedikit lebih halus |

Kalau ingin ganti suara atau seed untuk teks yang sama, pakai `--out` dengan nama lain (atau hapus folder
`_parts` lama). Script menolak mencampur potongan dari setelan berbeda.

---

## 8. Menjalankan di background & otomatis saat boot

Ganti `--rm -it` di perintah manual dengan `-d --restart=always`, lalu:

```bash
podman logs -f voxcpm
```

```bash
podman stop voxcpm
```

```bash
podman start voxcpm
```

Supaya ikut menyala setelah server reboot (Podman rootless), aktifkan sekali:

```bash
loginctl enable-linger $USER
```

```bash
systemctl --user enable podman-restart.service
```

---

## 9. Training LoRA

Jalankan UI training (port sama, 7770) dengan menambahkan perintah setelah `./run.sh`:

```bash
./run.sh python lora_ft_webui.py
```

Atau di perintah manual: tambahkan `python lora_ft_webui.py` setelah `ghcr.io/varkir/voxcpm:rocm`.

Data training ditaruh di folder `data/`, format JSONL per baris, path memakai lokasi di dalam kontainer:

```json
{"audio_path": "/app/data/audio/narator_001.wav", "text": "Selamat pagi, ini rekaman pertama.", "speaker": "narator"}
```

Hasil LoRA muncul di folder `lora/`. Training di ROCm belum diuji sepenuhnya.

---

## 10. Update, backup, dan pemulihan

**Update image** (data di folder host tidak tersentuh):

```bash
podman pull ghcr.io/varkir/voxcpm:rocm
```

**Image terhapus?** Cukup pull lagi (cara A) atau build lagi (cara B). Model tidak perlu diunduh
ulang karena ada di folder `models/`.

**Backup image ke file** (pulih tanpa internet):

```bash
podman save ghcr.io/varkir/voxcpm:rocm | zstd -T0 -3 -o ~/voxcpm-rocm.tar.zst
```

```bash
zstd -dc ~/voxcpm-rocm.tar.zst | podman load
```

---

## 11. Pengaturan (environment variable)

Tambahkan dengan `-e NAMA=nilai` di `podman run`, atau di depan `run.sh` (`PORT=8808 ./run.sh`).

| Variabel | Bawaan `run.sh` | Keterangan |
|---|---|---|
| `PORT` | `7770` | port WebUI (bawaan image: `8808`) |
| `VOXCPM_MODEL` | `openbmb/VoxCPM2` | model, atau path lokal di `/app/models/...` |
| `VOXCPM_DTYPE` | `float16` | RDNA2 tidak punya jalur bf16 cepat; fp16 2,7× lebih cepat. Kosong = bf16 bawaan model |
| `VOXCPM_OPTIMIZE` | `0` | `torch.compile`; **biarkan 0**, di gfx1031 menyebabkan GPU crash |
| `ASR_BACKEND` | `whisper` | `sensevoice` = bawaan upstream (hanya zh/en/ja/ko/yue) |
| `ASR_MODEL` | `openai/whisper-large-v3-turbo` | model Whisper |
| `ASR_LANGUAGE` | `id` | kosong = deteksi otomatis; `id` = paksa Bahasa Indonesia |
| `ASR_DEVICE` | GPU | `cpu` kalau VRAM sempit |
| `TEXT_NUMBER_LANG` | `id` | kosong = mati; `id` = angka → kata Bahasa Indonesia |
| `HSA_OVERRIDE_GFX_VERSION` | auto (`10.3.0` untuk RX 6700 XT) | diisi otomatis oleh `run.sh` jika terdeteksi gfx1031/gfx1101 |
| `DIT_STEPS` | `10` | nilai awal slider *LocDiT flow-matching steps* di WebUI, juga bawaan `--steps` di `longform.sh`. Lebih kecil = lebih cepat tapi suara sedikit lebih kasar |
| `VOICES_DIR` | `/app/data/voices` | folder voice preset untuk dropdown di WebUI |
| `AUTO_SPLIT_WORDS` | `150` | teks lebih panjang dari ini dipotong otomatis di WebUI. `0` = matikan (teks > ±1.400 kata akan error) |
| `MIOPEN_FIND_MODE` | `FAST` | jangan diubah: mode lain membuat GPU menguji ulang kernel untuk setiap panjang teks baru, sehingga generate 4–5× lebih lambat |
| `HF_TOKEN` | — | token Hugging Face, hanya untuk model privat |

---

## 12. Masalah yang sering terjadi

| Gejala | Penyebab & solusi |
|---|---|
| `HIP error: invalid device function` / log `can't run the bundled ROCm kernels` | `HSA_OVERRIDE_GFX_VERSION` belum diisi. RX 6700 XT: `-e HSA_OVERRIDE_GFX_VERSION=10.3.0` |
| `HIP out of memory` padahal VRAM 12 GB | program lain memakai VRAM (mis. Ollama). Cek: `cat /sys/class/drm/card*/device/mem_info_vram_used`. Bebaskan atau stop model lain |
| `No ROCm GPU visible … running on CPU` | `/dev/kfd` tidak diteruskan atau user tidak di grup `render`. Cek langkah 1 dan `--group-add keep-groups` |
| `Permission denied` di `/app/...` | jangan pakai `--userns=keep-id` atau `--user`; semua yang ditulis ada di folder volume |
| Generate pertama sangat lama | normal: memuat model + unduh denoiser + menyetel kernel. Unduh model dulu (langkah 4) |
| `HIP out of memory … Tried to allocate …` saat render panjang | image terbaru membagi potongan yang kena OOM lalu mencoba lagi, jadi render tidak gagal total (tapi lebih lambat). Supaya jarang terjadi: `AUTO_SPLIT_WORDS=80 ./run.sh`, tutup model LLM lain, dan restart kontainer setelah error. Kalau masih kurang: `ASR_DEVICE=cpu ./run.sh` |
| Angka dibaca dalam bahasa Inggris | matikan *Text Normalization* di UI, pastikan `TEXT_NUMBER_LANG=id` |
| Start kontainer pertama lama sekali | ada `--userns=keep-id`; hapus |
| Port sudah dipakai / nama `voxcpm` sudah ada | kontainer lama masih jalan: `podman stop voxcpm` |

---

## Lisensi

Apache-2.0, mengikuti [VoxCPM](https://github.com/OpenBMB/VoxCPM). Model VoxCPM2 memakai lisensinya sendiri,
lihat [halaman model](https://huggingface.co/openbmb/VoxCPM2).
