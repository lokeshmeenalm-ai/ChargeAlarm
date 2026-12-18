#!/usr/bin/env bash
set -euo pipefail

echo "=== Applying ChargeAlarm v25.0 (Per-Alarm 3-Way Alert Mode: Alarm / TTS / Both + Ultra-Premium Home UI + Search Index) ==="

python3 - << 'PYEOF'
import os

# ------------------------------------------------------------------
# 1. Create Crisp Material 3 Vector Icons for 2x2 Monitor Stats Grid
# ------------------------------------------------------------------
DRAWABLE_DIR = "app/src/main/res/drawable"
os.makedirs(DRAWABLE_DIR, exist_ok=True)

vectors = {
    "ic_ui_temp.xml": "M15,13V5c0,-1.66 -1.34,-3 -3,-3S9,3.34 9,5v8c-1.21,0.91 -2,2.37 -2,4 0,2.76 2.24,5 5,5s5,-2.24 5,-5c0,-1.63 -0.79,-3.09 -2,-4zm-4,-8c0,-0.55 0.45,-1 1,-1s1,0.45 1,1h-1v1h1v2h-1v1h1v2h-2V5z",
    "ic_ui_volt.xml": "M14.69,2.21L4.33,11.49c-0.64,0.58 -0.28,1.65 0.58,1.73L13,14l-4.85,6.76c-0.22,0.31 -0.19,0.74 0.08,1.01 0.3,0.3 0.77,0.31 1.08,0.02l10.36,-9.28c0.64,-0.58 0.28,-1.65 -0.58,-1.73L11,10l4.85,-6.76c0.22,-0.31 0.19,-0.74 -0.08,-1.01 -0.3,-0.3 -0.77,-0.31 -1.08,-0.02z",
    "ic_ui_health.xml": "M12,21.35l-1.45,-1.32C5.4,15.36 2,12.28 2,8.5 2,5.42 4.42,3 7.5,3c1.74,0 3.41,0.81 4.5,2.09C13.09,3.81 14.76,3 16.5,3 19.58,3 22,5.42 22,8.5c0,3.78 -3.4,6.86 -8.55,11.54L12,21.35z",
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
print("OK: Created ic_ui_temp.xml, ic_ui_volt.xml, ic_ui_health.xml")

# ------------------------------------------------------------------
# 2. Prefs.java — Add 3-Way Alert Mode (0 = Both, 1 = Alarm Only, 2 = TTS Only)
# ------------------------------------------------------------------
prefs_path = "app/src/main/java/com/chargealarm/app/Prefs.java"
with open(prefs_path, "r", encoding="utf-8") as f:
    prefs = f.read()

if "ALERT_MODE_PREFIX" not in prefs:
    anchor = "    public static boolean shouldSilenceForCall(Context c) {"
    assert anchor in prefs, "shouldSilenceForCall anchor not found in Prefs.java"
    add_code = """    public static final String ALERT_MODE_PREFIX = "alert_mode_";
    public static final int ALERT_MODE_BOTH = 0;
    public static final int ALERT_MODE_ALARM_ONLY = 1;
    public static final int ALERT_MODE_TTS_ONLY = 2;

    public static String normalizeAlertType(String type) {
        if (type == null || type.isEmpty() || "target".equals(type)) return "charge";
        return type;
    }

    public static int getAlertMode(Context c, String type) {
        if (c == null) return ALERT_MODE_BOTH;
        String norm = normalizeAlertType(type);
        int v = get(c).getInt(ALERT_MODE_PREFIX + norm, ALERT_MODE_BOTH);
        if (v < 0 || v > 2) return ALERT_MODE_BOTH;
        return v;
    }

    public static void setAlertMode(Context c, String type, int mode) {
        if (c == null) return;
        String norm = normalizeAlertType(type);
        int safe = (mode < 0 || mode > 2) ? ALERT_MODE_BOTH : mode;
        get(c).edit().putInt(ALERT_MODE_PREFIX + norm, safe).apply();
    }

    public static String alertModeLabel(Context c, int mode) {
        boolean hi = isHindi(c);
        if (mode == ALERT_MODE_ALARM_ONLY) return hi ? "केवल अलार्म" : "Alarm Only";
        if (mode == ALERT_MODE_TTS_ONLY) return hi ? "केवल TTS" : "TTS Only";
        return hi ? "दोनों (अलार्म + TTS)" : "Both (Alarm + TTS)";
    }

    public static boolean shouldSilenceForCall(Context c) {"""
    prefs = prefs.replace(anchor, add_code, 1)
    with open(prefs_path, "w", encoding="utf-8") as f:
        f.write(prefs)
print("OK: Prefs.java updated with 3-way alert modes")

# ------------------------------------------------------------------
# 3. BatteryMonitorService.java — Enforce 3-Way Alert Mode + Clean Audio Ducking
#    + Slow Charger & Cool-Down notification modes
# ------------------------------------------------------------------
bms_path = "app/src/main/java/com/chargealarm/app/BatteryMonitorService.java"
with open(bms_path, "r", encoding="utf-8") as f:
    bms = f.read()

old_cd_notify = """        getSystemService(NotificationManager.class).notify(N_COOLDOWN, n);
    }"""
new_cd_notify = """        int cdMode = Prefs.getAlertMode(this, "cooldown");
        boolean silenced = Prefs.shouldSilenceForCall(this);
        if (silenced) {
            n = new NotificationCompat.Builder(this, CH_CALL_SILENT)
                    .setSmallIcon(R.drawable.ic_notification)
                    .setContentTitle(hi ? ("तापमान सामान्य (" + tempC + "°C)") : ("Temperature Normal (" + tempC + "°C)"))
                    .setContentText(VoiceAnnouncer.cooldownText(this))
                    .setPriority(NotificationCompat.PRIORITY_DEFAULT)
                    .setSilent(true)
                    .setAutoCancel(true)
                    .build();
        } else if (cdMode == Prefs.ALERT_MODE_TTS_ONLY) {
            n = new NotificationCompat.Builder(this, CH_CALL_SILENT)
                    .setSmallIcon(R.drawable.ic_notification)
                    .setContentTitle(hi ? ("तापमान सामान्य (" + tempC + "°C)") : ("Temperature Normal (" + tempC + "°C)"))
                    .setContentText(VoiceAnnouncer.cooldownText(this))
                    .setPriority(NotificationCompat.PRIORITY_DEFAULT)
                    .setSilent(true)
                    .setAutoCancel(true)
                    .build();
            VoiceAnnouncer.speakOnce(this, VoiceAnnouncer.cooldownText(this));
        } else if (cdMode == Prefs.ALERT_MODE_BOTH) {
            VoiceAnnouncer.speakOnce(this, VoiceAnnouncer.cooldownText(this));
        }
        getSystemService(NotificationManager.class).notify(N_COOLDOWN, n);
    }"""
if "Prefs.getAlertMode(this, \"cooldown\")" not in bms:
    assert old_cd_notify in bms, "notifyCooldown tail not found"
    bms = bms.replace(old_cd_notify, new_cd_notify, 1)

old_slow_notify = """        getSystemService(NotificationManager.class).notify(N_SLOW, n);
    }"""
new_slow_notify = """        int slowMode = Prefs.getAlertMode(this, "slow");
        boolean silencedSlow = Prefs.shouldSilenceForCall(this);
        String slowMsg = hi ? "आपका केबल या एडॉप्टर बहुत धीमा चार्ज कर रहा है।" : "Your cable or adapter is charging very slowly.";
        if (silencedSlow) {
            n = new NotificationCompat.Builder(this, CH_CALL_SILENT)
                    .setSmallIcon(R.drawable.ic_notification)
                    .setContentTitle(hi ? ("धीमी चार्जिंग मिली (" + ma + " mA)") : ("Slow Charging (" + ma + " mA)"))
                    .setContentText(slowMsg)
                    .setPriority(NotificationCompat.PRIORITY_DEFAULT)
                    .setSilent(true)
                    .setAutoCancel(true)
                    .build();
        } else if (slowMode == Prefs.ALERT_MODE_TTS_ONLY) {
            n = new NotificationCompat.Builder(this, CH_CALL_SILENT)
                    .setSmallIcon(R.drawable.ic_notification)
                    .setContentTitle(hi ? ("धीमी चार्जिंग मिली (" + ma + " mA)") : ("Slow Charging (" + ma + " mA)"))
                    .setContentText(slowMsg)
                    .setPriority(NotificationCompat.PRIORITY_DEFAULT)
                    .setSilent(true)
                    .setAutoCancel(true)
                    .build();
            VoiceAnnouncer.speakOnce(this, slowMsg);
        } else if (slowMode == Prefs.ALERT_MODE_BOTH) {
            VoiceAnnouncer.speakOnce(this, slowMsg);
        }
        getSystemService(NotificationManager.class).notify(N_SLOW, n);
    }"""
if "Prefs.getAlertMode(this, \"slow\")" not in bms:
    assert old_slow_notify in bms, "notifySlowCharger tail not found"
    bms = bms.replace(old_slow_notify, new_slow_notify, 1)

old_play_start = """        final boolean dndQuiet = Prefs.isDndSyncedQuiet(this);
        if (quiet && !dndQuiet) return;"""
new_play_start = """        final boolean dndQuiet = Prefs.isDndSyncedQuiet(this);
        if (quiet && !dndQuiet) return;
        final int alertMode = Prefs.getAlertMode(this, type);
        final boolean playTone = (alertMode != Prefs.ALERT_MODE_TTS_ONLY);
        final boolean playTts = (alertMode != Prefs.ALERT_MODE_ALARM_ONLY)
                && (alertMode == Prefs.ALERT_MODE_TTS_ONLY || prefs.getBoolean(Prefs.VOICE_ANNOUNCE_ENABLED, true));"""
if "final int alertMode = Prefs.getAlertMode(this, type);" not in bms:
    assert old_play_start in bms, "startServiceAlarmPlayback anchor not found"
    bms = bms.replace(old_play_start, new_play_start, 1)

old_player_try = """        try {
            String customUri = prefs.getString(Prefs.ALARM_RINGTONE_URI, "");"""
new_player_try = """        final float targetMaxVol = Prefs.getEffectiveAlarmVolumeFloat(this);
        if (playTone) try {
            String customUri = prefs.getString(Prefs.ALARM_RINGTONE_URI, "");"""
if "if (playTone) try {" not in bms:
    assert old_player_try in bms, "MediaPlayer try anchor not found"
    bms = bms.replace(old_player_try, new_player_try, 1)

old_tts_check = """        try {
            boolean skipVoice = "milestone".equals(type) && prefs.getInt(Prefs.CUSTOM_ALERT_MODE, 0) == 1;
            if (!skipVoice && prefs.getBoolean(Prefs.VOICE_ANNOUNCE_ENABLED, true)) {"""
new_tts_check = """        try {
            boolean skipVoice = !playTts || ("milestone".equals(type) && alertMode == Prefs.ALERT_MODE_ALARM_ONLY);
            if (!skipVoice) {"""
if "boolean skipVoice = !playTts" not in bms:
    assert old_tts_check in bms, "svcTts check anchor not found"
    bms = bms.replace(old_tts_check, new_tts_check, 1)

old_svc_speak = """                        svcTts.speak(msg, TextToSpeech.QUEUE_FLUSH, params, "svc_alarm_tts");"""
new_svc_speak = """                        if (playTone && svcPlayer != null) {
                            try {
                                svcTts.setOnUtteranceProgressListener(new android.speech.tts.UtteranceProgressListener() {
                                    @Override public void onStart(String utteranceId) {
                                        try { if (svcPlayer != null) svcPlayer.setVolume(targetMaxVol * 0.28f, targetMaxVol * 0.28f); } catch (Exception ignored) {}
                                    }
                                    @Override public void onDone(String utteranceId) {
                                        try { if (svcPlayer != null) svcPlayer.setVolume(targetMaxVol, targetMaxVol); } catch (Exception ignored) {}
                                    }
                                    @Override public void onError(String utteranceId) {
                                        try { if (svcPlayer != null) svcPlayer.setVolume(targetMaxVol, targetMaxVol); } catch (Exception ignored) {}
                                    }
                                });
                            } catch (Exception ignored) {}
                        }
                        svcTts.speak(msg, TextToSpeech.QUEUE_FLUSH, params, "svc_alarm_tts");"""
if "setOnUtteranceProgressListener" not in bms:
    assert old_svc_speak in bms, "svcTts.speak anchor not found"
    bms = bms.replace(old_svc_speak, new_svc_speak, 1)

with open(bms_path, "w", encoding="utf-8") as f:
    f.write(bms)
print("OK: BatteryMonitorService.java updated with 3-way alert modes & clean audio ducking")

# ------------------------------------------------------------------
# 4. AlarmActivity.java — Enforce 3-Way Alert Mode + Clean Audio Ducking
# ------------------------------------------------------------------
aa_path = "app/src/main/java/com/chargealarm/app/AlarmActivity.java"
with open(aa_path, "r", encoding="utf-8") as f:
    aa = f.read()

old_aa_voice = """    private void startVoiceAnnouncement() {
        if ("milestone".equals(type) && Prefs.get(this).getInt(Prefs.CUSTOM_ALERT_MODE, 0) == 1) return;
        if (!Prefs.get(this).getBoolean(Prefs.VOICE_ANNOUNCE_ENABLED, true)) return;"""
new_aa_voice = """    private void startVoiceAnnouncement() {
        int aMode = Prefs.getAlertMode(this, type);
        if (aMode == Prefs.ALERT_MODE_ALARM_ONLY) return;
        if (aMode != Prefs.ALERT_MODE_TTS_ONLY && !Prefs.get(this).getBoolean(Prefs.VOICE_ANNOUNCE_ENABLED, true)) return;"""
if "Prefs.getAlertMode(this, type)" not in aa:
    assert old_aa_voice in aa, "startVoiceAnnouncement anchor not found"
    aa = aa.replace(old_aa_voice, new_aa_voice, 1)

old_aa_sound = """    private void startAlarmSound() {
        try {"""
new_aa_sound = """    private void startAlarmSound() {
        if (Prefs.getAlertMode(this, type) == Prefs.ALERT_MODE_TTS_ONLY) return;
        try {"""
if "ALERT_MODE_TTS_ONLY) return;" not in aa:
    assert old_aa_sound in aa, "startAlarmSound anchor not found"
    aa = aa.replace(old_aa_sound, new_aa_sound, 1)

old_aa_speak = """                tts.speak(msg, TextToSpeech.QUEUE_FLUSH, params, "charge_alarm_tts");"""
new_aa_speak = """                if (player != null) {
                    try {
                        tts.setOnUtteranceProgressListener(new android.speech.tts.UtteranceProgressListener() {
                            @Override public void onStart(String utteranceId) {
                                try { if (player != null) player.setVolume(volume * 0.28f, volume * 0.28f); } catch (Exception ignored) {}
                            }
                            @Override public void onDone(String utteranceId) {
                                try { if (player != null) player.setVolume(volume, volume); } catch (Exception ignored) {}
                            }
                            @Override public void onError(String utteranceId) {
                                try { if (player != null) player.setVolume(volume, volume); } catch (Exception ignored) {}
                            }
                        });
                    } catch (Exception ignored) {}
                }
                tts.speak(msg, TextToSpeech.QUEUE_FLUSH, params, "charge_alarm_tts");"""
if "setOnUtteranceProgressListener" not in aa:
    assert old_aa_speak in aa, "tts.speak anchor not found"
    aa = aa.replace(old_aa_speak, new_aa_speak, 1)

with open(aa_path, "w", encoding="utf-8") as f:
    f.write(aa)
print("OK: AlarmActivity.java updated with 3-way alert modes & clean audio ducking")

# ------------------------------------------------------------------
# 5. BatteryGaugeView.java — Flagship Ultra-Premium Ring Dial Styling
# ------------------------------------------------------------------
bgv_path = "app/src/main/java/com/chargealarm/app/BatteryGaugeView.java"
with open(bgv_path, "r", encoding="utf-8") as f:
    bgv = f.read()

old_draw_track = "        canvas.drawArc(arcRect, startAngle, maxSweep, false, trackPaint);"
new_draw_track = """        // Subtle inner dial ring for flagship depth
        Paint innerRing = new Paint(Paint.ANTI_ALIAS_FLAG);
        innerRing.setStyle(Paint.Style.STROKE);
        innerRing.setStrokeWidth(1.2f * s);
        innerRing.setColor(darkTheme ? 0x26FFFFFF : 0x1A000000);
        canvas.drawCircle(cx, cy, ((getWidth() - 2f * pad) / 2f) - 13f * s, innerRing);

        canvas.drawArc(arcRect, startAngle, maxSweep, false, trackPaint);"""
if "innerRing" not in bgv:
    assert old_draw_track in bgv, "trackPaint drawArc anchor not found"
    bgv = bgv.replace(old_draw_track, new_draw_track, 1)

bgv = bgv.replace('canvas.drawText(charging ? "⚡ CHARGING" : "• ON BATTERY", cx, cy - 28f * s, statusPaint);',
                  'canvas.drawText(charging ? "CHARGING" : "ON BATTERY", cx, cy - 28f * s, statusPaint);')

with open(bgv_path, "w", encoding="utf-8") as f:
    f.write(bgv)
print("OK: BatteryGaugeView.java upgraded")

# ------------------------------------------------------------------
# 6. SettingsSearchEngine.java — Add Hindi/English/Hinglish keywords for Alert Modes
# ------------------------------------------------------------------
sse_path = "app/src/main/java/com/chargealarm/app/SettingsSearchEngine.java"
with open(sse_path, "r", encoding="utf-8") as f:
    sse = f.read()

if "alert_mode_" not in sse:
    sse_anchor = "        if (prefKey != null && KEYWORD_BANK.containsKey(prefKey)) {"
    assert sse_anchor in sse, "KEYWORD_BANK lookup anchor not found"
    sse_add = """        if (prefKey != null && prefKey.startsWith(Prefs.ALERT_MODE_PREFIX)) {
            sb.append("alert mode tts voice speech announcement only alarm both bolna awaz sound ringtone केवल अलार्म वॉइस दोनों ").append(' ');
        }
        if (prefKey != null && KEYWORD_BANK.containsKey(prefKey)) {"""
    sse = sse.replace(sse_anchor, sse_add, 1)
    with open(sse_path, "w", encoding="utf-8") as f:
        f.write(sse)
print("OK: SettingsSearchEngine.java updated with 3-way alert mode keywords")

# ------------------------------------------------------------------
# 7. MainActivity.java —
#    (A) addAlertModeSelector() 3-way Material 3 segmented chip row
#    (B) Wire into Alarms & Safety tabs + Test Center mode badge
#    (C) Ultra-Premium Zero-Scroll Home Screen (Hero Card, 2x2 Icon Stats Grid, ETA Pills)
# ------------------------------------------------------------------
ma_path = "app/src/main/java/com/chargealarm/app/MainActivity.java"
with open(ma_path, "r", encoding="utf-8") as f:
    ma = f.read()

# 7A. Hero Card gradient + 2x2 Icon Stats Grid on Monitor tab
old_hero = """        LinearLayout heroCard = addCard(col, dp(10), dp(4), dp(4));
        heroCard.setGravity(Gravity.CENTER_HORIZONTAL);"""
new_hero = """        LinearLayout heroCard = addCard(col, dp(10), dp(4), dp(4));
        heroCard.setGravity(Gravity.CENTER_HORIZONTAL);
        GradientDrawable heroGrad = new GradientDrawable(
                GradientDrawable.Orientation.TOP_BOTTOM,
                new int[]{primaryContainer, bgCard});
        heroGrad.setCornerRadius(dp(22));
        heroGrad.setStroke(dp(1), accentPrimary & 0x55FFFFFF | (isDark ? 0x33000000 : 0x22000000));
        heroCard.setBackground(heroGrad);"""
assert old_hero in ma, "heroCard anchor not found"
ma = ma.replace(old_hero, new_hero, 1)

old_tiles = """        row1.addView(makeTile(tr("तापमान", "TEMP"), tempVal, tempSub, dp(4), 0));
        row1.addView(makeTile(tr("पावर", "POWER"), powerVal, powerSub, 0, dp(4)));
        col.addView(row1);

        LinearLayout row2 = new LinearLayout(this);
        row2.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams r2lp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        r2lp.bottomMargin = dp(4);
        row2.setLayoutParams(r2lp);

        voltVal = new TextView(this); voltSub = new TextView(this);
        healthVal = new TextView(this); healthSub = new TextView(this);
        row2.addView(makeTile(tr("वोल्टेज", "VOLTAGE"), voltVal, voltSub, dp(4), 0));
        row2.addView(makeTile(tr("हेल्थ", "HEALTH"), healthVal, healthSub, 0, dp(4)));"""
new_tiles = """        row1.addView(makeTileWithIcon(R.drawable.ic_ui_temp, tr("तापमान", "TEMP"), tempVal, tempSub, dp(4), 0));
        row1.addView(makeTileWithIcon(R.drawable.ic_ui_bolt, tr("पावर", "POWER"), powerVal, powerSub, 0, dp(4)));
        col.addView(row1);

        LinearLayout row2 = new LinearLayout(this);
        row2.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams r2lp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        r2lp.bottomMargin = dp(4);
        row2.setLayoutParams(r2lp);

        voltVal = new TextView(this); voltSub = new TextView(this);
        healthVal = new TextView(this); healthSub = new TextView(this);
        row2.addView(makeTileWithIcon(R.drawable.ic_ui_volt, tr("वोल्टेज", "VOLTAGE"), voltVal, voltSub, dp(4), 0));
        row2.addView(makeTileWithIcon(R.drawable.ic_ui_health, tr("हेल्थ", "HEALTH"), healthVal, healthSub, 0, dp(4)));"""
assert old_tiles in ma, "2x2 tiles anchor not found"
ma = ma.replace(old_tiles, new_tiles, 1)

# Upgrade makeEtaPill with crisp stroke
old_eta_bg = """        GradientDrawable bg = new GradientDrawable();
        bg.setColor(primaryContainer);
        bg.setCornerRadius(dp(18));
        box.setBackground(bg);"""
new_eta_bg = """        GradientDrawable bg = new GradientDrawable();
        bg.setColor(primaryContainer);
        bg.setCornerRadius(dp(16));
        bg.setStroke(dp(1), isDark ? 0x33FFFFFF : 0x22000000);
        box.setBackground(bg);"""
assert old_eta_bg in ma, "makeEtaPill bg anchor not found"
ma = ma.replace(old_eta_bg, new_eta_bg, 1)

# Add makeTileWithIcon + addAlertModeSelector right before makeTile
old_make_tile = "    private View makeTile(String label, TextView valTv, TextView subTv, int rightMargin, int leftMargin) {"
helper_methods = """    private View makeTileWithIcon(int iconRes, String label, TextView valTv, TextView subTv, int rightMargin, int leftMargin) {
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
    }

    private void addAlertModeSelector(LinearLayout parent, String type, String searchTitle) {
        LinearLayout wrap = new LinearLayout(this);
        wrap.setOrientation(LinearLayout.VERTICAL);
        wrap.setPadding(dp(2), dp(0), dp(2), dp(8));

        LinearLayout seg = new LinearLayout(this);
        seg.setOrientation(LinearLayout.HORIZONTAL);
        seg.setPadding(dp(3), dp(3), dp(3), dp(3));
        GradientDrawable segBg = new GradientDrawable();
        segBg.setColor(bgTile);
        segBg.setCornerRadius(dp(14));
        segBg.setStroke(dp(1), strokeClr);
        seg.setBackground(segBg);

        final TextView[] opts = new TextView[3];
        final String[] labels = new String[]{
                tr("केवल अलार्म", "Alarm Only"),
                tr("केवल TTS", "TTS Only"),
                tr("दोनों", "Both")
        };
        final int[] modeValues = new int[]{
                Prefs.ALERT_MODE_ALARM_ONLY,
                Prefs.ALERT_MODE_TTS_ONLY,
                Prefs.ALERT_MODE_BOTH
        };

        final Runnable refreshSeg = () -> {
            int cur = Prefs.getAlertMode(this, type);
            for (int i = 0; i < 3; i++) {
                boolean active = (cur == modeValues[i]);
                opts[i].setTextColor(active ? onPrimaryContainer : textSub);
                opts[i].setTypeface(active ? Typeface.DEFAULT_BOLD : Typeface.DEFAULT);
                GradientDrawable obg = new GradientDrawable();
                obg.setCornerRadius(dp(11));
                obg.setColor(active ? primaryContainer : 0x00000000);
                if (active) obg.setStroke(dp(1), accentPrimary);
                opts[i].setBackground(obg);
            }
        };

        for (int i = 0; i < 3; i++) {
            final int chosenMode = modeValues[i];
            TextView tv = new TextView(this);
            tv.setText(labels[i]);
            tv.setTextSize(10.5f);
            tv.setGravity(Gravity.CENTER);
            tv.setPadding(dp(4), dp(6), dp(4), dp(6));
            tv.setOnClickListener(v -> {
                Prefs.setAlertMode(this, type, chosenMode);
                refreshSeg.run();
                Toast.makeText(this,
                        searchTitle + ": " + Prefs.alertModeLabel(this, chosenMode),
                        Toast.LENGTH_SHORT).show();
            });
            opts[i] = tv;
            seg.addView(tv, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        }
        refreshSeg.run();
        wrap.addView(seg, new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));
        wrap.setTag(new String[]{
                "SEARCH_ITEM",
                searchTitle + " — " + tr("अलर्ट मोड", "Alert Mode"),
                tr("केवल अलार्म / केवल TTS वॉइस / दोनों चुनें", "Choose Alarm Only / TTS Voice Only / Both"),
                Prefs.ALERT_MODE_PREFIX + Prefs.normalizeAlertType(type)
        });
        parent.addView(wrap);
    }

    private View makeTile(String label, TextView valTv, TextView subTv, int rightMargin, int leftMargin) {"""
assert old_make_tile in ma, "makeTile anchor not found"
ma = ma.replace(old_make_tile, helper_methods, 1)

# 7B. Add 3-Way Alert Mode Selectors under every applicable alarm & safety alert
wires = [
    ('        addSwitchRow(rulesCard, tr("टारगेट चार्ज अलार्म", "Target Charge Alarm"),\n                tr("तय % पर पहुँचते ही विनम्र अलार्म बजे", "Alert when target % is reached"), Prefs.MONITOR_ENABLED, null);',
     '        addAlertModeSelector(rulesCard, "charge", tr("टारगेट चार्ज अलार्म", "Target Charge Alarm"));'),
    ('        addSwitchRow(rulesCard, tr("फुल चार्ज (100%) अलार्म", "Full Charge (100%) Alarm"),\n                tr("100% पूरा होने पर सुरक्षित अलर्ट", "Alert when battery reaches 100%"), Prefs.FULL_CHARGE_ALARM, null);',
     '        addAlertModeSelector(rulesCard, "full", tr("फुल चार्ज (100%) अलार्म", "Full Charge (100%) Alarm"));'),
    ('        addSwitchRow(rulesCard, tr("ओवरचार्ज रिमाइंडर", "Overcharge Reminder"),\n                tr("टारगेट से +5% ज़्यादा होने पर याद दिलाए", "Remind at +5% past target"), Prefs.OVERCHARGE_REMINDER, null);',
     '        addAlertModeSelector(rulesCard, "over", tr("ओवरचार्ज रिमाइंडर", "Overcharge Reminder"));'),
    ('        addSwitchRow(rulesCard, tr("स्लो चार्जर अलर्ट", "Slow Charger Alert"),\n                tr("केबल धीमा हो (<450mA) तो चेतावनी", "Warn if charging current <450mA"), Prefs.SLOW_CHARGER_ALERT, null);',
     '        addAlertModeSelector(rulesCard, "slow", tr("स्लो चार्जर अलर्ट", "Slow Charger Alert"));'),
    ('        addSwitchRow(rulesCard, tr("कूल-डाउन अलर्ट", "Cool-Down Alert"),\n                tr("गर्म होने के बाद तापमान सामान्य होने पर सूचना", "Notify when phone returns to safe temperature"), Prefs.COOLDOWN_ALERT_ENABLED, null);',
     '        addAlertModeSelector(rulesCard, "cooldown", tr("कूल-डाउन अलर्ट", "Cool-Down Alert"));'),
    ('        addRangePercentSliderRow(smartAdv, tr("स्मार्ट नाइट लिमिट टारगेट", "Smart Night Limit Target"),\n                Prefs.NIGHT_LIMIT_PERCENT, 70, 95, 5, 80);',
     '        addAlertModeSelector(smartAdv, "night_limit", tr("स्मार्ट नाइट लिमिट", "Smart Night Limit"));'),
    ('                Prefs.LOW_BATTERY_ENABLED, () -> BatteryCheckReceiver.syncSchedule(this));',
     '        addAlertModeSelector(lowCard, "low", tr("लो बैटरी अलर्ट", "Low Battery Alert"));'),
    ('                tr("नीचे चुने गए सभी % स्तरों पर अलर्ट", "Trigger alerts at levels below"), Prefs.CUSTOM_ALERTS_ENABLED, null);',
     '        addAlertModeSelector(customCard, "milestone", tr("कस्टम % अलर्ट", "Custom % Alert"));'),
    ('                tr("बैटरी ज़्यादा गरम होने पर अलार्म", "Alert when battery gets too hot"), Prefs.TEMP_WARNING_ENABLED, null);',
     '        addAlertModeSelector(tempCard, "temp", tr("ओवरहीट अलर्ट", "Overheat Alert"));'),
    ('                tr("चार्जर निकलते ही PIN-लॉक अलार्म बजे", "Rings with PIN lock on unplug"), Prefs.ANTITHEFT_ENABLED, null);',
     '        addAlertModeSelector(theftCard, "theft", tr("एंटी-थेफ्ट अलार्म", "Anti-Theft Alarm"));'),
    ('                tr("चार्जर लगे होने पर भी फोन हिलाने पर अलार्म बजे", "Rings with PIN lock if phone is moved"), Prefs.MOTION_ALARM_ENABLED, null);',
     '        addAlertModeSelector(theftCard, "motion", tr("मोशन अलर्ट", "Motion Alert"));'),
]
for anchor, addition in wires:
    assert anchor in ma, f"Wire anchor not found: {anchor[:60]}"
    ma = ma.replace(anchor, anchor + "\n" + addition, 1)

# 7C. Show active Alert Mode inside Test Center descriptions
tc_replacements = [
    ('tr("चुनी हुई रिंगटोन + वॉइस अनाउंसमेंट का लाइव टेस्ट", "Live preview of selected ringtone + voice")',
     'tr("मोड: ", "Mode: ") + Prefs.alertModeLabel(this, Prefs.getAlertMode(this, "charge"))'),
    ('tr("100% पूरा होने पर बजने वाला अलार्म और वॉइस", "Full 100% alarm sound & voice preview")',
     'tr("मोड: ", "Mode: ") + Prefs.alertModeLabel(this, Prefs.getAlertMode(this, "full"))'),
    ('tr("टारगेट से ज़्यादा चार्ज होने की चेतावनी", "Preview overcharge reminder alert")',
     'tr("मोड: ", "Mode: ") + Prefs.alertModeLabel(this, Prefs.getAlertMode(this, "over"))'),
    ('tr("रात की चार्जिंग सीमा अलार्म का प्रीव्यू", "Preview night charging limit alert")',
     'tr("मोड: ", "Mode: ") + Prefs.alertModeLabel(this, Prefs.getAlertMode(this, "night_limit"))'),
    ('tr("अधिक तापमान होने पर बजने वाली चेतावनी", "Preview overheat warning alarm & voice")',
     'tr("मोड: ", "Mode: ") + Prefs.alertModeLabel(this, Prefs.getAlertMode(this, "temp"))'),
    ('tr("चार्जर हटने पर बजने वाला सुरक्षा सायरन", "Preview anti-theft security siren & voice")',
     'tr("मोड: ", "Mode: ") + Prefs.alertModeLabel(this, Prefs.getAlertMode(this, "theft"))'),
    ('tr("फोन हिलने पर बजने वाला सुरक्षा सायरन", "Preview motion detection siren & voice")',
     'tr("मोड: ", "Mode: ") + Prefs.alertModeLabel(this, Prefs.getAlertMode(this, "motion"))'),
]
for old_s, new_s in tc_replacements:
    if old_s in ma:
        ma = ma.replace(old_s, new_s, 1)

with open(ma_path, "w", encoding="utf-8") as f:
    f.write(ma)
print("OK: MainActivity.java updated with 3-way alert modes & Ultra-Premium Home UI")

# ------------------------------------------------------------------
# 8. Bump version to v25.0 (versionCode 33)
# ------------------------------------------------------------------
bg_path = "app/build.gradle"
with open(bg_path, "r", encoding="utf-8") as f:
    bg = f.read()
bg = bg.replace("versionCode 32", "versionCode 33").replace("versionName '24.0'", "versionName '25.0'")
with open(bg_path, "w", encoding="utf-8") as f:
    f.write(bg)

app_path = "app/src/main/java/com/chargealarm/app/ChargeAlarmApp.java"
with open(app_path, "r", encoding="utf-8") as f:
    app_src = f.read()
app_src = app_src.replace('pw.println("ChargeAlarm v24.0 Crash Report");', 'pw.println("ChargeAlarm v25.0 Crash Report");')
with open(app_path, "w", encoding="utf-8") as f:
    f.write(app_src)

print("OK: Bumped to v25.0 (versionCode 33)")
PYEOF
