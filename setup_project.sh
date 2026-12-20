#!/usr/bin/env bash
set -euo pipefail

echo "=== Applying ChargeAlarm v26.0 (Final Flagship iOS/Material 3 Expressive Redesign + Bug Fixes + Full Audit) ==="

python3 - << 'PYEOF'
import os, re

# ------------------------------------------------------------------
# 1. VoiceGuideManager.java — Fix Tutorial Loop/Repeat Bug +
#    isTutorialPlaying state + 500ms debounce + session token +
#    UtteranceProgressListener + dynamic Stop callback
# ------------------------------------------------------------------
vgm_path = "app/src/main/java/com/chargealarm/app/VoiceGuideManager.java"
vgm_code = """package com.chargealarm.app;

import android.content.Context;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.speech.tts.TextToSpeech;
import android.speech.tts.UtteranceProgressListener;

public final class VoiceGuideManager {

    private static TextToSpeech guideTts;
    private static volatile boolean tutorialPlaying = false;
    private static volatile long activeSessionId = 0L;
    private static volatile long lastTriggerMs = 0L;
    private static volatile Runnable stateListener;
    private static final Handler mainHandler = new Handler(Looper.getMainLooper());

    private VoiceGuideManager() {}

    public static boolean isEnabled(Context ctx) {
        return ctx != null && Prefs.get(ctx).getBoolean(Prefs.GUIDED_MODE_ENABLED, false);
    }

    public static boolean isTutorialPlaying() {
        return tutorialPlaying;
    }

    public static void setStateListener(Runnable listener) {
        stateListener = listener;
    }

    private static void notifyStateChanged() {
        Runnable r = stateListener;
        if (r != null) {
            mainHandler.post(r);
        }
    }

    public static void speak(Context ctx, String textHi, String textEn) {
        if (ctx == null || !isEnabled(ctx)) return;
        speakNowInternal(ctx, Prefs.isHindi(ctx) ? textHi : textEn, false);
    }

    public static synchronized void toggleFullTutorial(Context ctx) {
        long now = System.currentTimeMillis();
        if (now - lastTriggerMs < 450L) return;
        lastTriggerMs = now;
        if (tutorialPlaying) {
            stop();
            return;
        }
        speakFullTutorial(ctx);
    }

    public static synchronized void speakFullTutorial(Context ctx) {
        if (ctx == null) return;
        String hi = "नमस्ते! चार्ज अलार्म गाइड में आपका स्वागत है। "
                + "यह ऐप ज़ीरो-रैम नियम पर चलता है, यानी बिना चार्जर के बैकग्राउंड में कोई सर्विस नहीं चलती। "
                + "मॉनिटर टैब पर आपको बैटरी प्रतिशत, तापमान, वोल्टेज, टारगेट व फुल चार्ज का समय और स्टेटस पिल्स दिखते हैं। "
                + "अलार्म टैब में आप टारगेट अलार्म, 100 प्रतिशत फुल चार्ज, कस्टम प्रतिशत अलर्ट और केवल अलार्म, केवल वॉइस या दोनों मोड चुन सकते हैं। "
                + "सुरक्षा टैब में मोशन सेंसर, एंटी-थेफ्ट ग्रेस पीरियड, पब्लिक गार्ड मोड, टारगेट पूरा होने पर ऑटो-डिसआर्म और इंट्रूडर सेल्फी मिलती है। "
                + "हिस्ट्री टैब में चार्जिंग सेशन, आइडल डिस्चार्ज रेट और डिटेक्शन अलर्ट का पूरा रिकॉर्ड मिलता है। "
                + "सेटिंग्स में आप प्रोफ़ाइल फ़ोटो, थीम मोड, 6 कलर पैलेट, प्योर ब्लैक AMOLED डार्क मोड और क्लाउड बैकअप चुन सकते हैं।";
        String en = "Welcome to the ChargeAlarm Voice Guide. "
                + "This app follows a strict Zero-RAM rule, meaning no background service runs while unplugged. "
                + "The Monitor tab shows live battery stats, dual ETA, and compact status pills. "
                + "The Alarms tab lets you configure target, full 100 percent, and custom percentage alerts with Alarm Only, TTS Only, or Both mode. "
                + "The Safety tab includes Motion Sensor, Anti-Theft Grace Period, Public Guard Mode, Auto-Disarm on Target, and Intruder Selfie. "
                + "The History tab tracks charging sessions, idle discharge rate, and detection alerts. "
                + "In Settings, you can customize your Profile, System Light or Dark theme, 6 color palettes, Pure Black AMOLED mode, and Cloud Backup.";
        speakNowInternal(ctx, Prefs.isHindi(ctx) ? hi : en, true);
    }

    public static void speakTabGuide(Context ctx, int tabId) {
        if (!isEnabled(ctx) || tutorialPlaying) return;
        if (tabId == R.id.nav_monitor) {
            speak(ctx,
                    "मॉनिटर टैब। यहाँ लाइव चार्जिंग स्पीड, टारगेट और 100 प्रतिशत का समय, और स्टेटस पिल्स दिखते हैं।",
                    "Monitor tab. View live charging speed, dual ETA, and active status pills.");
        } else if (tabId == R.id.nav_alarms) {
            speak(ctx,
                    "अलार्म टैब। यहाँ आप टारगेट प्रतिशत, 100 प्रतिशत फुल चार्ज, क्वाइट आवर्स और कस्टम प्रतिशत अलर्ट सेट कर सकते हैं।",
                    "Alarms tab. Configure target percent, 100 percent full alarm, quiet hours, and custom level alerts.");
        } else if (tabId == R.id.nav_safety) {
            speak(ctx,
                    "सुरक्षा टैब। यहाँ मोशन सेंसर, एंटी-थेफ्ट ग्रेस पीरियड, पब्लिक गार्ड और इंट्रूडर सेल्फी की सेटिंग्स हैं।",
                    "Safety tab. Manage motion sensitivity, anti-theft grace period, public guard, and intruder selfie.");
        } else if (tabId == R.id.nav_history) {
            speak(ctx,
                    "हिस्ट्री टैब। यहाँ साप्ताहिक बैटरी हेल्थ चार्ट, आइडल डिस्चार्ज रेट और 30 दिनों का मासिक विश्लेषण दिखता है।",
                    "History tab. View your weekly battery health chart, idle discharge rate, and 30-day monthly analysis.");
        } else if (tabId == R.id.nav_settings) {
            speak(ctx,
                    "सेटिंग्स टैब। यहाँ आप अपना नाम, गाइड मोड, थीम, बैकअप और वॉइस सेटिंग्स बदल सकते हैं।",
                    "Settings tab. Customize your User Profile, Guided Mode, theme, backup, and voice settings.");
        }
    }

    public static synchronized void speakNow(Context ctx, String text) {
        speakNowInternal(ctx, text, false);
    }

    private static synchronized void speakNowInternal(Context ctx, String text, boolean isTutorial) {
        if (ctx == null || text == null || text.trim().isEmpty()) return;
        final Context appCtx = ctx.getApplicationContext();
        stop();
        final long mySession = ++activeSessionId;
        tutorialPlaying = isTutorial;
        notifyStateChanged();
        try {
            final TextToSpeech[] holder = new TextToSpeech[1];
            holder[0] = new TextToSpeech(appCtx, status -> {
                synchronized (VoiceGuideManager.class) {
                    TextToSpeech eng = holder[0];
                    if (mySession != activeSessionId || eng == null) {
                        try { if (eng != null) { eng.stop(); eng.shutdown(); } } catch (Exception ignored) {}
                        return;
                    }
                    if (status == TextToSpeech.SUCCESS) {
                        guideTts = eng;
                        VoiceAnnouncer.applySettings(appCtx, eng);
                        try {
                            eng.setOnUtteranceProgressListener(new UtteranceProgressListener() {
                                @Override public void onStart(String utteranceId) {}
                                @Override public void onDone(String utteranceId) {
                                    synchronized (VoiceGuideManager.class) {
                                        if (mySession == activeSessionId) {
                                            tutorialPlaying = false;
                                            notifyStateChanged();
                                        }
                                    }
                                }
                                @Override public void onError(String utteranceId) {
                                    synchronized (VoiceGuideManager.class) {
                                        if (mySession == activeSessionId) {
                                            tutorialPlaying = false;
                                            notifyStateChanged();
                                        }
                                    }
                                }
                            });
                        } catch (Exception ignored) {}
                        Bundle params = new Bundle();
                        params.putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, Prefs.getVoiceVolumeFloat(appCtx));
                        eng.stop();
                        eng.speak(text, TextToSpeech.QUEUE_FLUSH, params, "charge_alarm_guide_" + mySession);
                    } else {
                        tutorialPlaying = false;
                        try { eng.shutdown(); } catch (Exception ignored) {}
                        notifyStateChanged();
                    }
                }
            });
            guideTts = holder[0];
        } catch (Exception ignored) {
            tutorialPlaying = false;
            notifyStateChanged();
        }
    }

    public static synchronized void stop() {
        activeSessionId++;
        boolean wasPlaying = tutorialPlaying;
        tutorialPlaying = false;
        try {
            if (guideTts != null) {
                guideTts.stop();
                guideTts.shutdown();
                guideTts = null;
            }
        } catch (Exception ignored) {
            guideTts = null;
        }
        if (wasPlaying) notifyStateChanged();
    }
}
"""
with open(vgm_path, "w", encoding="utf-8") as f:
    f.write(vgm_code)
print("OK: VoiceGuideManager.java upgraded (no-loop, debounce, Stop state)")

# ------------------------------------------------------------------
# 2. Prefs.java — Add THEME_MODE (0 = System, 1 = Light, 2 = Dark)
#    and update isDark() to respect System / Light / Dark cleanly
# ------------------------------------------------------------------
prefs_path = "app/src/main/java/com/chargealarm/app/Prefs.java"
with open(prefs_path, "r", encoding="utf-8") as f:
    prefs = f.read()

old_dark_const = '    public static final String DARK_MODE = "dark_mode";'
new_dark_const = """    public static final String DARK_MODE = "dark_mode";
    public static final String THEME_MODE = "theme_mode"; // 0=System, 1=Light, 2=Dark"""
if "THEME_MODE" not in prefs:
    assert old_dark_const in prefs, "DARK_MODE const not found"
    prefs = prefs.replace(old_dark_const, new_dark_const, 1)

old_is_dark = """    public static boolean isDark(Context c) {
        return get(c).getBoolean(DARK_MODE, true);
    }"""
new_is_dark = """    public static int getThemeMode(Context c) {
        if (c == null) return 0;
        SharedPreferences p = get(c);
        if (p.contains(THEME_MODE)) {
            int m = p.getInt(THEME_MODE, 0);
            return (m >= 0 && m <= 2) ? m : 0;
        }
        return p.getBoolean(DARK_MODE, true) ? 2 : 1;
    }

    public static void setThemeMode(Context c, int mode) {
        if (c == null) return;
        int safe = (mode < 0 || mode > 2) ? 0 : mode;
        SharedPreferences.Editor e = get(c).edit().putInt(THEME_MODE, safe);
        if (safe == 1) e.putBoolean(DARK_MODE, false);
        else if (safe == 2) e.putBoolean(DARK_MODE, true);
        e.apply();
    }

    public static boolean isDark(Context c) {
        if (c == null) return true;
        int m = getThemeMode(c);
        if (m == 1) return false;
        if (m == 2) return true;
        try {
            int nightFlags = c.getResources().getConfiguration().uiMode
                    & android.content.res.Configuration.UI_MODE_NIGHT_MASK;
            return nightFlags == android.content.res.Configuration.UI_MODE_NIGHT_YES;
        } catch (Exception e) {
            return get(c).getBoolean(DARK_MODE, true);
        }
    }"""
assert old_is_dark in prefs, "Prefs.isDark anchor not found"
prefs = prefs.replace(old_is_dark, new_is_dark, 1)

with open(prefs_path, "w", encoding="utf-8") as f:
    f.write(prefs)
print("OK: Prefs.java updated with 3-way THEME_MODE (System / Light / Dark)")

# ------------------------------------------------------------------
# 3. SettingsSearchEngine.java — Index THEME_MODE
# ------------------------------------------------------------------
sse_path = "app/src/main/java/com/chargealarm/app/SettingsSearchEngine.java"
with open(sse_path, "r", encoding="utf-8") as f:
    sse = f.read()

old_sse = '        KEYWORD_BANK.put(Prefs.PUBLIC_GUARD_ACTIVE, "public guard mode outdoor bahar safety security antitheft motion chori पब्लिक गार्ड मोड बाहरी सुरक्षा एंटी थेफ्ट मोशन");'
new_sse = old_sse + '\n        KEYWORD_BANK.put(Prefs.THEME_MODE, "theme mode system light dark night appearance color थीम मोड सिस्टम लाइट डार्क");'
if "Prefs.THEME_MODE" not in sse:
    assert old_sse in sse, "PUBLIC_GUARD_ACTIVE search anchor not found"
    sse = sse.replace(old_sse, new_sse, 1)
    with open(sse_path, "w", encoding="utf-8") as f:
        f.write(sse)
print("OK: SettingsSearchEngine.java updated with THEME_MODE keywords")

# ------------------------------------------------------------------
# 4. MainActivity.java — All 9 UI/UX & Bug-Fix Upgrades
# ------------------------------------------------------------------
ma_path = "app/src/main/java/com/chargealarm/app/MainActivity.java"
with open(ma_path, "r", encoding="utf-8") as f:
    ma = f.read()

# 4A. Add new fields for Single Native TopAppBar, History seg bar, AMOLED flag, Active Status Pills, Guide button
old_field = "    private TextView activeDashSafety, activeDashAlarms, activeDashVoice;"
new_field = """    private TextView activeDashSafety, activeDashAlarms, activeDashVoice;
    private LinearLayout activeDashPillsRow;
    private LinearLayout mainTopBar;
    private View histSegBar;
    private boolean isAmoled;
    private int systemBarTopInset = 0;
    private final java.util.List<View> subTopBars = new java.util.ArrayList<>();"""
assert old_field in ma, "activeDash field anchor not found"
ma = ma.replace(old_field, new_field, 1)

# 4B. Tonal Surface layering in resolveMaterial3Colors() + isDarkModeNow uses isDark (System/Light/Dark aware)
old_m3_bg = """        bgMain = MaterialColors.getColor(this, android.R.attr.colorBackground,
                isDark ? 0xFF0B1120 : 0xFFF8FAFC);
        bgCard = MaterialColors.getColor(this, com.google.android.material.R.attr.colorSurfaceContainer,
                isDark ? 0xFF131C31 : 0xFFFFFFFF);
        bgTile = MaterialColors.getColor(this, com.google.android.material.R.attr.colorSurfaceContainerHigh,
                isDark ? 0xFF1A2540 : 0xFFF1F5F9);
        bgNav = MaterialColors.getColor(this, com.google.android.material.R.attr.colorSurfaceContainer,
                isDark ? 0xFF0F172A : 0xFFFFFFFF);"""
new_m3_bg = """        bgMain = MaterialColors.getColor(this, com.google.android.material.R.attr.colorSurfaceContainerLowest,
                isDark ? 0xFF0D111A : 0xFFF3F6FB);
        bgCard = MaterialColors.getColor(this, com.google.android.material.R.attr.colorSurfaceContainerLow,
                isDark ? 0xFF161D2B : 0xFFFFFFFF);
        bgTile = MaterialColors.getColor(this, com.google.android.material.R.attr.colorSurfaceContainerHigh,
                isDark ? 0xFF202A3D : 0xFFEAF0F8);
        bgNav = MaterialColors.getColor(this, com.google.android.material.R.attr.colorSurfaceContainer,
                isDark ? 0xFF121824 : 0xFFFFFFFF);"""
assert old_m3_bg in ma, "resolveMaterial3Colors bg anchor not found"
ma = ma.replace(old_m3_bg, new_m3_bg, 1)

old_dark_now = "        boolean isDarkModeNow = prefs.getBoolean(Prefs.DARK_MODE, false);"
new_dark_now = "        boolean isDarkModeNow = isDark;"
assert old_dark_now in ma, "isDarkModeNow anchor not found"
ma = ma.replace(old_dark_now, new_dark_now, 1)

old_amoled = """        if (isDarkModeNow && prefs.getBoolean(Prefs.AMOLED_DARK_MODE, false)) {
            bgMain = 0xFF000000;
            bgNav = 0xFF000000;
            bgCard = 0xFF0A0A0A;
            bgTile = 0xFF141414;
            strokeClr = 0xFF222222;"""
new_amoled = """        isAmoled = isDarkModeNow && prefs.getBoolean(Prefs.AMOLED_DARK_MODE, false);
        if (isAmoled) {
            bgMain = 0xFF000000;
            bgNav = 0xFF000000;
            bgCard = 0xFF0B0C10;
            bgTile = 0xFF151820;
            strokeClr = 0x24FFFFFF;"""
assert old_amoled in ma, "AMOLED block anchor not found"
ma = ma.replace(old_amoled, new_amoled, 1)

# 4C. Store mainTopBar + capture systemBarTopInset + clean tonal search button
old_topbar = """        LinearLayout topBar = new LinearLayout(this);
        topBar.setOrientation(LinearLayout.HORIZONTAL);"""
new_topbar = """        LinearLayout topBar = new LinearLayout(this);
        mainTopBar = topBar;
        topBar.setOrientation(LinearLayout.HORIZONTAL);"""
assert old_topbar in ma, "topBar anchor not found"
ma = ma.replace(old_topbar, new_topbar, 1)

old_search_stroke = """        tsBg.setColor(bgCard);
        tsBg.setStroke(dp(1), strokeClr);"""
new_search_stroke = """        tsBg.setColor(bgCard);
        if (isAmoled) tsBg.setStroke(Math.max(1, dp(1) / 2), 0x24FFFFFF);"""
assert old_search_stroke in ma, "topSearchBtn stroke anchor not found"
ma = ma.replace(old_search_stroke, new_search_stroke, 1)

old_insets = """            Insets sb = insets.getInsets(WindowInsetsCompat.Type.systemBars());
            topBar.setPadding(dp(20), dp(12) + sb.top, dp(20), dp(8));"""
new_insets = """            Insets sb = insets.getInsets(WindowInsetsCompat.Type.systemBars());
            systemBarTopInset = sb.top;
            topBar.setPadding(dp(20), dp(12) + sb.top, dp(20), dp(8));
            for (View bar : subTopBars) {
                if (bar != null) bar.setPadding(dp(12), dp(8) + sb.top, dp(16), dp(10));
            }"""
assert old_insets in ma, "insets listener anchor not found"
ma = ma.replace(old_insets, new_insets, 1)

# 4D. Tonal Surface Cards (remove boxy borders in Light/Dark, subtle 0.5dp in AMOLED)
old_addcard = """        MaterialCardView card = new MaterialCardView(this);
        card.setCardBackgroundColor(bgCard);
        card.setStrokeColor(strokeClr);
        card.setStrokeWidth(dp(1));
        card.setRadius(dp(26)); // Material 3 expressive rounded corners (26dp)
        card.setCardElevation(0);"""
new_addcard = """        MaterialCardView card = new MaterialCardView(this);
        card.setCardBackgroundColor(bgCard);
        if (isAmoled) {
            card.setStrokeColor(0x24FFFFFF);
            card.setStrokeWidth(Math.max(1, dp(1) / 2));
        } else {
            card.setStrokeWidth(0);
        }
        card.setRadius(dp(22));
        card.setCardElevation(0);"""
assert old_addcard in ma, "addCard anchor not found"
ma = ma.replace(old_addcard, new_addcard, 1)

# 4E. Home Screen Hero Card (tonal surface, no boxy stroke) + Active Status Pills + 2x2 Tonal Stat Cards with Soft Icon Badge
old_hero_grad = """        GradientDrawable heroGrad = new GradientDrawable(
                GradientDrawable.Orientation.TOP_BOTTOM,
                new int[]{primaryContainer, bgCard});
        heroGrad.setCornerRadius(dp(22));
        heroGrad.setStroke(dp(1), accentPrimary & 0x55FFFFFF | (isDark ? 0x33000000 : 0x22000000));
        heroCard.setBackground(heroGrad);"""
new_hero_grad = """        GradientDrawable heroGrad = new GradientDrawable(
                GradientDrawable.Orientation.TOP_BOTTOM,
                new int[]{bgCard, bgCard});
        heroGrad.setCornerRadius(dp(22));
        if (isAmoled) heroGrad.setStroke(Math.max(1, dp(1) / 2), 0x24FFFFFF);
        heroCard.setBackground(heroGrad);"""
assert old_hero_grad in ma, "heroGrad anchor not found"
ma = ma.replace(old_hero_grad, new_hero_grad, 1)

old_dash = """        // Dual ETA Row (Target % ETA + 100% Full Charge ETA)
        LinearLayout dashCard = addCard(col, dp(10), dp(4), dp(4));
        TextView dashTitle = new TextView(this);
        dashTitle.setText(tr("एक्टिव स्टेटस डैशबोर्ड", "Active Status Dashboard"));
        dashTitle.setTextSize(12f);
        dashTitle.setTypeface(Typeface.DEFAULT_BOLD);
        dashTitle.setTextColor(accentPrimary);
        dashCard.addView(dashTitle);
        activeDashSafety = new TextView(this);
        activeDashSafety.setTextSize(10f); activeDashSafety.setTextColor(textPrimary);
        activeDashSafety.setPadding(0, dp(2), 0, 0);
        dashCard.addView(activeDashSafety);
        activeDashAlarms = new TextView(this);
        activeDashAlarms.setTextSize(10f); activeDashAlarms.setTextColor(textPrimary);
        activeDashAlarms.setPadding(0, dp(1), 0, 0);
        dashCard.addView(activeDashAlarms);
        activeDashVoice = new TextView(this);
        activeDashVoice.setTextSize(10f); activeDashVoice.setTextColor(textSub);
        activeDashVoice.setPadding(0, dp(1), 0, 0);
        dashCard.addView(activeDashVoice);"""
new_dash = """        // Compact Status Pills Strip (Zero-Scroll Flagship Home)
        LinearLayout dashCard = addCard(col, dp(10), dp(6), dp(4));
        android.widget.HorizontalScrollView pillsHsv = new android.widget.HorizontalScrollView(this);
        pillsHsv.setHorizontalScrollBarEnabled(false);
        activeDashPillsRow = new LinearLayout(this);
        activeDashPillsRow.setOrientation(LinearLayout.HORIZONTAL);
        activeDashPillsRow.setGravity(Gravity.CENTER_VERTICAL);
        pillsHsv.addView(activeDashPillsRow);
        dashCard.addView(pillsHsv, new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));
        activeDashSafety = null;
        activeDashAlarms = null;
        activeDashVoice = null;"""
assert old_dash in ma, "dashCard anchor not found"
ma = ma.replace(old_dash, new_dash, 1)

old_eta_stroke = """        bg.setCornerRadius(dp(16));
        bg.setStroke(dp(1), isDark ? 0x33FFFFFF : 0x22000000);"""
new_eta_stroke = """        bg.setCornerRadius(dp(18));
        if (isAmoled) bg.setStroke(Math.max(1, dp(1) / 2), 0x24FFFFFF);"""
assert old_eta_stroke in ma, "makeEtaPill stroke anchor not found"
ma = ma.replace(old_eta_stroke, new_eta_stroke, 1)

old_tile_icon = """    private View makeTileWithIcon(int iconRes, String label, TextView valTv, TextView subTv, int rightMargin, int leftMargin) {
        LinearLayout box = new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setPadding(dp(11), dp(6), dp(11), dp(6));
        GradientDrawable bg = new GradientDrawable();
        bg.setColor(bgCard);
        bg.setCornerRadius(dp(18));
        bg.setStroke(dp(1), strokeClr);
        box.setBackground(bg);

        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.MATCH_PARENT, 1f);
        lp.rightMargin = rightMargin;
        lp.leftMargin = leftMargin;
        box.setLayoutParams(lp);

        LinearLayout topRow = new LinearLayout(this);
        topRow.setOrientation(LinearLayout.HORIZONTAL);
        topRow.setGravity(Gravity.CENTER_VERTICAL);

        ImageView iv = new ImageView(this);
        iv.setImageResource(iconRes);
        iv.setColorFilter(accentPrimary);
        LinearLayout.LayoutParams ilp = new LinearLayout.LayoutParams(dp(14), dp(14));
        ilp.rightMargin = dp(5);
        topRow.addView(iv, ilp);

        TextView lbl = new TextView(this);
        lbl.setText(label);
        lbl.setTextSize(10f);
        lbl.setTypeface(Typeface.DEFAULT_BOLD);
        lbl.setTextColor(textSub);
        topRow.addView(lbl);
        box.addView(topRow);

        valTv.setText("--");
        valTv.setTextSize(14.5f);
        valTv.setTypeface(Typeface.DEFAULT_BOLD);
        valTv.setTextColor(textPrimary);
        valTv.setPadding(0, dp(2), 0, dp(1));
        box.addView(valTv);

        subTv.setText("");
        subTv.setTextSize(9.5f);
        subTv.setTextColor(accentPrimary);
        box.addView(subTv);
        return box;
    }"""
new_tile_icon = """    private View makeTileWithIcon(int iconRes, String label, TextView valTv, TextView subTv, int rightMargin, int leftMargin) {
        LinearLayout box = new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setPadding(dp(12), dp(8), dp(12), dp(8));
        GradientDrawable bg = new GradientDrawable();
        bg.setColor(bgCard);
        bg.setCornerRadius(dp(20));
        if (isAmoled) bg.setStroke(Math.max(1, dp(1) / 2), 0x24FFFFFF);
        box.setBackground(bg);

        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.MATCH_PARENT, 1f);
        lp.rightMargin = rightMargin;
        lp.leftMargin = leftMargin;
        box.setLayoutParams(lp);

        LinearLayout topRow = new LinearLayout(this);
        topRow.setOrientation(LinearLayout.HORIZONTAL);
        topRow.setGravity(Gravity.CENTER_VERTICAL);

        FrameLayout badge = new FrameLayout(this);
        GradientDrawable badgeBg = new GradientDrawable();
        badgeBg.setShape(GradientDrawable.OVAL);
        badgeBg.setColor(primaryContainer);
        badge.setBackground(badgeBg);
        ImageView iv = new ImageView(this);
        iv.setImageResource(iconRes);
        iv.setColorFilter(onPrimaryContainer);
        FrameLayout.LayoutParams ilp = new FrameLayout.LayoutParams(dp(13), dp(13), Gravity.CENTER);
        badge.addView(iv, ilp);
        LinearLayout.LayoutParams blp = new LinearLayout.LayoutParams(dp(22), dp(22));
        blp.rightMargin = dp(6);
        topRow.addView(badge, blp);

        TextView lbl = new TextView(this);
        lbl.setText(label);
        lbl.setTextSize(10f);
        lbl.setTypeface(Typeface.DEFAULT_BOLD);
        lbl.setTextColor(textSub);
        topRow.addView(lbl);
        box.addView(topRow);

        valTv.setText("--");
        valTv.setTextSize(15.5f);
        valTv.setTypeface(Typeface.DEFAULT_BOLD);
        valTv.setTextColor(textPrimary);
        valTv.setPadding(0, dp(3), 0, dp(1));
        box.addView(valTv);

        subTv.setText("");
        subTv.setTextSize(9.5f);
        subTv.setTextColor(textSub);
        box.addView(subTv);
        return box;
    }

    private View makeStatusPill(String text, boolean highlight) {
        TextView tv = new TextView(this);
        tv.setText(text);
        tv.setTextSize(10.5f);
        tv.setTypeface(Typeface.DEFAULT_BOLD);
        tv.setTextColor(highlight ? onPrimaryContainer : textSub);
        tv.setPadding(dp(10), dp(4), dp(10), dp(4));
        GradientDrawable bg = new GradientDrawable();
        bg.setColor(highlight ? primaryContainer : bgTile);
        bg.setCornerRadius(dp(14));
        tv.setBackground(bg);
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        lp.rightMargin = dp(6);
        tv.setLayoutParams(lp);
        return tv;
    }

    private View makeBackupActionCard(int iconRes, String title, Runnable onClick) {
        LinearLayout card = new LinearLayout(this);
        card.setOrientation(LinearLayout.VERTICAL);
        card.setGravity(Gravity.CENTER);
        card.setPadding(dp(10), dp(14), dp(10), dp(14));
        GradientDrawable bg = new GradientDrawable();
        bg.setColor(bgTile);
        bg.setCornerRadius(dp(18));
        if (isAmoled) bg.setStroke(Math.max(1, dp(1) / 2), 0x24FFFFFF);
        card.setBackground(bg);
        card.setClickable(true);
        card.setFocusable(true);
        card.setOnClickListener(v -> onClick.run());

        FrameLayout badge = new FrameLayout(this);
        GradientDrawable bbg = new GradientDrawable();
        bbg.setShape(GradientDrawable.OVAL);
        bbg.setColor(primaryContainer);
        badge.setBackground(bbg);
        ImageView iv = new ImageView(this);
        iv.setImageResource(iconRes);
        iv.setColorFilter(onPrimaryContainer);
        badge.addView(iv, new FrameLayout.LayoutParams(dp(18), dp(18), Gravity.CENTER));
        LinearLayout.LayoutParams blp = new LinearLayout.LayoutParams(dp(36), dp(36));
        blp.bottomMargin = dp(8);
        card.addView(badge, blp);

        TextView tv = new TextView(this);
        tv.setText(title);
        tv.setTextSize(12f);
        tv.setTypeface(Typeface.DEFAULT_BOLD);
        tv.setTextColor(textPrimary);
        tv.setGravity(Gravity.CENTER);
        tv.setMaxLines(2);
        tv.setEllipsize(android.text.TextUtils.TruncateAt.END);
        card.addView(tv);
        return card;
    }"""
assert old_tile_icon in ma, "makeTileWithIcon anchor not found"
ma = ma.replace(old_tile_icon, new_tile_icon, 1)

# Update activeDash rendering in refreshStats() to populate crisp status pills
old_dash_refresh = """        if (activeDashSafety == null) return;
        try {
            StringBuilder s = new StringBuilder();
            if (prefs.getBoolean(Prefs.MOTION_ALARM_ENABLED, false)) s.append(tr("मोशन ✓  ", "Motion ✓  "));
            if (prefs.getBoolean(Prefs.ANTITHEFT_ENABLED, false)) s.append(tr("एंटी-थेफ्ट ✓  ", "Anti-Theft ✓  "));
            if (prefs.getBoolean(Prefs.GUARD_ONLY_WHEN_LOCKED, true)) s.append(tr("लॉक-ओनली ✓  ", "Lock-Only ✓  "));
            if (prefs.getBoolean(Prefs.INTRUDER_SELFIE_ENABLED, false)) s.append(tr("सेल्फी ✓", "Selfie ✓"));
            activeDashSafety.setText(tr("सुरक्षा: ", "Safety: ")
                    + (s.length() > 0 ? s.toString().trim() : tr("कोई सुरक्षा चालू नहीं", "None active")));

            StringBuilder a = new StringBuilder();
            if (prefs.getBoolean(Prefs.MONITOR_ENABLED, true)) {
                a.append(tr("टारगेट ", "Target ")).append(Prefs.effectiveTargetPercent(this)).append("% ✓  ");
            }
            if (prefs.getBoolean(Prefs.FULL_CHARGE_ALARM, true)) a.append(tr("फुल 100% ✓  ", "Full 100% ✓  "));
            if (prefs.getBoolean(Prefs.CUSTOM_ALERTS_ENABLED, true)) a.append(tr("कस्टम % ✓  ", "Custom % ✓  "));
            if (prefs.getBoolean(Prefs.TEMP_WARNING_ENABLED, true)) a.append(tr("ओवरहीट ✓", "Overheat ✓"));
            activeDashAlarms.setText(tr("अलार्म: ", "Alarms: ")
                    + (a.length() > 0 ? a.toString().trim() : tr("बंद", "Off")));

            boolean vOn = prefs.getBoolean(Prefs.VOICE_ANNOUNCE_ENABLED, true);
            String g = Prefs.formatUserGreeting(this);
            String vTxt = vOn
                    ? (tr("वॉइस अलर्ट चालू", "Voice On")
                        + (g.isEmpty() ? "" : " (" + g + ")")
                        + (prefs.getBoolean(Prefs.PLUG_VOICE_ENABLED, true) ? tr(" • प्लग अलर्ट ✓", " • Plug ✓") : "")
                        + (VoiceGuideManager.isEnabled(this) ? tr(" • गाइड ✓", " • Guide ✓") : ""))
                    : tr("वॉइस अलर्ट बंद", "Voice Off");
            activeDashVoice.setText(tr("वॉइस: ", "Voice: ") + vTxt);
        } catch (Throwable ignored) {}"""
new_dash_refresh = """        if (activeDashPillsRow == null) return;
        try {
            activeDashPillsRow.removeAllViews();
            if (prefs.getBoolean(Prefs.MONITOR_ENABLED, true)) {
                activeDashPillsRow.addView(makeStatusPill(tr("टारगेट ", "Target ") + Prefs.effectiveTargetPercent(this) + "%", true));
            }
            if (prefs.getBoolean(Prefs.VOICE_ANNOUNCE_ENABLED, true)) {
                activeDashPillsRow.addView(makeStatusPill(tr("वॉइस ऑन", "Voice On"), true));
            }
            if (prefs.getBoolean(Prefs.PUBLIC_GUARD_ACTIVE, false)) {
                activeDashPillsRow.addView(makeStatusPill(tr("पब्लिक गार्ड", "Public Guard"), true));
            } else {
                if (prefs.getBoolean(Prefs.ANTITHEFT_ENABLED, false)) {
                    activeDashPillsRow.addView(makeStatusPill(tr("एंटी-थेफ्ट", "Anti-Theft"), false));
                }
                if (prefs.getBoolean(Prefs.MOTION_ALARM_ENABLED, false)) {
                    activeDashPillsRow.addView(makeStatusPill(tr("मोशन", "Motion"), false));
                }
            }
            if (prefs.getBoolean(Prefs.GUARD_ONLY_WHEN_LOCKED, true)) {
                activeDashPillsRow.addView(makeStatusPill(tr("लॉक-ओनली", "Lock-Only"), false));
            }
            if (prefs.getBoolean(Prefs.TEMP_WARNING_ENABLED, true)) {
                activeDashPillsRow.addView(makeStatusPill(tr("ओवरहीट", "Overheat"), false));
            }
            if (prefs.getBoolean(Prefs.FULL_CHARGE_ALARM, true)) {
                activeDashPillsRow.addView(makeStatusPill(tr("फुल 100%", "Full 100%"), false));
            }
            if (activeDashPillsRow.getChildCount() == 0) {
                activeDashPillsRow.addView(makeStatusPill(tr("स्टैंडबाय", "Standby"), false));
            }
        } catch (Throwable ignored) {}"""
assert old_dash_refresh in ma, "activeDash refreshStats anchor not found"
ma = ma.replace(old_dash_refresh, new_dash_refresh, 1)

# 4F. Remove Duplicate Alert-Type Selector in Custom % Alerts (Item 2)
old_dup_custom = """        customAlertModeLabel = new TextView(this);
        customAlertModeLabel.setTextSize(12.5f);
        customAlertModeLabel.setTextColor(accentPrimary);
        customAlertModeLabel.setPadding(0, dp(10), 0, dp(4));
        updateCustomAlertModeLabel();
        customCard.addView(customAlertModeLabel);
        MaterialButton customModeBtn = makePillOutlinedButton(tr("अलर्ट प्रकार चुनें (साउंड / वॉइस / दोनों)", "Choose Alert Type (Sound / Voice / Both)"));
        customModeBtn.setOnClickListener(v -> showCustomAlertModeDialog());
        customCard.addView(customModeBtn);"""
assert old_dup_custom in ma, "Duplicate Custom Alert selector anchor not found"
ma = ma.replace(old_dup_custom, "        customAlertModeLabel = null;", 1)

# 4G. History Tab segBar reference (Item 3) + tonal segWrap
old_hist_seg = """        LinearLayout segWrap = new LinearLayout(this);
        segWrap.setOrientation(LinearLayout.HORIZONTAL);
        segWrap.setPadding(dp(4), dp(4), dp(4), dp(4));
        GradientDrawable segBg = new GradientDrawable();
        segBg.setColor(bgTile);
        segBg.setCornerRadius(dp(20));
        segBg.setStroke(dp(1), strokeClr);
        segWrap.setBackground(segBg);"""
new_hist_seg = """        LinearLayout segWrap = new LinearLayout(this);
        histSegBar = segWrap;
        segWrap.setOrientation(LinearLayout.HORIZONTAL);
        segWrap.setPadding(dp(4), dp(4), dp(4), dp(4));
        GradientDrawable segBg = new GradientDrawable();
        segBg.setColor(bgTile);
        segBg.setCornerRadius(dp(20));
        if (isAmoled) segBg.setStroke(Math.max(1, dp(1) / 2), 0x24FFFFFF);
        segWrap.setBackground(segBg);"""
assert old_hist_seg in ma, "History segWrap anchor not found"
ma = ma.replace(old_hist_seg, new_hist_seg, 1)

# 4H. Safety tab speedBanner hidden inside sub-screens (Item 4)
old_speed_vis = """        if (speedBanner != null) {
            if (prefs.getBoolean(Prefs.FAST_CHARGE_DETECTOR_ENABLED, true)) {
                { if (speedBanner != null) speedBanner.setVisibility(View.VISIBLE); }"""
new_speed_vis = """        if (speedBanner != null) {
            boolean inSafetySub = (currentTabId == R.id.nav_safety && activeSubPageCloseAction != null);
            if (!inSafetySub && prefs.getBoolean(Prefs.FAST_CHARGE_DETECTOR_ENABLED, true)) {
                { if (speedBanner != null) speedBanner.setVisibility(View.VISIBLE); }"""
assert old_speed_vis in ma, "speedBanner visibility anchor not found"
ma = ma.replace(old_speed_vis, new_speed_vis, 1)

# 4I. Single Native TopAppBar in wrapTabWithStickySubPage + History segBar hide/show + VoiceGuide stop on Back (Items 1, 3, 4, 5)
old_subbar_style = """        LinearLayout subPageBar = new LinearLayout(this);
        subPageBar.setOrientation(LinearLayout.HORIZONTAL);
        subPageBar.setGravity(Gravity.CENTER_VERTICAL);
        subPageBar.setVisibility(View.GONE);
        GradientDrawable barBg = new GradientDrawable();
        barBg.setColor(bgCard);
        barBg.setCornerRadius(dp(18));
        barBg.setStroke(dp(1), strokeClr);
        subPageBar.setBackground(barBg);
        subPageBar.setPadding(dp(10), dp(10), dp(12), dp(10));
        LinearLayout.LayoutParams spbLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        spbLp.setMargins(dp(14), dp(6), dp(14), dp(6));

        TextView backChip = new TextView(this);
        backChip.setText(tr("← वापस", "← Back"));
        backChip.setTextSize(13.5f);
        backChip.setTypeface(Typeface.DEFAULT_BOLD);
        backChip.setTextColor(onPrimaryContainer);
        backChip.setPadding(dp(14), dp(8), dp(14), dp(8));
        GradientDrawable backBg = new GradientDrawable();
        backBg.setColor(primaryContainer);
        backBg.setCornerRadius(dp(20));
        backBg.setStroke(dp(1), accentPrimary);
        backChip.setBackground(backBg);
        subPageBar.addView(backChip);

        TextView subPageTitle = new TextView(this);
        subPageTitle.setTextSize(16.5f);
        subPageTitle.setTypeface(Typeface.DEFAULT_BOLD);
        subPageTitle.setTextColor(textPrimary);
        subPageTitle.setPadding(dp(12), 0, dp(4), 0);
        subPageBar.addView(subPageTitle, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));"""
new_subbar_style = """        LinearLayout subPageBar = new LinearLayout(this);
        subPageBar.setOrientation(LinearLayout.HORIZONTAL);
        subPageBar.setGravity(Gravity.CENTER_VERTICAL);
        subPageBar.setVisibility(View.GONE);
        subPageBar.setBackgroundColor(bgMain);
        subPageBar.setPadding(dp(12), dp(8) + systemBarTopInset, dp(16), dp(10));
        subTopBars.add(subPageBar);
        LinearLayout.LayoutParams spbLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);

        ImageView backChip = new ImageView(this);
        backChip.setImageResource(R.drawable.ic_ui_back);
        backChip.setColorFilter(textPrimary);
        backChip.setPadding(dp(10), dp(10), dp(10), dp(10));
        backChip.setContentDescription(tr("वापस", "Back"));
        GradientDrawable backBg = new GradientDrawable();
        backBg.setShape(GradientDrawable.OVAL);
        backBg.setColor(bgCard);
        backChip.setBackground(backBg);
        subPageBar.addView(backChip, new LinearLayout.LayoutParams(dp(40), dp(40)));

        TextView subPageTitle = new TextView(this);
        subPageTitle.setTextSize(18f);
        subPageTitle.setTypeface(Typeface.DEFAULT_BOLD);
        subPageTitle.setTextColor(textPrimary);
        subPageTitle.setPadding(dp(12), 0, dp(4), 0);
        subPageTitle.setMaxLines(1);
        subPageTitle.setEllipsize(android.text.TextUtils.TruncateAt.END);
        subPageBar.addView(subPageTitle, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));"""
assert old_subbar_style in ma, "subPageBar style anchor not found"
ma = ma.replace(old_subbar_style, new_subbar_style, 1)

old_close_sub = """            subPageBar.setVisibility(View.GONE);
            if (openedBodyRef[0] != null) openedBodyRef[0].setVisibility(View.GONE);"""
new_close_sub = """            VoiceGuideManager.stop();
            subPageBar.setVisibility(View.GONE);
            if (mainTopBar != null) mainTopBar.setVisibility(View.VISIBLE);
            if (tabId == R.id.nav_history && histSegBar != null) histSegBar.setVisibility(View.VISIBLE);
            if (openedBodyRef[0] != null) openedBodyRef[0].setVisibility(View.GONE);"""
assert old_close_sub in ma, "closeSubPage anchor not found"
ma = ma.replace(old_close_sub, new_close_sub, 1)

old_open_sub = """                subPageTitle.setText(sectionTitle.isEmpty() ? tr("सेटिंग्स", "Settings") : sectionTitle);
                subPageBar.setVisibility(View.VISIBLE);"""
new_open_sub = """                subPageTitle.setText(sectionTitle.isEmpty() ? tr("सेटिंग्स", "Settings") : sectionTitle);
                subPageBar.setPadding(dp(12), dp(8) + systemBarTopInset, dp(16), dp(10));
                subPageBar.setVisibility(View.VISIBLE);
                if (mainTopBar != null) mainTopBar.setVisibility(View.GONE);
                if (tabId == R.id.nav_history && histSegBar != null) histSegBar.setVisibility(View.GONE);
                if (tabId == R.id.nav_safety && speedBanner != null) speedBanner.setVisibility(View.GONE);"""
assert old_open_sub in ma, "openAction subPageBar anchor not found"
ma = ma.replace(old_open_sub, new_open_sub, 1)

# Also make Test Center use Single Native TopAppBar (hide mainTopBar while open, restore on close)
old_tc_close = """        Runnable closeTestCenter = () -> {
            testCenterRoot.setVisibility(View.GONE);
            monitorMainScroll.setVisibility(View.VISIBLE);"""
new_tc_close = """        Runnable closeTestCenter = () -> {
            testCenterRoot.setVisibility(View.GONE);
            monitorMainScroll.setVisibility(View.VISIBLE);
            if (mainTopBar != null) mainTopBar.setVisibility(View.VISIBLE);"""
assert old_tc_close in ma, "closeTestCenter anchor not found"
ma = ma.replace(old_tc_close, new_tc_close, 1)

old_tc_bar = """        GradientDrawable topBarBg = new GradientDrawable();
        topBarBg.setColor(bgCard);
        topBarBg.setCornerRadius(dp(18));
        topBarBg.setStroke(dp(1), strokeClr);
        topRow.setBackground(topBarBg);
        topRow.setPadding(dp(10), dp(10), dp(12), dp(10));

        TextView backBtn = new TextView(this);
        backBtn.setText(tr("← वापस", "← Back"));
        backBtn.setTextSize(13.5f);
        backBtn.setTypeface(Typeface.DEFAULT_BOLD);
        backBtn.setTextColor(onPrimaryContainer);
        backBtn.setPadding(dp(14), dp(8), dp(14), dp(8));
        GradientDrawable backBg = new GradientDrawable();
        backBg.setColor(primaryContainer);
        backBg.setCornerRadius(dp(20));
        backBg.setStroke(dp(1), accentPrimary);
        backBtn.setBackground(backBg);
        backBtn.setOnClickListener(v -> closeTestCenter.run());
        topRow.addView(backBtn);

        TextView titleTv = new TextView(this);
        titleTv.setText(tr("टेस्ट सेंटर", "Test Center"));
        titleTv.setTextSize(16.5f);
        titleTv.setTypeface(Typeface.DEFAULT_BOLD);
        titleTv.setTextColor(textPrimary);
        titleTv.setPadding(dp(12), 0, dp(4), 0);
        topRow.addView(titleTv, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        testCenterRoot.addView(topRow, trLp);"""
new_tc_bar = """        if (mainTopBar != null) mainTopBar.setVisibility(View.GONE);
        topRow.setBackgroundColor(bgMain);
        topRow.setPadding(dp(12), dp(8) + systemBarTopInset, dp(16), dp(10));
        trLp.setMargins(0, 0, 0, 0);

        ImageView backBtn = new ImageView(this);
        backBtn.setImageResource(R.drawable.ic_ui_back);
        backBtn.setColorFilter(textPrimary);
        backBtn.setPadding(dp(10), dp(10), dp(10), dp(10));
        backBtn.setContentDescription(tr("वापस", "Back"));
        GradientDrawable backBg = new GradientDrawable();
        backBg.setShape(GradientDrawable.OVAL);
        backBg.setColor(bgCard);
        backBtn.setBackground(backBg);
        backBtn.setOnClickListener(v -> closeTestCenter.run());
        topRow.addView(backBtn, new LinearLayout.LayoutParams(dp(40), dp(40)));

        TextView titleTv = new TextView(this);
        titleTv.setText(tr("टेस्ट सेंटर", "Test Center"));
        titleTv.setTextSize(18f);
        titleTv.setTypeface(Typeface.DEFAULT_BOLD);
        titleTv.setTextColor(textPrimary);
        titleTv.setPadding(dp(12), 0, dp(4), 0);
        topRow.addView(titleTv, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        testCenterRoot.addView(topRow, trLp);"""
assert old_tc_bar in ma, "Test Center topRow anchor not found"
ma = ma.replace(old_tc_bar, new_tc_bar, 1)

# 4J. Cloud Backup 2x2 Balanced Action Cards (Item 8)
old_cloud_btns = """        LinearLayout backupRow = new LinearLayout(this);
        backupRow.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams bkrLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        bkrLp.topMargin = dp(6);

        MaterialButton gDriveSaveBtn = makePillOutlinedButton(tr("Google Drive बैकअप", "Google Drive Backup"));
        setButtonIcon(gDriveSaveBtn, R.drawable.ic_sec_cloud, accentPrimary);
        gDriveSaveBtn.setOnClickListener(v -> startDirectGoogleDriveBackup());
        LinearLayout.LayoutParams bk1Lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        bk1Lp.rightMargin = dp(6);
        backupRow.addView(gDriveSaveBtn, bk1Lp);

        MaterialButton localSaveBtn = makePillOutlinedButton(tr("📁 लोकल स्टोरेज बैकअप", "📁 Local Storage Backup"));
        localSaveBtn.setOnClickListener(v -> startLocalStorageBackupDialog());
        LinearLayout.LayoutParams bk2Lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        bk2Lp.leftMargin = dp(6);
        backupRow.addView(localSaveBtn, bk2Lp);
        cloudCard.addView(backupRow, bkrLp);

        LinearLayout restoreRow = new LinearLayout(this);
        restoreRow.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams rsrLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        rsrLp.topMargin = dp(6);

        MaterialButton smartRestoreBtn = makePillOutlinedButton(tr("🔄 बैकअप रीस्टोर करें", "🔄 Restore Backup"));
        smartRestoreBtn.setOnClickListener(v -> showSmartRestoreChooserDialog());
        LinearLayout.LayoutParams rs1Lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        rs1Lp.rightMargin = dp(6);
        restoreRow.addView(smartRestoreBtn, rs1Lp);

        MaterialButton manageFilesBtn = makePillOutlinedButton(tr("बैकअप फ़ाइल मैनेजर", "Manage Backups"));
        setButtonIcon(manageFilesBtn, R.drawable.ic_ui_folder, accentPrimary);
        manageFilesBtn.setOnClickListener(v -> showLocalBackupManagerDialog());
        LinearLayout.LayoutParams rs2Lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        rs2Lp.leftMargin = dp(6);
        restoreRow.addView(manageFilesBtn, rs2Lp);
        cloudCard.addView(restoreRow, rsrLp);"""
new_cloud_btns = """        LinearLayout backupRow = new LinearLayout(this);
        backupRow.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams bkrLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        bkrLp.topMargin = dp(8);

        LinearLayout.LayoutParams bk1Lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.MATCH_PARENT, 1f);
        bk1Lp.rightMargin = dp(5);
        backupRow.addView(makeBackupActionCard(R.drawable.ic_sec_cloud,
                tr("Google Drive\\nबैकअप", "Google Drive\\nBackup"),
                this::startDirectGoogleDriveBackup), bk1Lp);

        LinearLayout.LayoutParams bk2Lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.MATCH_PARENT, 1f);
        bk2Lp.leftMargin = dp(5);
        backupRow.addView(makeBackupActionCard(R.drawable.ic_ui_folder,
                tr("लोकल स्टोरेज\\nबैकअप", "Local Storage\\nBackup"),
                this::startLocalStorageBackupDialog), bk2Lp);
        cloudCard.addView(backupRow, bkrLp);

        LinearLayout restoreRow = new LinearLayout(this);
        restoreRow.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams rsrLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        rsrLp.topMargin = dp(10);

        LinearLayout.LayoutParams rs1Lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.MATCH_PARENT, 1f);
        rs1Lp.rightMargin = dp(5);
        restoreRow.addView(makeBackupActionCard(R.drawable.ic_sec_history,
                tr("बैकअप\\nरीस्टोर करें", "Restore\\nBackup"),
                this::showSmartRestoreChooserDialog), rs1Lp);

        LinearLayout.LayoutParams rs2Lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.MATCH_PARENT, 1f);
        rs2Lp.leftMargin = dp(5);
        restoreRow.addView(makeBackupActionCard(R.drawable.ic_sec_diagnostics,
                tr("बैकअप फ़ाइल\\nमैनेजर", "Manage\\nBackups"),
                this::showLocalBackupManagerDialog), rs2Lp);
        cloudCard.addView(restoreRow, rsrLp);"""
assert old_cloud_btns in ma, "Cloud backup 4 buttons anchor not found"
ma = ma.replace(old_cloud_btns, new_cloud_btns, 1)

# 4K. Guided Mode Dynamic Play/Stop Button + Auto-Stop in onPause() (Item 1)
old_guide_btn = """        MaterialButton playGuideBtn = makePillOutlinedButton(tr("पूरा ऐप ट्यूटोरियल सुनें", "Play Full App Guide"));
        setButtonIcon(playGuideBtn, R.drawable.ic_ui_volume, accentPrimary);
        playGuideBtn.setOnClickListener(v -> VoiceGuideManager.speakFullTutorial(this));
        guideCard.addView(playGuideBtn);"""
new_guide_btn = """        final MaterialButton playGuideBtn = makePillOutlinedButton(tr("पूरा ऐप ट्यूटोरियल सुनें", "Play Full App Guide"));
        final Runnable refreshGuideBtn = () -> {
            boolean playing = VoiceGuideManager.isTutorialPlaying();
            playGuideBtn.setText(playing
                    ? tr("ट्यूटोरियल रोकें (Stop)", "Stop Tutorial")
                    : tr("पूरा ऐप ट्यूटोरियल सुनें", "Play Full App Guide"));
            setButtonIcon(playGuideBtn, playing ? R.drawable.ic_ui_close : R.drawable.ic_ui_volume,
                    playing ? ACCENT_RED : accentPrimary);
        };
        VoiceGuideManager.setStateListener(refreshGuideBtn);
        refreshGuideBtn.run();
        playGuideBtn.setOnClickListener(v -> {
            VoiceGuideManager.toggleFullTutorial(this);
            refreshGuideBtn.run();
        });
        guideCard.addView(playGuideBtn);"""
assert old_guide_btn in ma, "playGuideBtn anchor not found"
ma = ma.replace(old_guide_btn, new_guide_btn, 1)

old_onpause = """    @Override
    protected void onPause() {
        super.onPause();
        handler.removeCallbacksAndMessages(null);
    }"""
new_onpause = """    @Override
    protected void onPause() {
        super.onPause();
        handler.removeCallbacksAndMessages(null);
        VoiceGuideManager.stop();
    }"""
assert old_onpause in ma, "onPause anchor not found"
ma = ma.replace(old_onpause, new_onpause, 1)

# 4L. Material You Theme & Language: 3-Way Selector (System | Light | Dark) + Live Theme Preview Card (Item 9)
old_dark_switch = """        addSwitchRow(appearCard, tr("डार्क मोड", "Dark Mode"),
                tr("बंद करने पर क्लीन लाइट मोड चालू होगा", "Turn off for Light Mode"),
                Prefs.DARK_MODE, this::recreatePreservingState);"""
new_theme_selector = """        // 3-Way Theme Mode Selector (System | Light | Dark) + Live Theme Preview Card
        LinearLayout tmWrap = new LinearLayout(this);
        tmWrap.setOrientation(LinearLayout.VERTICAL);
        tmWrap.setPadding(0, dp(8), 0, dp(8));

        TextView tmTitle = new TextView(this);
        tmTitle.setText(tr("थीम मोड चुनें", "Theme Mode"));
        tmTitle.setTextSize(13f);
        tmTitle.setTypeface(Typeface.DEFAULT_BOLD);
        tmTitle.setTextColor(textPrimary);
        tmTitle.setPadding(0, 0, 0, dp(6));
        tmWrap.addView(tmTitle);

        LinearLayout tmSeg = new LinearLayout(this);
        tmSeg.setOrientation(LinearLayout.HORIZONTAL);
        tmSeg.setPadding(dp(3), dp(3), dp(3), dp(3));
        GradientDrawable tmSegBg = new GradientDrawable();
        tmSegBg.setColor(bgTile);
        tmSegBg.setCornerRadius(dp(16));
        tmSeg.setBackground(tmSegBg);

        final String[] tmLabels = new String[]{
                tr("सिस्टम", "System"),
                tr("लाइट", "Light"),
                tr("डार्क", "Dark")
        };
        int curTm = Prefs.getThemeMode(this);
        for (int idx = 0; idx < 3; idx++) {
            final int chosenTm = idx;
            boolean active = (curTm == idx);
            TextView tv = new TextView(this);
            tv.setText(tmLabels[idx]);
            tv.setTextSize(12f);
            tv.setGravity(Gravity.CENTER);
            tv.setTypeface(active ? Typeface.DEFAULT_BOLD : Typeface.DEFAULT);
            tv.setTextColor(active ? onPrimaryContainer : textSub);
            tv.setPadding(dp(6), dp(8), dp(6), dp(8));
            GradientDrawable obg = new GradientDrawable();
            obg.setCornerRadius(dp(13));
            obg.setColor(active ? primaryContainer : 0x00000000);
            tv.setBackground(obg);
            tv.setOnClickListener(v -> {
                Prefs.setThemeMode(this, chosenTm);
                recreatePreservingState();
            });
            tmSeg.addView(tv, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        }
        tmWrap.addView(tmSeg, new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));
        tmWrap.setTag(new String[]{
                "SEARCH_ITEM",
                tr("थीम मोड (सिस्टम / लाइट / डार्क)", "Theme Mode (System / Light / Dark)"),
                tr("सिस्टम डिफ़ॉल्ट, क्लीन लाइट या डार्क मोड चुनें", "Switch between System, Light, or Dark mode"),
                Prefs.THEME_MODE
        });
        appearCard.addView(tmWrap);

        // Live Theme Preview Card
        LinearLayout previewBox = new LinearLayout(this);
        previewBox.setOrientation(LinearLayout.HORIZONTAL);
        previewBox.setGravity(Gravity.CENTER_VERTICAL);
        previewBox.setPadding(dp(14), dp(12), dp(14), dp(12));
        GradientDrawable pbg = new GradientDrawable();
        pbg.setColor(bgTile);
        pbg.setCornerRadius(dp(18));
        if (isAmoled) pbg.setStroke(Math.max(1, dp(1) / 2), 0x24FFFFFF);
        previewBox.setBackground(pbg);
        LinearLayout.LayoutParams pvLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        pvLp.bottomMargin = dp(8);

        FrameLayout pvIcon = new FrameLayout(this);
        GradientDrawable pvIbg = new GradientDrawable();
        pvIbg.setShape(GradientDrawable.OVAL);
        pvIbg.setColor(primaryContainer);
        pvIcon.setBackground(pvIbg);
        ImageView pvIv = new ImageView(this);
        pvIv.setImageResource(R.drawable.ic_sec_theme);
        pvIv.setColorFilter(onPrimaryContainer);
        pvIcon.addView(pvIv, new FrameLayout.LayoutParams(dp(18), dp(18), Gravity.CENTER));
        LinearLayout.LayoutParams pviLp = new LinearLayout.LayoutParams(dp(36), dp(36));
        pviLp.rightMargin = dp(12);
        previewBox.addView(pvIcon, pviLp);

        LinearLayout pvTextCol = new LinearLayout(this);
        pvTextCol.setOrientation(LinearLayout.VERTICAL);
        TextView pvTitle = new TextView(this);
        pvTitle.setText(tr("लाइव थीम प्रीव्यू", "Live Theme Preview"));
        pvTitle.setTextSize(13f);
        pvTitle.setTypeface(Typeface.DEFAULT_BOLD);
        pvTitle.setTextColor(textPrimary);
        pvTextCol.addView(pvTitle);
        TextView pvSub = new TextView(this);
        pvSub.setText((isAmoled ? "AMOLED" : (isDark ? tr("डार्क मोड", "Dark Mode") : tr("लाइट मोड", "Light Mode")))
                + " • " + (isHi ? "हिंदी" : "English"));
        pvSub.setTextSize(11f);
        pvSub.setTextColor(textSub);
        pvTextCol.addView(pvSub);
        previewBox.addView(pvTextCol, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

        TextView pvBadge = new TextView(this);
        pvBadge.setText("98%");
        pvBadge.setTextSize(12f);
        pvBadge.setTypeface(Typeface.DEFAULT_BOLD);
        pvBadge.setTextColor(onPrimaryContainer);
        pvBadge.setPadding(dp(10), dp(5), dp(10), dp(5));
        GradientDrawable pvBbg = new GradientDrawable();
        pvBbg.setColor(primaryContainer);
        pvBbg.setCornerRadius(dp(12));
        pvBadge.setBackground(pvBbg);
        previewBox.addView(pvBadge);
        appearCard.addView(previewBox, pvLp);"""
assert old_dark_switch in ma, "DARK_MODE switch anchor not found"
ma = ma.replace(old_dark_switch, new_theme_selector, 1)

# Update AMOLED switch callback to also set THEME_MODE=2 when turning AMOLED ON
old_amoled_cb = """                    if (prefs.getBoolean(Prefs.AMOLED_DARK_MODE, false) && !prefs.getBoolean(Prefs.DARK_MODE, false)) {
                        prefs.edit().putBoolean(Prefs.DARK_MODE, true).apply();
                    }"""
new_amoled_cb = """                    if (prefs.getBoolean(Prefs.AMOLED_DARK_MODE, false) && !Prefs.isDark(this)) {
                        Prefs.setThemeMode(this, 2);
                    }"""
assert old_amoled_cb in ma, "AMOLED callback anchor not found"
ma = ma.replace(old_amoled_cb, new_amoled_cb, 1)

# 4M. Strip ALL remaining emojis from UI labels/strings in MainActivity.java (Item 8)
emoji_strip = [
    "🚨 ", "📱 ", "🎙️ ", "🎙 ", "🌙 ", "🔔 ", "☁️ ", "📁 ", "🔄 ", "📂 ",
    "⚡ ", "🛡️ ", "🛡 ", "📸 ", "📅 ", "✨ ", "🕒 ", "🗣 ", "⚠️ ", "⚠ ",
    "🔋 ", "🔥 ", "🎉 ", "🔒 ", "🔓 ", " 🔒", " 🔓", " 📅", " ⚡",
    "🚨", "📱", "🎙️", "🎙", "🌙", "🔔", "☁️", "📁", "🔄", "📂",
    "⚡", "🛡️", "🛡", "📸", "📅", "✨", "🕒", "🗣", "🔋", "🔥", "🎉"
]
for em in emoji_strip:
    ma = ma.replace(em, "")

with open(ma_path, "w", encoding="utf-8") as f:
    f.write(ma)
print("OK: MainActivity.java upgraded with all v26.0 redesigns & fixes")

# ------------------------------------------------------------------
# 5. Bump version to v26.0 (versionCode 37)
# ------------------------------------------------------------------
bg_path = "app/build.gradle"
with open(bg_path, "r", encoding="utf-8") as f:
    bg = f.read()
bg = bg.replace("versionCode 36", "versionCode 37").replace("versionName '25.3'", "versionName '26.0'")
with open(bg_path, "w", encoding="utf-8") as f:
    f.write(bg)

app_path = "app/src/main/java/com/chargealarm/app/ChargeAlarmApp.java"
with open(app_path, "r", encoding="utf-8") as f:
    app_src = f.read()
app_src = app_src.replace('pw.println("ChargeAlarm v25.3 Crash Report");', 'pw.println("ChargeAlarm v26.0 Crash Report");')
with open(app_path, "w", encoding="utf-8") as f:
    f.write(app_src)

print("OK: Bumped to v26.0 (versionCode 37)")
PYEOF
