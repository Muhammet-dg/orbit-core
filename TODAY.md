# TODAY — Günlük Görev Listesi (2026-11-27)

> Odak: Oyun sonu ödül ekonomisi ve tween kenar durumlarını (edge-case) kapatmak, kalan ham ekranları (Mock Ad, FloatingText) yeni pixel-art UI diliyle eşitlemek ve Android yayın hazırlığını temizlemek.

- [x] [BUG] Game Over ekranında `OPEN BONUS CACHE (AD)` açıldıktan sonra `2X CRYSTALS (AD)` butonunun sandık ödülünü de ikiye katlamasını ve buton metninde eski kristal değerinin kalmasını düzelt (`res://autoload/GameManager.gd`, `res://scripts/Main.gd`)
- [x] [BUG] `_show_boss_warning()` içindeki yanıp sönme `Tween`'ini sınıf üyesinde saklayıp `_clear_world_entities()` içinde sonlandırarak Boss uyarısı sırasında `RESTART` / `MAIN MENU` geçişinde oluşabilecek yetim tween çakışmasını önle (`res://scripts/Main.gd`)
- [x] [GÖRSEL] Test reklam penceresini (`_build_mock_ad_overlay`) yeni pixel-art UI çerçevesi ve `Orbitron`/`Exo 2` fontlarıyla uyumlu hâle getir; ilk açılışta `_card.size` `(0, 0)` okunduğu için oluşan sol-üst pivot büyümesini `call_deferred` ile düzelt (`res://autoload/AdManager.gd`)
- [x] [GÖRSEL] Yüzen vuruş/kritik hasar sayılarını (`FloatingText.gd`) `Orbitron` fontuna geçir ve `UIStyle.GlowButton._apply_glow()` içinde her hover/basışta yeni `StyleBoxFlat` üretmek yerine önbellekli stil kullan (`res://scripts/FloatingText.gd`, `res://scripts/UIStyle.gd`)
- [x] [YAYIN] Kök dizindeki artık `yorunge-savunmasi/_tmp_ideas3.gd.uid` dosyasını temizle, `PROJECT.md` mimari dokümanını yeni `assets/ui/`, `assets/bg/`, `fonts/`, `UIIcons.gd`, `UIStyle.gd` ve 18 SFX yapısına göre güncelle ve Android için `Mobile` renderer / export ön kontrolünü yap (`yorunge-savunmasi/_tmp_ideas3.gd.uid`, `PROJECT.md`, `res://project.godot`)
