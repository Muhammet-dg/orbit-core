# ORBIT CORE — Proje Rehberi (`PROJECT.md`)

Bu belge, **ORBIT CORE (Yörünge Savunması)** projesinin mimarisini, mevcut dosya/sistem haritasını, kodlama standartlarını ve geliştirme iş akışını tanımlar. Projede çalışan her geliştirici veya yapay zeka ajanı değişiklik yapmadan önce bu rehberi esas almalıdır.

---

## 1. Oyun Özeti ve Hedef

- **Oyun Adı:** ORBIT CORE *(Yörünge Savunması)*
- **Tür:** Hybrid-Casual / Roguelite 2D Yörünge Savunma *(Orbital Arcade Defense)*
- **Hedef Platform:** Android (öncelikli) ve genel mobil cihazlar — **Dikey `1080x1920` (9:16 Portrait)**
- **Temel Oynanış Döngüsü:**
  1. **Nişan Al & Savun:** Oyuncu tek parmakla ekrana dokunup sürükleyerek merkezdeki çekirdeğin (`Core`) yörüngesinde dönen tareti yönlendirir; ateş etme tamamen otomatiktir.
  2. **Temizle & Topla:** Ekran dışından 360° gelen düşman dalgaları yok edilir, düşen kristaller mıknatıs alanıyla çekirdeğe çekilir.
  3. **Roguelite Güçlen:** Her dalga (~15–22.5 sn) temizlendiğinde oyun duraklar ve oyuncuya nadirlik seviyeli **3 rastgele yükseltme kartı** sunulur; her 5. dalgada zırhlı ve minyon doğuran **Boss** savaşı gerçekleşir.
  4. **Kalıcı İlerleme (Meta-Progression):** Koşu bittiğinde kazanılan kristaller kalıcı cüzdana aktarılır ve Ana Menü'deki **PERMANENT UPGRADES** dükkanında başlangıç gücü yükseltilerek bir sonraki koşuda daha ileri dalgalar hedeflenir.
- **Gelir Modeli (Hybrid-Casual Monetization):**
  - **Ödüllü Reklamlar (`Rewarded Ads`):**
    1. **Kart Yenileme (`REROLL (AD)`):** Dalga sonu kart seçim ekranında 3 kartı yenileme (dalga başına 1 kez).
    2. **İkinci Şans (`REVIVE (AD)`):** Çekirdek ilk kez patladığında 5 saniyelik geri sayım içinde %50 can ve tüm düşmanları iten şok dalgasıyla oyuna dönme (koşu başına 1 kez).
    3. **Kazanç Katlama (`2X CRYSTALS (AD)`):** Oyun sonu ekranında koşu boyunca toplanan kristalleri ikiye katlama (koşu başına 1 kez).
    4. **Boss Anında Overdrive (`INSTANT OVERDRIVE (AD)`):** Boss dalgalarında (dalga başına 1 kez) Overdrive plazma ışınını anında aktifleştirme.
    5. **Bonus Sandık (`OPEN BONUS CACHE (AD)`):** Koşuda `Supply Comet` yok edildiğinde oyun sonunda açılan ekstra kristal sandığı.
  - **Geçiş Reklamları (`Interstitial Ads`):** Her 2 tamamlanan koşuda bir (`runs_since_interstitial >= 2`) oyun sonu ekranından çıkarken tetiklenir.
  - **Reklamları Kaldır (`REMOVE ADS` / `ads_removed`):** Zorunlu geçiş reklamlarını tamamen devre dışı bırakır ve ödüllü reklam noktalarında bekleme süresini kaldırarak ödülü anında verir.

---

## 2. Teknik Altyapı

- **Oyun Motoru:** Godot Engine **4.7+** (`config_version = 5`, `PackedStringArray("4.7", "Forward Plus")`)
- **Dizin Yapısı:**
  - Çalışma alanı kökü: `c:\Users\Muhammet\Desktop\mobil\` (`AGENTS.md`, `PROJECT.md`, `TODAY.md`, `IDEAS.md`)
  - Godot proje kökü (`res://`): `c:\Users\Muhammet\Desktop\mobil\yorunge-savunmasi\`
- **Renderer ve Görsel Ayarlar:**
  - Renderer: Masaüstünde `Forward Plus` (Windows sürücüsü: `d3d12`), Android/mobil derlemelerde `renderer/rendering_method.mobile = "mobile"` (Vulkan Mobile); `viewport/hdr_2d = true`, `anti_aliasing/quality/msaa_2d = 2` (4x MSAA).
  - Varsayılan temizleme rengi: `#070913` (`Color(0.027451, 0.0352941, 0.0745098, 1)`).
  - Neon parlama: `Main.tscn` içindeki `WorldEnvironment` (`background_mode = BG_CANVAS`, `glow_enabled = true`, `glow_hdr_threshold = 0.85`) + tüm oyun içi varlıklarda katmanlı prosedürel çizim (Mobile/Compatibility renderer'a geçilse bile parlama hissi korunur).
- **Çözünürlük, Stretch ve Girdi Ayarları (`project.godot`):**
  - Mantıksal çözünürlük: `1080x1920` (`window/handheld/orientation = 1` dikey).
  - Masaüstü test penceresi: `window_width_override = 540`, `window_height_override = 960` (mobil cihazlarda otomatik yok sayılır).
  - Ölçekleme: `stretch/mode = "canvas_items"`, `stretch/aspect = "expand"`.
  - Dokunmatik emülasyonu: `input_devices/pointing/emulate_touch_from_mouse = true`.
- **Autoload Singleton'ları (Yüklenme Sırasıyla):**
  1. **`SaveManager`** (`res://autoload/SaveManager.gd`): `user://save_data.json` dosyasını okur/yazar; kalıcı kristalleri, rekor dalga/skoru, 4 kalıcı meta yükseltme seviyesini, ses ve `ads_removed` ayarlarını yönetir.
  2. **`AudioManager`** (`res://autoload/AudioManager.gd`): Çalışma zamanında 18 farklı 16-bit PCM `AudioStreamWAV` ses efektini prosedürel olarak sentezler ve 18 kanallı `AudioStreamPlayer` havuzuyla çalar.
  3. **`AdManager`** (`res://autoload/AdManager.gd`): AdMob SDK entegrasyonuna hazır reklam soyutlama katmanıdır; `UIStyle`/`UIIcons` tabanlı buzlu-cam pixel-art çerçeveyle 1 saniyelik tam ekran Mock Ad (`CanvasLayer`, layer `100`) simülasyonu çalıştırıp callback döndürür.
  4. **`GameManager`** (`res://autoload/GameManager.gd`): Oyun durumlarını (`MENU`, `PLAYING`, `UPGRADE_SELECT`, `REVIVE_PROMPT`, `PAUSED`, `GAME_OVER`), aktif koşu istatistiklerini, yetenek çarpanlarını, duraklatma (`get_tree().paused`) mantığını ve global sinyalleri yönetir.

---

## 3. Klasör ve Sahne Haritası

> **Not:** Menü/HUD arayüzü 16-bit retro-neon pixel-art sprite kiti (`assets/ui/`), Ana Menü uzay arka planı (`assets/bg/arkaplan.jpg`) ve gömülü tipografi (`fonts/Orbitron.ttf`, `fonts/Exo2.ttf`) ile kurulur. Tüm oyun içi varlıklar (Core, düşmanlar, mermiler, kristaller, yıldızlar, parçacıklar) ve 18 ses efektinin tamamı hâlen kod ile prosedürel olarak üretilir.

### Kök Dosyalar
- `AGENTS.md` — Çalışma alanı ajan kuralları (doğrulama sonrası otomatik Git commit/push akışı).
- `PROJECT.md` — Projenin mimari, sistem ve geliştirme kuralları rehberi.
- `TODAY.md` — Güncel çalışma oturumunda yapılacak odak görev listesi.
- `IDEAS.md` — İleriki sürümler için bekletilen özellik ve tasarım fikirleri havuzu.
- `gemiler/` — 5 sınıfın ham uzay aracı sprite sheet kaynak görselleri (`NEON CYAN.png` … `CYBER GOLD.png`).
- `kuleler/` — 5 sınıfın ham merkez kule sprite sheet kaynak görselleri (`CORE NEON CYAN.png` … `CORE CYBER GOLD.png`).
- `yorunge-savunmasi/project.godot` — Godot 4.7 proje yapılandırması, ekran, girdi, render (`Forward Plus` + mobil `mobile` renderer) ve Autoload tanımları.
- `yorunge-savunmasi/icon.svg` — Özel neon `ORBIT CORE` uygulama ikonu.

### Arayüz Varlıkları, Gemi Sprite'ları ve Fontlar (`res://assets/`, `res://fonts/`)
- `assets/ui/` — 38 adet şeffaf kayıpsız PNG pixel-art UI parçası (9-slice butonlar `btn_*`, modal çerçeveler `panel_popup_*`, üst barlar `panel_topbar*`, yükseltme kartları `card_*`, ikon yuvaları `slot_*`, ilerleme çubukları `bar_frame`/`bar_fill_*` ve piksel ikonlar `icon_*`).
- `assets/ships/` — 25 adet şeffaf kayıpsız PNG 16-bit pixel-art uzay aracı sprite'ı (`5 farklı model × 5 seviye evrimi`: `neon_cyan_lv1..5`, `solar_flare_lv1..5`, `void_plasma_lv1..5`, `emerald_pulse_lv1..5`, `cyber_gold_lv1..5`).
- `assets/cores/` — 15 adet şeffaf kayıpsız PNG 16-bit pixel-art merkez kule sprite'ı (`5 sınıf × 3 evrim aşaması`: `neon_cyan_core_lv1..3` … `cyber_gold_core_lv1..3`).
- `assets/bg/arkaplan.jpg` — Yalnızca Ana Menü'de gösterilen piksel-art uzay/nebula arka plan görseli (oyun içi görünümde gizlenir).
- `fonts/Orbitron.ttf` & `fonts/Exo2.ttf` — Başlık, skor, sayaç, buton ve hasar metinleri için `Orbitron`; açıklamalar ve yardımcı metinler için `Exo 2`.

### Autoload Betikleri (`res://autoload/`)
- `autoload/SaveManager.gd` — JSON tabanlı kalıcı kayıt, kristal cüzdanı ve meta yükseltme maliyet/seviye hesaplayıcısı.
- `autoload/AudioManager.gd` — Prosedürel retro-neon 18 efektli `AudioStreamWAV` ses sentezleyici ve 18 kanallı ses havuzu yöneticisi.
- `autoload/AdManager.gd` — Ödüllü reklam, geçiş reklamı ve "Remove Ads" akışlarını yöneten pixel-art temalı Mock Ad soyutlama katmanı.
- `autoload/GameManager.gd` — Oyun durum makinesi, koşu içi istatistik/yükseltme hesaplamaları, baz koşu kristali takibi (`base_run_crystals`) ve global olay sinyalleri merkezi.

### Sahneler (`res://scenes/`)
- `scenes/Main.tscn` — Ana oyun sahnesi; `WorldEnvironment`, oyun dünyası (`World`), kamera, konteynerler, `Core`, `WaveManager`, `EffectsManager` ve `UI` katmanını barındırır.
- `scenes/Core.tscn` — Merkezdeki gezegen/çekirdek ve yörünge silah sistemini temsil eden `Node2D` sahnesi.
- `scenes/Enemy.tscn` — Tüm düşman tipleri için kullanılan veri odaklı `Area2D` çarpışma ve çizim sahnesi.
- `scenes/Projectile.tscn` — Oyuncunun ateşlediği lazer mermisini temsil eden `Area2D` sahnesi.
- `scenes/Crystal.tscn` — Düşmanlardan düşen ve çekirdeğe mıknatıslanan kristal/ödül parçacığı sahnesi.
- `scenes/SupplyComet.tscn` — Her 3 dalgada bir ekranı teğet geçen altın ödül kuyruklu yıldızı (`Area2D`) sahnesi.
- `scenes/FloatingText.tscn` — Vuruş ve kritik hasar sayılarını `Orbitron` fontuyla ekranda yüzdüren `Node2D` + `Label` sahnesi.

### Oyun ve UI Betikleri (`res://scripts/`)
- `scripts/Main.gd` — Sanal analog çubuk/nişan girdisini, oyun akışını, varlık doğurma/temizleme işlemlerini ve tüm UI ekranlarını (mobil uyumlu geniş tuşlu Ana Menü, Ayarlar popup'ı, Yükseltmeler alt paneli, Görevler, Kostümler, HUD, Dalga/Boss afişleri, Kartlar, Pause, Revive, Game Over, Vinyet shader) ve canlı dil yenilemesini (`_apply_localization`) yönetir.
- `scripts/OrbitJoystick.gd` — Aktif kostüm rengine ve Overdrive durumuna dinamik uyum sağlayan, hem sabit alt-orta yuvadan hem de ekranda parmağın dokunduğu noktadan dinamik olarak çalışan prosedürel neon yörünge analog çubuğunu çizer ve yönetir.
- `scripts/Localization.gd` — Çevrimdışı EN/TR yerelleştirme kataloğudur (`Localization.t` / `Localization.tf`); özel isimleri (`ORBIT CORE`, sınıf/silah/kule yetenek adları ve `ORBITAL DREADNOUGHT`) koruyarak tüm arayüzü canlı dil değişimiyle çevirir.
- `scripts/UIStyle.gd` — Pixel-art 9-slice panel/buton/bar bileşenlerini (`GlassPanel`, `GlowButton`, `NeonBar`, `LevelPips`, `AccentDivider`), `Orbitron`/`Exo 2` font yükleyicisini ve buzlu-cam modal bulanıklık shader'ını sağlar.
- `scripts/UIIcons.gd` — `assets/ui/icon_*.png` piksel ikonları ile tamamlayıcı satır içi SVG ikonlarını önbellekleyip sunan hibrit ikon kataloğudur.
- `scripts/Core.gd` — Merkez çekirdeği, can halkasını, `lerp_angle` ile dönen tareti, otomatik çoklu atışı, Orbital Drone uydularını ve Frost Nova buz dalgasını çalıştırır ve çizer.
- `scripts/Enemy.gd` — 5 ana düşman tipinin (+ bölünen alt parçanın) hareket, çokgen çizim, koyu kontrast desteği, hit-flash, knockback, yavaşlama ve Boss zırh/minyon davranışlarını uygular.
- `scripts/Projectile.gd` — Lazer mermisinin hareketini, ışıklı izini, kritik vuruş etkisini, delme (`pierce`) ve en yakın hedefe sekme (`ricochet`) mantığını yönetir.
- `scripts/Crystal.gd` — Kristallerin saçılma fiziğini, kontrast halkasını, mıknatıs menziline girince çekirdeğe hızlanarak uçmasını ve toplanma sinyalini yönetir.
- `scripts/SupplyComet.gd` — Altın kuyruklu yıldızın teğet geçiş yörüngesini, yıldız tozu izini ve yıkıldığında Bonus Cache tetiklemesini yönetir.
- `scripts/FloatingText.gd` — `Orbitron` fontlu hasar ve kritik vuruş metinlerinin büyüme (`Tween`), yükselme ve solma animasyonunu çalıştırır.
- `scripts/WaveManager.gd` — Dalga başına düşman kuyruğunu, zorluk ölçeklemesini, ekran dışı doğuş noktalarını, 5. dalga Boss uyarılarını ve dalga bitişini yönetir.
- `scripts/UpgradeDatabase.gd` — 10 koşu içi roguelite yükseltme kartı + 3 Sinerji Evrim kartının veri tablosunu, nadirlik renklerini ve ağırlıklı rastgele kart çekme (`roll_cards`) algoritmasını içerir.
- `scripts/DailyMissionDatabase.gd` — Yerel takvim tarihine (`YYYY-MM-DD`) göre deterministik 3 günlük görev üreten ve ardışık gün serisi bonusunu hesaplayan veri modülüdür.
- `scripts/WeeklyMutatorDatabase.gd` — Yerel takvim haftasına göre otomatik dönen 4 Haftalık Meydan Okuma kural değiştiricisini (`Turbo Orbit`, `Boss Rush`, `Glass Cannon`, `Hyper Crit`) tanımlar.
- `scripts/CoreSkinDatabase.gd` — 5 açılabilir kozmetik neon çekirdek/taret/mermi temasını (`Neon Cyan`, `Solar Flare`, `Void Plasma`, `Emerald Pulse`, `Cyber Gold`) ve canlı önizleme bileşenini (`SkinPreview`) tanımlar.
- `scripts/UpgradeIcon.gd` — Her yükseltme kartı ve alt HUD rozeti için yeteneğe özel prosedürel vektörel neon ikon çizen `Control` sınıfıdır.
- `scripts/EffectsManager.gd` — Prosedürel elmas dokulu `CPUParticles2D` patlamalarını, şok halkalarını, kamera sarsıntısını ve gerçek zamanlı (`Time.get_ticks_usec`) güvenli mikro hitstop'u yönetir.
- `scripts/ShockwaveRing.gd` — Patlama, Frost Nova, dalga geçişi ve Revive anlarında genişleyip sönen neon şok halkalarını çizer.
- `scripts/SpaceBackground.gd` — Ana Menü'de `arkaplan.jpg` üzerinde yumuşak kayan yıldızları, oyun içinde ise düz `#070913` uzay zemininde yüksek okunabilirlikli düşük kontrastlı kayan piksel yıldızları çizer.

---

## 4. Mevcut Sistemler

### A. Düşman Tipleri (`Enemy.gd`)
1. **`SWARM` (Pembe/Kırmızı Ok Üçgen — `#FF2E88`):** Hızlı, düşük canlı; 2. dalgadan itibaren zaman zaman ikili sürü hâlinde doğar.
2. **`TANK` (Turuncu Altıgen — `#FF8A1E`):** Yavaş, yüksek canlı, geri tepmeye dirençli; öldüğünde 4 adet büyük kristal parçası bırakır.
3. **`SPLITTER` (Mor Elmas — `#B84DFF`):** Orta hız ve canda; oyuncu tarafından öldürüldüğünde iki yana fırlayan 2 adet hızlı **`MINI_SPLITTER`** (`#E187FF`) parçasına bölünür.
4. **`ORBITER` (Sarı Beşgen — `#FFE14D`):** Çekirdeğe düz çizgide değil, sinüs dalgasıyla zikzak/spiral çizerek yaklaşır.
5. **`BOSS` (Kırmızı/Altın Sekizgen — `#FF2E63` / `#FFD166`):** Her 5. dalgada (`Wave 5, 10, 15...`) `"BOSS INCOMING"` uyarısıyla üstten girer. Çekirdek etrafında yörüngeye oturarak yavaşça daralır, çevresinde dönen 4 zırh plakası canı %75/%50/%25 altına indikçe patlayarak kırılır ve düzenli aralıklarla çift `SWARM` minyonu doğurur.

### B. Koşu İçi Roguelite Kartları (`UpgradeDatabase.gd` — 10 Kart)
| ID | Başlık | Nadirlik | Maks. Seviye | Etkisi |
| :--- | :--- | :--- | :---: | :--- |
| `multi_shot` | `MULTI-SHOT` | Epic (`#FFD166`) | 4 | Atış başına +1 ekstra paralel/açılı lazer mermisi |
| `rapid_fire` | `RAPID FIRE` | Common (`#00F0FF`) | 8 | Taret atış hızını %20 artırır (`×1.20`) |
| `heavy_core` | `HEAVY CORE` | Common (`#00F0FF`) | 8 | Mermi hasarını %25 artırır (`×1.25`) |
| `ricochet` | `RICOCHET` | Rare (`#B95CFF`) | 4 | Mermiler vuruş sonrası +1 yakın düşmana seker |
| `piercing_laser` | `PIERCING LASER` | Rare (`#B95CFF`) | 4 | Mermiler +1 düşmanı delip geçer |
| `orbital_drone` | `ORBITAL DRONE` | Epic (`#FFD166`) | 4 | Çekirdek etrafında dönüp temas hasarı veren +1 uydu ekler |
| `frost_nova` | `FROST NOVA` | Rare (`#B95CFF`) | 4 | Periyodik buz halkası yayarak düşmanları yavaşlatır ve hasar verir |
| `critical_overdrive` | `CRIT OVERDRIVE` | Rare (`#B95CFF`) | 5 | +%15 kritik şansı (maks. %85) ve 2.0x+ kritik hasar çarpanı (+0.25x/sv) |
| `magnet_field` | `MAGNET FIELD` | Common (`#00F0FF`) | 5 | Mıknatıs menzilini +115 px ve kristal kazancını +%25 artırır |
| `nano_repair` | `NANO REPAIR` | Common (`#00F0FF`) | 6 | Maks. canı +25 artırır ve çekirdek canını %35 yeniler |

### B2. Sinerji Evrim Kartları (Weapon Evolutions — `EVOLUTION` Nadirliği)
Uyumlu iki kart 2. seviyeye ulaştığında prizmatik çerçeveli tek seferlik evrim kartı havuza açılır:
- **`evo_prism_lance` (`PRISM LANCE`):** `Multi-Shot Lv.2` + `Piercing Laser Lv.2` -> +1 mermi, +2 delme, +%35 hasar ve prizmatik gökkuşağı mermiler.
- **`evo_cryo_satellites` (`CRYO SATELLITES`):** `Orbital Drone Lv.2` + `Frost Nova Lv.2` -> Temasta düşmanları %45 yavaşlatan ve buz şok halkası yayan +2 hızlı Cryo uydusu.
- **`evo_storm_chain` (`STORM CHAIN`):** `Ricochet Lv.2` + `Crit Overdrive Lv.2` -> +2 sekme, +%20 kritik şansı ve her sekmede garantili kritik hasar.

### B3. Overdrive Plazma Işını, Supply Comet & Hasarsız Seri Çarpanı
- **Overdrive (`GameManager.gd`, `Core.gd`, `Main.gd`):** Düşman öldürdükçe çekirdek çevresindeki enerji halkası dolar; %100 olduğunda `OVERDRIVE` butonu (ve Boss dalgalarında 1 kez `INSTANT OVERDRIVE (AD)`) ile 4 saniyelik sürekli tarama yapan kalın neon plazma lazer ışını açılır.
- **Supply Comet (`SupplyComet.gd`, `WaveManager.gd`, `Main.gd`):** Her 3. dalgada ekranı teğet geçen altın kuyruklu yıldız; vurulduğunda 8 büyük altın kristal saçar ve oyun sonunda `OPEN BONUS CACHE (AD)` ödülünü açar.
- **Hasarsız Seri Çarpanı (`GameManager.gd`, `Enemy.gd`, `Main.gd`):** Çekirdek hasar almadan peş peşe düşman yok edildikçe skor çarpanı yükselir (`10` -> `x1.5`, `25` -> `x2.0`, `50` -> `x3.0`) ve üst HUD'daki skor altında renkli rozet olarak görünür; çekirdek darbe aldığında sıfırlanır.

### C. Kalıcı Meta Yükseltmeler, Günlük Görevler, Çekirdek Temaları ve Kayıt (`SaveManager.gd`)
- Kayıt dosyası: `user://save_data.json` (tüm yeni alanlar geriye dönük uyumlu varsayılanlarla okunur).
- **Kalıcı Yükseltmeler** (her biri maksimum **10 seviye**, her seviyede katlanan maliyet):
  - **`damage` (`DAMAGE`):** Seviye başına `+%12` başlangıç hasarı (taban maliyet: 25 kristal).
  - **`fire_rate` (`FIRE RATE`):** Seviye başına `+%8` başlangıç atış hızı (taban maliyet: 30 kristal).
  - **`max_hp` (`MAX HP`):** Seviye başına `+20` başlangıç maksimum canı (taban maliyet: 25 kristal).
  - **`crystal_gain` (`CRYSTALS`):** Seviye başına `+%15` kristal değeri çarpanı (taban maliyet: 35 kristal).
- **Günlük Görevler & Seri Ödülleri (`DailyMissionDatabase.gd`, `SaveManager.gd`, `Main.gd`):** Her gün otomatik yenilenen 3 kısa görev (Savaş, İlerleme, Aksiyon/Ekonomi); tamamlanan görevler `CLAIM` veya `"2X CLAIM (AD)"` ile toplanır, 3'ü de tamamlandığında ardışık gün serisi artar ve ekstra **Daily Streak Bonus** sandığı açılır.
- **5 Tam Sınıf Seti — Gemi, Merkez Kule, Özel Silah Tarzı & Kule Pasifi (`CoreSkinDatabase.gd`, `Core.gd`, `Projectile.gd`, `GameManager.gd`):**
  1. `Neon Cyan` (ücretsiz): **Pulse Blaster** (seri lazer) + **Aegis Shield** (her dalga başında 1 darbeyi engelleyen kalkan).
  2. `Solar Flare` (250): **Solar Scatter** (5+ şarapnel pompalı plazma) + **Thermal Aura** (yakındaki düşmanları yakan alan).
  3. `Void Plasma` (500): **Void Glaive** (dönerek çift vuruş yapan bumerang disk) + **Gravity Well** (%25 yavaşlatan çekim alanı).
  4. `Emerald Pulse` (850): **Bio-Mortar** (132px alan patlamalı plazma topu) + **Nano-Regen** (sürekli çekirdek can yenilemesi).
  5. `Cyber Gold` (1400): **Sovereign Rail** (anında delici altın yıldırım mızrağı + sekmede zincir şimşek) + **Gold Overcharge** (+%35 mıknatıs + ekstra Overdrive şarjı).
  Her sınıf `assets/ships/` altında 5 gemi evrimine ve `assets/cores/` altında 3 merkez kule evrimine (`LV 1–2 → Core Lv.1`, `LV 3–4 → Core Lv.2`, `LV 5 → Core Lv.3`) sahiptir.

### D. Reklam Soyutlaması (`AdManager.gd`)
- `show_rewarded(placement: String, on_reward: Callable)` ve `show_interstitial(on_closed: Callable)` fonksiyonları tüm UI akışlarından izole edilmiştir.
- `SaveManager.ads_removed == false` iken oyunu güvenle duraklatıp 1.0 saniyelik ilerleme çubuklu test ekranı gösterir; `ads_removed == true` iken geçiş reklamlarını atlar, ödüllü reklam callback'ini anında tetikler.

---

## 5. Görsel & Kod Kuralları

1. **Zorunlu Statik Tip Güvenliği (Statically Typed GDScript 2.0):**
   - Tüm değişkenlerde (`var x: float = 0.0`), dizilerde (`Array[Dictionary]`), fonksiyon parametrelerinde ve dönüş tiplerinde (`-> void`, `-> bool`, vb.) açık tip tanımları zorunludur.
   - `Variant` dönüşlü sözlük/JSON okumalarında tip dönüşümü (`int(...)`, `float(...)`, `as Dictionary`) açıkça yapılmalıdır.
   - Godot 3 kalıntıları (`yield`, `instance()`, `rand_range`, eski `connect` sözdizimi) kesinlikle kullanılmaz.
2. **Hibrit Görsel Mimari (Pixel-Art UI + Prosedürel Oyun Dünyası & Ses):**
   - Arayüz ekranları `assets/ui/` içindeki 9-slice pixel-art parçalar (`TEXTURE_FILTER_NEAREST`), `UIIcons` kataloğu ve `Orbitron`/`Exo 2` fontlarıyla kurulur.
   - Oyun içi tüm varlıklar (`Core`, düşmanlar, mermiler, kristaller, efektler) `_draw()` / hafif shader ile, 18 ses efektinin tamamı `AudioManager` içinde PCM senteziyle üretilir; harici `.wav`/`.ogg` dosyası eklenmez.
   - `_draw()` içinde çizilen tüm çokgenler (`draw_colored_polygon`) her boyutta kendi kendini kesmeyen (non-self-intersecting / dışbükey) geometride olmalıdır (Godot 4 üçgenleme hatalarını önlemek için).
3. **Çift Dilli Kısa Mobil UI (EN / TR) ve Renk Dili:**
   - Oyun içi tüm arayüz metinleri `Localization.gd` üzerinden İngilizce (`en`) ve Türkçe (`tr`) olarak desteklenir; seçili dil Ayarlar popup'ından değiştirilip `SaveManager.language` alanına kaydedilir.
   - Özel isimler (`ORBIT CORE`, kostüm adları, silah ve kule yetenek adları) tüm dillerde aynı bırakılır.
   - Ana renk paleti: Koyu Uzay `#070913`, Camgöbeği `#00F0FF`, Magenta `#FF2E88`, Altın `#FFD166`, Mor `#B95CFF`; Ana Menü'de camgöbeği + altın + koyu nötr renk disiplini korunur, renkli kartlar yalnızca Yükseltmeler alt panelinde yer alır.
4. **Mobil Performans ve Ekran Uyumluluğu:**
   - Merkez çekirdek ve `Camera2D` her zaman dünya orijininde `(0, 0)` durur; ekran sarsıntısı yalnızca `Camera2D.offset` üzerinden uygulanır (nişan açısını bozmaması için).
   - Tüm UI panelleri `expand` en-boy oranında taşma yapmaması için sabit piksel koordinatları yerine `Container` ve `anchors_preset` (`PRESET_FULL_RECT` vb.) ile kurulur.
   - Çok sık çalan seslerde (`shoot`, `hit`, `crystal`) `AudioManager` üzerindeki `min_interval_ms` koruması korunmalıdır.

---

## 6. Geliştirme Kuralları (Ajan İçin)

### Bozulmaması Gereken Kritik Noktalar
1. **Autoload Sırası ve Sinyal Sözleşmeleri:** `project.godot` içindeki `SaveManager -> AudioManager -> AdManager -> GameManager` yüklenme sırasını değiştirme. Mevcut sinyal adlarını ve parametre imzalarını kırma.
2. **Kayıt Dosyası Geriye Dönük Uyumluluğu:** `SaveManager.gd` içine yeni veri eklerken `data.get("yeni_anahtar", varsayilan)` yapısını kullan; mevcut `save_data.json` anahtarlarını silme veya yeniden adlandırma.
3. **Pause & Time Scale Güvenliği:**
   - Oyun dünyası (`World`) `PROCESS_MODE_PAUSABLE`, UI ve `AdManager` ise `PROCESS_MODE_ALWAYS` modundadır. Duraklatılmış menülerde çalışan her `Tween` üzerinde `set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)` kullanılmalıdır.
   - `Engine.time_scale` değişiklikleri yalnızca `EffectsManager.trigger_hitstop()` üzerinden yapılmalı, asla `await get_tree().create_timer(...)` ile oyun içi zamana bağlı bırakılmamalıdır (oyun donmasını önlemek için gerçek zamanlı sayaçla `1.0`'a döndürülür).
4. **GDScript Lambda Yakalama Kuralı:** GDScript 2.0'da lambda fonksiyonları yerel ilkel değişkenleri (`bool`, `int`, `float`) değer olarak (by-value) kopyalar; callback içinde dış durum güncellenecekse sınıf üyesi değişken veya `Dictionary`/`Array` referansı kullan.
5. **Doğrulama:** Her kod değişikliğinden sonra Godot 4.7 konsol yürütücüsü (`--headless`) ile sahne yükleme ve tip/derleme kontrolü yaparak sıfır hata doğrulaması al.

### `TODAY.md` ve `IDEAS.md` Kullanım Protokolü
- **`TODAY.md` (Günlük Aktif Görev Listesi):**
  - Bir geliştirme oturumuna başlarken ilk olarak `TODAY.md` dosyasını oku.
  - Yalnızca `TODAY.md` içinde o gün için belirlenmiş maddelere odaklan; istenmeyen ekstra sistemler ekleyerek kapsam kayması (*scope creep*) yaratma.
  - Tamamlanan ve test edilen maddeleri `TODAY.md` içinde `[x]` olarak işaretle.
- **`IDEAS.md` (Fikir ve Backlog Havuzu):**
  - Geliştirme sırasında ortaya çıkan yeni düşman tipleri, yeni roguelite kartları, görsel cilalar veya dengeleme önerilerini doğrudan koda yazmak yerine `IDEAS.md` dosyasına düzenli maddeler hâlinde kaydet.
  - `IDEAS.md` içindeki bir fikir, kullanıcı tarafından onaylanıp `TODAY.md` listesine taşınmadıkça kod tabanına uygulanmaz.
