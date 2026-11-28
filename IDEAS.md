# IDEAS — Özellik ve İyileştirme Havuzu

> **Altın Kural:** Bu dosyadaki hiçbir fikir, kullanıcı açıkça onaylamadan `TODAY.md` listesine veya oyun kodlarına **aktarılmaz**.

---

## 2026-11-26 — Uygulanan Özellikler

### 1. ~~Yükseltme Sinerji Evrimleri (Weapon Evolutions)~~ ✅ UYGULANDI (2026-11-26)
- **Kategori:** Oynanış Derinliği & Tutundurma (Retention)
- **Özet:** Oyuncu aynı koşuda birbiriyle uyumlu iki kartı 2. seviyeye ulaştırdığında (`Multi-Shot` + `Piercing Laser` -> **Prism Lance**, `Orbital Drone` + `Frost Nova` -> **Cryo Satellites**, `Ricochet` + `Crit Overdrive` -> **Storm Chain**), kart havuzuna tek seferlik prizmatik çerçeveli bir **Evolution** kartı eklenir.

### 2. ~~Overdrive Süper Işın Modu (Şarjlı Aktif Patlama + Opsiyonel Reklam Kancası)~~ ✅ UYGULANDI (2026-11-26)
- **Kategori:** Görsel Şölen (Juice) & Monetization
- **Özet:** Düşman yok ettikçe dolan ince bir çekirdek enerji halkası %100 olduğunda ekran altına dokunmatik **OVERDRIVE** butonu (ve Boss dalgasında 1 kez `"INSTANT OVERDRIVE (AD)"` seçeneği) açılır; 4 saniye boyunca taret kesintisiz kalın bir neon plazma lazer ışını ve ekran sarsıntısıyla tarama yapar.

### 3. ~~Yörünge Altın Kuyruklu Yıldızı (Supply Comet)~~ ✅ UYGULANDI (2026-11-26)
- **Kategori:** Ekonomi & Ödüllü Reklam Dönüşümü
- **Özet:** Her 3 dalgada bir ekranın dış kenarından çekirdeğe çarpmadan teğet geçen hızlı, altın parıltılı bir **Supply Comet** belirir. Vurulduğunda 8 büyük altın kristal saçılır ve oyun sonunda `"OPEN BONUS CACHE (AD)"` sandığı aktifleşir.

---

## 2026-11-27 — Uygulanan Özellikler

### 4. ~~Günlük Görevler & Seri Ödülleri (Daily Missions)~~ ✅ UYGULANDI (2026-11-27)
- **Kategori:** Tutundurma (Retention) & Ödüllü Reklam Dönüşümü
- **Özet:** Ana menüde `MISSIONS` pixel-art butonu ve açılır modalı altında her takvim günü yenilenen 3 hedef sunulur (Savaş, Dalga/Boss, Yetenek/Ekonomi). Tamamlanan her görev `CLAIM` veya opsiyonel `"2X CLAIM (AD)"` ile kalıcı kristal kazandırır; 3 görev de toplandığında ardışık gün serisi (`Daily Streak`) artar ve ekstra **Daily Streak Bonus** sandığı açılır.

### 5. ~~Hasarsız Seri Çarpanı (No-Hit Kill Streak Multiplier)~~ ✅ UYGULANDI (2026-11-27)
- **Kategori:** Oynanış Hissi (Juice) & Skor Rekabeti
- **Özet:** Çekirdek hasar almadan peş peşe düşman yok edildikçe skor çarpanı (10 -> `x1.5`, 25 -> `x2.0`, 50 -> `x3.0`) kademeli yükselir ve üst HUD'daki skor altında parlak renkli bir rozet (`x1.5`, `x2.0`, `x3.0`) ile seviye geçişi bildirim metni belirir; çekirdek darbe aldığında seri sıfırlanır.

### 6. ~~Açılabilir Çekirdek & Taret Neon Temaları (Core Skins)~~ ✅ UYGULANDI (2026-11-27)
- **Kategori:** Uzun Vadeli Meta İlerleme & Monetization
- **Özet:** Ana menüdeki `SKINS` penceresi üzerinden kalıcı kristallerle açılabilen 5 kozmetik tema (`Neon Cyan`, `Solar Flare`, `Void Plasma`, `Emerald Pulse`, `Cyber Gold`) eklendi. Her tema çekirdek, yörünge halkası, taret, lazer mermisi, uydu ve Overdrive ışını renklerini oyun dengesine dokunmadan özelleştirir.

---

## 2026-11-28 — Yeni Öneriler

### 7. Haftalık Meydan Okuma & Kural Değiştiriciler (Weekly Mutator Mode)
- **Kategori:** Tekrar Oynanabilirlik (Replayability) & Tutundurma
- **Özet:** Ana menüye her hafta yerel takvim haftasına göre otomatik değişen tek bir özel oyun modu eklenir (ör. *"Turbo Yörünge: 2x Düşman Hızı, 2x Kristal"*, *"Boss Akını: Her 2 Dalgada Boss"* veya *"Cam Top: %50 Can, +%60 Hasar"*). Haftalık dalga hedefine ulaşan oyuncular yüksek tek seferlik kristal ödülü kazanır; hak bittiğinde opsiyonel ödüllü reklamla ek deneme açılabilir.

### 8. Mobil Dokunsal Titreşim & Dinamik Synth Ritim Katmanı (Haptics + Adaptive Audio)
- **Kategori:** Oynanış Hissi (Juice) & Mobil Kalite
- **Özet:** Android cihazlarda `Input.vibrate_handheld()` ile kritik vuruş, Aegis kalkan kırılması, çekirdek darbesi ve Boss patlamalarına şiddetine göre kısa dokunsal titreşim (Ayarlar'da aç/kapa seçeneğiyle) eklenir. Eş zamanlı olarak `AudioManager` içine dalga yoğunluğu ve Boss savaşına göre katmanlanan hafif prosedürel retro-synth bas nabzı eklenerek mobil oyun hissi güçlendirilir.

### 9. Koşu Başlangıcı Destek Kartı (Starter Drop AD) & Sınıf Ustalık Kilometre Taşları
- **Kategori:** Monetization & Uzun Vadeli İlerleme
- **Özet:** Yeni koşuya girerken Dalga 1 başlamadan önce opsiyonel *"BAŞLANGIÇ DESTEĞİ (REKLAM)"* ile rastgele 1 Yaygın/Nadir yükseltme kartıyla hızlı başlangıç seçeneği sunulur. Ayrıca her sınıf (`Neon Cyan`–`Cyber Gold`) için düşman/dalga ustalık kilometre taşları takip edilerek tamamlandığında kalıcı kristal ödülü ve özel kozmetik mermi/yörünge parıltısı açılır.
