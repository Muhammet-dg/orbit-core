# Orbit Core — Workspace Kuralları

## Otomatik Git Commit ve Push Kuralı

Bu çalışma alanında (`c:\Users\Muhammet\Desktop\mobil`) dosya ekleme, düzenleme veya silme içeren her görev tamamlanıp doğrulandıktan sonra, kullanıcı ayrıca istemese bile değişiklikleri **otomatik olarak** commit edip uzak depoya (`origin`) pushla:

- **Uzak Depo:** `https://github.com/Muhammet-dg/orbit-core.git` (`origin`, dal: `main`)
- **Akış:**
  1. Değişiklikleri doğruladıktan sonra `git status` ile yalnızca istenen proje dosyalarının değiştiğini kontrol et (`.godot/` önbelleği, gizli anahtarlar veya geçici dosyalar kesinlikle commit edilmemeli).
  2. `git add -A` ve yapılan işi özetleyen kısa, anlaşılır bir commit mesajıyla `git commit -m "..."` çalıştır.
  3. `git push origin main` ile uzak depoya gönder.
  4. Son yanıtında commit hash'ini ve push sonucunu kısaca belirt.
- **İstisna:** Kullanıcı açıkça "pushlama" veya "commit etme" derse ya da derleme/doğrulama başarısızsa push yapma ve durumu bildir.
