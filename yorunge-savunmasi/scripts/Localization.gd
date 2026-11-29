class_name Localization
extends RefCounted

# Lightweight offline EN / TR localization catalog.
# Proper names (ORBIT CORE, skin/class names, weapon names, core passive names,
# and ORBITAL DREADNOUGHT) are intentionally kept unchanged across languages.

const LANG_EN: String = "en"
const LANG_TR: String = "tr"
const SUPPORTED_LANGUAGES: Array[String] = [LANG_EN, LANG_TR]

static var current_language: String = LANG_EN

const STRINGS: Dictionary = {
	LANG_EN: {
		# Main Menu
		"menu_subtitle": "DRAG TO ORBIT  •  AUTO-FIRE DEFENSE",
		"menu_best_wave": "Best: Wave %d",
		"menu_play": "PLAY",
		"menu_upgrades": "UPGRADES",
		"menu_missions": "MISSIONS",
		"menu_skins": "SKINS",

		# Settings Popup
		"settings_title": "SETTINGS",
		"settings_sfx_on": "SFX: ON",
		"settings_sfx_off": "SFX: OFF",
		"settings_music_on": "SYNTH PULSE: ON",
		"settings_music_off": "SYNTH PULSE: OFF",
		"settings_haptics_on": "HAPTICS: ON",
		"settings_haptics_off": "HAPTICS: OFF",
		"settings_language_label": "LANGUAGE",
		"settings_remove_ads": "REMOVE ADS",
		"settings_no_ads": "NO ADS",
		"btn_close": "CLOSE",

		# Permanent Upgrades Sheet
		"upgrades_title": "PERMANENT UPGRADES",
		"meta_damage_title": "DAMAGE",
		"meta_damage_stat": "+12% DMG / LV",
		"meta_fire_rate_title": "FIRE RATE",
		"meta_fire_rate_stat": "+8% SPD / LV",
		"meta_max_hp_title": "MAX HP",
		"meta_max_hp_stat": "+20 HP / LV",
		"meta_crystal_gain_title": "CRYSTALS",
		"meta_crystal_gain_stat": "+15% GAIN / LV",
		"lv_short": "LV %d/%d",
		"lv_single": "LV %d",
		"lv_max": "MAX",
		"btn_maxed": "MAXED",

		# Daily Missions
		"missions_title": "DAILY MISSIONS",
		"missions_streak_line_one": "DAILY STREAK: %d DAY  •  RESETS DAILY",
		"missions_streak_line_many": "DAILY STREAK: %d DAYS  •  RESETS DAILY",
		"missions_claimed": "CLAIMED",
		"missions_ready": "READY!",
		"missions_reward_collected": "REWARD COLLECTED",
		"missions_claim_btn": "CLAIM (+%d)",
		"missions_claim_2x_free": "2X (+%d)",
		"missions_claim_2x_ad": "2X CLAIM (AD)",
		"missions_reward_label": "REWARD:",
		"missions_streak_claimed": "DAILY STREAK BONUS CLAIMED",
		"missions_streak_claim": "CLAIM STREAK BONUS (+%d)",
		"missions_streak_locked": "CLAIM ALL 3 FOR STREAK BONUS (+%d)",
		"mission_combat_kills_120": "DESTROY 120 ENEMIES",
		"mission_combat_kills_180": "DESTROY 180 ENEMIES",
		"mission_combat_streak_25": "REACH 25 NO-HIT STREAK",
		"mission_prog_wave_6": "REACH WAVE 6",
		"mission_prog_wave_8": "REACH WAVE 8",
		"mission_prog_boss_1": "DEFEAT 1 BOSS",
		"mission_act_overdrive_2": "USE OVERDRIVE 2 TIMES",
		"mission_act_crystals_120": "COLLECT 120 CRYSTALS",
		"mission_act_comet_1": "DESTROY 1 SUPPLY COMET",
		"mission_fallback": "DAILY GOAL",

		# Skins Overlay (Proper names kept unchanged!)
		"skins_title": "SHIP & CORE SKINS",
		"skins_subtitle": "5 CLASS SETS  •  UNIQUE WEAPON, SHIP & CORE PASSIVE",
		"skins_weapon_fmt": "WEAPON: %s",
		"skins_core_fmt": "CORE: %s",
		"skins_equipped": "EQUIPPED",
		"skins_equip": "EQUIP",
		"skins_unlock_fmt": "UNLOCK  %d",

		# HUD & Banners & Floating Text
		"hud_wave_fmt": "WAVE %d",
		"hud_score": "SCORE",
		"hud_core_hp": "CORE HP",
		"hud_boss_bar": "BOSS  •  ORBITAL DREADNOUGHT",
		"hud_streak_lost": "STREAK LOST",
		"hud_streak_up": "STREAK x%.1f!",
		"hud_overdrive_btn": "OVERDRIVE",
		"hud_overdrive_beam": "OVERDRIVE BEAM  %.1fs",
		"hud_boss_od_free": "INSTANT OVERDRIVE",
		"hud_boss_od_ad": "INSTANT OVERDRIVE (AD)",
		"banner_wave_cleared": "WAVE %d CLEARED!",
		"banner_boss_title": "BOSS INCOMING",
		"banner_boss_sub": "WAVE %d  •  ORBITAL DREADNOUGHT",
		"banner_supply_comet": "★ SUPPLY COMET! ★",
		"banner_overdrive": "OVERDRIVE!",
		"banner_evolution": "★ EVOLUTION UNLOCKED! ★",
		"banner_core_revived": "CORE REVIVED!",
		"ft_aegis_block": "AEGIS BLOCK!",
		"ft_bonus_cache": "BONUS CACHE!",
		"ft_ship_tier": "SHIP LV.%d!",

		# Wave Upgrade Selection
		"upg_badge": "WAVE CLEARED",
		"upg_title": "CHOOSE UPGRADE",
		"upg_reroll_used": "REROLL USED",
		"upg_reroll_free": "REROLL",
		"upg_reroll_ad": "REROLL (AD)",
		"upg_lv_evolve": "EVOLVE!",
		"upg_lv_new": "NEW",
		"upg_lv_arrow": "LV %d → %d",
		"rarity_common": "COMMON",
		"rarity_rare": "RARE",
		"rarity_epic": "EPIC",
		"rarity_evolution": "EVOLUTION",

		# Upgrades & Evolutions
		"upg_multi_shot_title": "MULTI-SHOT",
		"upg_multi_shot_desc": "+1 Extra laser bolt per volley",
		"upg_rapid_fire_title": "RAPID FIRE",
		"upg_rapid_fire_desc": "+20% Turret fire rate",
		"upg_heavy_core_title": "HEAVY CORE",
		"upg_heavy_core_desc": "+25% Projectile damage",
		"upg_ricochet_title": "RICOCHET",
		"upg_ricochet_desc": "Shots bounce to +1 nearby foe",
		"upg_piercing_laser_title": "PIERCING LASER",
		"upg_piercing_laser_desc": "Shots pierce through +1 enemy",
		"upg_orbital_drone_title": "ORBITAL DRONE",
		"upg_orbital_drone_desc": "+1 Auto-orbiting attack drone",
		"upg_frost_nova_title": "FROST NOVA",
		"upg_frost_nova_desc": "Pulses a freezing slow wave",
		"upg_critical_overdrive_title": "CRIT OVERDRIVE",
		"upg_critical_overdrive_desc": "+15% Crit chance & 2x+ crit DMG",
		"upg_magnet_field_title": "MAGNET FIELD",
		"upg_magnet_field_desc": "Wider magnet & +25% crystals",
		"upg_nano_repair_title": "NANO REPAIR",
		"upg_nano_repair_desc": "Restore 35% HP & +25 Max HP",
		"upg_evo_prism_lance_title": "PRISM LANCE",
		"upg_evo_prism_lance_desc": "SYNERGY: +1 Bolt, +2 Pierce & +35% Prismatic DMG",
		"upg_evo_prism_lance_syn": "MULTI-SHOT + PIERCING",
		"upg_evo_cryo_satellites_title": "CRYO SATELLITES",
		"upg_evo_cryo_satellites_desc": "SYNERGY: +2 Frost Drones that freeze on contact",
		"upg_evo_cryo_satellites_syn": "DRONE + FROST NOVA",
		"upg_evo_storm_chain_title": "STORM CHAIN",
		"upg_evo_storm_chain_desc": "SYNERGY: +2 Bounces & ricochets auto-CRIT",
		"upg_evo_storm_chain_syn": "RICOCHET + CRIT OVERDRIVE",

		# Pause Menu
		"pause_title": "PAUSED",
		"pause_resume": "RESUME",
		"pause_sound_on": "SOUND: ON",
		"pause_sound_off": "SOUND: OFF",
		"pause_restart": "RESTART",
		"pause_main_menu": "MAIN MENU",

		# Revive Prompt
		"revive_title": "CORE BREACHED",
		"revive_subtitle": "Revive with 50% HP + Shockwave Blast!",
		"revive_btn_free": "REVIVE (FREE)",
		"revive_btn_ad": "REVIVE (AD)",
		"revive_skip": "NO THANKS",

		# Game Over
		"go_title": "GAME OVER",
		"go_new_best": "★  NEW BEST WAVE!  ★",
		"go_stat_reached": "REACHED",
		"go_stat_score": "SCORE",
		"go_stat_destroyed": "DESTROYED",
		"go_stat_crystals": "CRYSTALS",
		"go_cache_free": "OPEN BONUS CACHE (+%d)",
		"go_cache_ad": "OPEN BONUS CACHE (AD)",
		"go_cache_opened": "CACHE OPENED (+%d)",
		"go_double_free": "2X CRYSTALS (+%d)",
		"go_double_ad": "2X CRYSTALS (AD)",
		"go_doubled": "DOUBLED (+%d)",
		"go_play_again": "PLAY AGAIN",
		"go_main_menu": "MAIN MENU",

		# Mock Ad Overlay
		"ad_badge": "TEST AD PREVIEW",
		"ad_rewarded": "REWARDED AD",
		"ad_interstitial": "INTERSTITIAL AD",
		"ad_post_run": "POST-RUN BREAK",
		"ad_place_reroll_cards": "CARD REROLL",
		"ad_place_revive_core": "CORE REVIVE",
		"ad_place_bonus_cache": "BONUS CACHE",
		"ad_place_double_crystals": "2X CRYSTALS",
		"ad_place_instant_overdrive": "INSTANT OVERDRIVE",
		"ad_place_daily_mission_2x": "2X DAILY REWARD",
		"ad_place_weekly_attempt": "WEEKLY RETRY",
		"ad_place_starter_drop": "STARTER DROP",
		"ad_place_supply_pod": "SUPPLY POD",
		"ad_simulating": "Simulating AdMob response...",
		"ad_ready": "REWARD READY!",

		# Weekly Mutator Challenge
		"weekly_badge": "WEEKLY CHALLENGE",
		"weekly_turbo_orbit_title": "TURBO ORBIT",
		"weekly_turbo_orbit_desc": "1.65x Enemy Speed  •  2x Crystals",
		"weekly_boss_rush_title": "BOSS RUSH",
		"weekly_boss_rush_desc": "Boss Every 2 Waves  •  1.5x Crystals",
		"weekly_glass_cannon_title": "GLASS CANNON",
		"weekly_glass_cannon_desc": "50% Core HP  •  +65% Damage",
		"weekly_hyper_crit_title": "HYPER CRIT",
		"weekly_hyper_crit_desc": "+55% Crit Chance  •  Faster Foes",
		"weekly_goal_fmt": "GOAL: WAVE %d  •  BEST: %d",
		"weekly_play_fmt": "PLAY (%d/%d)",
		"weekly_retry_ad": "+1 TRY (AD)",
		"weekly_retry_free": "+1 TRY",
		"weekly_claim_fmt": "CLAIM +%d",
		"weekly_claimed": "WEEKLY CLEARED",
		"weekly_hud_badge": "WEEKLY  •  %s",

		# Starter Drop AD
		"starter_drop_ad": "STARTER CARD (AD)",
		"starter_drop_free": "FREE STARTER CARD",
		"starter_drop_banner": "★ STARTER DROP: %s! ★",

		# Class Mastery Milestones
		"mastery_progress_fmt": "MASTERY %s  •  %d/%d",
		"mastery_claim_fmt": "MASTERY +%d",
		"mastery_maxed": "★ MASTERED AURA",

		# In-Run Orbital Anomalies
		"anomaly_meteor_banner": "★ METEOR SHOWER! ★",
		"anomaly_meteor_hud": "METEOR SHOWER  •  SHOOT FOR CRYSTALS",
		"anomaly_solar_banner": "★ SOLAR STORM! ★",
		"anomaly_solar_hud": "SOLAR STORM  •  +40% SHOT SPEED",
		"anomaly_emp_banner": "★ EMP FIELD! ★",
		"anomaly_emp_hud": "EMP FIELD  •  ENEMIES SLOWED",
		"ft_meteor_shatter": "+OVERDRIVE!",

		# Post-Boss Tactical Supply Pod
		"pod_badge": "BOSS DEFEATED",
		"pod_title": "TACTICAL SUPPLY POD",
		"pod_subtitle": "PICK 1 BOOST WITH RUN CRYSTALS OR AD",
		"pod_shield_title": "+1 AEGIS SHIELD",
		"pod_shield_desc": "Blocks 1 incoming Core hit (stacks up to 3)",
		"pod_repair_title": "FULL CORE REPAIR",
		"pod_repair_desc": "Restores 100% Core HP (+15 Max HP if near full)",
		"pod_2x_title": "NEXT WAVE 2X CRYSTALS",
		"pod_2x_desc": "Doubles all crystal pickups throughout the next wave",
		"pod_free_ad": "FREE (AD)",
		"pod_free_no_ads": "FREE",
		"pod_skip": "SKIP  →  UPGRADES",
		"pod_hud_2x": "★ 2X CRYSTALS WAVE ★",
	},

	LANG_TR: {
		# Ana Menü
		"menu_subtitle": "YÖRÜNGEDE SÜRÜKLE  •  OTOMATİK SAVUNMA",
		"menu_best_wave": "En İyi: Dalga %d",
		"menu_play": "OYNA",
		"menu_upgrades": "GELİŞTİRME",
		"menu_missions": "GÖREVLER",
		"menu_skins": "KOSTÜMLER",

		# Ayarlar
		"settings_title": "AYARLAR",
		"settings_sfx_on": "SES: AÇIK",
		"settings_sfx_off": "SES: KAPALI",
		"settings_music_on": "RİTİM MÜZİK: AÇIK",
		"settings_music_off": "RİTİM MÜZİK: KAPALI",
		"settings_haptics_on": "TİTREŞİM: AÇIK",
		"settings_haptics_off": "TİTREŞİM: KAPALI",
		"settings_language_label": "DİL",
		"settings_remove_ads": "REKLAMLARI KALDIR",
		"settings_no_ads": "REKLAMSIZ",
		"btn_close": "KAPAT",

		# Kalıcı Geliştirmeler
		"upgrades_title": "KALICI GELİŞTİRMELER",
		"meta_damage_title": "HASAR",
		"meta_damage_stat": "+%12 HASAR / SV",
		"meta_fire_rate_title": "ATEŞ HIZI",
		"meta_fire_rate_stat": "+%8 HIZ / SV",
		"meta_max_hp_title": "MAKS CAN",
		"meta_max_hp_stat": "+20 CAN / SV",
		"meta_crystal_gain_title": "KRİSTAL",
		"meta_crystal_gain_stat": "+%15 KAZANÇ / SV",
		"lv_short": "SV %d/%d",
		"lv_single": "SV %d",
		"lv_max": "MAKS",
		"btn_maxed": "MAKSİMUM",

		# Günlük Görevler
		"missions_title": "GÜNLÜK GÖREVLER",
		"missions_streak_line_one": "GÜNLÜK SERİ: %d GÜN  •  HER GÜN YENİLENİR",
		"missions_streak_line_many": "GÜNLÜK SERİ: %d GÜN  •  HER GÜN YENİLENİR",
		"missions_claimed": "ALINDI",
		"missions_ready": "HAZIR!",
		"missions_reward_collected": "ÖDÜL ALINDI",
		"missions_claim_btn": "AL (+%d)",
		"missions_claim_2x_free": "2X (+%d)",
		"missions_claim_2x_ad": "2X AL (REKLAM)",
		"missions_reward_label": "ÖDÜL:",
		"missions_streak_claimed": "GÜNLÜK SERİ BONUSU ALINDI",
		"missions_streak_claim": "SERİ BONUSUNU AL (+%d)",
		"missions_streak_locked": "SERİ BONUSU İÇİN 3'ÜNÜ AL (+%d)",
		"mission_combat_kills_120": "120 DÜŞMAN YOK ET",
		"mission_combat_kills_180": "180 DÜŞMAN YOK ET",
		"mission_combat_streak_25": "HASAR ALMADAN 25 SERİ YAP",
		"mission_prog_wave_6": "6. DALGAYA ULAŞ",
		"mission_prog_wave_8": "8. DALGAYA ULAŞ",
		"mission_prog_boss_1": "1 BOSS YEN",
		"mission_act_overdrive_2": "2 KEZ AŞIRI YÜK KULLAN",
		"mission_act_crystals_120": "120 KRİSTAL TOPLA",
		"mission_act_comet_1": "1 İKMAL YILDIZI YOK ET",
		"mission_fallback": "GÜNLÜK HEDEF",

		# Kostümler (Özel skin, silah ve kule isimleri korunur!)
		"skins_title": "GEMİ VE KULE KOSTÜMLERİ",
		"skins_subtitle": "5 SINIF SETİ  •  ÖZEL SİLAH, GEMİ VE KULE PASİFİ",
		"skins_weapon_fmt": "SİLAH: %s",
		"skins_core_fmt": "KULE: %s",
		"skins_equipped": "SEÇİLİ",
		"skins_equip": "SEÇ",
		"skins_unlock_fmt": "AÇ  %d",

		# Oyun İçi HUD, Duyurular ve Uçan Yazılar
		"hud_wave_fmt": "DALGA %d",
		"hud_score": "SKOR",
		"hud_core_hp": "ÇEKİRDEK CANI",
		"hud_boss_bar": "BOSS  •  ORBITAL DREADNOUGHT",
		"hud_streak_lost": "SERİ BOZULDU",
		"hud_streak_up": "SERİ x%.1f!",
		"hud_overdrive_btn": "AŞIRI YÜK",
		"hud_overdrive_beam": "AŞIRI YÜK IŞINI  %.1fs",
		"hud_boss_od_free": "ANINDA AŞIRI YÜK",
		"hud_boss_od_ad": "ANINDA AŞIRI YÜK (REKLAM)",
		"banner_wave_cleared": "DALGA %d TAMAMLANDI!",
		"banner_boss_title": "BOSS GELİYOR",
		"banner_boss_sub": "DALGA %d  •  ORBITAL DREADNOUGHT",
		"banner_supply_comet": "★ İKMAL YILDIZI! ★",
		"banner_overdrive": "AŞIRI YÜK!",
		"banner_evolution": "★ EVRİM AÇILDI! ★",
		"banner_core_revived": "ÇEKİRDEK CANLANDI!",
		"ft_aegis_block": "AEGIS ENGELLEDİ!",
		"ft_bonus_cache": "BONUS KASA!",
		"ft_ship_tier": "GEMİ SV.%d!",

		# Dalga Geliştirme Seçimi
		"upg_badge": "DALGA TAMAMLANDI",
		"upg_title": "GELİŞTİRME SEÇ",
		"upg_reroll_used": "YENİLEME KULLANILDI",
		"upg_reroll_free": "YENİLE",
		"upg_reroll_ad": "YENİLE (REKLAM)",
		"upg_lv_evolve": "EVRİM!",
		"upg_lv_new": "YENİ",
		"upg_lv_arrow": "SV %d → %d",
		"rarity_common": "YAYGIN",
		"rarity_rare": "NADİR",
		"rarity_epic": "DESTANSI",
		"rarity_evolution": "EVRİM",

		# Dalga Geliştirmeleri ve Evrimler
		"upg_multi_shot_title": "ÇOKLU ATIŞ",
		"upg_multi_shot_desc": "Atış başına +1 ekstra lazer",
		"upg_rapid_fire_title": "SERİ ATEŞ",
		"upg_rapid_fire_desc": "+%20 taret ateş hızı",
		"upg_heavy_core_title": "AĞIR ÇEKİRDEK",
		"upg_heavy_core_desc": "+%25 mermi hasarı",
		"upg_ricochet_title": "SEKEN ATIŞ",
		"upg_ricochet_desc": "Atışlar yakındaki +1 düşmana seker",
		"upg_piercing_laser_title": "DELİCİ LAZER",
		"upg_piercing_laser_desc": "Atışlar +1 düşmanı delip geçer",
		"upg_orbital_drone_title": "YÖRÜNGE DRONU",
		"upg_orbital_drone_desc": "+1 otomatik yörünge saldırı dronu",
		"upg_frost_nova_title": "BUZ DALGASI",
		"upg_frost_nova_desc": "Dondurucu yavaşlatma dalgası yayar",
		"upg_critical_overdrive_title": "KRİTİK AŞIRI YÜK",
		"upg_critical_overdrive_desc": "+%15 kritik şans ve 2x+ kritik hasar",
		"upg_magnet_field_title": "MANYETİK ALAN",
		"upg_magnet_field_desc": "Geniş mıknatıs ve +%25 kristal",
		"upg_nano_repair_title": "NANO ONARIM",
		"upg_nano_repair_desc": "%35 can yeniler ve +25 maks can",
		"upg_evo_prism_lance_title": "PRİZMA MIZRAĞI",
		"upg_evo_prism_lance_desc": "SİNERJİ: +1 Atış, +2 Delme ve +%35 Prizmatik Hasar",
		"upg_evo_prism_lance_syn": "ÇOKLU ATIŞ + DELİCİ",
		"upg_evo_cryo_satellites_title": "KRİYO UYDULAR",
		"upg_evo_cryo_satellites_desc": "SİNERJİ: Temasta donduran +2 Buz Dronu",
		"upg_evo_cryo_satellites_syn": "DRON + BUZ DALGASI",
		"upg_evo_storm_chain_title": "FIRTINA ZİNCİRİ",
		"upg_evo_storm_chain_desc": "SİNERJİ: +2 Sekme ve seken atışlar oto-KRİTİK",
		"upg_evo_storm_chain_syn": "SEKEN + KRİTİK",

		# Duraklatma Menüsü
		"pause_title": "DURAKLATILDI",
		"pause_resume": "DEVAM ET",
		"pause_sound_on": "SES: AÇIK",
		"pause_sound_off": "SES: KAPALI",
		"pause_restart": "YENİDEN BAŞLAT",
		"pause_main_menu": "ANA MENÜ",

		# Canlandırma Ekranı
		"revive_title": "ÇEKİRDEK DELİNDİ",
		"revive_subtitle": "%50 Can + Şok Dalgasıyla Canlan!",
		"revive_btn_free": "CANLAN (ÜCRETSİZ)",
		"revive_btn_ad": "CANLAN (REKLAM)",
		"revive_skip": "HAYIR, TEŞEKKÜRLER",

		# Oyun Bitti
		"go_title": "OYUN BİTTİ",
		"go_new_best": "★  YENİ REKOR DALGA!  ★",
		"go_stat_reached": "ULAŞILAN",
		"go_stat_score": "SKOR",
		"go_stat_destroyed": "YOK EDİLEN",
		"go_stat_crystals": "KRİSTAL",
		"go_cache_free": "BONUS KASAYI AÇ (+%d)",
		"go_cache_ad": "BONUS KASAYI AÇ (REKLAM)",
		"go_cache_opened": "KASA AÇILDI (+%d)",
		"go_double_free": "2X KRİSTAL (+%d)",
		"go_double_ad": "2X KRİSTAL (REKLAM)",
		"go_doubled": "İKİYE KATLANDI (+%d)",
		"go_play_again": "TEKRAR OYNA",
		"go_main_menu": "ANA MENÜ",

		# Test Reklam Önizlemesi
		"ad_badge": "TEST REKLAM ÖNİZLEMESİ",
		"ad_rewarded": "ÖDÜLLÜ REKLAM",
		"ad_interstitial": "GEÇİŞ REKLAMI",
		"ad_post_run": "OYUN SONU ARASI",
		"ad_place_reroll_cards": "KART YENİLEME",
		"ad_place_revive_core": "ÇEKİRDEK CANLANDIRMA",
		"ad_place_bonus_cache": "BONUS KASA",
		"ad_place_double_crystals": "2X KRİSTAL",
		"ad_place_instant_overdrive": "ANINDA AŞIRI YÜK",
		"ad_place_daily_mission_2x": "2X GÜNLÜK ÖDÜL",
		"ad_place_weekly_attempt": "HAFTALIK EK HAK",
		"ad_place_starter_drop": "BAŞLANGIÇ DESTEĞİ",
		"ad_place_supply_pod": "İKMAL KAPSÜLÜ",
		"ad_simulating": "Reklam yanıtı simüle ediliyor...",
		"ad_ready": "ÖDÜL HAZIR!",

		# Haftalık Meydan Okuma
		"weekly_badge": "HAFTALIK MEYDAN OKUMA",
		"weekly_turbo_orbit_title": "TURBO YÖRÜNGE",
		"weekly_turbo_orbit_desc": "1.65x Düşman Hızı  •  2x Kristal",
		"weekly_boss_rush_title": "BOSS AKINI",
		"weekly_boss_rush_desc": "Her 2 Dalgada Boss  •  1.5x Kristal",
		"weekly_glass_cannon_title": "CAM TOP",
		"weekly_glass_cannon_desc": "%50 Çekirdek Canı  •  +%65 Hasar",
		"weekly_hyper_crit_title": "HİPER KRİTİK",
		"weekly_hyper_crit_desc": "+%55 Kritik Şans  •  Hızlı Düşmanlar",
		"weekly_goal_fmt": "HEDEF: DALGA %d  •  EN İYİ: %d",
		"weekly_play_fmt": "OYNA (%d/%d)",
		"weekly_retry_ad": "+1 HAK (REKLAM)",
		"weekly_retry_free": "+1 HAK",
		"weekly_claim_fmt": "AL +%d",
		"weekly_claimed": "HAFTALIK TAMAMLANDI",
		"weekly_hud_badge": "HAFTALIK  •  %s",

		# Başlangıç Kartı (Reklam)
		"starter_drop_ad": "BAŞLANGIÇ KARTI (REKLAM)",
		"starter_drop_free": "ÜCRETSİZ BAŞLANGIÇ KARTI",
		"starter_drop_banner": "★ BAŞLANGIÇ DESTEĞİ: %s! ★",

		# Sınıf Ustalık Kilometre Taşları
		"mastery_progress_fmt": "USTALIK %s  •  %d/%d",
		"mastery_claim_fmt": "USTALIK +%d",
		"mastery_maxed": "★ USTA AURASI",

		# Koşu İçi Yörünge Anomalileri
		"anomaly_meteor_banner": "★ METEOR YAĞMURU! ★",
		"anomaly_meteor_hud": "METEOR YAĞMURU  •  KRİSTAL İÇİN VUR",
		"anomaly_solar_banner": "★ SOLAR FIRTINA! ★",
		"anomaly_solar_hud": "SOLAR FIRTINA  •  +%40 MERMİ HIZI",
		"anomaly_emp_banner": "★ EMP ALANI! ★",
		"anomaly_emp_hud": "EMP ALANI  •  DÜŞMANLAR YAVAŞLADI",
		"ft_meteor_shatter": "+AŞIRI YÜK!",

		# Boss Sonrası Taktik İkmal Kapsülü
		"pod_badge": "BOSS YENİLDİ",
		"pod_title": "TAKTİK İKMAL KAPSÜLÜ",
		"pod_subtitle": "KOŞU KRİSTALİ VEYA REKLAMLA 1 TAKVİYE SEÇ",
		"pod_shield_title": "+1 GEÇİCİ KALKAN",
		"pod_shield_desc": "Çekirdeğe gelen 1 darbeyi engeller (en fazla 3 yük)",
		"pod_repair_title": "TAM ÇEKİRDEK ONARIMI",
		"pod_repair_desc": "Çekirdek canını %100 yeniler (doluya yakınsa +15 Maks Can)",
		"pod_2x_title": "SONRAKİ DALGA 2X KRİSTAL",
		"pod_2x_desc": "Gelecek dalga boyunca tüm kristal kazancını ikiye katlar",
		"pod_free_ad": "ÜCRETSİZ (REKLAM)",
		"pod_free_no_ads": "ÜCRETSİZ",
		"pod_skip": "ATLA  →  GELİŞTİRMELER",
		"pod_hud_2x": "★ 2X KRİSTAL DALGASI ★",
	},
}


static func is_supported(lang: String) -> bool:
	return SUPPORTED_LANGUAGES.has(lang)


static func set_language(lang: String) -> void:
	current_language = lang if is_supported(lang) else LANG_EN


static func get_language() -> String:
	return current_language


static func t(key: String) -> String:
	var table: Dictionary = STRINGS.get(current_language, STRINGS[LANG_EN]) as Dictionary
	if table.has(key):
		return str(table[key])
	var en_table: Dictionary = STRINGS[LANG_EN] as Dictionary
	if en_table.has(key):
		return str(en_table[key])
	return key


static func tf(key: String, args: Array) -> String:
	return t(key) % args
