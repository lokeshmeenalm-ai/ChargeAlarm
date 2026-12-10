#!/usr/bin/env bash
set -euo pipefail

# 1. Create uniform Material 3 24dp Vector Drawables for ALL tab sections & Test Center
mkdir -p app/src/main/res/drawable

write_vec() {
  local name="$1"
  local pathdata="$2"
  cat << EOF_VEC > "app/src/main/res/drawable/${name}.xml"
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp"
    android:height="24dp"
    android:viewportWidth="24"
    android:viewportHeight="24">
    <path
        android:fillColor="#FFFFFF"
        android:pathData="${pathdata}" />
</vector>
EOF_VEC
}

write_vec "ic_sec_alarm"       "M12,22c1.1,0 2,-0.9 2,-2h-4c0,1.1 0.9,2 2,2zM18,16v-5c0,-3.07 -1.63,-5.64 -4.5,-6.32V4c0,-0.83 -0.67,-1.5 -1.5,-1.5s-1.5,0.67 -1.5,1.5v0.68C7.64,5.36 6,7.92 6,11v5l-2,2v1h16v-1l-2,-2z"
write_vec "ic_sec_smart"       "M9,21c0,0.55 0.45,1 1,1h4c0.55,0 1,-0.45 1,-1v-1H9v1zM12,2C8.14,2 5,5.14 5,9c0,2.38 1.19,4.47 3,5.74V17c0,0.55 0.45,1 1,1h6c0.55,0 1,-0.45 1,-1v-2.26c1.81,-1.27 3,-3.36 3,-5.74 0,-3.86 -3.14,-7 -7,-7z"
write_vec "ic_sec_low_batt"    "M15.67,4H14V2h-4v2H8.33C7.6,4 7,4.6 7,5.33v15.33C7,21.4 7.6,22 8.33,22h7.33c0.74,0 1.34,-0.6 1.34,-1.33V5.33C17,4.6 16.4,4 15.67,4zM13,18h-2v-2h2v2zM13,14h-2V9h2v5z"
write_vec "ic_sec_percent"     "M7.5,11C9.43,11 11,9.43 11,7.5S9.43,4 7.5,4 4,5.57 4,7.5 5.57,11 7.5,11zM7.5,6C8.33,6 9,6.67 9,7.5S8.33,9 7.5,9 6,8.33 6,7.5 6.67,6 7.5,6zM16.5,13c-1.93,0 -3.5,1.57 -3.5,3.5s1.57,3.5 3.5,3.5 3.5,-1.57 3.5,-3.5 -1.57,-3.5 -3.5,-3.5zM16.5,18c-0.83,0 -1.5,-0.67 -1.5,-1.5s0.67,-1.5 1.5,-1.5 1.5,0.67 1.5,1.5 -0.67,1.5 -1.5,1.5zM19.07,4.93L4.93,19.07l1.41,1.41L20.49,6.34l-1.42,-1.41z"
write_vec "ic_sec_voice"       "M12,14c1.66,0 3,-1.34 3,-3V5c0,-1.66 -1.34,-3 -3,-3S9,3.34 9,5v6c0,1.66 1.34,3 3,3zM17,11c0,2.76 -2.24,5 -5,5s-5,-2.24 -5,-5H5c0,3.53 2.61,6.43 6,6.92V21h2v-3.08c3.39,-0.49 6,-3.39 6,-6.92h-2z"
write_vec "ic_sec_auto"        "M13,2L3,14h7v8l10,-12h-7l0,-8z"
write_vec "ic_sec_schedule"    "M11.99,2C6.47,2 2,6.48 2,12s4.47,10 9.99,10C17.52,22 22,17.52 22,12S17.52,2 11.99,2zM12,20c-4.42,0 -8,-3.58 -8,-8s3.58,-8 8,-8 8,3.58 8,8 -3.58,8 -8,8zM12.5,7H11v6l5.25,3.15 0.75,-1.23 -4.5,-2.67V7z"
write_vec "ic_sec_shield"      "M12,1L3,5v6c0,5.55 3.84,10.74 9,12 5.16,-1.26 9,-6.45 9,-12V5l-9,-4zM12,11.99h7c-0.53,4.12 -3.28,7.79 -7,8.94V12H5V6.3l7,-3.11v8.8z"
write_vec "ic_sec_camera"      "M12,12m-3.2,0a3.2,3.2 0,1 1,6.4 0a3.2,3.2 0,1 1,-6.4 0M9,2L7.17,4H4c-1.1,0 -2,0.9 -2,2v12c0,1.1 0.9,2 2,2h16c1.1,0 2,-0.9 2,-2V6c0,-1.1 -0.9,-2 -2,-2h-3.17L15,2H9z"
write_vec "ic_sec_diagnostics" "M19,3H5c-1.1,0 -2,0.9 -2,2v14c0,1.1 0.9,2 2,2h14c1.1,0 2,-0.9 2,-2V5c0,-1.1 -0.9,-2 -2,-2zM17,13h-3l-2,4 -3,-8 -2,4H5v-2h1.24l2.76,-5.52L12,13.48l1.24,-2.48H17v2z"
write_vec "ic_sec_chart"       "M3.5,18.49l6,-6.01 4,4L22,6.92l-1.41,-1.41 -7.09,7.97 -4,-4L2,16.99z"
write_vec "ic_sec_idle"        "M15.67,4H14V2h-4v2H8.33C7.6,4 7,4.6 7,5.33v15.33C7,21.4 7.6,22 8.33,22h7.33c0.74,0 1.34,-0.6 1.34,-1.33V5.33C17,4.6 16.4,4 15.67,4zM15,15H9V6h6v9z"
write_vec "ic_sec_calendar"    "M19,4h-1V2h-2v2H8V2H6v2H5c-1.11,0 -1.99,0.9 -1.99,2L3,20c0,1.1 0.89,2 2,2h14c1.1,0 2,-0.9 2,-2V6c0,-1.1 -0.9,-2 -2,-2zM19,20H5V9h14v11z"
write_vec "ic_sec_history"     "M13,3c-4.97,0 -9,4.03 -9,9H1l3.89,3.89 0.07,0.14L9,12H6c0,-3.87 3.13,-7 7,-7s7,3.13 7,7 -3.13,7 -7,7c-1.93,0 -3.68,-0.79 -4.94,-2.06l-1.42,1.42C8.27,19.99 10.51,21 13,21c4.97,0 9,-4.03 9,-9s-4.03,-9 -9,-9zM12,8v5l4.28,2.54 0.72,-1.21 -3.5,-2.08V8H12z"
write_vec "ic_sec_profile"     "M12,12c2.21,0 4,-1.79 4,-4s-1.79,-4 -4,-4 -4,1.79 -4,4 1.79,4 4,4zM12,14c-2.67,0 -8,1.34 -8,4v2h16v-2c0,-2.66 -5.33,-4 -8,-4z"
write_vec "ic_sec_cloud"       "M19.35,10.04C18.67,6.59 15.64,4 12,4 9.11,4 6.6,5.64 5.35,8.04 2.34,8.36 0,10.91 0,14c0,3.31 2.69,6 6,6h13c2.76,0 5,-2.24 5,-5 0,-2.64 -2.05,-4.78 -4.65,-4.96z"
write_vec "ic_sec_guide"       "M12,2C6.48,2 2,6.48 2,12s4.48,10 10,10 10,-4.48 10,-10S17.52,2 12,2zM13,17h-2v-6h2v6zM13,9h-2V7h2v2z"
write_vec "ic_sec_theme"       "M12,3c-4.97,0 -9,4.03 -9,9s4.03,9 9,9c0.83,0 1.5,-0.67 1.5,-1.5 0,-0.39 -0.15,-0.74 -0.39,-1.01 -0.23,-0.26 -0.38,-0.61 -0.38,-0.99 0,-0.83 0.67,-1.5 1.5,-1.5H16c2.76,0 5,-2.24 5,-5 0,-4.42 -4.03,-8 -9,-8z"
write_vec "ic_sec_tune"        "M3,17v2h6v-2H3zM3,5v2h10V5H3zM13,21v-2h8v-2h-8v-2h-2v6h2zM7,9v2H3v2h4v2h2V9H7zM21,13v-2H11v2h10zM15,9h2V7h4V5h-4V3h-2v6z"
write_vec "ic_sec_test"        "M3,9v6h4l5,5V4L7,9H3zM16.5,12c0,-1.77 -1.02,-3.29 -2.5,-4.03v8.05c1.48,-0.73 2.5,-2.25 2.5,-4.02zM14,3.23v2.06c2.89,0.86 5,3.54 5,6.71s-2.11,5.85 -5,6.71v2.06c4.01,-0.91 7,-4.49 7,-8.77s-2.99,-7.86 -7,-8.77z"

# 2. Apply v21.0 patches across build.gradle, BatteryInfo.java, Prefs.java, ChargeHistoryStore.java,
#    BatteryMonitorService.java, and MainActivity.java
python3 - << 'EOF_V21'
import pathlib

def patch_file(path_str, replacements):
    p = pathlib.Path(path_str)
    txt = p.read_text(encoding="utf-8")
    for idx, (old, new) in enumerate(replacements):
        if old not in txt:
            raise RuntimeError(f"Patch failed on {path_str} step {idx}: anchor not found:\n{old[:240]}")
        txt = txt.replace(old, new, 1)
    p.write_text(txt, encoding="utf-8")

# 2a. app/build.gradle: versionCode 26 -> 27, versionName '20.0' -> '21.0'
patch_file("app/build.gradle", [
    ("versionCode 26", "versionCode 27"),
    ("versionName '20.0'", "versionName '21.0'")
])

# 2b. BatteryInfo.java:
patch_file("app/src/main/java/com/chargealarm/app/BatteryInfo.java", [
    (
        "public class BatteryInfo {\n"
        "    public int percent, temperatureC, voltageMv, status, plugged, health, currentNowMa;",
        "public class BatteryInfo {\n"
        "    private static double smoothedCapMah = -1;\n"
        "    private static int lastStableCapMah = -1;\n"
        "    public int percent, temperatureC, voltageMv, status, plugged, health, currentNowMa;"
    ),
    (
        "            b.voltageMv = i.getIntExtra(BatteryManager.EXTRA_VOLTAGE, 0);",
        "            int rawV = i.getIntExtra(BatteryManager.EXTRA_VOLTAGE, 0);\n"
        "            if (rawV > 100000) {\n"
        "                rawV = rawV / 1000;\n"
        "            } else if (rawV > 0 && rawV < 100) {\n"
        "                int sysMv = readSysfsVoltageMv();\n"
        "                if (sysMv >= 2500 && sysMv <= 10000) {\n"
        "                    rawV = sysMv;\n"
        "                } else {\n"
        "                    rawV = rawV * 1000;\n"
        "                }\n"
        "            }\n"
        "            b.voltageMv = rawV;"
    ),
    (
        "    public int estimatedFullCapacityMah() {\n"
        "        if (chargeCounterUah <= 0 || percent <= 5) return -1;\n"
        "        int mah = (int) Math.round((chargeCounterUah / 1000.0) / (percent / 100.0));\n"
        "        return (mah >= 1000 && mah <= 15000) ? mah : -1;\n"
        "    }",
        "    private static int readSysfsVoltageMv() {\n"
        "        String[] paths = new String[]{\n"
        "                \"/sys/class/power_supply/battery/voltage_now\",\n"
        "                \"/sys/class/power_supply/bms/voltage_now\"\n"
        "        };\n"
        "        for (String path : paths) {\n"
        "            try (java.io.BufferedReader br = new java.io.BufferedReader(new java.io.FileReader(path))) {\n"
        "                String line = br.readLine();\n"
        "                if (line != null) {\n"
        "                    long v = Long.parseLong(line.trim());\n"
        "                    if (v > 100000) v = v / 1000;\n"
        "                    if (v >= 2500 && v <= 10000) return (int) v;\n"
        "                }\n"
        "            } catch (Exception ignored) {}\n"
        "        }\n"
        "        return -1;\n"
        "    }\n\n"
        "    public int estimatedFullCapacityMah() {\n"
        "        if (chargeCounterUah <= 0 || percent <= 5) return lastStableCapMah;\n"
        "        int raw = (int) Math.round((chargeCounterUah / 1000.0) / (percent / 100.0));\n"
        "        if (raw < 1000 || raw > 15000) return lastStableCapMah;\n"
        "        if (smoothedCapMah < 0) {\n"
        "            smoothedCapMah = raw;\n"
        "            lastStableCapMah = Math.round(raw / 50f) * 50;\n"
        "        } else {\n"
        "            smoothedCapMah = (smoothedCapMah * 0.88) + (raw * 0.12);\n"
        "            if (Math.abs(smoothedCapMah - lastStableCapMah) >= 50) {\n"
        "                lastStableCapMah = (int) (Math.round(smoothedCapMah / 50.0) * 50);\n"
        "            }\n"
        "        }\n"
        "        return lastStableCapMah;\n"
        "    }"
    )
])

# 2c. Prefs.java: Add Target Lock + new non-duplicate Zero-RAM smart Advanced Settings keys
patch_file("app/src/main/java/com/chargealarm/app/Prefs.java", [
    (
        'public static final String TTS_USE_ALARM_STREAM = "tts_use_alarm_stream";',
        'public static final String TTS_USE_ALARM_STREAM = "tts_use_alarm_stream";\n'
        '    // v21.0 Target Lock & Non-Duplicate Zero-RAM Smart Advanced Controls\n'
        '    public static final String TARGET_SLIDER_LOCKED = "target_slider_locked";\n'
        '    public static final String SHOW_EXACT_WATTS = "show_exact_watts";\n'
        '    public static final String MAX_REPEAT_COUNT = "max_repeat_count";\n'
        '    public static final String GENTLE_FADE_IN_SEC = "gentle_fade_in_sec";\n'
        '    public static final String AUTO_CLEAR_LOW_ON_PLUG = "auto_clear_low_on_plug";\n'
        '    public static final String USB_SLOW_NOTICE = "usb_slow_notice";\n'
        '    public static final String CANCEL_THEFT_ON_REPLUG = "cancel_theft_on_replug";\n'
        '    public static final String IGNORE_TINY_SESSIONS = "ignore_tiny_sessions";\n'
        '    public static final String TTS_SPEAK_TEMP = "tts_speak_temp";'
    )
])

# 2d. ChargeHistoryStore.java: Wire IGNORE_TINY_SESSIONS (<2% gain filter)
patch_file("app/src/main/java/com/chargealarm/app/ChargeHistoryStore.java", [
    (
        "    public void addSession(long start, long end, int startPct, int endPct, int peakTempC, String plug) {\n"
        "        if (end <= start) return;",
        "    public void addSession(long start, long end, int startPct, int endPct, int peakTempC, String plug) {\n"
        "        if (end <= start) return;\n"
        "        if (prefs.getBoolean(\"ignore_tiny_sessions\", true) && (endPct - startPct) < 2) return;"
    )
])

# 2e. BatteryMonitorService.java: Wire MAX_REPEAT_COUNT cap
patch_file("app/src/main/java/com/chargealarm/app/BatteryMonitorService.java", [
    (
        "    private long lastRepeatTime = 0;",
        "    private long lastRepeatTime = 0;\n    private int repeatCountFired = 0;"
    ),
    (
        "        if (prefs.getBoolean(Prefs.REPEAT_REMINDER_ENABLED, true) && (targetFired || fullFired)) {\n"
        "            long intervalMs = Math.max(1, prefs.getInt(Prefs.REPEAT_INTERVAL_MIN, 3)) * 60000L;\n"
        "            long now = System.currentTimeMillis();\n"
        "            if (lastRepeatTime > 0 && (now - lastRepeatTime) >= intervalMs) {\n"
        "                lastRepeatTime = now;\n"
        "                if (!Prefs.isQuietNow(this)) {\n"
        "                    VoiceAnnouncer.speakOnce(this, VoiceAnnouncer.repeatReminderText(this, b.percent));\n"
        "                }\n"
        "            }\n"
        "        }",
        "        int maxReps = Math.max(1, Math.min(10, prefs.getInt(Prefs.MAX_REPEAT_COUNT, 5)));\n"
        "        if (prefs.getBoolean(Prefs.REPEAT_REMINDER_ENABLED, true) && (targetFired || fullFired) && repeatCountFired < maxReps) {\n"
        "            long intervalMs = Math.max(1, prefs.getInt(Prefs.REPEAT_INTERVAL_MIN, 3)) * 60000L;\n"
        "            long now = System.currentTimeMillis();\n"
        "            if (lastRepeatTime > 0 && (now - lastRepeatTime) >= intervalMs) {\n"
        "                lastRepeatTime = now;\n"
        "                repeatCountFired++;\n"
        "                if (!Prefs.isQuietNow(this)) {\n"
        "                    VoiceAnnouncer.speakOnce(this, VoiceAnnouncer.repeatReminderText(this, b.percent));\n"
        "                }\n"
        "            }\n"
        "        }"
    )
])

# 2f. MainActivity.java:
ma_p = pathlib.Path("app/src/main/java/com/chargealarm/app/MainActivity.java")
ma_txt = ma_p.read_text(encoding="utf-8")

ma_txt = ma_txt.replace("Material You v20.0", "Material You v21.0")

assert "private Runnable activeSubPageCloseAction = null;" in ma_txt, "activeSubPageCloseAction field not found"
ma_txt = ma_txt.replace(
    "private Runnable activeSubPageCloseAction = null;",
    "private Runnable activeSubPageCloseAction = null;\n"
    "    private LinearLayout monitorMainCol, testCenterOverlay;\n"
    "    private TextView targetLockBtn;",
    1
)

old_mon_wrap = """        LinearLayout col = new LinearLayout(this);
        col.setClipToPadding(false);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setPadding(dp(12), dp(0), dp(12), dp(4));
        col.setGravity(Gravity.CENTER_HORIZONTAL);"""
assert old_mon_wrap in ma_txt, "old_mon_wrap not found"

new_mon_wrap = """        FrameLayout monRoot = new FrameLayout(this);
        LinearLayout col = new LinearLayout(this);
        monitorMainCol = col;
        col.setClipToPadding(false);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setPadding(dp(12), dp(0), dp(12), dp(4));
        col.setGravity(Gravity.CENTER_HORIZONTAL);"""
ma_txt = ma_txt.replace(old_mon_wrap, new_mon_wrap, 1)

old_top_target = """        targetLabel = new TextView(this);
        targetLabel.setText(tr("टारगेट: ", "Target: ") + curTarget + "%");
        targetLabel.setTextSize(13.5f);
        targetLabel.setTypeface(Typeface.DEFAULT_BOLD);
        targetLabel.setTextColor(accentPrimary);
        topTarget.addView(targetLabel, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

        targetCard.addView(topTarget);

        targetSlider = createSlider(10, 100, 1, curTarget, val -> {
            prefs.edit().putInt(Prefs.TARGET_PERCENT, val).apply();
            targetLabel.setText(tr("टारगेट: ", "Target: ") + val + "%");
            refreshStats();
        });
        targetCard.addView(targetSlider);"""
assert old_top_target in ma_txt, "old_top_target not found"

new_top_target = """        targetLabel = new TextView(this);
        targetLabel.setText(tr("टारगेट: ", "Target: ") + curTarget + "%");
        targetLabel.setTextSize(13.5f);
        targetLabel.setTypeface(Typeface.DEFAULT_BOLD);
        targetLabel.setTextColor(accentPrimary);
        topTarget.addView(targetLabel, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

        targetLockBtn = new TextView(this);
        targetLockBtn.setTextSize(11f);
        targetLockBtn.setTypeface(Typeface.DEFAULT_BOLD);
        targetLockBtn.setPadding(dp(10), dp(4), dp(10), dp(4));
        topTarget.addView(targetLockBtn);

        targetCard.addView(topTarget);

        targetSlider = createSlider(10, 100, 1, curTarget, val -> {
            if (prefs.getBoolean(Prefs.TARGET_SLIDER_LOCKED, false)) return;
            prefs.edit().putInt(Prefs.TARGET_PERCENT, val).apply();
            targetLabel.setText(tr("टारगेट: ", "Target: ") + val + "%");
            refreshStats();
        });
        targetCard.addView(targetSlider);"""
ma_txt = ma_txt.replace(old_top_target, new_top_target, 1)

old_mon_end = """        addSwitchRow(tgtAdv, tr("प्री-टारगेट सॉफ्ट चेतावनी (-5%)", "Pre-Target Soft Notice (-5%)"),
                tr("टारगेट से 5% पहले शांत सूचना दें कि बैटरी तैयार होने वाली है", "Send a gentle heads-up 5% before target"),
                Prefs.PRE_TARGET_NOTIFY, null);

        updateProfileAvatarViews();
        sv.addView(col);
        return sv;"""
assert old_mon_end in ma_txt, "old_mon_end not found"

new_mon_end = """        addSwitchRow(tgtAdv, tr("प्री-टारगेट सॉफ्ट चेतावनी (-5%)", "Pre-Target Soft Notice (-5%)"),
                tr("टारगेट से 5% पहले शांत सूचना दें कि बैटरी तैयार होने वाली है", "Send a gentle heads-up 5% before target"),
                Prefs.PRE_TARGET_NOTIFY, null);

        Runnable applyTargetLockUi = () -> {
            boolean locked = prefs.getBoolean(Prefs.TARGET_SLIDER_LOCKED, false);
            targetSlider.setEnabled(!locked);
            targetSlider.setAlpha(locked ? 0.45f : 1.0f);
            minus1.setEnabled(!locked);
            plus1.setEnabled(!locked);
            minus1.setAlpha(locked ? 0.45f : 1.0f);
            plus1.setAlpha(locked ? 0.45f : 1.0f);
            targetLockBtn.setText(locked ? tr("🔒 लॉक है", "🔒 Locked") : tr("🔓 अनलॉक", "🔓 Unlock"));
            targetLockBtn.setTextColor(locked ? accentPrimary : textSub);
            GradientDrawable lbg = new GradientDrawable();
            lbg.setCornerRadius(dp(14));
            lbg.setColor(locked ? primaryContainer : bgTile);
            lbg.setStroke(dp(1), locked ? accentPrimary : strokeClr);
            targetLockBtn.setBackground(lbg);
        };
        applyTargetLockUi.run();
        targetLockBtn.setOnClickListener(v -> {
            boolean nextLocked = !prefs.getBoolean(Prefs.TARGET_SLIDER_LOCKED, false);
            prefs.edit().putBoolean(Prefs.TARGET_SLIDER_LOCKED, nextLocked).apply();
            applyTargetLockUi.run();
            Toast.makeText(this,
                    nextLocked ? tr("🔒 टारगेट स्लाइडर लॉक किया गया", "🔒 Target slider locked")
                               : tr("🔓 स्लाइडर अनलॉक हुआ — टारगेट सेट करके दोबारा लॉक करें", "🔓 Slider unlocked — set target then lock again"),
                    Toast.LENGTH_SHORT).show();
        });

        // Dedicated Home Screen 'टेस्ट करें / Test' Button
        LinearLayout testHomeBtn = new LinearLayout(this);
        testHomeBtn.setOrientation(LinearLayout.HORIZONTAL);
        testHomeBtn.setGravity(Gravity.CENTER);
        testHomeBtn.setPadding(dp(16), dp(10), dp(16), dp(10));
        GradientDrawable thBg = new GradientDrawable();
        thBg.setColor(primaryContainer);
        thBg.setCornerRadius(dp(20));
        thBg.setStroke(dp(1), accentPrimary);
        testHomeBtn.setBackground(thBg);
        LinearLayout.LayoutParams thLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        thLp.topMargin = dp(6);
        thLp.bottomMargin = dp(2);

        ImageView testIcon = new ImageView(this);
        testIcon.setImageResource(R.drawable.ic_sec_test);
        testIcon.setColorFilter(accentPrimary);
        LinearLayout.LayoutParams tiLp = new LinearLayout.LayoutParams(dp(18), dp(18));
        tiLp.rightMargin = dp(8);
        testHomeBtn.addView(testIcon, tiLp);

        TextView testHomeTxt = new TextView(this);
        testHomeTxt.setText(tr("टेस्ट करें", "Test"));
        testHomeTxt.setTextSize(13.5f);
        testHomeTxt.setTypeface(Typeface.DEFAULT_BOLD);
        testHomeTxt.setTextColor(accentPrimary);
        testHomeBtn.addView(testHomeTxt);

        testHomeBtn.setOnClickListener(v -> openDynamicTestCenter());
        col.addView(testHomeBtn, thLp);

        testCenterOverlay = new LinearLayout(this);
        testCenterOverlay.setOrientation(LinearLayout.VERTICAL);
        testCenterOverlay.setPadding(dp(14), dp(6), dp(14), dp(24));
        testCenterOverlay.setVisibility(View.GONE);

        monRoot.addView(col, new FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.WRAP_CONTENT));
        monRoot.addView(testCenterOverlay, new FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.WRAP_CONTENT));
        updateProfileAvatarViews();
        sv.addView(monRoot);
        return sv;"""
ma_txt = ma_txt.replace(old_mon_end, new_mon_end, 1)

old_prof_test_btn = """        MaterialButton testAlarmProfileBtn = makePillOutlinedButton(tr("🔊 अलार्म टेस्ट करें (टेस्ट बटन)", "🔊 Test Alarm Sound & Screen"));
        testAlarmProfileBtn.setOnClickListener(v -> {
            Intent a = new Intent(this, AlarmActivity.class);
            a.putExtra("percent", BatteryInfo.read(this).percent);
            a.putExtra("type", "test");
            startActivity(a);
        });
        profileCard.addView(testAlarmProfileBtn);"""
assert old_prof_test_btn in ma_txt, "old_prof_test_btn not found"
ma_txt = ma_txt.replace(old_prof_test_btn, "", 1)

old_card_header = """    private void addCardHeader(LinearLayout card, String title, String sub) {
        LinearLayout headerRow = new LinearLayout(this);
        headerRow.setTag("CARD_HEADER");
        headerRow.setOrientation(LinearLayout.HORIZONTAL);
        headerRow.setGravity(Gravity.CENTER_VERTICAL);
        headerRow.setPadding(0, dp(1), 0, dp(1));

        LinearLayout textCol = new LinearLayout(this);
        textCol.setOrientation(LinearLayout.VERTICAL);

        TextView t = new TextView(this);
        t.setText(title);
        t.setTextSize(13.5f);"""
assert old_card_header in ma_txt, "old_card_header not found"

new_card_header = """    private int pickSectionVectorIcon(String title) {
        String s = title != null ? title : "";
        if (s.contains("अलार्म कंट्रोल") || s.contains("Charging Alarm")) return R.drawable.ic_sec_alarm;
        if (s.contains("स्मार्ट अलार्म") || s.contains("Smart Alarm")) return R.drawable.ic_sec_smart;
        if (s.contains("लो बैटरी") || s.contains("Low Battery")) return R.drawable.ic_sec_low_batt;
        if (s.contains("कस्टम प्रतिशत") || s.contains("Custom %")) return R.drawable.ic_sec_percent;
        if (s.contains("वॉयस") || s.contains("Voice") || s.contains("TTS")) return R.drawable.ic_sec_voice;
        if (s.contains("ऑटो") || s.contains("ज़ीरो-रैम") || s.contains("Auto")) return R.drawable.ic_sec_auto;
        if (s.contains("शेड्यूलर") || s.contains("Scheduler")) return R.drawable.ic_sec_schedule;
        if (s.contains("सुरक्षा") || s.contains("डिटेक्शन") || s.contains("Security") || s.contains("Detection")) return R.drawable.ic_sec_shield;
        if (s.contains("सेल्फी") || s.contains("इंट्रूडर") || s.contains("Intruder")) return R.drawable.ic_sec_camera;
        if (s.contains("डायग्नोस्टिक्स") || s.contains("Diagnostics")) return R.drawable.ic_sec_diagnostics;
        if (s.contains("चार्ट") || s.contains("Chart")) return R.drawable.ic_sec_chart;
        if (s.contains("आइडल") || s.contains("Idle")) return R.drawable.ic_sec_idle;
        if (s.contains("मासिक") || s.contains("Monthly")) return R.drawable.ic_sec_calendar;
        if (s.contains("सुझाव") || s.contains("Suggestions")) return R.drawable.ic_sec_smart;
        if (s.contains("सेशन") || s.contains("Session")) return R.drawable.ic_sec_history;
        if (s.contains("प्रोफ़ाइल") || s.contains("Profile")) return R.drawable.ic_sec_profile;
        if (s.contains("क्लाउड") || s.contains("Cloud")) return R.drawable.ic_sec_cloud;
        if (s.contains("ट्यूटोरियल") || s.contains("गाइड") || s.contains("Guided")) return R.drawable.ic_sec_guide;
        if (s.contains("थीम") || s.contains("Material You") || s.contains("Theme")) return R.drawable.ic_sec_theme;
        return R.drawable.ic_sec_tune;
    }

    private String stripLeadingEmoji(String s) {
        if (s == null) return "";
        return s.replaceAll("^[\\\\p{So}\\\\p{Cs}\\\\uFE0F\\\\u200D\\\\s]+", "").trim();
    }

    private void addCardHeader(LinearLayout card, String title, String sub) {
        LinearLayout headerRow = new LinearLayout(this);
        headerRow.setTag("CARD_HEADER");
        headerRow.setOrientation(LinearLayout.HORIZONTAL);
        headerRow.setGravity(Gravity.CENTER_VERTICAL);
        headerRow.setPadding(0, dp(2), 0, dp(2));

        FrameLayout iconBadge = new FrameLayout(this);
        GradientDrawable ibg = new GradientDrawable();
        ibg.setShape(GradientDrawable.OVAL);
        ibg.setColor(primaryContainer);
        iconBadge.setBackground(ibg);
        ImageView iv = new ImageView(this);
        iv.setImageResource(pickSectionVectorIcon(title));
        iv.setColorFilter(accentPrimary);
        FrameLayout.LayoutParams ivLp = new FrameLayout.LayoutParams(dp(20), dp(20), Gravity.CENTER);
        iconBadge.addView(iv, ivLp);
        LinearLayout.LayoutParams badgeLp = new LinearLayout.LayoutParams(dp(38), dp(38));
        badgeLp.rightMargin = dp(12);
        headerRow.addView(iconBadge, badgeLp);

        LinearLayout textCol = new LinearLayout(this);
        textCol.setTag("CARD_TEXT_COL");
        textCol.setOrientation(LinearLayout.VERTICAL);

        TextView t = new TextView(this);
        String cleanTitle = stripLeadingEmoji(title);
        t.setText(cleanTitle.isEmpty() ? title : cleanTitle);
        t.setTextSize(13.5f);"""
ma_txt = ma_txt.replace(old_card_header, new_card_header, 1)

old_subpage_sizing = """            card.setPadding(dp(16), dp(14), dp(16), dp(14));
            if (child.getLayoutParams() instanceof LinearLayout.LayoutParams) {
                ((LinearLayout.LayoutParams) child.getLayoutParams()).bottomMargin = dp(10);
            }

            View first = card.getChildAt(0);
            first.setPadding(dp(2), dp(6), dp(2), dp(6));
            String sectionTitle = extractCardTitle(first);

            if (first instanceof android.view.ViewGroup && ((android.view.ViewGroup) first).getChildCount() > 0) {
                View textCol = ((android.view.ViewGroup) first).getChildAt(0);
                if (textCol instanceof android.view.ViewGroup) {
                    android.view.ViewGroup tcg = (android.view.ViewGroup) textCol;
                    if (tcg.getChildCount() > 0 && tcg.getChildAt(0) instanceof TextView) {
                        ((TextView) tcg.getChildAt(0)).setTextSize(15.5f);
                    }
                    if (tcg.getChildCount() > 1 && tcg.getChildAt(1) instanceof TextView) {
                        TextView subTv = (TextView) tcg.getChildAt(1);
                        subTv.setTextSize(12f);
                        subTv.setPadding(0, dp(3), 0, 0);
                    }
                }
            }"""
assert old_subpage_sizing in ma_txt, "old_subpage_sizing not found"

new_subpage_sizing = """            card.setPadding(dp(16), dp(18), dp(16), dp(18));
            if (child.getLayoutParams() instanceof LinearLayout.LayoutParams) {
                ((LinearLayout.LayoutParams) child.getLayoutParams()).bottomMargin = dp(12);
            }

            View first = card.getChildAt(0);
            first.setPadding(dp(2), dp(8), dp(2), dp(8));
            String sectionTitle = extractCardTitle(first);

            View textCol = first.findViewWithTag("CARD_TEXT_COL");
            if (textCol instanceof android.view.ViewGroup) {
                android.view.ViewGroup tcg = (android.view.ViewGroup) textCol;
                if (tcg.getChildCount() > 0 && tcg.getChildAt(0) instanceof TextView) {
                    ((TextView) tcg.getChildAt(0)).setTextSize(16f);
                }
                if (tcg.getChildCount() > 1 && tcg.getChildAt(1) instanceof TextView) {
                    TextView subTv = (TextView) tcg.getChildAt(1);
                    subTv.setTextSize(12.5f);
                    subTv.setPadding(0, dp(4), 0, 0);
                }
            }"""
ma_txt = ma_txt.replace(old_subpage_sizing, new_subpage_sizing, 1)

ma_txt = ma_txt.replace(
    'addSwitchRow(monAdv, tr("लॉक स्क्रीन स्मार्ट विजेट", "Lock Screen Smart Widget"),',
    'addSwitchRow(monAdv, tr("चार्जिंग पावर (W) दशमलव में", "Exact Charging Wattage (0.1W)"),\n'
    '                tr("पावर को 18W की बजाय सटीक 18.4 W में दिखाएँ", "Show precise decimal wattage during charging"),\n'
    '                Prefs.SHOW_EXACT_WATTS, this::refreshStats);\n'
    '        addSwitchRow(monAdv, tr("लॉक स्क्रीन स्मार्ट विजेट", "Lock Screen Smart Widget"),',
    1
)

ma_txt = ma_txt.replace(
    'addIntStepSliderRow(rulesAdv, tr("कूल-डाउन ड्रॉप (°C)", "Cool-Down Drop (°C)"),',
    'addIntStepSliderRow(rulesAdv, tr("रिपीट रिमाइंडर अधिकतम सीमा", "Max Repeat Reminder Count"),\n'
    '                Prefs.MAX_REPEAT_COUNT, 1, 10, 1, 5, "x");\n'
    '        addIntStepSliderRow(rulesAdv, tr("कूल-डाउन ड्रॉप (°C)", "Cool-Down Drop (°C)"),',
    1
)

ma_txt = ma_txt.replace(
    'addSwitchRow(smartAdv, tr("अलार्म पर लॉक स्क्रीन तुरंत जगाएँ", "Instant Wake Lock Screen on Alarm"),',
    'addIntStepSliderRow(smartAdv, tr("अलार्म स्मूथ फेड-इन अवधि", "Smooth Alarm Fade-In Duration"),\n'
    '                Prefs.GENTLE_FADE_IN_SEC, 0, 15, 1, 3, "s");\n'
    '        addSwitchRow(smartAdv, tr("अलार्म पर लॉक स्क्रीन तुरंत जगाएँ", "Instant Wake Lock Screen on Alarm"),',
    1
)

ma_txt = ma_txt.replace(
    'addSwitchRow(lowAdv, tr("केवल वॉइस लो-बैटरी अलर्ट", "Voice-Only Low Battery Alert"),',
    'addSwitchRow(lowAdv, tr("चार्जर जुड़ते ही लो-बैटरी अलर्ट साफ़ करें", "Auto-Clear Low Alert on Plug-In"),\n'
    '                tr("चार्जर लगते ही लो-बैटरी चेतावनी अपने-आप हट जाए", "Clear low-battery alert immediately on charging"),\n'
    '                Prefs.AUTO_CLEAR_LOW_ON_PLUG, null);\n'
    '        addSwitchRow(lowAdv, tr("केवल वॉइस लो-बैटरी अलर्ट", "Voice-Only Low Battery Alert"),',
    1
)

ma_txt = ma_txt.replace(
    'addIntStepSliderRow(autoAdv, tr("अनप्लग शटडाउन डिले (0 RAM)", "Unplug Shutdown Delay (0 RAM)"),',
    'addSwitchRow(autoAdv, tr("USB पोर्ट धीमी चार्जिंग सूचना", "USB Port Slow Charging Notice"),\n'
    '                tr("कंप्यूटर/USB पोर्ट से चार्ज होने पर तुरंत सूचना दें", "Notify when connected to a slow USB port"),\n'
    '                Prefs.USB_SLOW_NOTICE, null);\n'
    '        addIntStepSliderRow(autoAdv, tr("अनप्लग शटडाउन डिले (0 RAM)", "Unplug Shutdown Delay (0 RAM)"),',
    1
)

ma_txt = ma_txt.replace(
    'addSwitchRow(safeAdv, tr("ओवरहीट पर अधिकतम वॉल्यूम बूस्ट", "Thermal Critical Max-Volume Boost"),',
    'addSwitchRow(safeAdv, tr("दोबारा प्लग-इन पर थेफ्ट ग्रेस रद्द", "Cancel Theft Grace on Re-Plug"),\n'
    '                tr("गलती से केबल ढीली होकर दोबारा जुड़ जाए तो ग्रेस टाइमर रुक जाए", "Auto-cancel theft grace timer if cable reconnects"),\n'
    '                Prefs.CANCEL_THEFT_ON_REPLUG, null);\n'
    '        addSwitchRow(safeAdv, tr("ओवरहीट पर अधिकतम वॉल्यूम बूस्ट", "Thermal Critical Max-Volume Boost"),',
    1
)

ma_txt = ma_txt.replace(
    'addIntStepSliderRow(histAdv, tr("न्यूनतम सेशन अवधि फ़िल्टर", "Min Session Duration Filter"),',
    'addSwitchRow(histAdv, tr("अधूरे (<2% गेन) सेशन अनदेखा करें", "Ignore Tiny (<2% Gain) Sessions"),\n'
    '                tr("1%–2% के छोटे प्लग-इन से हिस्ट्री साफ़ रखें", "Keep history clean by skipping tiny plug-ins"),\n'
    '                Prefs.IGNORE_TINY_SESSIONS, () -> {\n'
    '                    boolean v = prefs.getBoolean(Prefs.IGNORE_TINY_SESSIONS, true);\n'
    '                    getSharedPreferences("charge_history", Context.MODE_PRIVATE).edit().putBoolean("ignore_tiny_sessions", v).apply();\n'
    '                });\n'
    '        addIntStepSliderRow(histAdv, tr("न्यूनतम सेशन अवधि फ़िल्टर", "Min Session Duration Filter"),',
    1
)

ma_txt = ma_txt.replace(
    'addSwitchRow(ttsAdv, tr("अलार्म ऑडियो स्ट्रीम उपयोग करें", "Use Alarm Audio Stream for TTS"),',
    'addSwitchRow(ttsAdv, tr("वॉइस अलर्ट में तापमान भी बोलें", "Speak Battery Temperature in Alerts"),\n'
    '                tr("चार्ज अलर्ट बोलते समय बैटरी का वर्तमान तापमान भी बताए", "Include current battery temperature in voice alerts"),\n'
    '                Prefs.TTS_SPEAK_TEMP, null);\n'
    '        addSwitchRow(ttsAdv, tr("अलार्म ऑडियो स्ट्रीम उपयोग करें", "Use Alarm Audio Stream for TTS"),',
    1
)

old_est_cap = 'int estCap = b.estimatedFullCapacityMah();'
assert old_est_cap in ma_txt, "old_est_cap not found"
new_est_cap = 'int customMah = prefs.getInt(Prefs.CUSTOM_DESIGN_MAH, 0);\n        int estCap = customMah > 0 ? customMah : b.estimatedFullCapacityMah();'
ma_txt = ma_txt.replace(old_est_cap, new_est_cap, 1)

tc_anchor = "    private void addPercentSliderRow("
assert tc_anchor in ma_txt, "tc_anchor not found"

dynamic_test_center = """    private void openDynamicTestCenter() {
        if (monitorMainCol == null || testCenterOverlay == null) return;
        testCenterOverlay.removeAllViews();

        LinearLayout topRow = new LinearLayout(this);
        topRow.setOrientation(LinearLayout.HORIZONTAL);
        topRow.setGravity(Gravity.CENTER_VERTICAL);
        LinearLayout.LayoutParams trLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        trLp.bottomMargin = dp(12);

        Runnable closeTestCenter = () -> {
            testCenterOverlay.setVisibility(View.GONE);
            monitorMainCol.setVisibility(View.VISIBLE);
            activeSubPageCloseAction = null;
            scrollParentToTop(monitorMainCol);
            int animMs = DeviceCompat.tabAnimDurationMs(this);
            if (animMs > 0) {
                monitorMainCol.setAlpha(0f);
                monitorMainCol.setTranslationX(-dp(18));
                monitorMainCol.animate().alpha(1f).translationX(0f).setDuration(animMs)
                        .setInterpolator(new android.view.animation.DecelerateInterpolator()).start();
            } else {
                monitorMainCol.setAlpha(1f);
                monitorMainCol.setTranslationX(0f);
            }
        };

        TextView backBtn = makeQuickChip(tr("← वापस", "← Back"), v -> closeTestCenter.run());
        backBtn.setTextSize(13f);
        backBtn.setPadding(dp(14), dp(8), dp(14), dp(8));
        topRow.addView(backBtn);

        TextView titleTv = new TextView(this);
        titleTv.setText(tr("टेस्ट सेंटर (सक्रिय अलार्म)", "Test Center (Active Features)"));
        titleTv.setTextSize(16.5f);
        titleTv.setTypeface(Typeface.DEFAULT_BOLD);
        titleTv.setTextColor(textPrimary);
        titleTv.setPadding(dp(10), 0, dp(4), 0);
        topRow.addView(titleTv, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        testCenterOverlay.addView(topRow, trLp);

        TextView subInfo = new TextView(this);
        subInfo.setText(tr("केवल वही अलार्म और वॉइस फीचर्स दिख रहे हैं जो वर्तमान में चालू (ON) हैं। किसी भी फीचर पर टैप करके तुरंत असली रिंगटोन व वॉइस टेस्ट करें।",
                "Showing only features currently turned ON. Tap any item to preview its real ringtone & voice alert."));
        subInfo.setTextSize(12f);
        subInfo.setTextColor(textSub);
        subInfo.setPadding(dp(4), 0, dp(4), dp(12));
        testCenterOverlay.addView(subInfo);

        int pct = BatteryInfo.read(this).percent;
        int addedCount = 0;

        if (prefs.getBoolean(Prefs.MONITOR_ENABLED, true)) {
            int tgt = Prefs.effectiveTargetPercent(this);
            addTestCenterRow(testCenterOverlay,
                    tr("टारगेट चार्ज अलार्म (" + tgt + "%)", "Target Charge Alarm (" + tgt + "%)"),
                    tr("चुनी हुई रिंगटोन + वॉइस अनाउंसमेंट का लाइव टेस्ट", "Live preview of selected ringtone + voice"),
                    () -> launchAlarmPreview("charge", tgt));
            addedCount++;
        }
        if (prefs.getBoolean(Prefs.FULL_CHARGE_ALARM, true)) {
            addTestCenterRow(testCenterOverlay,
                    tr("फुल चार्ज (100%) अलार्म", "Full Charge (100%) Alarm"),
                    tr("100% पूरा होने पर बजने वाला अलार्म और वॉइस", "Full 100% alarm sound & voice preview"),
                    () -> launchAlarmPreview("full", 100));
            addedCount++;
        }
        if (prefs.getBoolean(Prefs.OVERCHARGE_REMINDER, true)) {
            addTestCenterRow(testCenterOverlay,
                    tr("ओवरचार्ज रिमाइंडर", "Overcharge Reminder"),
                    tr("टारगेट से ज़्यादा चार्ज होने की चेतावनी", "Preview overcharge reminder alert"),
                    () -> launchAlarmPreview("over", Math.min(100, pct + 5)));
            addedCount++;
        }
        if (prefs.getBoolean(Prefs.SMART_NIGHT_LIMIT, false)) {
            int nt = prefs.getInt(Prefs.NIGHT_LIMIT_PERCENT, 80);
            addTestCenterRow(testCenterOverlay,
                    tr("स्मार्ट नाइट लिमिट (" + nt + "%)", "Smart Night Limit (" + nt + "%)"),
                    tr("रात की चार्जिंग सीमा अलार्म का प्रीव्यू", "Preview night charging limit alert"),
                    () -> launchAlarmPreview("night_limit", nt));
            addedCount++;
        }
        if (prefs.getBoolean(Prefs.TEMP_WARNING_ENABLED, true)) {
            int tl = prefs.getInt(Prefs.TEMP_WARNING_LEVEL, 45);
            addTestCenterRow(testCenterOverlay,
                    tr("ओवरहीट सुरक्षा अलार्म (" + tl + "°C)", "Overheat Protection Alarm (" + tl + "°C)"),
                    tr("अधिक तापमान होने पर बजने वाली चेतावनी", "Preview overheat warning alarm & voice"),
                    () -> launchAlarmPreview("temp", tl));
            addedCount++;
        }
        if (prefs.getBoolean(Prefs.ANTITHEFT_ENABLED, false)) {
            addTestCenterRow(testCenterOverlay,
                    tr("एंटी-थेफ्ट (चार्जर हटाने का) अलार्म", "Anti-Theft Unplug Alarm"),
                    tr("चार्जर हटने पर बजने वाला सुरक्षा सायरन", "Preview anti-theft security siren & voice"),
                    () -> launchAlarmPreview("theft", pct));
            addedCount++;
        }
        if (prefs.getBoolean(Prefs.MOTION_ALARM_ENABLED, false)) {
            addTestCenterRow(testCenterOverlay,
                    tr("मोशन / पॉकेट सुरक्षा अलार्म", "Motion / Pocket Security Alarm"),
                    tr("फ़ोन हिलने पर बजने वाला मोशन अलार्म", "Preview motion detection alarm & voice"),
                    () -> launchAlarmPreview("motion", pct));
            addedCount++;
        }
        if (prefs.getBoolean(Prefs.CUSTOM_ALERTS_ENABLED, true)) {
            addTestCenterRow(testCenterOverlay,
                    tr("कस्टम प्रतिशत माइलस्टोन अलर्ट", "Custom % Milestone Alert"),
                    tr("कस्टम % पूरा होने की सूचना और वॉइस", "Preview custom percentage milestone alert"),
                    () -> launchAlarmPreview("milestone", pct));
            addedCount++;
        }
        if (prefs.getBoolean(Prefs.PLUG_VOICE_ENABLED, true)) {
            addTestCenterRow(testCenterOverlay,
                    tr("चार्जर प्लग-इन वॉइस अनाउंसमेंट", "Charger Plug-In Voice Announcement"),
                    tr("आपके नाम और कस्टम संदेश के साथ लाइव वॉइस सुनें", "Hear live plug-in voice greeting"),
                    () -> VoiceAnnouncer.speakOnce(this, VoiceAnnouncer.connectedText(this)));
            addTestCenterRow(testCenterOverlay,
                    tr("चार्जर अनप्लग वॉइस अनाउंसमेंट", "Charger Unplug Voice Announcement"),
                    tr("चार्जर हटने पर बोलने वाला वॉइस संदेश सुनें", "Hear live unplug voice greeting"),
                    () -> VoiceAnnouncer.speakOnce(this, VoiceAnnouncer.disconnectedText(this)));
            addedCount += 2;
        }

        if (addedCount == 0) {
            TextView emptyTv = new TextView(this);
            emptyTv.setText(tr("अभी कोई भी अलार्म या वॉइस फीचर चालू नहीं है। पहले 'अलार्म' या 'सुरक्षा' टैब से कोई फीचर चालू करें।",
                    "No alarms or voice features are currently enabled. Turn on a feature in Alarms or Safety first."));
            emptyTv.setTextSize(13f);
            emptyTv.setTextColor(textSub);
            emptyTv.setPadding(dp(12), dp(20), dp(12), dp(20));
            testCenterOverlay.addView(emptyTv);
        }

        monitorMainCol.setVisibility(View.GONE);
        testCenterOverlay.setVisibility(View.VISIBLE);
        activeSubPageCloseAction = closeTestCenter;
        scrollParentToTop(testCenterOverlay);

        int animMs = DeviceCompat.tabAnimDurationMs(this);
        if (animMs > 0) {
            testCenterOverlay.setAlpha(0f);
            testCenterOverlay.setTranslationX(dp(26));
            testCenterOverlay.animate().alpha(1f).translationX(0f).setDuration(animMs + 30)
                    .setInterpolator(new android.view.animation.DecelerateInterpolator()).start();
        } else {
            testCenterOverlay.setAlpha(1f);
            testCenterOverlay.setTranslationX(0f);
        }
    }

    private void addTestCenterRow(LinearLayout parent, String title, String sub, Runnable onTest) {
        LinearLayout card = addCard(parent, dp(14), dp(12), dp(10));
        LinearLayout row = new LinearLayout(this);
        row.setOrientation(LinearLayout.HORIZONTAL);
        row.setGravity(Gravity.CENTER_VERTICAL);

        LinearLayout textCol = new LinearLayout(this);
        textCol.setOrientation(LinearLayout.VERTICAL);

        TextView t = new TextView(this);
        t.setText(title);
        t.setTextSize(14f);
        t.setTypeface(Typeface.DEFAULT_BOLD);
        t.setTextColor(textPrimary);
        textCol.addView(t);

        TextView s = new TextView(this);
        s.setText(sub);
        s.setTextSize(11.5f);
        s.setTextColor(textSub);
        s.setPadding(0, dp(2), 0, 0);
        textCol.addView(s);

        row.addView(textCol, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

        TextView btn = makeQuickChip(tr("▶ टेस्ट", "▶ Test"), v -> onTest.run());
        btn.setTextSize(12f);
        btn.setPadding(dp(12), dp(7), dp(12), dp(7));
        row.addView(btn);
        card.addView(row);
    }

    private void launchAlarmPreview(String type, int val) {
        Intent a = new Intent(this, AlarmActivity.class);
        a.putExtra("percent", val);
        a.putExtra("type", type);
        startActivity(a);
    }

    private void addPercentSliderRow("""
ma_txt = ma_txt.replace(tc_anchor, dynamic_test_center, 1)

ma_p.write_text(ma_txt, encoding="utf-8")
print("All v21.0 Target Lock, Dynamic Test Center, Uniform Vector Icons, Voltage/Health Fix patches applied cleanly!")
EOF_V21
