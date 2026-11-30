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

## 2026-11-28 — Uygulanan Özellikler

### 7. ~~Haftalık Meydan Okuma & Kural Değiştiriciler (Weekly Mutator Mode)~~ ✅ UYGULANDI (2026-11-28)
- **Kategori:** Tekrar Oynanabilirlik (Replayability) & Tutundurma
- **Özet:** `WeeklyMutatorDatabase.gd` ile her hafta yerel takvime göre otomatik değişen 4 kural değiştirici mod (*Turbo Yörünge*, *Boss Akını*, *Cam Top*, *Hiper Kritik*) eklendi. Görevler modalı üzerinden haftalık 3 ücretsiz deneme (bitince opsiyonel `+1 HAK (REKLAM)`) ile oynanır ve hedef dalgaya ulaşan oyuncuya yüksek kristal ödülü verir.

### 8. ~~Mobil Dokunsal Titreşim & Dinamik Synth Ritim Katmanı (Haptics + Adaptive Audio)~~ ✅ UYGULANDI (2026-11-28)
- **Kategori:** Oynanış Hissi (Juice) & Mobil Kalite
- **Özet:** `AudioManager.gd` içine Android/mobil için `Input.vibrate_handheld()` dokunsal titreşimler (kritik vuruş, Aegis kalkan kırılması, çekirdek hasarı, Overdrive ve Boss patlamaları) ve dalga/Boss yoğunluğuna göre temposu yükselen prosedürel retro-synth bas/arpej ritim katmanı eklendi; Ayarlar'da ayrı `RİTİM MÜZİK` ve `TİTREŞİM` anahtarlarıyla yönetilir.

### 9. ~~Koşu Başlangıcı Destek Kartı (Starter Drop AD) & Sınıf Ustalık Kilometre Taşları~~ ✅ UYGULANDI (2026-11-28)
- **Kategori:** Monetization & Uzun Vadeli İlerleme
- **Özet:** Normal koşularda Dalga 1'in ilk 10 saniyesinde ekran altında tek dokunuşla açılabilen `BAŞLANGIÇ KARTI (REKLAM)` (rastgele 1 Yaygın/Nadir kart) eklendi. Ayrıca 5 sınıfın her biri için 3 kademeli Ustalık Kilometre Taşı (`100` / `350` / `800` yok etme) takip edilerek Kostümler penceresinden kristal ödülleri ve 3. kademede kozmetik **Usta Aurası + Altın İz** açılır.

---

## 2026-11-29 — Uygulanan Özellikler

### 10. ~~Koşu İçi Yörünge Anomalileri (Orbital Events)~~ ✅ UYGULANDI (2026-11-29)
- **Kategori:** Oynanış Çeşitliliği & Görsel Şölen (Juice)
- **Özet:** Dalga 4'ten itibaren (Dalga 4'te garantili, sonrasında %65 olasılıkla, art arda tekrar etmeden) 8.8–9.2 saniyelik 3 özel uzay olayı eklendi: **Meteor Yağmuru** (vurulabilir `CrystalMeteor` göktaşları — parçalanınca 3 kristal + Overdrive şarjı bırakır), **Solar Fırtına** (+%40 mermi hızı, +%22 ateş hızı ve güneş rüzgârı efektleri) ve **EMP Alanı** (düşmanları %38 yavaşlatıp şoklayan elektrik şimşekleri). Üst HUD'da sayaçlı anomali çubuğu ve EN/TR duyuru şeridiyle çalışır.

### 11. ~~Boss Sonrası Taktik İkmal Kapsülü (Post-Boss Supply Pod)~~ ✅ UYGULANDI (2026-11-29)
- **Kategori:** Stratejik Risk-Ödül & Ödüllü Reklam Dönüşümü
- **Özet:** Her Boss dalgası temizlendiğinde (Dalga 5, 10, 15... veya `Boss Rush` Boss dalgaları) kart seçiminden hemen önce pixel-art **Taktik İkmal Kapsülü** açılır. Oyuncu koşu kristali harcayarak veya opsiyonel 1 ödüllü reklamla (`supply_pod`) **+1 Geçici Kalkan Yükü** (tüm sınıflarda çekirdek etrafında Aegis bariyeri çizer, en fazla 3 yük birikir), **Tam Çekirdek Onarımı** (doluya yakınsa +15 Maks Can) veya **Sonraki Dalga 2x Kristal** (üst HUD rozetiyle) takviyelerinden birini seçip ardından kart seçimine geçer.

### 12. ~~Düşman & Sinerji Kodeksi + Oyun Sonu Build Özeti (Codex & Run Recap)~~ ✅ UYGULANDI (2026-11-29)
- **Kategori:** Uzun Vadeli Tutundurma (Retention) & Keşif Hissi
- **Özet:** Görevler penceresine `GÖREVLER | KODEKS` sekmesi eklendi; `CodexDatabase.gd` ile 6 tehdit/kuyruklu yıldız (`EnemyGlyphPreview` vektörel önizlemeleriyle), 3 Sinerji Evrimi ve 4 kariyer istatistiği (Toplam Yok Etme, Yenilen Boss, En Uzun Seri, Toplam Koşu) takip edilir. İlk kez keşfedilen her kayıt için tek seferlik `+25`/`+50` kristal ödülü verilir; Oyun Sonu ekranında da kaydırılabilir panel içinde o koşuda toplanan yükseltme ve evrim ikonlarının `KOŞU DİZİLİMİ` özeti gösterilir.


---

## 2026-11-30 — Yeni Fikir Önerileri (Onay Bekleyen)

### 13. Yakın Sıyırma Hiper-Şarjı (Graze / Near-Miss Overcharge)
- **Kategori:** Oynanış Hissi (Juice) & Ustalık Ödülü
- **Özet:** Serbest hareketli dikey uzay nişancısı formatında oyuncu düşman gövdelerinin çok yakınından (`~28 px` sıyırma kuşağı) hasar almadan geçtiğinde kanat ucunda neon kıvılcım ve tiz synth tınısıyla anlık `+%3.5` Overdrive şarjı + küçük `GRAZE` skor bonusu kazanır; tek parmakla riskli manevra yapmayı doğrudan ödüllendirir.

### 14. Boss Saldırı Telgrafları & Plazma Koridorları (Boss Phase Telegraphs)
- **Kategori:** Görsel Şölen (Juice) & Boss Derinliği
- **Özet:** `ORBITAL DREADNOUGHT` üst bölgede devriye gezerken her zırh plakası kırıldığında faz değiştirerek ekranda 0.9 saniyelik yarı saydam uyarı şeritleri (*telegraph*) çizer ve dikey plazma koridorları ateşler; serbest uçuş mekaniğini öne çıkaran gerçek bir arcade uzay Boss savaşı sunar.

### 15. Elit Filo Komutanları & Anlık Yükseltme Küresi (Elite Squadron Leaders)
- **Kategori:** Oynanış Çeşitliliği & Ödüllü Reklam Dönüşümü
- **Özet:** Dalga 3'ten itibaren normal dalgaların ortasında eskortlarıyla üstten dalan altın-mor haleli **Elit Filo Lideri** doğar; yok edildiğinde bol kristalin yanı sıra dalgayı duraklatmadan toplanabilen bir **Taktik Küre** (veya oyun sonunda opsiyonel `2X ELİT GANİMETİ (REKLAM)` bonusu) bırakır.
