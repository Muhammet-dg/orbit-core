---
description: Projeyi tarar; hataları ve günlük görevleri TODAY.md'ye, alternatif fikirleri IDEAS.md'ye yazar
---

Bu iş akışında **oyun kodlarına (`.gd`, `.tscn`) kesinlikle dokunma**. Sadece analiz yap ve takip dosyalarını güncelle.

1. **Bağlamı Oku:**
   - Proje kökündeki `PROJECT.md` dosyasını oku. (Eğer `PROJECT.md` yoksa kullanıcıyı uyar ve devam et.)
   - Varsa mevcut `TODAY.md` ve `IDEAS.md` dosyalarını oku; tamamlanmış (`[x]`) görevleri ve daha önce önerilmiş fikirleri not al.

2. **Projeyi Tara:**
   - `project.godot`, `res://autoload/`, `res://scenes/` ve `res://scripts/` altındaki dosyaları incele.
   - Şu 4 açıdan kontrol et:
     - **Hata & Riskler:** Kırık node yolları, bağlanmamış sinyaller, null referans riski, tip hataları, Godot 4.7 uyumluluk sorunları.
     - **Yarım Kalanlar:** `TODO`/`FIXME` notları, boş fonksiyonlar, çalışmayan UI butonları.
     - **Görsel & Oynanış Cilası:** Ham duran UI elemanları, eksik animasyon/efektler, denge sorunları.
     - **Yayın Hazırlığı:** Mobil çözünürlük uyumu, kayıt sistemi, AdMob/test reklam akışı.

3. **`TODAY.md` Dosyasını Güncelle (2. Dosya):**
   - Dosyayı bugünün tarihiyle yenile (yoksa oluştur).
   - Tamamlanmamış kritik maddelerle yeni bulguları birleştirip **en fazla 4–5 somut görev** yaz.
   - Her görev 15–30 dakikada bitecek netlikte olsun, başında etiket (`[BUG]`, `[GÖRSEL]`, `[ÖZELLİK]`, `[YAYIN]`) ve yanında ilgili dosya yolu bulunsun.
   - Örnek format:
     `- [ ] [BUG] Core.gd içinde hasar sonrası null kontrolü ekle (res://scripts/Core.gd)`

4. **`IDEAS.md` Dosyasını Güncelle (3. Dosya):**
   - Dosya yoksa oluştur; varsa mevcut kullanıcı notlarını ve eski fikirleri **silme**.
   - Oyunu daha eğlenceli, görsel olarak daha çarpıcı veya reklam geliri açısından daha verimli yapabilecek **2–3 yeni alternatif özellik veya değişiklik önerisi** ekle.
   - Daha önce yazılmış fikirleri tekrar etme.
   - **Altın Kural:** `IDEAS.md` içindeki hiçbir fikri kullanıcı açıkça onaylamadan `TODAY.md` listesine veya koda aktarma.

5. **Kısa Özet Ver:**
   - İşlem bitince bana Türkçe olarak en fazla 5 satırlık özet ver:
     - Kaç bug/risk bulundu?
     - Bugünün en öncelikli 1. görevi ne?
     - `IDEAS.md` içine eklenen en güçlü yeni fikir ne?
     - `PROJECT.md` dosyasında güncellenmesi gereken büyük bir değişiklik var mı?
