# Fitur Website Resmi - Dokumentasi

## Deskripsi

Fitur ini memungkinkan admin untuk menandai bahwa website resmi parfum belum tersedia, tanpa perlu mengisi URL placeholder atau tidak masuk akal.

## Perubahan yang Dilakukan

### 1. File: `templates/edit_parfum.html`

- Menambahkan checkbox "Belum ada" di sebelah field Website Resmi
- Ketika checkbox dicentang:
  - Input field website menjadi disabled (tidak bisa diketik)
  - Warna background berubah menjadi abu-abu (#f5f5f5)
  - Cursor berubah menjadi "not-allowed"
- JavaScript menangani:
  - Toggle disable/enable input saat checkbox berubah
  - Otomatis clear website value saat form di-submit jika checkbox dicentang
  - Auto-initialize state checkbox saat halaman load

### 2. File: `templates/kelola_parfum.html`

- Melakukan update yang sama pada form tambah parfum (modal)
- Checkbox "Belum ada" memiliki ID berbeda untuk menghindari conflict
- JavaScript handler dijalankan saat form modal di-buka

## Cara Kerja

### Menambah Parfum Baru

1. Klik tombol "Tambah Parfum" (modal akan muncul)
2. Isi semua field yang required
3. Di field "Website Resmi":
   - **Opsi A**: Masukkan URL website resmi jika tersedia
   - **Opsi B**: Centang checkbox "Belum ada" jika website belum ditemukan
4. Klik "Simpan"

### Mengedit Parfum

1. Buka form edit parfum
2. Jika website sudah ada, checkbox tidak tercentang dan input aktif
3. Jika website kosong, checkbox otomatis tercentang dan input disabled
4. Perubahan same seperti menambah parfum baru

## Keuntungan

✅ Tidak perlu input placeholder atau URL tidak valid  
✅ User interface yang intuitif dengan visual feedback  
✅ Data lebih akurat - membedakan antara "belum ada" vs "data kosong"  
✅ Backward compatible - tidak merusak data existing

## Database

- Field `website` di tabel `parfum` tetap bisa menerima NULL atau empty string
- Tidak ada migration diperlukan
- Backend sudah menangani dengan baik: `p.get("website") or ""`

## Testing

Untuk testing:

1. Tambah parfum baru tanpa website → checkbox harus otomatis tercentang
2. Edit parfum dengan website → checkbox harus unchecked
3. Toggle checkbox → input harus disable/enable dengan visual feedback
4. Submit dengan checkbox tercentang → website value harus kosong di database
