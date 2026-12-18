#!/usr/bin/env bash
set -euo pipefail

echo "=== Applying ChargeAlarm v25.1 (Instant Unlock-Stop via ACTION_USER_PRESENT + Lock-Only Security Alarms) ==="

python3 - << 'PYEOF'
# ------------------------------------------------------------------
# 1. VoiceAnnouncer.java — Track active TTS engine + stopSpeaking()
# ------------------------------------------------------------------
va_path = "app/src/main/java/com/chargealarm/app/VoiceAnnouncer.java"
with open(va_path, "r", encoding="utf-8") as f:
    va = f.read()

old_va_head = "public class VoiceAnnouncer {"
new_va_head = """public class VoiceAnnouncer {

    private static volatile TextToSpeech activeEngine;
    private static final Handler activeHandler = new Handler(Looper.getMainLooper());

    public static void stopSpeaking() {
        try { activeHandler.removeCallbacksAndMessages(null); } catch (Exception ignored) {}
        TextToSpeech eng = activeEngine;
        activeEngine = null;
        if (eng != null) {
            safeShutdown(eng);
        }
    }"""
if "stopSpeaking()" not in va:
    assert old_va_head in va, "VoiceAnnouncer header not found"
    va = va.replace(old_va_head, new_va_head, 1)

old_speak_force = """        final Context appCtx = context.getApplicationContext();
        final TextToSpeech[] holder = new TextToSpeech[1];
        final Handler h = new Handler(Looper.getMainLooper());

        holder[0] = new TextToSpeech(appCtx, status -> {
            TextToSpeech engine = holder[0];
            if (status == TextToSpeech.SUCCESS && engine != null) {
                applySettings(appCtx, engine);
                engine.setOnUtteranceProgressListener(new UtteranceProgressListener() {
                    @Override public void onStart(String utteranceId) {}
                    @Override public void onDone(String utteranceId) { safeShutdown(engine); }
                    @Override public void onError(String utteranceId) { safeShutdown(engine); }
                });
                engine.speak(text, TextToSpeech.QUEUE_FLUSH, volumeBundle(appCtx), "ca_once_" + System.currentTimeMillis());
                h.postDelayed(() -> safeShutdown(engine), 10000);
            } else {
                safeShutdown(engine);
            }
        });"""
new_speak_force = """        stopSpeaking();
        final Context appCtx = context.getApplicationContext();
        final TextToSpeech[] holder = new TextToSpeech[1];

        holder[0] = new TextToSpeech(appCtx, status -> {
            TextToSpeech engine = holder[0];
            if (status == TextToSpeech.SUCCESS && engine != null) {
                activeEngine = engine;
                applySettings(appCtx, engine);
                engine.setOnUtteranceProgressListener(new UtteranceProgressListener() {
                    @Override public void onStart(String utteranceId) {}
                    @Override public void onDone(String utteranceId) {
                        if (activeEngine == engine) activeEngine = null;
                        safeShutdown(engine);
                    }
                    @Override public void onError(String utteranceId) {
                        if (activeEngine == engine) activeEngine = null;
                        safeShutdown(engine);
                    }
                });
                engine.speak(text, TextToSpeech.QUEUE_FLUSH, volumeBundle(appCtx), "ca_once_" + System.currentTimeMillis());
                activeHandler.postDelayed(() -> {
                    if (activeEngine == engine) activeEngine = null;
                    safeShutdown(engine);
                }, 10000);
            } else {
                if (activeEngine == engine) activeEngine = null;
                safeShutdown(engine);
            }
        });"""
assert old_speak_force in va, "VoiceAnnouncer speakForce block not found"
va = va.replace(old_speak_force, new_speak_force, 1)

with open(va_path, "w", encoding="utf-8") as f:
    f.write(va)
print("OK: VoiceAnnouncer.java updated with active engine tracking & stopSpeaking()")

# ------------------------------------------------------------------
# 2. ChargeAlarmApp.java — Keep ACTION_SCREEN_OFF + add ACTION_USER_PRESENT
#    instant-stop across VoiceAnnouncer, AlarmActivity, BatteryMonitorService
# ------------------------------------------------------------------
app_path = "app/src/main/java/com/chargealarm/app/ChargeAlarmApp.java"
with open(app_path, "r", encoding="utf-8") as f:
    app = f.read()

old_app_recv = """            android.content.BroadcastReceiver screenOffReceiver = new android.content.BroadcastReceiver() {
                @Override
                public void onReceive(android.content.Context context, Intent intent) {
                    if (intent != null && Intent.ACTION_SCREEN_OFF.equals(intent.getAction())) {
                        try {
                            Prefs.get(context).edit()
                                    .putBoolean(Prefs.APP_LOCK_UNLOCKED_UNTIL_SCREEN_OFF, false)
                                    .apply();
                            MainActivity.markScreenLocked();
                        } catch (Throwable ignored) {}
                    }
                }
            };
            android.content.IntentFilter filter = new android.content.IntentFilter(Intent.ACTION_SCREEN_OFF);"""
new_app_recv = """            android.content.BroadcastReceiver screenOffReceiver = new android.content.BroadcastReceiver() {
                @Override
                public void onReceive(android.content.Context context, Intent intent) {
                    if (intent == null || intent.getAction() == null) return;
                    String act = intent.getAction();
                    if (Intent.ACTION_SCREEN_OFF.equals(act)) {
                        try {
                            Prefs.get(context).edit()
                                    .putBoolean(Prefs.APP_LOCK_UNLOCKED_UNTIL_SCREEN_OFF, false)
                                    .apply();
                            MainActivity.markScreenLocked();
                            VoiceAnnouncer.stopSpeaking();
                        } catch (Throwable ignored) {}
                    } else if (Intent.ACTION_USER_PRESENT.equals(act)) {
                        try {
                            VoiceAnnouncer.stopSpeaking();
                            AlarmActivity.dismissActiveIfAny();
                            BatteryMonitorService.stopActiveAlarmOnUnlock(context);
                        } catch (Throwable ignored) {}
                    }
                }
            };
            android.content.IntentFilter filter = new android.content.IntentFilter();
            filter.addAction(Intent.ACTION_SCREEN_OFF);
            filter.addAction(Intent.ACTION_USER_PRESENT);"""
assert old_app_recv in app, "ChargeAlarmApp screenOffReceiver block not found"
app = app.replace(old_app_recv, new_app_recv, 1)
app = app.replace('pw.println("ChargeAlarm v25.0 Crash Report");', 'pw.println("ChargeAlarm v25.1 Crash Report");')

with open(app_path, "w", encoding="utf-8") as f:
    f.write(app)
print("OK: ChargeAlarmApp.java updated with ACTION_USER_PRESENT + ACTION_SCREEN_OFF")

# ------------------------------------------------------------------
# 3. AlarmActivity.java — Instant stop & finish on ACTION_USER_PRESENT
#    + WeakReference helper + locked-start resume guard
# ------------------------------------------------------------------
aa_path = "app/src/main/java/com/chargealarm/app/AlarmActivity.java"
with open(aa_path, "r", encoding="utf-8") as f:
    aa = f.read()

old_aa_fields = """    private int value;
    private String type;
    private boolean quietMode;"""
new_aa_fields = """    private static volatile java.lang.ref.WeakReference<AlarmActivity> activeRef;

    private int value;
    private String type;
    private boolean quietMode;
    private boolean startedWhileLocked;
    private boolean unlockReceiverRegistered;

    private final android.content.BroadcastReceiver unlockReceiver = new android.content.BroadcastReceiver() {
        @Override
        public void onReceive(Context context, Intent intent) {
            if (intent != null && Intent.ACTION_USER_PRESENT.equals(intent.getAction())) {
                stopAll();
                finish();
            }
        }
    };

    public static void dismissActiveIfAny() {
        java.lang.ref.WeakReference<AlarmActivity> ref = activeRef;
        AlarmActivity act = (ref != null) ? ref.get() : null;
        if (act != null && !act.isFinishing()) {
            act.runOnUiThread(() -> {
                if (!act.isFinishing()) {
                    act.stopAll();
                    act.finish();
                }
            });
        }
    }"""
assert old_aa_fields in aa, "AlarmActivity fields anchor not found"
aa = aa.replace(old_aa_fields, new_aa_fields, 1)

old_aa_oncreate = """        Prefs.ensureDefaults(this);
        showOverLockScreen();"""
new_aa_oncreate = """        activeRef = new java.lang.ref.WeakReference<>(this);
        startedWhileLocked = Prefs.isDeviceLocked(this);
        try {
            android.content.IntentFilter uf = new android.content.IntentFilter(Intent.ACTION_USER_PRESENT);
            ContextCompat.registerReceiver(this, unlockReceiver, uf, ContextCompat.RECEIVER_NOT_EXPORTED);
            unlockReceiverRegistered = true;
        } catch (Exception ignored) {}
        Prefs.ensureDefaults(this);
        showOverLockScreen();"""
assert old_aa_oncreate in aa, "AlarmActivity onCreate anchor not found"
aa = aa.replace(old_aa_oncreate, new_aa_oncreate, 1)

old_aa_stop = """        try { if (tts != null) { tts.stop(); tts.shutdown(); tts = null; } } catch (Exception ignored) {}
    }

    @Override protected void onDestroy() { stopAll(); super.onDestroy(); }"""
new_aa_stop = """        try { if (tts != null) { tts.stop(); tts.shutdown(); tts = null; } } catch (Exception ignored) {}
        try { VoiceAnnouncer.stopSpeaking(); } catch (Exception ignored) {}
        try {
            android.app.NotificationManager nm = (android.app.NotificationManager) getSystemService(Context.NOTIFICATION_SERVICE);
            if (nm != null) nm.cancel(2002);
        } catch (Exception ignored) {}
    }

    @Override
    protected void onResume() {
        super.onResume();
        if (startedWhileLocked && !Prefs.isDeviceLocked(this)) {
            stopAll();
            finish();
        }
    }

    @Override
    protected void onDestroy() {
        if (unlockReceiverRegistered) {
            try { unregisterReceiver(unlockReceiver); } catch (Exception ignored) {}
            unlockReceiverRegistered = false;
        }
        java.lang.ref.WeakReference<AlarmActivity> ref = activeRef;
        if (ref != null && ref.get() == this) activeRef = null;
        stopAll();
        super.onDestroy();
    }"""
assert old_aa_stop in aa, "AlarmActivity stopAll/onDestroy anchor not found"
aa = aa.replace(old_aa_stop, new_aa_stop, 1)

with open(aa_path, "w", encoding="utf-8") as f:
    f.write(aa)
print("OK: AlarmActivity.java updated with instant unlock-stop")

# ------------------------------------------------------------------
# 4. BatteryMonitorService.java —
#    (A) Track activeInstance + stopActiveAlarmOnUnlock()
#    (B) Listen to ACTION_USER_PRESENT in buildMonitorFilter() & handle()
#    (C) Enforce KeyguardManager.isKeyguardLocked == true for Anti-Theft & Motion
# ------------------------------------------------------------------
bms_path = "app/src/main/java/com/chargealarm/app/BatteryMonitorService.java"
with open(bms_path, "r", encoding="utf-8") as f:
    bms = f.read()

old_bms_recv = """    private final BroadcastReceiver batteryReceiver = new BroadcastReceiver() {
        @Override public void onReceive(Context c, Intent i) { handle(i); }
    };"""
new_bms_recv = """    private static volatile java.lang.ref.WeakReference<BatteryMonitorService> activeInstance;

    public static void stopActiveAlarmOnUnlock(Context ctx) {
        java.lang.ref.WeakReference<BatteryMonitorService> ref = activeInstance;
        BatteryMonitorService svc = (ref != null) ? ref.get() : null;
        if (svc == null) return;
        svc.svcAlarmHandler.post(() -> {
            try {
                boolean hadGrace = svc.graceActive;
                svc.cancelGraceCountdown();
                svc.stopServiceAlarmPlayback();
                VoiceAnnouncer.stopSpeaking();
                NotificationManager nm = (NotificationManager) svc.getSystemService(Context.NOTIFICATION_SERVICE);
                if (nm != null) nm.cancel(N_ALARM);
                if (!BatteryInfo.read(svc).charging && (hadGrace || svc.theftFired || svc.motionFired)) {
                    svc.stopMonitoring();
                }
            } catch (Exception ignored) {}
        });
    }

    private final BroadcastReceiver batteryReceiver = new BroadcastReceiver() {
        @Override public void onReceive(Context c, Intent i) { handle(i); }
    };"""
assert old_bms_recv in bms, "BatteryMonitorService batteryReceiver anchor not found"
bms = bms.replace(old_bms_recv, new_bms_recv, 1)

old_bms_oncreate = """    @Override
    public void onCreate() {
        super.onCreate();"""
new_bms_oncreate = """    @Override
    public void onCreate() {
        super.onCreate();
        activeInstance = new java.lang.ref.WeakReference<>(this);"""
assert old_bms_oncreate in bms, "BatteryMonitorService onCreate anchor not found"
bms = bms.replace(old_bms_oncreate, new_bms_oncreate, 1)

old_bms_ondestroy = """        super.onDestroy();
    }"""
new_bms_ondestroy = """        java.lang.ref.WeakReference<BatteryMonitorService> ref = activeInstance;
        if (ref != null && ref.get() == this) activeInstance = null;
        super.onDestroy();
    }"""
assert old_bms_ondestroy in bms, "BatteryMonitorService onDestroy anchor not found"
bms = bms.replace(old_bms_ondestroy, new_bms_ondestroy, 1)

# Enforce lock-only for Motion Sensor unconditionally
old_motion_lock = """        if (prefs.getBoolean(Prefs.GUARD_ONLY_WHEN_LOCKED, true) && !Prefs.isDeviceLocked(this)) {"""
new_motion_lock = """        if (!Prefs.isDeviceLocked(this)) {"""
assert old_motion_lock in bms, "onSensorChanged lock check not found"
bms = bms.replace(old_motion_lock, new_motion_lock, 1)

# Add ACTION_USER_PRESENT to buildMonitorFilter
old_filter = """    private IntentFilter buildMonitorFilter() {
        IntentFilter f = new IntentFilter(Intent.ACTION_BATTERY_CHANGED);
        f.addAction(Intent.ACTION_POWER_DISCONNECTED);
        return f;
    }"""
new_filter = """    private IntentFilter buildMonitorFilter() {
        IntentFilter f = new IntentFilter(Intent.ACTION_BATTERY_CHANGED);
        f.addAction(Intent.ACTION_POWER_DISCONNECTED);
        f.addAction(Intent.ACTION_USER_PRESENT);
        return f;
    }"""
assert old_filter in bms, "buildMonitorFilter anchor not found"
bms = bms.replace(old_filter, new_filter, 1)

# Enforce lock-only for Anti-Theft in startTheftGraceOrFire
old_theft_lock = """        boolean onlyLocked = prefs.getBoolean(Prefs.GUARD_ONLY_WHEN_LOCKED, true);
        if (onlyLocked && !Prefs.isDeviceLocked(this)) {"""
new_theft_lock = """        if (!Prefs.isDeviceLocked(this)) {"""
assert old_theft_lock in bms, "startTheftGraceOrFire lock check not found"
bms = bms.replace(old_theft_lock, new_theft_lock, 1)

# Handle ACTION_USER_PRESENT at top of handle() + enforce lock-only on unplug
old_handle_top = """    private void handle(Intent intent) {
        boolean unpluggedBroadcast = intent != null && Intent.ACTION_POWER_DISCONNECTED.equals(intent.getAction());"""
new_handle_top = """    private void handle(Intent intent) {
        if (intent != null && Intent.ACTION_USER_PRESENT.equals(intent.getAction())) {
            boolean hadGrace = graceActive;
            cancelGraceCountdown();
            stopServiceAlarmPlayback();
            VoiceAnnouncer.stopSpeaking();
            AlarmActivity.dismissActiveIfAny();
            try {
                NotificationManager nm = (NotificationManager) getSystemService(Context.NOTIFICATION_SERVICE);
                if (nm != null) nm.cancel(N_ALARM);
            } catch (Exception ignored) {}
            if (!BatteryInfo.read(this).charging && (hadGrace || theftFired || motionFired)) {
                stopMonitoring();
            }
            return;
        }
        boolean unpluggedBroadcast = intent != null && Intent.ACTION_POWER_DISCONNECTED.equals(intent.getAction());"""
assert old_handle_top in bms, "handle() top anchor not found"
bms = bms.replace(old_handle_top, new_handle_top, 1)

old_unplug_lock = """            if (prefs.getBoolean(Prefs.ANTITHEFT_ENABLED, false)) {
                boolean onlyLocked = prefs.getBoolean(Prefs.GUARD_ONLY_WHEN_LOCKED, true);
                if (!onlyLocked || Prefs.isDeviceLocked(this)) {"""
new_unplug_lock = """            if (prefs.getBoolean(Prefs.ANTITHEFT_ENABLED, false)) {
                if (Prefs.isDeviceLocked(this)) {"""
assert old_unplug_lock in bms, "handle() unplug anti-theft lock check not found"
bms = bms.replace(old_unplug_lock, new_unplug_lock, 1)

# Final safety guard inside fireAlarm() for security types
old_fire_top = """    private void fireAlarm(int value, String type) {"""
new_fire_top = """    private void fireAlarm(int value, String type) {
        if (("theft".equals(type) || "motion".equals(type)) && !Prefs.isDeviceLocked(this)) {
            return;
        }"""
assert old_fire_top in bms, "fireAlarm() top anchor not found"
bms = bms.replace(old_fire_top, new_fire_top, 1)

with open(bms_path, "w", encoding="utf-8") as f:
    f.write(bms)
print("OK: BatteryMonitorService.java updated with unlock-stop & lock-only security guard")

# ------------------------------------------------------------------
# 5. PowerReceiver.java — Enforce lock-only for Anti-Theft unconditionally
# ------------------------------------------------------------------
pr_path = "app/src/main/java/com/chargealarm/app/PowerReceiver.java"
with open(pr_path, "r", encoding="utf-8") as f:
    pr = f.read()

old_pr = """            boolean antitheft = Prefs.get(context).getBoolean(Prefs.ANTITHEFT_ENABLED, false) && (!Prefs.get(context).getBoolean(Prefs.GUARD_ONLY_WHEN_LOCKED, true) || Prefs.isDeviceLocked(context));"""
new_pr = """            boolean antitheft = Prefs.get(context).getBoolean(Prefs.ANTITHEFT_ENABLED, false) && Prefs.isDeviceLocked(context);"""
assert old_pr in pr, "PowerReceiver antitheft line not found"
pr = pr.replace(old_pr, new_pr, 1)

with open(pr_path, "w", encoding="utf-8") as f:
    f.write(pr)
print("OK: PowerReceiver.java updated to enforce lock-only Anti-Theft")

# ------------------------------------------------------------------
# 6. Bump version to v25.1 (versionCode 34)
# ------------------------------------------------------------------
bg_path = "app/build.gradle"
with open(bg_path, "r", encoding="utf-8") as f:
    bg = f.read()
bg = bg.replace("versionCode 33", "versionCode 34").replace("versionName '25.0'", "versionName '25.1'")
with open(bg_path, "w", encoding="utf-8") as f:
    f.write(bg)
print("OK: Bumped to v25.1 (versionCode 34)")
PYEOF
