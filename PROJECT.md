# ORBIT CORE — Proje Rehberi (`PROJECT.md`)

Bu belge, **ORBIT CORE** projesinin güncel mimarisini, dikey uzay nişancısı oyun formatını, dosya/sistem haritasını, kodlama standartlarını ve geliştirme iş akışını tanımlar. Projede çalışan her geliştirici veya yapay zeka ajanı değişiklik yapmadan önce bu rehberi esas almalıdır.

---

## 1. Oyun Özeti ve Hedef

- **Oyun Adı:** ORBIT CORE
- **Tür:** Hybrid-Casual / Roguelite 2D Dikey Uzay Nişancısı *(Vertical Arcade Space Shooter / Shmup)*
- **Hedef Platform:** Android (öncelikli) ve genel mobil cihazlar — **Dikey `1080x1920` (9:16 Portrait)**
- **Temel Oynanış Döngüsü:**
  1. **Sürükle, Uç & Otomatik Ateş Et:** Oyuncu tek parmakla ekranda herhangi bir noktadan sürükleyerek (`1:1` bağıl sürükleme; masaüstünde ek olarak `WASD` / Yön tuşları) uzay aracını oyun sınırları içinde serbestçe uçurur. Uzay aracı sürekli dikey yukarı (`Vector2.UP`) doğru otomatik ateş eder; merkezde sabit bir kule veya dönen taret yoktur.
  2. **Üstten Gelen Dalgaları Temizle & Kristal Topla:** Ekranın üst sınırından doğup aşağı doğru inen ve manevra yapan düşman dalgaları yok edilir (uzay aracına çarpan düşmanlar tam temas hasarı, alt savunma hattını aşan normal düşmanlar `%50` sızma hasarı verir). Düşen kristaller aşağı süzülür ve mıknatıs menziline girdiğinde (veya alt sınıra indiğinde / dalga bittiğinde) uzay aracına çekilir.
  3. **Roguelite Güçlen, Anomaliler & Taktik İkmal:** Her dalga (~14.5–22.5 sn) temizlendiğinde oyun duraklar ve nadirlik seviyeli **3 rastgele yükseltme kartı** (+ koşullar sağlandığında **Sinerji Evrim** kartları) sunulur. 4. dalgadan itibaren koşu içi **Yörünge Anomalileri** (*Meteor Shower*, *Solar Storm*, *EMP Field*) tetiklenir. Her 5. dalgada (veya `Boss Rush` haftalık modunda her 2. dalgada) zırhlı ve minyon doğuran **Boss (`ORBITAL DREADNOUGHT`)** savaşı gerçekleşir; Boss sonrasında kart seçiminden hemen önce **Taktik İkmal Kapsülü (`Supply Pod`)** açılır.
  4. **Kalıcı İlerleme (Meta-Progression):** Koşu bittiğinde kazanılan kristaller kalıcı cüzdana aktarılır; Ana Menü'deki **PERMANENT UPGRADES**, **SPACECRAFT SKINS** (5 uzay gemisi sınıfı + Sınıf Ustalığı), **DAILY MISSIONS | CODEX** ve **WEEKLY CHALLENGE** sistemleriyle kalıcı güç ve ödüller açılır.
- **Gelir Modeli (Hybrid-Casual Monetization):**
  - **Ödüllü Reklamlar (`Rewarded Ads` — 9 Yerleşim):**
    1. **Kart Yenileme (`reroll_cards` / `REROLL (AD)`):** Dalga sonu kart seçim ekranında 3 kartı yenileme (dalga başına 1 kez).
    2. **İkinci Şans (`revive_core` / `REVIVE (AD)`):** Uzay aracı ilk kez patladığında 5 saniyelik geri sayım içinde %50 can, 1.8 sn dokunulmazlık ve düşmanları iten şok dalgasıyla oyuna dönme (koşu başına 1 kez).
    3. **Kazanç Katlama (`double_crystals` / `2X CRYSTALS (AD)`):** Oyun sonu ekranında baz koşu kristallerini (`base_run_crystals`) ikiye katlama (koşu başına 1 kez).
    4. **Boss Anında Overdrive (`instant_overdrive` / `INSTANT OVERDRIVE (AD)`):** Boss dalgalarında (dalga başına 1 kez) Overdrive plazma ışınını anında aktifleştirme.
    5. **Bonus Sandık (`bonus_cache` / `OPEN BONUS CACHE (AD)`):** Koşuda `Supply Comet` yok edildiğinde oyun sonunda açılan ekstra kristal sandığı.
    6. **Başlangıç Destek Kartı (`starter_drop` / `STARTER DROP (AD)`):** Normal koşularda Dalga 1'in ilk 10 saniyesinde rastgele 1 Yaygın/Nadir yükseltme kartı alma.
    7. **Taktik İkmal Kapsülü (`supply_pod` / `FREE BOOST (AD)`):** Boss dalgası sonrası açılan İkmal Kapsülü'nde koşu kristali harcamadan ücretsiz 1 takviye seçme.
    8. **Günlük Görev 2x Ödül (`daily_mission_2x` / `2X CLAIM (AD)`):** Tamamlanan günlük görevlerin kristal ödülünü ikiye katlayarak toplama.
    9. **Haftalık Ekstra Hak (`weekly_attempt` / `+1 ATTEMPT (AD)`):** Haftalık Meydan Okuma modunda ücretsiz giriş hakları bittiğinde +1 deneme hakkı kazanma.
  - **Geçiş Reklamları (`Interstitial Ads`):** Her 2 tamamlanan koşuda bir (`runs_since_interstitial >= 2`) oyun sonu ekranından çıkarken tetiklenir.
  - **Reklamları Kaldır (`REMOVE ADS` / `ads_removed`):** Zorunlu geçiş reklamlarını tamamen devre dışı bırakır ve tüm ödüllü reklam noktalarında bekleme süresini kaldırarak ödülü anında verir.

---

## 2. Teknik Altyapı

- **Oyun Motoru:** Godot Engine **4.7+** (`config_version = 5`, `PackedStringArray("4.7", "Forward Plus")`)
- **Dizin Yapısı:**
  - Çalışma alanı kökü: `c:\Users\Muhammet\Desktop\mobil\` (`AGENTS.md`, `PROJECT.md`, `TODAY.md`, `IDEAS.md`, `.gitignore`, `.agent/workflows/gunluk.md`)
  - Godot proje kökü (`res://`): `c:\Users\Muhammet\Desktop\mobil\yorunge-savunmasi\`
- **Renderer ve Görsel Ayarlar:**
  - Renderer: Masaüstünde `Forward Plus` (`rendering_device/driver.windows = "d3d12"`), mobil/Android için `textures/vram_compression/import_etc2_astc = true`, `viewport/hdr_2d = true`, `anti_aliasing/quality/msaa_2d = 2` (4x MSAA).
  - Arka plan temizleme rengi: `project.godot` açılış rengi `#070913`, çalışma zamanı derin uzay rengi `#020308` (`SpaceBackground.gd`, `Main.gd`, `UIStyle.gd`).
  - Neon parlama: `Main.tscn` içindeki `WorldEnvironment` (`background_mode = BG_CANVAS`, `glow_enabled = true`, `glow_hdr_threshold = 0.85`) + tüm oyun içi varlıklarda katmanlı prosedürel çizim.
- **Çözünürlük, Stretch, Girdi ve Yaşam Döngüsü Ayarları (`project.godot` & `export_presets.cfg`):**
  - Mantıksal çözünürlük: `1080x1920` (`window/handheld/orientation = 1` dikey).
  - Masaüstü test penceresi: `window_width_override = 540`, `window_height_override = 960` (mobil cihazlarda otomatik yok sayılır).
  - Ölçekleme: `stretch/mode = "canvas_items"`, `stretch/aspect = "expand"`.
  - Dokunmatik emülasyonu ve geri tuşu: `pointing/emulate_touch_from_mouse = true`, `config/quit_on_go_back = false` (geri tuşu ve Android arka plan duraklatma/kayıt işlemleri `Main._notification()` içinde yönetilir).
  - Android dışa aktarma (`export_presets.cfg`): Paket kimliği `com.orbitcore.defense`, sürüm `1.0.0` (`code = 1`), mimari `arm64-v8a`, `screen/immersive_mode = true`, dokunsal titreşim için `permissions/vibrate = true` ve `res://assets/icons/` adaptif başlatıcı ikonları.
- **Autoload Singleton'ları (Yüklenme Sırasıyla):**
  1. **`SaveManager`** (`res://autoload/SaveManager.gd`): `user://save_data.json` dosyasını okur/yazar; kalıcı kristalleri, rekor dalga/skoru, 4 kalıcı meta yükseltmeyi, ses/ritim müzik/titreşim/dil/`ads_removed` ayarlarını, açılan uzay gemisi sınıflarını ve Sınıf Ustalığı ilerlemesini, Günlük Görevleri/Seriyi, Haftalık Meydan Okuma durumunu ve Kodeks keşifleri ile kariyer istatistiklerini yönetir.
  2. **`AudioManager`** (`res://autoload/AudioManager.gd`): Çalışma zamanında **21** adet 16-bit PCM `AudioStreamWAV` ses akışını (**19** ses efekti + dalga/Boss/Overdrive yoğunluğuna göre BPM'i hızlanan **2** adaptif retro-synth bas/arpej katmanı) prosedürel olarak sentezler; 18 kanallı SFX havuzu, 2 özel ritim kanalı ve mobil dokunsal titreşim (`Input.vibrate_handheld`) desteği sunar.
  3. **`AdManager`** (`res://autoload/AdManager.gd`): AdMob SDK entegrasyonuna hazır reklam soyutlama katmanıdır; `UIStyle`/`UIIcons` tabanlı buzlu-cam pixel-art çerçeveyle 1 saniyelik tam ekran Mock Ad (`CanvasLayer`, layer `100`) simülasyonu çalıştırıp callback döndürür.
  4. **`GameManager`** (`res://autoload/GameManager.gd`): Oyun durumlarını (`MENU`, `PLAYING`, `UPGRADE_SELECT`, `REVIVE_PROMPT`, `PAUSED`, `GAME_OVER`), uzay aracının canlı dünya konumunu (`player_position`), aktif koşu istatistiklerini, evrim bayraklarını, Yörünge Anomalilerini (`OrbitalAnomaly`), Haftalık Meydan Okuma kurallarını, İkmal Kapsülü takviyelerini ve global sinyalleri yönetir.

---

## 3. Klasör ve Sahne Haritası

> **Not:** Menü/HUD arayüzü 16-bit retro-neon pixel-art sprite kiti (`assets/ui/`), Ana Menü uzay arka planı (`assets/bg/arkaplan.jpg`), oyuncu uzay aracı ise sınıf/seviye bazlı pixel-art gemi sprite'ları (`assets/ships/`) ve gömülü tipografi (`fonts/Orbitron.ttf`, `fonts/Exo2.ttf`) ile kurulur. Düşmanlar, mermiler, kristaller, kuyruklu yıldızlar, kristal göktaşları, yörünge anomalileri, motor alevleri, parçacıklar ve 21 ses akışının tamamı kod ile prosedürel olarak üretilir.

### Kök Dosyalar
- `AGENTS.md` — Çalışma alanı ajan kuralları (doğrulama sonrası otomatik Git commit/push akışı).
- `PROJECT.md` — Projenin mimari, sistem ve geliştirme kuralları rehberi.
- `TODAY.md` — Güncel çalışma oturumunda yapılacak odak görev listesi.
- `IDEAS.md` — İleriki sürümler ve uygulanan özellik geçmişi için fikir/backlog havuzu.
- `.agent/workflows/gunluk.md` — Oyun kodlarına dokunmadan projeyi tarayıp `TODAY.md` ve `IDEAS.md` dosyalarını güncelleyen günlük analiz iş akışı (`/gunluk`).
- `.gitignore` — `.godot/` önbelleği, geçici dosyalar ve Android derleme çıktıları (`*.apk`, `*.idsig`, `*.aab`) için Git dışlama kuralları.
- `arkaplan.jpg`, `gemiler/`, `kuleler/` — Ana menü arka planının ve 5 sınıfın ham kaynak görselleri.
- `yorunge-savunmasi/project.godot` — Godot 4.7 proje yapılandırması, ekran, girdi, render ve Autoload tanımları.
- `yorunge-savunmasi/export_presets.cfg` — Android APK yayın ön ayarı (`com.orbitcore.defense`, `arm64-v8a`, `vibrate` izni, adaptif ikonlar).
- `yorunge-savunmasi/icon.svg` — Özel neon `ORBIT CORE` uygulama ikonu.

### Arayüz Varlıkları, Gemi Sprite'ları, İkonlar ve Fontlar (`res://assets/`, `res://fonts/`)
- `assets/ui/` — 38 adet şeffaf kayıpsız PNG pixel-art UI parçası (9-slice butonlar `btn_*`, modal çerçeveler `panel_popup_*`, üst barlar `panel_topbar*`, yükseltme kartları `card_*`, ikon yuvaları `slot_*`, ilerleme çubukları `bar_frame`/`bar_fill_*` ve piksel ikonlar `icon_*`).
- `assets/ships/` — 25 adet şeffaf kayıpsız PNG 16-bit pixel-art uzay aracı sprite'ı (`5 sınıf × 5 seviye evrimi`: `neon_cyan_lv1..5`, `solar_flare_lv1..5`, `void_plasma_lv1..5`, `emerald_pulse_lv1..5`, `cyber_gold_lv1..5`).
- `assets/cores/` — 15 adet PNG merkez kule sprite'ı (`5 sınıf × 3 seviye`) — eski yörünge kule formatından kalma arşiv varlıklarıdır; mevcut dikey uzay nişancısı formatında sahnede veya önizlemede merkez kule çizilmez, yalnızca uzay aracı (`assets/ships/`) kullanılır.
- `assets/icons/` — Android başlatıcı ve adaptif uygulama ikonları (`launcher_192.png`, `adaptive_fg_432.png`, `adaptive_bg_432.png`).
- `assets/bg/arkaplan.jpg` — Yalnızca Ana Menü'de gösterilen derin uzay/nebula arka plan görseli (oyun içi görünümde gizlenir).
- `fonts/Orbitron.ttf` & `fonts/Exo2.ttf` — Başlık, skor, sayaç, buton ve hasar metinleri için `Orbitron`; açıklamalar ve yardımcı metinler için `Exo 2`.

### Autoload Betikleri (`res://autoload/`)
- `autoload/SaveManager.gd` — JSON tabanlı kalıcı kayıt, kristal cüzdanı, meta yükseltmeler, ses/müzik/titreşim/dil ayarları, Sınıf Ustalığı, Günlük Görevler, Haftalık Meydan Okuma ve Kodeks/kariyer verisi yöneticisi.
- `autoload/AudioManager.gd` — 19 ses efekti + 2 adaptif synth ritim katmanını prosedürel sentezleyen ses havuzu ve mobil titreşim (`vibrate`) yöneticisi.
- `autoload/AdManager.gd` — 9 ödüllü reklam yerleşimi, geçiş reklamı ve "Remove Ads" akışlarını yöneten pixel-art temalı Mock Ad soyutlama katmanı.
- `autoload/GameManager.gd` — Oyun durum makinesi, uzay aracı konumu (`player_position`), koşu istatistikleri, anomali/mutator/ikmal kapsülü durumları ve global olay sinyalleri merkezi.

### Sahneler (`res://scenes/`)
- `scenes/Main.tscn` — Ana oyun sahnesi; `WorldEnvironment`, oyun dünyası (`World`), `SpaceBackground`, `Camera2D`, varlık konteynerleri, `Core` (oyuncu uzay aracı), `WaveManager`, `EffectsManager` ve `UI` katmanını barındırır (`OrbitalAnomalyLayer` çalışma zamanında `World` altına eklenir).
- `scenes/Core.tscn` — Oyuncunun serbest uçan uzay aracını, yukarı yönlü silah sistemini ve gemi merkezli yeteneklerini temsil eden `Node2D` sahnesi (geriye dönük sinyal/sahne uyumluluğu için düğüm adı `Core` olarak korunmuştur).
- `scenes/Enemy.tscn` — Tüm düşman tipleri için kullanılan veri odaklı `Area2D` çarpışma ve çizim sahnesi.
- `scenes/Projectile.tscn` — Uzay aracının ateşlediği sınıf bazlı mermileri temsil eden `Area2D` sahnesi.
- `scenes/Crystal.tscn` — Düşmanlardan/göktaşlarından düşen ve uzay aracına mıknatıslanan kristal ödül sahnesi.
- `scenes/SupplyComet.tscn` — Her 3 dalgada bir ekranın üst-orta bölgesinden geçen altın ödül kuyruklu yıldızı (`Area2D`) sahnesi.
- `scenes/CrystalMeteor.tscn` — `Meteor Shower` anomalisi sırasında çapraz süzülen vurulabilir kristal göktaşı (`Area2D`) sahnesi.
- `scenes/FloatingText.tscn` — Vuruş, kritik hasar ve bildirim metinlerini `Orbitron` fontuyla ekranda yüzdüren `Node2D` + `Label` sahnesi.

### Oyun ve UI Betikleri (`res://scripts/`)
- `scripts/Main.gd` — Bağıl dokunmatik/fare sürükleme uçuş girdisini, Android geri tuşu ve arka plan otomatik duraklatma/kayıt akışını, varlık doğurma/temizleme işlemlerini ve tüm UI ekranlarını (Ana Menü, Ayarlar, Kalıcı Yükseltmeler alt paneli, `GÖREVLER | KODEKS` sekmeli penceresi + Haftalık Meydan Okuma, Uzay Aracı Kostümleri + Sınıf Ustalığı, HUD, Anomali çubuğu, Boss sonrası Taktik İkmal Kapsülü, Yükseltme Kartları, Başlangıç Kartı butonu, Pause, Revive, Koşu Dizilimi özetli Game Over, Vinyet shader) ve canlı dil yenilemesini (`_apply_localization`) yönetir.
- `scripts/Core.gd` — Serbest hareketli tekil uzay aracını (`assets/ships/` pixel-art sprite, hız bazlı yatış/banking eğimi ve prosedürel motor itici alevi), yukarı yönlü otomatik sınıf silahlarını, Overdrive dikey plazma ışınını, sınıf pasiflerini, gemi etrafında uçan Orbital Drone uydularını ve Frost Nova buz dalgasını çalıştırır (gemi etrafında hiçbir çember/halka çizmez).
- `scripts/OrbitJoystick.gd` — Eski yörünge nişan formatından kalan sanal analog çubuk bileşenidir; serbest sürüklemeli uzay nişancısı formatında HUD üzerinde gizli (`visible = false`) tutulur.
- `scripts/Localization.gd` — Çevrimdışı EN/TR yerelleştirme kataloğudur (`Localization.t` / `Localization.tf`); özel isimleri (`ORBIT CORE`, sınıf/silah/pasif yetenek adları ve `ORBITAL DREADNOUGHT`) koruyarak tüm arayüzü canlı dil değişimiyle çevirir.
- `scripts/UIStyle.gd` — Pixel-art 9-slice panel/buton/bar bileşenlerini (`GlassPanel`, `GlowButton`, `NeonBar`, `LevelPips`, `AccentDivider`), `Orbitron`/`Exo 2` font yükleyicisini ve buzlu-cam modal bulanıklık shader'ını sağlar.
- `scripts/UIIcons.gd` — `assets/ui/icon_*.png` piksel ikonları ile tamamlayıcı satır içi SVG ikonlarını önbellekleyip sunan hibrit ikon kataloğudur.
- `scripts/Enemy.gd` — 5 ana düşman tipinin (+ bölünen alt parçanın) üstten aşağı uçuş/manevra mantığını, Boss yatay devriye ve zırh/minyon davranışlarını, çokgen çizimini, uzay aracıyla çarpışma ve alt savunma hattı ihlali hasarını uygular.
- `scripts/Projectile.gd` — Sınıf mermilerinin (`Pulse Blaster`, `Solar Scatter`, geri dönen ve sekme destekli `Void Glaive`, alan patlamalı `Bio-Mortar`) hareketini, delme (`pierce`), sekme (`ricochet`) ve Sınıf Ustalığı altın mermi izini (`_mastered_trail`) yönetir.
- `scripts/Crystal.gd` — Kristallerin saçılma fiziğini, aşağı doğru uzay sürüklenmesini, mıknatıs menziline (veya alt ekran sınırına) girince uzay aracına hızlanarak uçmasını ve toplanma sinyalini yönetir.
- `scripts/SupplyComet.gd` — Altın kuyruklu yıldızın üst-orta arenadaki geçiş yörüngesini, yıldız tozu izini ve yıkıldığında Bonus Cache tetiklemesini yönetir.
- `scripts/CrystalMeteor.gd` — `Meteor Shower` anomalisinde doğan 7 kenarlı dışbükey kristal göktaşlarının çapraz uçuşunu, hasar almasını ve parçalanma ödülünü yönetir.
- `scripts/OrbitalAnomalyLayer.gd` — Aktif yörünge anomalilerinin (`Meteor Shower`, `Solar Storm`, `EMP Field`) tam ekran atmosferik efektlerini ve uzay aracından düşmanlara sıçrayan EMP yıldırım arklarını çizer.
- `scripts/FloatingText.gd` — `Orbitron` fontlu hasar ve durum metinlerinin büyüme (`Tween`), yükselme ve solma animasyonunu çalıştırır.
- `scripts/WaveManager.gd` — Ekranın üst sınırından düşman doğurma kuyruğunu, zorluk ölçeklemesini, normal (`5. dalga`) ve `Boss Rush` (`2. dalga`) Boss uyarılarını, 3. dalga `Supply Comet` geçişlerini ve 4+ dalga `Orbital Anomaly` tetiklemelerini yönetir.
- `scripts/UpgradeDatabase.gd` — 10 koşu içi roguelite yükseltme kartı + 3 Sinerji Evrim kartının veri tablosunu, nadirlik renklerini ve ağırlıklı rastgele kart çekme (`roll_cards`, `roll_starter_card`) algoritmalarını içerir.
- `scripts/DailyMissionDatabase.gd` — Yerel takvim tarihine (`YYYY-MM-DD`) göre deterministik 3 günlük görev üreten ve ardışık gün serisi bonusunu hesaplayan veri modülüdür.
- `scripts/WeeklyMutatorDatabase.gd` — Yerel takvim haftasına (Pazartesi hizalı) göre otomatik dönen 4 Haftalık Meydan Okuma kural değiştiricisini (`Turbo Orbit`, `Boss Rush`, `Glass Cannon`, `Hyper Crit`) tanımlar.
- `scripts/CoreSkinDatabase.gd` — 5 açılabilir uzay aracı sınıfını (`Neon Cyan` … `Cyber Gold`), özel silah/pasif tanımlarını, 3 kademeli Sınıf Ustalık hedeflerini ve halka içermeyen tekil gemi önizleme bileşenini (`SkinPreview`) tanımlar.
- `scripts/CodexDatabase.gd` — Keşfedilen 6 düşman/kuyruklu yıldız ve 3 Sinerji Evrimi kaydını, tek seferlik keşif kristal ödüllerini (`+25` / `+50`) ve prosedürel `EnemyGlyphPreview` önizleme bileşenini barındırır.
- `scripts/UpgradeIcon.gd` — Her yükseltme kartı, alt HUD rozeti ve oyun sonu dizilim özeti için yeteneğe özel prosedürel vektörel neon ikon çizen `Control` sınıfıdır.
- `scripts/EffectsManager.gd` — Prosedürel elmas dokulu `CPUParticles2D` patlamalarını, şok halkalarını, kamera sarsıntısını ve gerçek zamanlı (`Time.get_ticks_usec`) güvenli mikro hitstop'u yönetir.
- `scripts/ShockwaveRing.gd` — Patlama, Frost Nova, dalga geçişi, Aegis kırılması ve Revive anlarında genişleyip sönen neon şok halkalarını çizer.
- `scripts/SpaceBackground.gd` — `#020308` derin uzay zemininde Ana Menü'de `arkaplan.jpg` nebula görselini, oyun içinde ise dikey uçuş hissi veren aşağı akışlı düşük kontrastlı piksel yıldız paralaksını çizer.

---

## 4. Mevcut Sistemler

### A. Düşman Tipleri ve Dikey Dalga Davranışı (`Enemy.gd`, `WaveManager.gd`)
Tüm düşmanlar ekranın üst sınırından doğar; uzay aracına çarptıklarında temas hasarı verir, Boss dışındaki düşmanlar ekranın alt savunma hattını geçerse `%50` sızma hasarı (`contact_damage * 0.5`) uygular:
1. **`SWARM` (Pembe/Kırmızı Ok Üçgen — `#FF2E88`):** Hızlı, düşük canlı; oyuncunun yatay konumuna doğru hafifçe yönelerek dalar; 2. dalgadan itibaren zaman zaman ikili kol uçuşu hâlinde doğar.
2. **`TANK` (Turuncu Altıgen — `#FF8A1E`):** Yavaş, yüksek canlı, geri tepmeye dirençli; hafif yatay takiple iner ve öldüğünde yüksek kristal değeri (`5`) bırakır.
3. **`SPLITTER` (Mor Elmas — `#B84DFF`):** Orta hız ve canda; öldürüldüğünde iki yana fırlayan 2 adet hızlı **`MINI_SPLITTER`** (`#E187FF`) parçasına bölünür.
4. **`ORBITER` (Sarı Beşgen — `#FFE14D`):** Kosinüs salınımıyla geniş yatay zikzaklar çizerek aşağı iner.
5. **`BOSS` (`ORBITAL DREADNOUGHT` — Kırmızı/Altın Sekizgen `#FF2E63` / `#FFD166`):** Her 5. dalgada (`Boss Rush` modunda her 2. dalgada) `"BOSS INCOMING"` uyarısıyla üstten girer. Ekranın üst bölgesinde sağa-sola devriye gezerek dikey salınım yapar; çevresinde dönen 4 zırh plakası canı %75/%50/%25 altına indikçe patlayarak kırılır ve düzenli aralıklarla çift `SWARM` minyonu doğurur.

### B. Koşu İçi Roguelite Kartları (`UpgradeDatabase.gd` — 10 Kart)
| ID | Başlık | Nadirlik | Maks. Seviye | Etkisi |
| :--- | :--- | :--- | :---: | :--- |
| `multi_shot` | `MULTI-SHOT` | Epic (`#FFD166`) | 4 | Atış başına +1 ekstra paralel/açılı mermi |
| `rapid_fire` | `RAPID FIRE` | Common (`#00F0FF`) | 8 | Uzay aracı atış hızını %20 artırır (`×1.20`) |
| `heavy_core` | `HEAVY CORE` | Common (`#00F0FF`) | 8 | Mermi hasarını %25 artırır (`×1.25`) |
| `ricochet` | `RICOCHET` | Rare (`#B95CFF`) | 4 | Mermiler vuruş sonrası +1 yakın düşmana seker |
| `piercing_laser` | `PIERCING LASER` | Rare (`#B95CFF`) | 4 | Mermiler +1 düşmanı delip geçer |
| `orbital_drone` | `ORBITAL DRONE` | Epic (`#FFD166`) | 4 | Uzay aracı etrafında dönüp temas hasarı veren +1 uydu ekler |
| `frost_nova` | `FROST NOVA` | Rare (`#B95CFF`) | 4 | Uzay aracından periyodik buz halkası yayarak düşmanları yavaşlatır ve hasar verir |
| `critical_overdrive` | `CRIT OVERDRIVE` | Rare (`#B95CFF`) | 5 | +%15 kritik şansı (maks. %85) ve 2.0x+ kritik hasar çarpanı (+0.25x/sv) |
| `magnet_field` | `MAGNET FIELD` | Common (`#00F0FF`) | 5 | Mıknatıs menzilini +115 px ve kristal kazancını +%25 artırır |
| `nano_repair` | `NANO REPAIR` | Common (`#00F0FF`) | 6 | Maks. gemi canını +25 artırır ve mevcut canı %35 onarır |

### B2. Sinerji Evrim Kartları (Weapon Evolutions — `EVOLUTION` Nadirliği)
Uyumlu iki kart 2. seviyeye ulaştığında prizmatik çerçeveli tek seferlik evrim kartı havuza açılır (ve gemi görsel kademesi anında `Lv.5`'e yükselir):
- **`evo_prism_lance` (`PRISM LANCE`):** `Multi-Shot Lv.2` + `Piercing Laser Lv.2` -> +1 mermi, +2 delme, +%35 hasar ve prizmatik gökkuşağı mermiler.
- **`evo_cryo_satellites` (`CRYO SATELLITES`):** `Orbital Drone Lv.2` + `Frost Nova Lv.2` -> Temasta düşmanları %45 yavaşlatan ve buz şok halkası yayan +2 hızlı Cryo uydusu.
- **`evo_storm_chain` (`STORM CHAIN`):** `Ricochet Lv.2` + `Crit Overdrive Lv.2` -> +2 sekme, +%20 kritik şansı (maks. %95) ve her sekmede garantili kritik hasar.

### B3. Overdrive Işını, Supply Comet, Seri Çarpanı, Yörünge Anomalileri & Taktik İkmal Kapsülü
- **Overdrive (`GameManager.gd`, `Core.gd`, `Main.gd`):** Düşman/göktaşı yok ettikçe Overdrive enerjisi dolar; %100 olduğunda `OVERDRIVE` butonu (ve Boss dalgalarında 1 kez `INSTANT OVERDRIVE (AD)`) ile geminin burnundan dikey yukarı uzanan 4 saniyelik kalın neon plazma lazer ışını ateşlenir.
- **Supply Comet (`SupplyComet.gd`, `WaveManager.gd`, `Main.gd`):** Her 3. dalgada ekranın üst-orta bölgesinden geçen altın kuyruklu yıldız; vurulduğunda 8 büyük altın kristal saçar ve oyun sonunda `OPEN BONUS CACHE (AD)` ödülünü açar.
- **Hasarsız Seri Çarpanı (`GameManager.gd`, `Enemy.gd`, `Main.gd`):** Uzay aracı hasar almadan peş peşe düşman yok edildikçe skor çarpanı yükselir (`10` -> `x1.5`, `25` -> `x2.0`, `50` -> `x3.0`) ve üst HUD'daki skor altında renkli rozet olarak görünür; hasar alındığında sıfırlanır.
- **Koşu İçi Yörünge Anomalileri (`OrbitalAnomalyLayer.gd`, `CrystalMeteor.gd`, `WaveManager.gd`):** Dalga 4'te garantili, sonraki dalgalarda %65 olasılıkla (art arda aynı tip gelmeden) ~8.8–9.2 sn boyunca aktifleşen 3 uzay olayı:
  1. **`METEOR_SHOWER`:** Çapraz süzülen vurulabilir `CrystalMeteor` göktaşları (yıkıldığında kristal + Overdrive şarjı bırakır).
  2. **`SOLAR_STORM`:** Uzay aracına `+%22` atış hızı ve `+%40` mermi hızı kazandırır.
  3. **`EMP_FIELD`:** Uzay aracından düşmanlara sıçrayan elektrik arklarıyla düşmanları yavaşlatır ve şok hasarı verir.
- **Boss Sonrası Taktik İkmal Kapsülü & Başlangıç Kartı (`GameManager.gd`, `Main.gd`):**
  - Her Boss dalgası temizlendiğinde kart seçiminden önce **Taktik İkmal Kapsülü (`Supply Pod`)** açılır; oyuncu koşu kristali harcayarak veya `FREE BOOST (AD)` ile **+1 Kalkan Yükü** (maks. 3 yük birikir), **Tam Onarım** (can `%90+` ise `+15` Maks. Can) ya da **Sonraki Dalga 2x Kristal** takviyelerinden birini seçebilir.
  - Normal koşularda Dalga 1'in ilk 10 saniyesinde ekran altındaki `STARTER DROP (AD)` ile rastgele 1 Yaygın/Nadir başlangıç kartı alınabilir.

### C. Kalıcı Meta Yükseltmeler, Görevler, Haftalık Mod, Kodeks & Uzay Aracı Sınıfları (`SaveManager.gd`)
- Kayıt dosyası: `user://save_data.json` (tüm alanlar geriye dönük uyumlu varsayılanlarla okunur).
- **Kalıcı Yükseltmeler** (her biri maksimum **10 seviye**, katlanan kristal maliyeti):
  - **`damage` (`DAMAGE`):** Seviye başına `+%12` başlangıç hasarı (taban maliyet: 25 kristal).
  - **`fire_rate` (`FIRE RATE`):** Seviye başına `+%8` başlangıç atış hızı (taban maliyet: 30 kristal).
  - **`max_hp` (`MAX HP`):** Seviye başına `+20` başlangıç maksimum canı (taban maliyet: 25 kristal).
  - **`crystal_gain` (`CRYSTALS`):** Seviye başına `+%15` kristal değeri çarpanı (taban maliyet: 35 kristal).
- **Günlük Görevler & Seri Ödülleri (`DailyMissionDatabase.gd`):** Her gün otomatik yenilenen 3 kısa görev; tamamlanan görevler `CLAIM` veya `"2X CLAIM (AD)"` ile toplanır, 3'ü de alındığında ardışık gün serisi (`daily_streak`) artar ve **Daily Streak Bonus** sandığı açılır.
- **Haftalık Meydan Okuma (`WeeklyMutatorDatabase.gd`):** Pazartesi günleri yerel takvime göre dönen 4 kural değiştirici mod (`Turbo Orbit`, `Boss Rush`, `Glass Cannon`, `Hyper Crit`). Haftalık 3 ücretsiz giriş hakkı (`+1 ATTEMPT (AD)` ile artırılabilir), normal `best_wave` rekorundan ayrı tutulan `weekly_best_wave` takibi ve hedef dalga ödülü (`220–260` kristal) içerir.
- **Düşman & Sinerji Kodeksi + Kariyer Özeti (`CodexDatabase.gd`, `Main.gd`):** `GÖREVLER | KODEKS` penceresinde keşfedilen 6 tehdit/kuyruklu yıldız ve 3 Sinerji Evrimi için tek seferlik `+25`/`+50` kristal ödülü verir; 4 kariyer istatistiğini (`career_kills`, `career_boss_kills`, `career_best_streak`, `career_crystals_earned`) ve Oyun Sonu ekranında koşu boyunca alınan yükseltmelerin `KOŞU DİZİLİMİ` özetini sunar.
- **5 Uzay Aracı Sınıfı & Sınıf Ustalığı (`CoreSkinDatabase.gd`, `Core.gd`, `Projectile.gd`):**
  1. `Neon Cyan` (ücretsiz): **Pulse Blaster** (seri paralel lazer) + **Aegis Shield** (her dalga başında 1 darbeyi engelleyen kalkan yükü).
  2. `Solar Flare` (250): **Solar Scatter** (5+ şarapnel pompalı plazma) + **Thermal Aura** (uzay aracının yakınındaki düşmanları yakan alan).
  3. `Void Plasma` (500): **Void Glaive** (uzay aracına geri dönerek çift biçme yapan ve `Ricochet` destekleyen bumerang disk) + **Gravity Well** (yakındaki düşmanları %25 yavaşlatan çekim alanı).
  4. `Emerald Pulse` (850): **Bio-Mortar** (132 px alan patlamalı plazma topu) + **Nano-Regen** (sürekli gemi canı yenilemesi).
  5. `Cyber Gold` (1400): **Sovereign Rail** (anında delici altın yıldırım mızrağı + sekmede zincir şimşek) + **Gold Overcharge** (+%35 mıknatıs menzili + kristal başına ekstra Overdrive şarjı).
  - Her sınıf `assets/ships/` altında 5 görsel gemi evrimine (`Lv.1..5`; Ana Menü'de toplam meta seviyeye, koşu içinde toplanan kart/evrim sayısına göre büyür) ve 3 kademeli **Sınıf Ustalık Kilometre Taşına** (`100` / `350` / `800` yok etme -> `+75` / `+150` / `+300` kristal ve 3. kademede tüm silah tarzlarında altın mermi/ışın izi `_mastered_trail`) sahiptir.

### D. Reklam Soyutlaması (`AdManager.gd`)
- `show_rewarded(placement: String, on_reward: Callable)` ve `show_interstitial(on_closed: Callable)` fonksiyonları tüm UI akışlarından izole edilmiştir.
- `SaveManager.ads_removed == false` iken oyunu güvenle duraklatıp 1.0 saniyelik ilerleme çubuklu test ekranı gösterir; `ads_removed == true` iken geçiş reklamlarını atlar, ödüllü reklam callback'ini anında tetikler.

---

## 5. Görsel & Kod Kuralları

1. **Zorunlu Statik Tip Güvenliği (Statically Typed GDScript 2.0):**
   - Tüm değişkenlerde (`var x: float = 0.0`), dizilerde (`Array[Dictionary]`), fonksiyon parametrelerinde ve dönüş tiplerinde (`-> void`, `-> bool`, vb.) açık tip tanımları zorunludur.
   - `Variant` dönüşlü sözlük/JSON okumalarında tip dönüşümü (`int(...)`, `float(...)`, `as Dictionary`) açıkça yapılmalıdır.
   - Godot 3 kalıntıları (`yield`, `instance()`, `rand_range`, eski `connect` sözdizimi) kesinlikle kullanılmaz.
2. **Hibrit Görsel Mimari ve Temiz Uzay Aracı Silueti:**
   - Arayüz ekranları `assets/ui/` içindeki 9-slice pixel-art parçalar (`TEXTURE_FILTER_NEAREST`), `UIIcons` kataloğu ve `Orbitron`/`Exo 2` fontlarıyla; oyuncu uzay aracı ise `assets/ships/` içindeki pixel-art sprite'larla kurulur.
   - Düşmanlar, mermiler, kristaller, kuyruklu yıldızlar, göktaşları, yörünge anomalileri ve efektler `_draw()` / hafif shader ile; 21 ses akışının tamamı (19 SFX + 2 synth ritim) `AudioManager` içinde PCM senteziyle üretilir; harici `.wav`/`.ogg` dosyası eklenmez.
   - **Temiz Uzay Aracı Kuralı:** `Core.gd` ve `CoreSkinDatabase.SkinPreview` içinde **uzay aracının etrafına kalkan, pasif alan, Overdrive veya uydu yörüngesi için hiçbir daire/çember/yay (`draw_arc` / halka) çizilmez**; gemi görseli yalnızca pixel-art gövde, alt itici alevi, silah/Overdrive ışınları ve bağımsız dönen elmas uydulardan oluşur.
   - `_draw()` içinde çizilen tüm çokgenler (`draw_colored_polygon`) her boyutta kendi kendini kesmeyen (non-self-intersecting / dışbükey) geometride olmalıdır (Godot 4 üçgenleme hatalarını önlemek için).
3. **Çift Dilli Kısa Mobil UI (EN / TR) ve Renk Dili:**
   - Oyun içi tüm arayüz metinleri `Localization.gd` üzerinden İngilizce (`en`) ve Türkçe (`tr`) olarak desteklenir; seçili dil Ayarlar popup'ından değiştirilip `SaveManager.language` alanına kaydedilir. Uzun Türkçe bildirim metinleri taşmaması için esnek genişlikli kapsayıcılarla kurulmalıdır.
   - Özel isimler (`ORBIT CORE`, sınıf adları, silah/pasif yetenek adları ve `ORBITAL DREADNOUGHT`) tüm dillerde aynı bırakılır.
   - Ana renk paleti: Derin Uzay `#020308` (önyükleme `#070913`), Camgöbeği `#00F0FF`, Magenta `#FF2E88`, Altın `#FFD166`, Mor `#B95CFF`, Zümrüt `#4DFF9E`.
4. **Mobil Performans, Serbest Uçuş Koordinatları ve Yaşam Döngüsü:**
   - `Camera2D` her zaman dünya orijininde `(0, 0)` durur ve ekran sarsıntısı yalnızca `Camera2D.offset` üzerinden uygulanır. **Ancak oyuncu uzay aracı (`Core`) sabit `(0, 0)` noktasında değildir**; `_get_play_bounds()` içinde serbestçe hareket eder ve güncel konumu her karede `GameManager.player_position` üzerinden paylaşılır.
   - Tüm UI panelleri `expand` en-boy oranında taşma yapmaması için sabit piksel koordinatları yerine `Container`, güvenli ekran payları (`_apply_safe_area_margins`) ve `anchors_preset` ile kurulur.
   - Çok sık çalan seslerde (`shoot`, `hit`, `crystal`, `beam_tick`) `AudioManager` üzerindeki `min_interval_ms` ve dokunsal titreşimde `40 ms` hız sınırı korunmalıdır.

---

## 6. Geliştirme Kuralları (Ajan İçin)

### Bozulmaması Gereken Kritik Noktalar
1. **Autoload Sırası ve Sinyal Sözleşmeleri:** `project.godot` içindeki `SaveManager -> AudioManager -> AdManager -> GameManager` yüklenme sırasını değiştirme. Mevcut sinyal adlarını ve parametre imzalarını kırma.
2. **Kayıt Dosyası Geriye Dönük Uyumluluğu:** `SaveManager.gd` içine yeni veri eklerken `data.get("yeni_anahtar", varsayilan)` yapısını kullan; mevcut `save_data.json` anahtarlarını silme veya yeniden adlandırma.
3. **Oyuncu Konumu ve Haftalık Mod Ayrımı:**
   - Düşman yönelimi, mıknatıs çekimi, bumerang dönüşü veya alan efektlerinde merkez `(0, 0)` varsayma; her zaman `GameManager.player_position` kullan.
   - Boss dalgası kontrollerinde sabit `wave % 5 == 0` yerine her zaman `GameManager.is_boss_wave(wave)` / `get_mutator_boss_interval()` kullan ve haftalık meydan okuma koşularının (`is_weekly_run`) normal `best_wave` rekorunu ezmemesini koru.
4. **Pause, Time Scale ve Tween Güvenliği:**
   - Oyun dünyası (`World`) `PROCESS_MODE_PAUSABLE`, UI ve `AdManager` ise `PROCESS_MODE_ALWAYS` modundadır. Duraklatılmış menülerde çalışan her `Tween` üzerinde `set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)` kullanılmalı; modal ve kart tween'leri düğüme veya yönetilen referansa bağlanmalıdır.
   - `Engine.time_scale` değişiklikleri yalnızca `EffectsManager.trigger_hitstop()` üzerinden yapılmalı, asla `await get_tree().create_timer(...)` ile oyun içi zamana bağlı bırakılmamalıdır.
5. **GDScript Lambda Yakalama Kuralı:** GDScript 2.0'da lambda fonksiyonları yerel ilkel değişkenleri (`bool`, `int`, `float`) değer olarak (by-value) kopyalar; callback içinde dış durum güncellenecekse sınıf üyesi değişken veya `Dictionary`/`Array` referansı kullan.
6. **Doğrulama ve Git Disiplini (`AGENTS.md`):**
   - Kod değişikliklerinden sonra Godot 4.7 konsol yürütücüsü (`--headless`) ile sahne yükleme ve tip/derleme kontrolü yaparak sıfır hata doğrulaması al.
   - `.godot/` önbelleği ve `.apk`/`.idsig`/`.aab` derleme çıktıları kesinlikle commit edilmez; doğrulanan her görev sonunda değişiklikler otomatik olarak commit edilip `origin main` dalına pushlanır.

### `TODAY.md`, `IDEAS.md` ve `/gunluk` Kullanım Protokolü
- **`TODAY.md` (Günlük Aktif Görev Listesi):**
  - Bir geliştirme oturumuna başlarken ilk olarak `TODAY.md` dosyasını oku.
  - Yalnızca `TODAY.md` içinde o gün için belirlenmiş maddelere odaklan; istenmeyen ekstra sistemler ekleyerek kapsam kayması (*scope creep*) yaratma.
  - Tamamlanan ve test edilen maddeleri `TODAY.md` içinde `[x]` olarak işaretle.
- **`IDEAS.md` (Fikir ve Backlog Havuzu):**
  - Geliştirme sırasında ortaya çıkan yeni düşman tipleri, yeni roguelite kartları, görsel cilalar veya dengeleme önerilerini doğrudan koda yazmak yerine `IDEAS.md` dosyasına düzenli maddeler hâlinde kaydet.
  - `IDEAS.md` içindeki bir fikir, kullanıcı tarafından onaylanıp `TODAY.md` listesine taşınmadıkça kod tabanına uygulanmaz.
- **`.agent/workflows/gunluk.md` (Günlük Tarama İş Akışı):**
  - Projeyi hata, yarım kalan iş, cila ve yayın hazırlığı açısından tarayıp yalnızca `TODAY.md` ve `IDEAS.md` dosyalarını günceller; bu akış sırasında oyun kodlarına (`.gd`, `.tscn`) dokunulmaz.
