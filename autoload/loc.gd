extends Node
## Bilingual Localization Registry (English "en" + Arabic "ar").
## Registered as the first autoload (`Loc`) so every script, theme, and UI surface
## can resolve localized strings and react to `language_changed`.

signal language_changed(new_lang: String)

var lang: String = "en"

const STRINGS: Dictionary = {
	# --- Shared UI & Navigation ---
	"app_title": {"en": "CYBER PROPOSAL", "ar": "خطوبة السايبر"},
	"lang_toggle": {"en": "عربي", "ar": "EN"},
	"help_btn": {"en": "[?] HELP", "ar": "[؟] مساعدة"},
	"pause_btn": {"en": "[%s] PAUSE", "ar": "[%s] إيقاف"},
	"resume": {"en": "Resume", "ar": "استكمال"},
	"restart": {"en": "Restart", "ar": "إعادة"},
	"close": {"en": "Close", "ar": "إغلاق"},
	"back": {"en": "Back", "ar": "رجوع"},
	"confirm": {"en": "Confirm", "ar": "تأكيد"},
	"cancel": {"en": "Cancel", "ar": "إلغاء"},
	"wallet_tag": {"en": "WALLET", "ar": "المحفظة"},
	"earned_fmt": {"en": "EARNED %d · %d%%", "ar": "المكسب %d · %d%%"},
	"earned_simple": {"en": "EARNED %d EGP", "ar": "المكسب %d ج"},
	"pot_sync": {"en": "POT SYNC...", "ar": "جاري التحديث..."},
	"run_pot_fmt": {"en": "RUN POT %d EGP", "ar": "حصالة الجولة %d ج"},
	"proposal_clock": {"en": "Proposal: %02d:%02d", "ar": "ميعاد الخطوبة: %02d:%02d"},
	"cozy_endless": {"en": "COZY · ENDLESS", "ar": "رايق · بلا وقت"},
	"farah_sms": {"en": "● FARAH SMS", "ar": "● رسالة فرح"},
	# --- 3D Task List ---
	"tasks_title": {"en": "TASKS [T]", "ar": "المهام [T]"},
	"task_cafe": {"en": "Play Arcade at El-Sa3ada Café", "ar": "العب الأركيد في سايبر السعادة"},
	"task_earn": {"en": "Earn Outfit Cash (%d/%d EGP)", "ar": "اجمع فلوس اللبس (%d/%d ج)"},
	"task_boutique": {"en": "Buy Outfit at El-Anaqa Boutique", "ar": "اشتري طقم من بوتيك الأناقة"},
	"task_propose": {"en": "Go to Farah's Family & Propose", "ar": "روح لبيت فرح واتقدم لها"},
	"task_dealer_hidden": {"en": "??? Check dark alley behind café", "ar": "؟؟؟ شوف الزقاق اللي ورا السايبر"},
	"task_dealer_done": {"en": "Met the Back-Alley Plug!", "ar": "قابلت تاجر الزقاق السري!"},
	# --- Ace Attorney Callouts ---
	"callout_objection": {"en": "OBJECTION!", "ar": "إعتراض!"},
	"callout_hold_it": {"en": "HOLD IT!", "ar": "استنى بس!"},
	"callout_take_that": {"en": "TAKE THAT!", "ar": "خُد دي!"},
	"callout_ya_sater": {"en": "YA SATER!", "ar": "يا ساتر!"},
	# --- Back-Alley Dealer ---
	"dealer_title": {"en": "BACK-ALLEY PLUG", "ar": "تاجر الزقاق السري"},
	"dealer_espresso": {"en": "Suspicious Turkish Espresso (50 EGP)", "ar": "قهوة تركي مشبوهة (50 ج)"},
	"dealer_espresso_desc": {"en": "+25% Brawl power & +15% speed next run", "ar": "+25% قوة خناق و+15% سرعة في الجولة الجاية"},
	"dealer_dice": {"en": "Mystery Alley Dice (60 EGP)", "ar": "زهر الزقاق الغامض (60 ج)"},
	"dealer_dice_desc": {"en": "50/50 gamble: Win +140 EGP or lose 60", "ar": "رهان 50/50: تكسب 140 ج أو تخسر 60"},
	"dealer_sticker": {"en": "Fake \"Designer\" Sticker (80 EGP)", "ar": "ستيكر \"براند\" مضروب (80 ج)"},
	"dealer_sticker_desc": {"en": "+1 Formal aura & secret salon dialogue", "ar": "+1 طابع فورمال وحوار سري عند الأهل"},
	# --- Arcade ---
	"arc_unarmed": {"en": "UNARMED · BRAWL", "ar": "إيد فاضية · خناق"},
	"arc_wpn_blasters": {"en": "BLASTERS", "ar": "مسدسات ليزر"},
	"arc_wpn_sky_bow": {"en": "SKY BOW", "ar": "قوس السما"},
	"arc_wpn_rocket_lance": {"en": "ROCKET LANCE", "ar": "رمح صاروخي"},
	"arc_safe_wallet": {"en": "SAFE WALLET · %d EGP", "ar": "المحفظة الآمنة · %d ج"},
	"arc_cash_out": {"en": "[%s] CASH OUT", "ar": "[%s] اسحب الفلوس"},
}


func is_ar() -> bool:
	return lang == "ar"


func bi(en_txt: String, ar_txt: String) -> String:
	return ar_txt if lang == "ar" else en_txt


func set_lang(code: String) -> void:
	var norm: String = "ar" if code == "ar" else "en"
	if norm == lang:
		return
	lang = norm
	CyberTheme.clear_cache()
	language_changed.emit(lang)


func toggle_lang() -> String:
	set_lang("en" if lang == "ar" else "ar")
	return lang


func t(key: String, args: Array = []) -> String:
	var entry: Variant = STRINGS.get(key, null)
	var raw: String = key
	if entry is Dictionary:
		var d := entry as Dictionary
		raw = str(d.get(lang, d.get("en", key)))
	if args.is_empty():
		return raw
	return raw % args
