package com.chargealarm.app;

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
        KEYWORD_BANK.put(Prefs.QUIET_AUTO_SYNC_DND, "dnd do not disturb sleep mode night raat auto sync silent");
        KEYWORD_BANK.put(Prefs.SILENT_DURING_CALL, "call silent phone whatsapp instagram social media sim voip ringtone awaz");
        KEYWORD_BANK.put(Prefs.RISING_VOLUME, "gradual rising volume awaz sound dheere tez");
        KEYWORD_BANK.put(Prefs.ALARM_VOLUME, "alarm volume sound awaz tej kam loud voice");
        KEYWORD_BANK.put(Prefs.REPEAT_REMINDER_ENABLED, "repeat reminder dubara baar baar yaad");
        KEYWORD_BANK.put(Prefs.REPEAT_INTERVAL_MIN, "repeat interval minute samay antaral");
        KEYWORD_BANK.put(Prefs.OVERRIDE_SILENT_MODE, "silent mode bypass override ringtone awaz sound");
        KEYWORD_BANK.put(Prefs.VIBRATE_ENABLED, "vibration vibrate kampan haptics");
        KEYWORD_BANK.put(Prefs.FLASHLIGHT_ENABLED, "flashlight torch light flash chamak roshni");
        KEYWORD_BANK.put(Prefs.AUTO_STOP_SECONDS, "auto stop timer band samay minute");
        KEYWORD_BANK.put(Prefs.SNOOZE_MINUTES, "snooze delay baad me");
        KEYWORD_BANK.put(Prefs.CUSTOM_ALERTS_ENABLED, "custom percent % level milestone alag");
        KEYWORD_BANK.put(Prefs.LOW_BATTERY_ENABLED, "low battery kam battery % alert");
        KEYWORD_BANK.put(Prefs.LOW_BATTERY_PERCENT, "low battery % level kam");
        KEYWORD_BANK.put(Prefs.TEMP_WARNING_ENABLED, "overheat temperature heat garam tapman guard warning safety");
        KEYWORD_BANK.put(Prefs.TEMP_WARNING_LEVEL, "overheat temperature degree celsius heat garam tapman");
        KEYWORD_BANK.put(Prefs.ANTITHEFT_ENABLED, "anti theft antitheft chori unplug charger hatana pin security");
        KEYWORD_BANK.put(Prefs.MOTION_ALARM_ENABLED, "motion movement phone hilana chori theft sensor");
        KEYWORD_BANK.put(Prefs.INTRUDER_SELFIE_ENABLED, "intruder selfie photo camera chor face chehra");
        KEYWORD_BANK.put(Prefs.MAX_INTRUDER_PHOTOS, "intruder selfie photo limit max storage");
        KEYWORD_BANK.put(Prefs.GUARD_ONLY_WHEN_LOCKED, "lock screen selfie photo camera");
        KEYWORD_BANK.put(Prefs.AUTO_DISARM_ON_TARGET, "auto disarm target full charge stop security alarm antitheft motion public guard chori band hatana टारगेट फुल सुरक्षा अलर्ट ऑटो बंद एंटी थेफ्ट मोशन");
        KEYWORD_BANK.put(Prefs.PUBLIC_GUARD_ACTIVE, "public guard mode outdoor bahar safety security antitheft motion chori quick settings tile notification shade पब्लिक गार्ड मोड बाहरी सुरक्षा एंटी थेफ्ट मोशन क्विक सेटिंग्स टाइल");
        KEYWORD_BANK.put(Prefs.THEME_MODE, "theme mode system light dark night appearance color थीम मोड सिस्टम लाइट डार्क");
        KEYWORD_BANK.put(Prefs.AUTO_OPEN_MODE, "auto open mode lock screen background popup interrupt game call payment ऑटो ओपन लॉक स्क्रीन बैकग्राउंड");
        KEYWORD_BANK.put(Prefs.MEDIA_AUDIO_MODE, "media ducking video youtube music reels game audio etiquette silent मीडिया डकिंग वीडियो ऑडियो");
        KEYWORD_BANK.put(Prefs.SILENT_RESPECT_GENERAL_ALERTS, "silent mode vibrate general alerts quiet respect साइलेंट वाइब्रेट सामान्य अलर्ट");
        KEYWORD_BANK.put(Prefs.SESSION_MUTED, "mute this session pause silence shant म्यूट सेशन शांत");
        KEYWORD_BANK.put(Prefs.TEST_SAFE_VOLUME, "test safe volume low preview office night टेस्ट कम आवाज़ सुरक्षित प्रीव्यू");
        KEYWORD_BANK.put(Prefs.MOTION_GRACE_SECONDS, "motion grace delay countdown false alarm vibration filter मोशन ग्रेस डिले काउंटडाउन");
        KEYWORD_BANK.put(Prefs.SLIDER_LOCK_MODE, "slider lock hold to unlock home target all off स्लाइडर लॉक होल्ड अनलॉक");
        KEYWORD_BANK.put(Prefs.INTRUDER_WRONG_LIMIT, "intruder selfie wrong pin attempt limit threshold इंट्रूडर सेल्फी गलत प्रयास सीमा");
        KEYWORD_BANK.put(Prefs.INTRUDER_AUTO_CLEAN_DAYS, "intruder selfie auto cleanup delete old days 7 30 never ऑटो क्लीनअप पुरानी सेल्फी");
        KEYWORD_BANK.put(Prefs.APP_LOCK_TIMEOUT_MODE, "app lock relock timeout immediate 1 min 5 min device lock ऐप लॉक री-लॉक समय");
        KEYWORD_BANK.put(Prefs.ACTIVE_PROFILE_PRESET, "preset home mode public travel night quiet custom profile प्रीसेट होम मोड पब्लिक नाइट कस्टम");
        KEYWORD_BANK.put(Prefs.ANTITHEFT_GRACE_SECONDS, "grace period delay unplug pin seconds samay");
        KEYWORD_BANK.put(Prefs.USE_DEVICE_LOCK, "fingerprint biometric pin unlock phone lock antitheft");
        KEYWORD_BANK.put(Prefs.SMART_NIGHT_LIMIT, "smart night limit raat sleep 80% overnight");
        KEYWORD_BANK.put(Prefs.NIGHT_LIMIT_PERCENT, "night limit percent raat 80%");
        KEYWORD_BANK.put(Prefs.MONITOR_SHOW_MV, "voltage mv millivolt volt reading");
        KEYWORD_BANK.put(Prefs.TEMP_UNIT_FAHRENHEIT, "temperature fahrenheit celsius unit tapman heat");
        KEYWORD_BANK.put(Prefs.SHOW_EXACT_WATTS, "wattage watt power decimal exact charging speed");
        KEYWORD_BANK.put(Prefs.LOCKSCREEN_WIDGET_ENABLED, "lock screen smart widget graph status");
        KEYWORD_BANK.put(Prefs.TARGET_SLIDER_LOCKED, "lock slider target hold unlock");
        KEYWORD_BANK.put(Prefs.PRE_TARGET_NOTIFY, "pre target soft notice 5% before");
        KEYWORD_BANK.put(Prefs.DARK_MODE, "dark mode light theme kala andhera night");
        KEYWORD_BANK.put(Prefs.AMOLED_DARK_MODE, "amoled black pure dark battery save");
        KEYWORD_BANK.put(Prefs.DYNAMIC_COLOR_ENABLED, "dynamic color material you wallpaper rang theme");
        KEYWORD_BANK.put(Prefs.COMPACT_UI_MODE, "compact ui chota layout density");
        KEYWORD_BANK.put(Prefs.REDUCE_ANIMATIONS, "reduce animation speed fast kam animation");
        KEYWORD_BANK.put(Prefs.APP_LANG, "language bhasha hindi english angrezi");
        KEYWORD_BANK.put(Prefs.APP_LOCK_ENABLED, "app lock biometric fingerprint pin security tala");
        KEYWORD_BANK.put(Prefs.VOICE_ANNOUNCE_ENABLED, "voice announcement tts bolkar sound awaz speaker");
        KEYWORD_BANK.put(Prefs.VOICE_VOLUME, "voice tts volume awaz sound");
        KEYWORD_BANK.put(Prefs.TTS_PITCH_PCT, "voice tts pitch tone");
        KEYWORD_BANK.put(Prefs.TTS_SPEED_PCT, "voice tts speed rate tezi");
        KEYWORD_BANK.put(Prefs.GUIDED_MODE_ENABLED, "guide voice tutorial madad help");
        KEYWORD_BANK.put(Prefs.AUTO_CLOUD_SYNC, "auto backup google drive cloud local restore json");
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
        if (prefKey != null && prefKey.startsWith(Prefs.ALERT_MODE_PREFIX)) {
            sb.append("alert mode tts voice speech announcement only alarm both bolna awaz sound ringtone केवल अलार्म वॉइस दोनों ").append(' ');
        }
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
