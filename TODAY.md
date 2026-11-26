# TODAY — Günlük Görev Listesi (2026-11-26)

> Odak: Mevcut MVP+ sürümündeki asenkron kenar durumlarını (edge-case), UI yerleşim/taşma risklerini ve Android yayın uyumluluğunu kapatmak.

- [x] [BUG] Çekirdek ölüm patlamasındaki `0.55 sn` bekleme (`await timer.timeout`) sırasında oyuncunun Pause menüsünden `RESTART` veya `MAIN MENU` seçmesi hâlinde eski zamanlayıcının yeni oyun/menü üstüne `REVIVE` penceresi açmasını engelle; ölüm sekansı aktifken duraklatmayı kilitle ve `await` dönüşünde durum kontrolü ekle (`res://scripts/Main.gd`)
- [x] [YAYIN] Android fiziksel/jest geri tuşunda uygulamanın anında kapanmasını önlemek için `quit_on_go_back` ayarını kapatıp `_notification(NOTIFICATION_WM_GO_BACK_REQUEST)` ile oyun içinde Pause açma, Pause ekranında oyuna dönme davranışını bağla ve üst HUD boşluğunu `DisplayServer.get_display_safe_area()` ile çentikli ekranlara uyarla (`res://project.godot`, `res://scripts/Main.gd`)
- [x] [BUG] İlk kez açılan modal pencerelerde (`_upgrade_overlay`, `_pause_overlay`, `_revive_overlay`, `_gameover_overlay`) `CenterContainer` boyutlandırması tamamlanmadan önce `content.size` `(0, 0)` okunduğu için sol üstten büyüyen açılış animasyonunu `call_deferred` veya `custom_minimum_size` merkezli `pivot_offset` ile düzelt (`res://scripts/Main.gd`)
- [x] [GÖRSEL] Alt HUD'daki aktif yükseltme rozet çubuğu (`_hud_upgrades_bar`) 8+ farklı kart toplandığında `1080 px` yatay ekran sınırından taşmaması için `HBoxContainer` yerine ortalanmış `HFlowContainer` yapısına geçir (`res://scripts/Main.gd`)
- [x] [GÖRSEL] `Ricochet` yükseltmesiyle mermi başka bir düşmana sektiği anda kırılma noktasında mor/altın mini şok halkası ve kıvılcım efekti tetikleyerek sekme geri bildirimini belirginleştir (`res://scripts/Projectile.gd`, `res://scripts/Main.gd`)
