#!/usr/bin/env bash
set -euo pipefail

echo "=== Applying ChargeAlarm v24.0 (Universal Cross-Language Hinglish Settings Search + Direct Jump & Auto-Highlight) ==="

python3 - << 'PYEOF'
import os

# 1. Create Search, Clear & Back Material 3 Vector Drawables
DRAWABLE_DIR = "app/src/main/res/drawable"
os.makedirs(DRAWABLE_DIR, exist_ok=True)

vectors = {
    "ic_ui_search.xml": "M15.5,14h-0.79l-0.28,-0.27A6.471,6.471 0 0,0 16,9.5 6.5,6.5 0 1,0 9.5,16c1.61,0 3.09,-0.59 4.23,-1.57l0.27,0.28v0.79l5,4.99L20.49,19l-4.99,-5zm-6,0C7.01,14 5,11.99 5,9.5S7.01,5 9.5,5 14,7.01 14,9.5 11.99,14 9.5,14z",
    "ic_ui_close.xml": "M19,6.41L17.59,5 12,10.59 6.41,5 5,6.41 10.59,12 5,17.59 6.41,19 12,13.41 17.59,19 19,17.59 13.41,12z",
    "ic_ui_back.xml": "M20,11H7.83l5.59,-5.59L12,4l-8,8 8,8 1.41,-1.41L7.83,13H20v-2z",
}

for fname, path_d in vectors.items():
    xml = f"""<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp"
    android:height="24dp"
    android:viewportWidth="24"
    android:viewportHeight="24">
    <path
        android:fillColor="#FFFFFFFF"
        android:pathData="{path_d}" />
</vector>
"""
    with open(os.path.join(DRAWABLE_DIR, fname), "w", encoding="utf-8") as f:
        f.write(xml)
print("OK: Created ic_ui_search.xml, ic_ui_close.xml, ic_ui_back.xml")

# 2. Create SettingsSearchEngine.java (Offline, Zero-Lag, Hinglish + Synonyms + Fuzzy)
sse_path = "app/src/main/java/com/chargealarm/app/SettingsSearchEngine.java"
sse_code = """package com.chargealarm.app;

import android.view.View;
import android.widget.LinearLayout;
import android.widget.TextView;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;

public final class SettingsSearchEngine {

    public static class SearchEntry {
        public final String title;
        public final String subtitle;
        public final String breadcrumb;
        public final String searchBlob;
        public final int tabId;
        public final String subSectionKey;
        public final LinearLayout advContent;
        public final TextView advToggle;
        public final View targetView;
        public final boolean isSection;

        public SearchEntry(String title, String subtitle, String breadcrumb, String searchBlob,
                           int tabId, String subSectionKey, LinearLayout advContent,
                           TextView advToggle, View targetView, boolean isSection) {
            this.title = title;
            this.subtitle = subtitle;
            this.breadcrumb = breadcrumb;
            this.searchBlob = searchBlob.toLowerCase(Locale.ROOT);
            this.tabId = tabId;
            this.subSectionKey = subSectionKey;
            this.advContent = advContent;
            this.advToggle = advToggle;
            this.targetView = targetView;
            this.isSection = isSection;
        }
    }

    private static final Map<String, String> KEYWORD_BANK = new HashMap<>();
    static {
        KEYWORD_BANK.put(Prefs.TARGET_PERCENT, "target percent limit battery charge full lakshya pratishat % set slider");
        KEYWORD_BANK.put(Prefs.MONITOR_ENABLED, "target charge alarm monitor alert on off chalu band");
        KEYWORD_BANK.put(Prefs.FULL_CHARGE_ALARM, "full charge 100% alarm poora poori battery");
        KEYWORD_BANK.put(Prefs.OVERCHARGE_REMINDER, "overcharge reminder +5% extra zyada yaad");
        KEYWORD_BANK.put(Prefs.SLOW_CHARGER_ALERT, "slow charger cable adapter dheema current ma warning");
        KEYWORD_BANK.put(Prefs.COOLDOWN_ALERT_ENABLED, "cool down cooldown temperature normal thanda garm heat temp tapman");
        KEYWORD_BANK.put(Prefs.QUIET_HOURS_ENABLED, "quiet hours night raat sleep neend 11 pm 7 am silent vibration");
        KEYWORD_BANK.put(Prefs.DND_AUTO_SYNC, "dnd do not disturb sleep mode night raat auto sync silent");
        KEYWORD_BANK.put(Prefs.SILENT_DURING_CALL, "call silent phone whatsapp instagram social media sim voip ringtone awaz");
        KEYWORD_BANK.put(Prefs.RISING_VOLUME, "gradual rising volume awaz sound dheere tez");
        KEYWORD_BANK.put(Prefs.ALARM_VOLUME, "alarm volume sound awaz tej kam loud voice");
        KEYWORD_BANK.put(Prefs.REPEAT_REMINDER_ENABLED, "repeat reminder dubara baar baar yaad");
        KEYWORD_BANK.put(Prefs.REPEAT_INTERVAL_MIN, "repeat interval minute samay antaral");
        KEYWORD_BANK.put(Prefs.OVERRIDE_SILENT_MODE, "silent mode bypass override ringtone awaz sound");
        KEYWORD_BANK.put(Prefs.VIBRATE_ENABLED, "vibration vibrate kampan haptics");
        KEYWORD_BANK.put(Prefs.FLASHLIGHT_ALERT, "flashlight torch light flash chamak roshni");
        KEYWORD_BANK.put(Prefs.AUTO_STOP_MIN, "auto stop timer band samay minute");
        KEYWORD_BANK.put(Prefs.SNOOZE_MIN, "snooze delay baad me");
        KEYWORD_BANK.put(Prefs.CUSTOM_ALERTS_ENABLED, "custom percent % level milestone alag");
        KEYWORD_BANK.put(Prefs.LOW_BATTERY_ENABLED, "low battery kam battery % alert");
        KEYWORD_BANK.put(Prefs.LOW_BATTERY_PERCENT, "low battery % level kam");
        KEYWORD_BANK.put(Prefs.TEMP_WARNING_ENABLED, "overheat temperature heat garam tapman guard warning safety");
        KEYWORD_BANK.put(Prefs.TEMP_WARNING_LEVEL, "overheat temperature degree celsius heat garam tapman");
        KEYWORD_BANK.put(Prefs.ANTITHEFT_ENABLED, "anti theft antitheft chori unplug charger hatana pin security");
        KEYWORD_BANK.put(Prefs.MOTION_ALERT_ENABLED, "motion movement phone hilana chori theft sensor");
        KEYWORD_BANK.put(Prefs.INTRUDER_SELFIE_ENABLED, "intruder selfie photo camera chor face chehra");
        KEYWORD_BANK.put(Prefs.MAX_INTRUDER_SELFIES, "intruder selfie photo limit max storage");
        KEYWORD_BANK.put(Prefs.SELFIE_LOCK_SCREEN_ONLY, "lock screen selfie photo camera");
        KEYWORD_BANK.put(Prefs.ANTITHEFT_GRACE_SEC, "grace period delay unplug pin seconds samay");
        KEYWORD_BANK.put(Prefs.ANTITHEFT_UNLOCK_WITH_PHONE_LOCK, "fingerprint biometric pin unlock phone lock antitheft");
        KEYWORD_BANK.put(Prefs.SMART_NIGHT_LIMIT, "smart night limit raat sleep 80% overnight");
        KEYWORD_BANK.put(Prefs.NIGHT_LIMIT_PERCENT, "night limit percent raat 80%");
        KEYWORD_BANK.put(Prefs.MONITOR_SHOW_MV, "voltage mv millivolt volt reading");
        KEYWORD_BANK.put(Prefs.TEMP_UNIT_FAHRENHEIT, "temperature fahrenheit celsius unit tapman heat");
        KEYWORD_BANK.put(Prefs.SHOW_EXACT_WATTS, "wattage watt power decimal exact charging speed");
        KEYWORD_BANK.put(Prefs.LOCKSCREEN_WIDGET_ENABLED, "lock screen smart widget graph status");
        KEYWORD_BANK.put(Prefs.TARGET_SLIDER_LOCKED, "lock slider target hold unlock");
        KEYWORD_BANK.put(Prefs.PRE_TARGET_NOTIFY, "pre target soft notice 5% before");
        KEYWORD_BANK.put(Prefs.DARK_MODE, "dark mode light theme kala andhera night");
        KEYWORD_BANK.put(Prefs.AMOLED_BLACK, "amoled black pure dark battery save");
        KEYWORD_BANK.put(Prefs.DYNAMIC_COLOR_ENABLED, "dynamic color material you wallpaper rang theme");
        KEYWORD_BANK.put(Prefs.COMPACT_UI_MODE, "compact ui chota layout density");
        KEYWORD_BANK.put(Prefs.REDUCE_ANIMATIONS, "reduce animation speed fast kam animation");
        KEYWORD_BANK.put(Prefs.LANGUAGE, "language bhasha hindi english angrezi");
        KEYWORD_BANK.put(Prefs.APP_LOCK_ENABLED, "app lock biometric fingerprint pin security tala");
        KEYWORD_BANK.put(Prefs.VOICE_ENABLED, "voice announcement tts bolkar sound awaz speaker");
        KEYWORD_BANK.put(Prefs.VOICE_VOLUME, "voice tts volume awaz sound");
        KEYWORD_BANK.put(Prefs.VOICE_PITCH, "voice tts pitch tone");
        KEYWORD_BANK.put(Prefs.VOICE_RATE, "voice tts speed rate tezi");
        KEYWORD_BANK.put(Prefs.GUIDE_VOICE_ENABLED, "guide voice tutorial madad help");
        KEYWORD_BANK.put(Prefs.AUTO_BACKUP_ON_UNPLUG, "auto backup google drive cloud local restore json");
        KEYWORD_BANK.put(Prefs.DEVELOPER_OPTIONS_ENABLED, "developer options ram version badge technical");
        KEYWORD_BANK.put(Prefs.FAST_CHARGE_DETECTOR_ENABLED, "fast charge super charging speed watt");
        KEYWORD_BANK.put(Prefs.STANDBY_DRAIN_ENABLED, "standby drain idle discharge battery kharch");
        KEYWORD_BANK.put(Prefs.IGNORE_TINY_SESSIONS, "ignore tiny sessions history filter");
        KEYWORD_BANK.put(Prefs.MIN_SESSION_MINUTES, "min session duration minutes history");
        KEYWORD_BANK.put(Prefs.HISTORY_MAX_SESSIONS, "max history sessions limit");
    }

    private static final String[][] SYNONYMS = new String[][]{
            {"volume", "awaz", "sound", "loud", "dhwani", "tej", "आवाज़", "वॉल्यूम", "साउंड"},
            {"heat", "garam", "garm", "temp", "temperature", "tapman", "overheat", "cool", "thanda", "तापमान", "गर्म", "ओवरहीट"},
            {"theft", "chori", "chor", "antitheft", "anti-theft", "unplug", "photo", "selfie", "intruder", "motion", "चोरी", "सेल्फी", "फोटो"},
            {"night", "raat", "sleep", "neend", "dnd", "quiet", "रात", "नींद", "स्लीप"},
            {"theme", "dark", "light", "color", "colour", "rang", "amoled", "material", "थीम", "डार्क", "रंग"},
            {"language", "bhasha", "hindi", "english", "angrezi", "भाषा", "हिंदी"},
            {"lock", "tala", "pin", "fingerprint", "biometric", "password", "लॉक", "पिन", "फिंगरप्रिंट"},
            {"call", "phone", "whatsapp", "instagram", "social", "sim", "कॉल", "फ़ोन"},
            {"backup", "restore", "drive", "cloud", "save", "बैकअप", "रीस्टोर", "ड्राइव"},
            {"voice", "tts", "speak", "bolna", "guide", "tutorial", "वॉइस", "आवाज़", "बोलकर"},
            {"target", "lakshya", "limit", "full", "percent", "टारगेट", "लक्ष्य", "सीमा"},
            {"battery", "health", "mah", "capacity", "voltage", "watt", "power", "बैटरी", "हेल्थ", "वोल्टेज"},
            {"history", "chart", "graph", "report", "session", "हिस्ट्री", "चार्ट", "रिपोर्ट"},
            {"ringtone", "tone", "music", "alarm", "siren", "रिंगटोन", "अलार्म", "सायरन"}
    };

    private SettingsSearchEngine() {}

    public static String extraKeywordsFor(String prefKey, String title, String subtitle) {
        StringBuilder sb = new StringBuilder();
        if (prefKey != null && KEYWORD_BANK.containsKey(prefKey)) {
            sb.append(KEYWORD_BANK.get(prefKey)).append(' ');
        }
        String combined = ((title != null ? title : "") + " " + (subtitle != null ? subtitle : ""))
                .toLowerCase(Locale.ROOT);
        for (String[] group : SYNONYMS) {
            boolean hit = false;
            for (String w : group) {
                if (combined.contains(w)) {
                    hit = true;
                    break;
                }
            }
            if (hit) {
                for (String w : group) sb.append(w).append(' ');
            }
        }
        return sb.toString();
    }

    public static List<SearchEntry> search(List<SearchEntry> index, String rawQuery) {
        List<SearchEntry> results = new ArrayList<>();
        if (index == null || rawQuery == null) return results;
        String q = rawQuery.trim().toLowerCase(Locale.ROOT);
        if (q.isEmpty()) return results;

        String[] tokens = q.split("\\s+");
        List<Scored> scored = new ArrayList<>();

        for (SearchEntry e : index) {
            String tLower = e.title.toLowerCase(Locale.ROOT);
            String sLower = e.subtitle != null ? e.subtitle.toLowerCase(Locale.ROOT) : "";
            int score = 0;

            if (tLower.equals(q)) score += 100;
            else if (tLower.startsWith(q)) score += 70;
            else if (tLower.contains(q)) score += 50;
            else if (sLower.contains(q)) score += 35;
            else if (e.searchBlob.contains(q)) score += 25;

            boolean allTokensMatched = true;
            for (String tok : tokens) {
                if (tok.isEmpty()) continue;
                if (tLower.contains(tok)) {
                    score += 20;
                } else if (sLower.contains(tok)) {
                    score += 12;
                } else if (e.searchBlob.contains(tok)) {
                    score += 10;
                } else if (tok.length() >= 4 && fuzzyWordMatch(e.searchBlob, tok)) {
                    score += 6;
                } else {
                    allTokensMatched = false;
                    break;
                }
            }
            if (allTokensMatched && score > 0) {
                if (!e.isSection) score += 4;
                scored.add(new Scored(e, score));
            }
        }

        java.util.Collections.sort(scored, (a, b) -> Integer.compare(b.score, a.score));
        int limit = Math.min(35, scored.size());
        for (int i = 0; i < limit; i++) {
            results.add(scored.get(i).entry);
        }
        return results;
    }

    private static boolean fuzzyWordMatch(String blob, String token) {
        String[] words = blob.split("[^\\p{L}\\p{N}%+]+");
        for (String w : words) {
            if (w.length() < 3) continue;
            if (Math.abs(w.length() - token.length()) <= 1 && editDistAtMost1(w, token)) {
                return true;
            }
        }
        return false;
    }

    private static boolean editDistAtMost1(String a, String b) {
        int la = a.length(), lb = b.length();
        if (Math.abs(la - lb) > 1) return false;
        int i = 0, j = 0, diffs = 0;
        while (i < la && j < lb) {
            if (a.charAt(i) == b.charAt(j)) {
                i++;
                j++;
            } else {
                diffs++;
                if (diffs > 1) return false;
                if (la > lb) i++;
                else if (lb > la) j++;
                else { i++; j++; }
            }
        }
        if (i < la || j < lb) diffs++;
        return diffs <= 1;
    }

    private static class Scored {
        final SearchEntry entry;
        final int score;
        Scored(SearchEntry e, int s) { entry = e; score = s; }
    }
}
"""
with open(sse_path, "w", encoding="utf-8") as f:
    f.write(sse_code)
print("OK: Created SettingsSearchEngine.java")

# 3. MainActivity.java — Top Search Icon, Full-Screen Search UI, Auto-Indexer, Direct Jump & 1.6s Highlight
ma_path = "app/src/main/java/com/chargealarm/app/MainActivity.java"
with open(ma_path, "r", encoding="utf-8") as f:
    ma = f.read()

fields_anchor = "    private ScrollView monitorMainScroll;"
search_fields = """    private ScrollView monitorMainScroll;
    private FrameLayout rootHostFrame;
    private LinearLayout searchOverlay;
    private EditText searchInputBox;
    private LinearLayout searchResultsCol;
    private LinearLayout searchQuickChipsCol;
    private final java.util.List<SettingsSearchEngine.SearchEntry> searchIndex = new java.util.ArrayList<>();"""
assert fields_anchor in ma, "monitorMainScroll field anchor not found"
ma = ma.replace(fields_anchor, search_fields, 1)

back_anchor = """            public void handleOnBackPressed() {
                if (activeSubPageCloseAction != null) {"""
back_new = """            public void handleOnBackPressed() {
                if (searchOverlay != null && searchOverlay.getVisibility() == View.VISIBLE) {
                    closeSearchOverlay();
                    return;
                }
                if (activeSubPageCloseAction != null) {"""
assert back_anchor in ma, "handleOnBackPressed anchor not found"
ma = ma.replace(back_anchor, back_new, 1)

topbar_anchor = """        statusPill = null;

        topProfileAvatar = createCircularAvatarView(dp(38));"""
topbar_new = """        statusPill = null;

        ImageView topSearchBtn = new ImageView(this);
        topSearchBtn.setImageResource(R.drawable.ic_ui_search);
        topSearchBtn.setColorFilter(textPrimary);
        topSearchBtn.setPadding(dp(9), dp(9), dp(9), dp(9));
        topSearchBtn.setContentDescription(tr("सेटिंग्स खोजें", "Search Settings"));
        GradientDrawable tsBg = new GradientDrawable();
        tsBg.setShape(GradientDrawable.OVAL);
        tsBg.setColor(bgCard);
        tsBg.setStroke(dp(1), strokeClr);
        topSearchBtn.setBackground(tsBg);
        topSearchBtn.setOnClickListener(v -> openSearchOverlay());
        LinearLayout.LayoutParams tsLp = new LinearLayout.LayoutParams(dp(38), dp(38));
        tsLp.leftMargin = dp(8);
        topBar.addView(topSearchBtn, tsLp);

        topProfileAvatar = createCircularAvatarView(dp(38));"""
assert topbar_anchor in ma, "topBar avatar anchor not found"
ma = ma.replace(topbar_anchor, topbar_new, 1)

setcontent_anchor = "        setContentView(shell);"
setcontent_new = """        rootHostFrame = new FrameLayout(this);
        rootHostFrame.addView(shell, new FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT));
        buildSearchOverlay();
        rootHostFrame.addView(searchOverlay, new FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT));
        indexAllSettings();
        setContentView(rootHostFrame);"""
assert setcontent_anchor in ma, "setContentView(shell) anchor not found"
ma = ma.replace(setcontent_anchor, setcontent_new, 1)

insets_anchor = "            nav.setPadding(0, 0, 0, sb.bottom);"
insets_new = """            nav.setPadding(0, 0, 0, sb.bottom);
            if (searchOverlay != null) {
                searchOverlay.setPadding(0, sb.top, 0, sb.bottom);
            }"""
assert insets_anchor in ma, "insets nav anchor not found"
ma = ma.replace(insets_anchor, insets_new, 1)

sw_anchor = """        row.addView(sw);
        parent.addView(row);"""
sw_new = """        row.addView(sw);
        row.setTag(new String[]{"SEARCH_ITEM", title, sub != null ? sub : "", key != null ? key : ""});
        parent.addView(row);"""
assert sw_anchor in ma, "addSwitchRow tag anchor not found"
ma = ma.replace(sw_anchor, sw_new, 1)

sl1_anchor = "        attachHoldToUnlock(lockPill, slider, null, false);\n    }\n\n    private MaterialButton makePillOutlinedButton"
sl1_new = """        row.setTag(new String[]{"SEARCH_ITEM", label, tr("स्लाइडर सेटिंग", "Slider setting"), key != null ? key : ""});
        attachHoldToUnlock(lockPill, slider, null, false);
    }

    private MaterialButton makePillOutlinedButton"""
assert sl1_anchor in ma, "addSliderRow tag anchor not found"
ma = ma.replace(sl1_anchor, sl1_new, 1)

sl2_anchor = "        parent.addView(slider);\n        attachHoldToUnlock(lockPill, slider, null, false);\n    }\n\n    private TextView makeQuickChip"
sl2_new = """        row.setTag(new String[]{"SEARCH_ITEM", title, tr("प्रतिशत सीमा स्लाइडर", "Percentage slider"), prefKey != null ? prefKey : ""});
        parent.addView(slider);
        attachHoldToUnlock(lockPill, slider, null, false);
    }

    private TextView makeQuickChip"""
assert sl2_anchor in ma, "addRangePercentSliderRow tag anchor not found"
ma = ma.replace(sl2_anchor, sl2_new, 1)

sl3_anchor = "        parent.addView(slider);\n        attachHoldToUnlock(lockPill, slider, null, false);\n    }\n\n    private void startDirectGoogleDriveBackup"
sl3_new = """        row.setTag(new String[]{"SEARCH_ITEM", title, tr("मान स्लाइडर", "Value slider"), prefKey != null ? prefKey : ""});
        parent.addView(slider);
        attachHoldToUnlock(lockPill, slider, null, false);
    }

    private void startDirectGoogleDriveBackup"""
assert sl3_anchor in ma, "addIntStepSliderRow tag anchor not found"
ma = ma.replace(sl3_anchor, sl3_new, 1)

sl4_anchor = "        parent.addView(slider);\n        attachHoldToUnlock(lockPill, slider, null, false);\n    }\n\n    private LinearLayout findCollapsibleInner"
sl4_new = """        row.setTag(new String[]{"SEARCH_ITEM", title, tr("प्रतिशत स्लाइडर", "Percent slider"), prefKey != null ? prefKey : ""});
        parent.addView(slider);
        attachHoldToUnlock(lockPill, slider, null, false);
    }

    private LinearLayout findCollapsibleInner"""
assert sl4_anchor in ma, "addPercentSliderRow tag anchor not found"
ma = ma.replace(sl4_anchor, sl4_new, 1)

adv_anchor = "        wrap.addView(content, clp);"
adv_new = """        content.setTag(toggle);
        wrap.setTag("SEARCH_ADV_WRAP");
        wrap.addView(content, clp);"""
assert adv_anchor in ma, "addAdvancedDrawer tag anchor not found"
ma = ma.replace(adv_anchor, adv_new, 1)

tgt_anchor = '        attachHoldToUnlock(targetLockBtn, targetSlider, Prefs.TARGET_SLIDER_LOCKED, true, minus1, plus1);'
tgt_new = tgt_anchor + '\n        targetCard.setTag(new String[]{"SEARCH_ITEM", tr("टारगेट चार्ज % स्लाइडर", "Target Charge % Slider"), tr("बैटरी चार्ज अलार्म लक्ष्य प्रतिशत सेट करें", "Set target battery charge alarm percentage"), Prefs.TARGET_PERCENT});'
assert tgt_anchor in ma, "targetCard tag anchor not found"
ma = ma.replace(tgt_anchor, tgt_new, 1)

sec_tag_anchor = '            subSectionOpeners.put(sectionKey, () -> openAction.run(false));'
sec_tag_new = '            card.setTag(sectionKey);\n' + sec_tag_anchor
assert sec_tag_anchor in ma, "subSectionOpeners.put anchor not found"
ma = ma.replace(sec_tag_anchor, sec_tag_new, 1)

end_anchor = """        } catch (Exception ignored) {}
    }
}"""
assert end_anchor in ma, "MainActivity closing anchor not found"

search_methods = """
    // =========================================================================
    // UNIVERSAL CROSS-LANGUAGE SETTINGS SEARCH (v24.0)
    // =========================================================================
    private void buildSearchOverlay() {
        searchOverlay = new LinearLayout(this);
        searchOverlay.setOrientation(LinearLayout.VERTICAL);
        searchOverlay.setBackgroundColor(bgMain);
        searchOverlay.setVisibility(View.GONE);
        searchOverlay.setClickable(true);
        searchOverlay.setZ(dp(40));

        LinearLayout searchBar = new LinearLayout(this);
        searchBar.setOrientation(LinearLayout.HORIZONTAL);
        searchBar.setGravity(Gravity.CENTER_VERTICAL);
        searchBar.setPadding(dp(8), dp(6), dp(8), dp(6));
        GradientDrawable sbBg = new GradientDrawable();
        sbBg.setColor(bgCard);
        sbBg.setCornerRadius(dp(24));
        sbBg.setStroke(dp(1), strokeClr);
        searchBar.setBackground(sbBg);
        LinearLayout.LayoutParams sbLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        sbLp.setMargins(dp(14), dp(10), dp(14), dp(8));

        ImageView backBtn = new ImageView(this);
        backBtn.setImageResource(R.drawable.ic_ui_back);
        backBtn.setColorFilter(textPrimary);
        backBtn.setPadding(dp(8), dp(8), dp(8), dp(8));
        backBtn.setOnClickListener(v -> closeSearchOverlay());
        searchBar.addView(backBtn, new LinearLayout.LayoutParams(dp(38), dp(38)));

        searchInputBox = new EditText(this);
        searchInputBox.setHint(tr("सेटिंग्स खोजें (हिंदी, English या Hinglish)...",
                "Search settings (English, Hindi or Hinglish)..."));
        searchInputBox.setHintTextColor(textSub);
        searchInputBox.setTextColor(textPrimary);
        searchInputBox.setTextSize(14.5f);
        searchInputBox.setBackground(null);
        searchInputBox.setSingleLine(true);
        searchInputBox.setImeOptions(android.view.inputmethod.EditorInfo.IME_ACTION_SEARCH);
        searchInputBox.setPadding(dp(6), dp(6), dp(6), dp(6));
        searchBar.addView(searchInputBox, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

        ImageView clearBtn = new ImageView(this);
        clearBtn.setImageResource(R.drawable.ic_ui_close);
        clearBtn.setColorFilter(textSub);
        clearBtn.setPadding(dp(8), dp(8), dp(8), dp(8));
        clearBtn.setVisibility(View.GONE);
        clearBtn.setOnClickListener(v -> searchInputBox.setText(""));
        searchBar.addView(clearBtn, new LinearLayout.LayoutParams(dp(36), dp(36)));

        searchOverlay.addView(searchBar, sbLp);

        ScrollView sv = new ScrollView(this);
        sv.setClipToPadding(false);
        LinearLayout body = new LinearLayout(this);
        body.setOrientation(LinearLayout.VERTICAL);
        body.setPadding(dp(14), dp(4), dp(14), dp(28));

        searchQuickChipsCol = new LinearLayout(this);
        searchQuickChipsCol.setOrientation(LinearLayout.VERTICAL);
        TextView qTitle = new TextView(this);
        qTitle.setText(tr("त्वरित सुझाव (Quick Suggestions)", "Quick Suggestions"));
        qTitle.setTextSize(12f);
        qTitle.setTypeface(Typeface.DEFAULT_BOLD);
        qTitle.setTextColor(textSub);
        qTitle.setPadding(dp(4), dp(4), dp(4), dp(8));
        searchQuickChipsCol.addView(qTitle);

        String[][] quickItems = new String[][]{
                {tr("टारगेट", "Target"), "target"},
                {tr("वॉल्यूम / आवाज़", "Volume"), "volume"},
                {"DND", "dnd"},
                {tr("ऐप लॉक", "App Lock"), "app lock"},
                {tr("थीम / डार्क मोड", "Theme"), "theme"},
                {tr("कॉल साइलेंट", "Call Silent"), "call"},
                {tr("बैकअप / Drive", "Backup"), "backup"},
                {tr("ओवरहीट / तापमान", "Temperature"), "heat"},
                {tr("एंटी-थेफ्ट / सेल्फी", "Anti-Theft"), "theft"},
        };

        LinearLayout chipRow = null;
        for (int i = 0; i < quickItems.length; i++) {
            if (i % 3 == 0) {
                chipRow = new LinearLayout(this);
                chipRow.setOrientation(LinearLayout.HORIZONTAL);
                LinearLayout.LayoutParams crLp = new LinearLayout.LayoutParams(
                        LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
                crLp.bottomMargin = dp(8);
                searchQuickChipsCol.addView(chipRow, crLp);
            }
            final String qWord = quickItems[i][1];
            TextView chip = makeQuickChip(quickItems[i][0], v -> {
                searchInputBox.setText(qWord);
                searchInputBox.setSelection(qWord.length());
            });
            chip.setTextSize(12f);
            chip.setPadding(dp(12), dp(8), dp(12), dp(8));
            chipRow.addView(chip);
        }
        body.addView(searchQuickChipsCol);

        searchResultsCol = new LinearLayout(this);
        searchResultsCol.setOrientation(LinearLayout.VERTICAL);
        body.addView(searchResultsCol);

        sv.addView(body);
        searchOverlay.addView(sv, new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, 0, 1f));

        searchInputBox.addTextChangedListener(new android.text.TextWatcher() {
            @Override public void beforeTextChanged(CharSequence s, int start, int count, int after) {}
            @Override public void onTextChanged(CharSequence s, int start, int before, int count) {}
            @Override public void afterTextChanged(android.text.Editable s) {
                String q = s != null ? s.toString() : "";
                clearBtn.setVisibility(q.trim().isEmpty() ? View.GONE : View.VISIBLE);
                renderSearchResults(q);
            }
        });
    }

    private void openSearchOverlay() {
        if (searchOverlay == null) return;
        searchOverlay.setVisibility(View.VISIBLE);
        searchOverlay.setAlpha(0f);
        searchOverlay.animate().alpha(1f).setDuration(140).start();
        renderSearchResults(searchInputBox != null ? searchInputBox.getText().toString() : "");
        if (searchInputBox != null) {
            searchInputBox.requestFocus();
            searchInputBox.postDelayed(() -> {
                try {
                    android.view.inputmethod.InputMethodManager imm =
                            (android.view.inputmethod.InputMethodManager) getSystemService(Context.INPUT_METHOD_SERVICE);
                    if (imm != null) imm.showSoftInput(searchInputBox, android.view.inputmethod.InputMethodManager.SHOW_IMPLICIT);
                } catch (Throwable ignored) {}
            }, 60);
        }
    }

    private void closeSearchOverlay() {
        if (searchOverlay == null) return;
        try {
            android.view.inputmethod.InputMethodManager imm =
                    (android.view.inputmethod.InputMethodManager) getSystemService(Context.INPUT_METHOD_SERVICE);
            if (imm != null && searchInputBox != null) {
                imm.hideSoftInputFromWindow(searchInputBox.getWindowToken(), 0);
            }
        } catch (Throwable ignored) {}
        searchOverlay.setVisibility(View.GONE);
    }

    private void renderSearchResults(String rawQuery) {
        if (searchResultsCol == null || searchQuickChipsCol == null) return;
        searchResultsCol.removeAllViews();
        String q = rawQuery != null ? rawQuery.trim() : "";
        if (q.isEmpty()) {
            searchQuickChipsCol.setVisibility(View.VISIBLE);
            return;
        }
        searchQuickChipsCol.setVisibility(View.GONE);
        java.util.List<SettingsSearchEngine.SearchEntry> matches = SettingsSearchEngine.search(searchIndex, q);
        if (matches.isEmpty()) {
            TextView empty = new TextView(this);
            empty.setText(tr("कोई सेटिंग नहीं मिली — कोई अन्य शब्द या आसान कीवर्ड लिखकर देखें",
                    "No matching settings found — try another keyword"));
            empty.setTextSize(13.5f);
            empty.setTextColor(textSub);
            empty.setGravity(Gravity.CENTER);
            empty.setPadding(dp(16), dp(36), dp(16), dp(16));
            searchResultsCol.addView(empty);
            return;
        }
        for (SettingsSearchEngine.SearchEntry entry : matches) {
            LinearLayout card = addCard(searchResultsCol, dp(14), dp(12), dp(10));
            TextView pathTv = new TextView(this);
            pathTv.setText(entry.breadcrumb);
            pathTv.setTextSize(10.5f);
            pathTv.setTypeface(Typeface.DEFAULT_BOLD);
            pathTv.setTextColor(accentPrimary);
            card.addView(pathTv);

            TextView titleTv = new TextView(this);
            titleTv.setText(entry.title);
            titleTv.setTextSize(15f);
            titleTv.setTypeface(Typeface.DEFAULT_BOLD);
            titleTv.setTextColor(textPrimary);
            titleTv.setPadding(0, dp(2), 0, 0);
            card.addView(titleTv);

            if (entry.subtitle != null && !entry.subtitle.isEmpty()) {
                TextView subTv = new TextView(this);
                subTv.setText(entry.subtitle);
                subTv.setTextSize(12f);
                subTv.setTextColor(textSub);
                subTv.setPadding(0, dp(2), 0, 0);
                card.addView(subTv);
            }
            card.setClickable(true);
            card.setFocusable(true);
            card.setOnClickListener(v -> jumpToSearchEntry(entry));
        }
    }

    private void jumpToSearchEntry(SettingsSearchEngine.SearchEntry entry) {
        closeSearchOverlay();
        if (entry.tabId == R.id.nav_settings) {
            if (currentTabId != R.id.nav_settings) openSettingsTab();
        } else if (bottomNavView != null && currentTabId != entry.tabId) {
            bottomNavView.setSelectedItemId(entry.tabId);
        }
        if (entry.subSectionKey != null) {
            Runnable opener = subSectionOpeners.get(entry.subSectionKey);
            if (opener != null) opener.run();
        } else if (activeSubPageCloseAction != null) {
            activeSubPageCloseAction.run();
        }
        if (entry.advContent != null && entry.advContent.getVisibility() != View.VISIBLE) {
            entry.advContent.setVisibility(View.VISIBLE);
            if (entry.advToggle != null) {
                entry.advToggle.setText(tr("एडवांस सेटिंग्स  ▴", "Advanced Settings  ▴"));
            }
        }
        final ScrollView sv = tabScrollViews.get(entry.tabId);
        if (sv != null && entry.targetView != null) {
            sv.postDelayed(() -> {
                try {
                    android.graphics.Rect rect = new android.graphics.Rect();
                    entry.targetView.getDrawingRect(rect);
                    sv.offsetDescendantRectToMyCoords(entry.targetView, rect);
                    int targetY = Math.max(0, rect.top - dp(40));
                    sv.smoothScrollTo(0, targetY);
                    highlightTargetView(entry.targetView);
                } catch (Throwable ignored) {}
            }, 140);
        }
    }

    private void highlightTargetView(View target) {
        if (target == null) return;
        try {
            final android.graphics.drawable.Drawable origBg = target.getBackground();
            GradientDrawable glow = new GradientDrawable();
            glow.setCornerRadius(dp(14));
            glow.setColor(primaryContainer);
            glow.setStroke(dp(2), accentPrimary);
            target.setBackground(glow);
            target.postDelayed(() -> {
                try {
                    target.setBackground(origBg);
                } catch (Throwable ignored) {}
            }, 1600);
        } catch (Throwable ignored) {}
    }

    private void indexAllSettings() {
        searchIndex.clear();
        indexTabTree(tabMonitor, R.id.nav_monitor, tr("मॉनिटर", "Monitor"));
        indexTabTree(tabAlarms, R.id.nav_alarms, tr("अलार्म", "Alarms"));
        indexTabTree(tabSafety, R.id.nav_safety, tr("सुरक्षा", "Safety"));
        indexTabTree(tabHistory, R.id.nav_history, tr("हिस्ट्री", "History"));
        indexTabTree(tabSettings, R.id.nav_settings, tr("प्रोफ़ाइल और सेटिंग्स", "Profile & Settings"));
    }

    private void indexTabTree(View root, int tabId, String tabName) {
        if (root == null) return;
        walkAndIndex(root, tabId, tabName, null, null, null, null);
    }

    private void walkAndIndex(View v, int tabId, String tabName, String subSecKey, String subSecTitle,
                              LinearLayout advContent, TextView advToggle) {
        if (v == null) return;

        String curSubKey = subSecKey;
        String curSubTitle = subSecTitle;
        LinearLayout cardInner = findCollapsibleInner(v);
        if (cardInner != null) {
            View hdr = cardInner.getChildAt(0);
            String title = extractCardTitle(hdr);
            if (!title.isEmpty()) {
                curSubTitle = title;
                if (cardInner.getTag() instanceof String && ((String) cardInner.getTag()).startsWith(tabId + "::")) {
                    curSubKey = (String) cardInner.getTag();
                } else if (v.getTag() instanceof String && ((String) v.getTag()).startsWith(tabId + "::")) {
                    curSubKey = (String) v.getTag();
                }
                String extra = SettingsSearchEngine.extraKeywordsFor(null, title, "");
                searchIndex.add(new SettingsSearchEngine.SearchEntry(
                        title,
                        tr("सेक्शन खोलें", "Open section"),
                        tabName,
                        title + " " + tabName + " " + extra,
                        tabId, curSubKey, null, null, v, true
                ));
            }
        }

        LinearLayout curAdvContent = advContent;
        TextView curAdvToggle = advToggle;
        if (v instanceof LinearLayout && v.getTag() instanceof TextView) {
            curAdvContent = (LinearLayout) v;
            curAdvToggle = (TextView) v.getTag();
        }

        if (v.getTag() instanceof String[]) {
            String[] meta = (String[]) v.getTag();
            if (meta.length >= 4 && "SEARCH_ITEM".equals(meta[0])) {
                String title = meta[1];
                String sub = meta[2];
                String prefKey = meta[3];
                StringBuilder path = new StringBuilder(tabName);
                if (curSubTitle != null && !curSubTitle.isEmpty()) path.append(" > ").append(curSubTitle);
                if (curAdvContent != null) path.append(" > ").append(tr("एडवांस सेटिंग्स", "Advanced Settings"));
                String extra = SettingsSearchEngine.extraKeywordsFor(prefKey, title, sub);
                searchIndex.add(new SettingsSearchEngine.SearchEntry(
                        title, sub, path.toString(),
                        title + " " + sub + " " + path + " " + extra,
                        tabId, curSubKey, curAdvContent, curAdvToggle, v, false
                ));
            }
        } else if (v instanceof MaterialButton) {
            CharSequence txt = ((MaterialButton) v).getText();
            if (txt != null && txt.length() > 1) {
                String title = txt.toString().trim();
                StringBuilder path = new StringBuilder(tabName);
                if (curSubTitle != null && !curSubTitle.isEmpty()) path.append(" > ").append(curSubTitle);
                if (curAdvContent != null) path.append(" > ").append(tr("एडवांस सेटिंग्स", "Advanced Settings"));
                String extra = SettingsSearchEngine.extraKeywordsFor(null, title, "");
                searchIndex.add(new SettingsSearchEngine.SearchEntry(
                        title, tr("बटन / विकल्प", "Action / Option"), path.toString(),
                        title + " " + path + " " + extra,
                        tabId, curSubKey, curAdvContent, curAdvToggle, v, false
                ));
            }
        }

        if (v instanceof android.view.ViewGroup) {
            android.view.ViewGroup vg = (android.view.ViewGroup) v;
            for (int i = 0; i < vg.getChildCount(); i++) {
                walkAndIndex(vg.getChildAt(i), tabId, tabName, curSubKey, curSubTitle, curAdvContent, curAdvToggle);
            }
        }
    }
"""

ma = ma.replace(end_anchor, """        } catch (Exception ignored) {}
    }
""" + search_methods + "\n}\n", 1)

with open(ma_path, "w", encoding="utf-8") as f:
    f.write(ma)
print("OK: MainActivity.java updated with Universal Settings Search")

# 4. Bump version to v24.0 (versionCode 32)
bg_path = "app/build.gradle"
with open(bg_path, "r", encoding="utf-8") as f:
    bg = f.read()
bg = bg.replace("versionCode 31", "versionCode 32").replace("versionName '23.2'", "versionName '24.0'")
with open(bg_path, "w", encoding="utf-8") as f:
    f.write(bg)

app_path = "app/src/main/java/com/chargealarm/app/ChargeAlarmApp.java"
with open(app_path, "r", encoding="utf-8") as f:
    app_src = f.read()
app_src = app_src.replace('pw.println("ChargeAlarm v23.2 Crash Report");', 'pw.println("ChargeAlarm v24.0 Crash Report");')
with open(app_path, "w", encoding="utf-8") as f:
    f.write(app_src)

print("OK: Bumped to v24.0 (versionCode 32)")
PYEOF
