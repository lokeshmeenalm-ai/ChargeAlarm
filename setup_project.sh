#!/usr/bin/env bash
set -euo pipefail

echo "=== Applying ChargeAlarm v25.2 (Smart Auto-Disarm on Target/Full Reached + Public Guard Exception + Search Index) ==="

python3 - << 'PYEOF'
# ------------------------------------------------------------------
# 1. Prefs.java — Add AUTO_DISARM_ON_TARGET (default true),
#    PUBLIC_GUARD_ACTIVE, SECURITY_DISARMED_SESSION & helper
# ------------------------------------------------------------------
prefs_path = "app/src/main/java/com/chargealarm/app/Prefs.java"
with open(prefs_path, "r", encoding="utf-8") as f:
    prefs = f.read()

old_pref_const = '    public static final String GUARD_ONLY_WHEN_LOCKED = "guard_only_when_locked";'
new_pref_const = """    public static final String GUARD_ONLY_WHEN_LOCKED = "guard_only_when_locked";
    public static final String AUTO_DISARM_ON_TARGET = "auto_disarm_on_target";
    public static final String PUBLIC_GUARD_ACTIVE = "public_guard_active";
    public static final String SECURITY_DISARMED_SESSION = "security_disarmed_session";"""
if "AUTO_DISARM_ON_TARGET" not in prefs:
    assert old_pref_const in prefs, "GUARD_ONLY_WHEN_LOCKED const anchor not found"
    prefs = prefs.replace(old_pref_const, new_pref_const, 1)

old_pref_def = '        if (!p.contains(GUARD_ONLY_WHEN_LOCKED)) e.putBoolean(GUARD_ONLY_WHEN_LOCKED, true);'
new_pref_def = """        if (!p.contains(GUARD_ONLY_WHEN_LOCKED)) e.putBoolean(GUARD_ONLY_WHEN_LOCKED, true);
        if (!p.contains(AUTO_DISARM_ON_TARGET)) e.putBoolean(AUTO_DISARM_ON_TARGET, true);
        if (!p.contains(PUBLIC_GUARD_ACTIVE)) e.putBoolean(PUBLIC_GUARD_ACTIVE, false);
        if (!p.contains(SECURITY_DISARMED_SESSION)) e.putBoolean(SECURITY_DISARMED_SESSION, false);"""
if "if (!p.contains(AUTO_DISARM_ON_TARGET))" not in prefs:
    assert old_pref_def in prefs, "GUARD_ONLY_WHEN_LOCKED default anchor not found"
    prefs = prefs.replace(old_pref_def, new_pref_def, 1)

old_is_locked = "    public static boolean isDeviceLocked(Context c) {"
new_helper = """    public static boolean shouldSuppressSecurityAfterTarget(Context c) {
        if (c == null) return false;
        SharedPreferences p = get(c);
        if (!p.getBoolean(AUTO_DISARM_ON_TARGET, true)) return false;
        if (p.getBoolean(PUBLIC_GUARD_ACTIVE, false)) return false;
        return p.getBoolean(SECURITY_DISARMED_SESSION, false);
    }

    public static boolean isDeviceLocked(Context c) {"""
if "shouldSuppressSecurityAfterTarget" not in prefs:
    assert old_is_locked in prefs, "isDeviceLocked anchor not found"
    prefs = prefs.replace(old_is_locked, new_helper, 1)

with open(prefs_path, "w", encoding="utf-8") as f:
    f.write(prefs)
print("OK: Prefs.java updated with AUTO_DISARM_ON_TARGET, PUBLIC_GUARD_ACTIVE & SECURITY_DISARMED_SESSION")

# ------------------------------------------------------------------
# 2. PowerReceiver.java — Re-arm on plug-in; suppress Anti-Theft if
#    auto-disarmed after target/full (unless Public Guard is ON)
# ------------------------------------------------------------------
pr_path = "app/src/main/java/com/chargealarm/app/PowerReceiver.java"
with open(pr_path, "r", encoding="utf-8") as f:
    pr = f.read()

old_pr_conn = """            Prefs.get(context).edit()
                    .putBoolean(Prefs.LOW_BATTERY_ALERTED, false)
                    .putInt(Prefs.LAST_STANDBY_PCT, -1)
                    .apply();"""
new_pr_conn = """            Prefs.get(context).edit()
                    .putBoolean(Prefs.LOW_BATTERY_ALERTED, false)
                    .putInt(Prefs.LAST_STANDBY_PCT, -1)
                    .putBoolean(Prefs.SECURITY_DISARMED_SESSION, false)
                    .apply();"""
if "Prefs.SECURITY_DISARMED_SESSION, false" not in pr:
    assert old_pr_conn in pr, "PowerReceiver ACTION_POWER_CONNECTED reset anchor not found"
    pr = pr.replace(old_pr_conn, new_pr_conn, 1)

old_pr_unplug = """            boolean antitheft = Prefs.get(context).getBoolean(Prefs.ANTITHEFT_ENABLED, false) && Prefs.isDeviceLocked(context);"""
new_pr_unplug = """            boolean antitheft = Prefs.get(context).getBoolean(Prefs.ANTITHEFT_ENABLED, false)
                    && Prefs.isDeviceLocked(context)
                    && !Prefs.shouldSuppressSecurityAfterTarget(context);"""
if "shouldSuppressSecurityAfterTarget" not in pr:
    assert old_pr_unplug in pr, "PowerReceiver antitheft anchor not found"
    pr = pr.replace(old_pr_unplug, new_pr_unplug, 1)

with open(pr_path, "w", encoding="utf-8") as f:
    f.write(pr)
print("OK: PowerReceiver.java updated for re-arm & smart auto-disarm")

# ------------------------------------------------------------------
# 3. BatteryMonitorService.java — Auto-disarm Anti-Theft & Motion on
#    targetFired / fullFired (skipped when Public Guard is active)
#    and re-arm automatically on next charging session
# ------------------------------------------------------------------
bms_path = "app/src/main/java/com/chargealarm/app/BatteryMonitorService.java"
with open(bms_path, "r", encoding="utf-8") as f:
    bms = f.read()

old_bms_flag = "    private boolean theftFired = false;"
new_bms_flag = """    private boolean theftFired = false;
    private boolean securityDisarmedForSession = false;"""
if "securityDisarmedForSession" not in bms:
    assert old_bms_flag in bms, "theftFired anchor not found"
    bms = bms.replace(old_bms_flag, new_bms_flag, 1)

old_bms_start = """        theftFired = false;
        targetFired = fullFired = overFired = tempFired = slowFired = motionFired = nightFired = false;"""
new_bms_start = """        theftFired = false;
        securityDisarmedForSession = false;
        targetFired = fullFired = overFired = tempFired = slowFired = motionFired = nightFired = false;
        prefs.edit().putBoolean(Prefs.SECURITY_DISARMED_SESSION, false).apply();"""
if "securityDisarmedForSession = false;" not in bms:
    assert old_bms_start in bms, "startMonitoring reset anchor not found"
    bms = bms.replace(old_bms_start, new_bms_start, 1)

old_sync_motion = "        boolean wantMotion = prefs.getBoolean(Prefs.MOTION_ALARM_ENABLED, false);"
new_sync_motion = """        boolean suppressed = securityDisarmedForSession || Prefs.shouldSuppressSecurityAfterTarget(this);
        boolean wantMotion = prefs.getBoolean(Prefs.MOTION_ALARM_ENABLED, false) && !suppressed;"""
if "boolean suppressed = securityDisarmedForSession" not in bms:
    assert old_sync_motion in bms, "syncMotionSensor wantMotion anchor not found"
    bms = bms.replace(old_sync_motion, new_sync_motion, 1)

old_on_sensor = "        if (motionFired || !prefs.getBoolean(Prefs.MOTION_ALARM_ENABLED, false)) return;"
new_on_sensor = """        if (motionFired || !prefs.getBoolean(Prefs.MOTION_ALARM_ENABLED, false)) return;
        if (securityDisarmedForSession || Prefs.shouldSuppressSecurityAfterTarget(this)) {
            motionHitCount = 0;
            return;
        }"""
if "if (securityDisarmedForSession || Prefs.shouldSuppressSecurityAfterTarget(this))" not in bms:
    assert old_on_sensor in bms, "onSensorChanged anchor not found"
    bms = bms.replace(old_on_sensor, new_on_sensor, 1)

old_theft_grace = """    private void startTheftGraceOrFire(BatteryInfo b) {
        if (theftFired || graceActive) return;"""
new_theft_grace = """    private void autoDisarmSecurityIfAllowed() {
        if (!prefs.getBoolean(Prefs.AUTO_DISARM_ON_TARGET, true)) return;
        if (prefs.getBoolean(Prefs.PUBLIC_GUARD_ACTIVE, false)) return;
        securityDisarmedForSession = true;
        prefs.edit().putBoolean(Prefs.SECURITY_DISARMED_SESSION, true).apply();
        cancelGraceCountdown();
        syncMotionSensor();
    }

    private void startTheftGraceOrFire(BatteryInfo b) {
        if (theftFired || graceActive) return;
        if (securityDisarmedForSession || Prefs.shouldSuppressSecurityAfterTarget(this)) {
            CloudBackupManager.runScheduledBackupOnUnplug(this);
            stopMonitoring();
            return;
        }"""
if "private void autoDisarmSecurityIfAllowed()" not in bms:
    assert old_theft_grace in bms, "startTheftGraceOrFire anchor not found"
    bms = bms.replace(old_theft_grace, new_theft_grace, 1)

old_stop_mon = "        prefs.edit().putBoolean(Prefs.SERVICE_RUNNING, false).apply();"
new_stop_mon = """        securityDisarmedForSession = false;
        prefs.edit()
                .putBoolean(Prefs.SERVICE_RUNNING, false)
                .putBoolean(Prefs.SECURITY_DISARMED_SESSION, false)
                .apply();"""
if ".putBoolean(Prefs.SECURITY_DISARMED_SESSION, false)" not in bms:
    assert old_stop_mon in bms, "stopMonitoring prefs anchor not found"
    bms = bms.replace(old_stop_mon, new_stop_mon, 1)

old_unplug_check = """            if (prefs.getBoolean(Prefs.ANTITHEFT_ENABLED, false)) {
                if (Prefs.isDeviceLocked(this)) {"""
new_unplug_check = """            if (prefs.getBoolean(Prefs.ANTITHEFT_ENABLED, false)) {
                if (Prefs.isDeviceLocked(this) && !securityDisarmedForSession && !Prefs.shouldSuppressSecurityAfterTarget(this)) {"""
if "&& !securityDisarmedForSession && !Prefs.shouldSuppressSecurityAfterTarget(this)" not in bms:
    assert old_unplug_check in bms, "handle() unplug anti-theft anchor not found"
    bms = bms.replace(old_unplug_check, new_unplug_check, 1)

old_target_fire = """        if (monitor && !targetFired && b.percent >= target) {
            targetFired = true;
            lastRepeatTime = System.currentTimeMillis();
            fireAlarm(b.percent, "charge");
        }"""
new_target_fire = """        if (monitor && !targetFired && b.percent >= target) {
            targetFired = true;
            autoDisarmSecurityIfAllowed();
            lastRepeatTime = System.currentTimeMillis();
            fireAlarm(b.percent, "charge");
        }"""
assert old_target_fire in bms, "targetFired anchor not found"
bms = bms.replace(old_target_fire, new_target_fire, 1)

old_full_fire = """        if (prefs.getBoolean(Prefs.FULL_CHARGE_ALARM, true) && !fullFired && b.percent >= 100) {
            fullFired = true;
            lastRepeatTime = System.currentTimeMillis();
            fireAlarm(100, "full");
        }"""
new_full_fire = """        if (prefs.getBoolean(Prefs.FULL_CHARGE_ALARM, true) && !fullFired && b.percent >= 100) {
            fullFired = true;
            autoDisarmSecurityIfAllowed();
            lastRepeatTime = System.currentTimeMillis();
            fireAlarm(100, "full");
        }"""
assert old_full_fire in bms, "fullFired anchor not found"
bms = bms.replace(old_full_fire, new_full_fire, 1)

old_fire_guard = """        if (("theft".equals(type) || "motion".equals(type)) && !Prefs.isDeviceLocked(this)) {
            return;
        }"""
new_fire_guard = """        if (("theft".equals(type) || "motion".equals(type))
                && (!Prefs.isDeviceLocked(this) || securityDisarmedForSession || Prefs.shouldSuppressSecurityAfterTarget(this))) {
            return;
        }"""
assert old_fire_guard in bms, "fireAlarm security guard anchor not found"
bms = bms.replace(old_fire_guard, new_fire_guard, 1)

with open(bms_path, "w", encoding="utf-8") as f:
    f.write(bms)
print("OK: BatteryMonitorService.java updated with smart auto-disarm on target/full")

# ------------------------------------------------------------------
# 4. MainActivity.java — Track PUBLIC_GUARD_ACTIVE & add toggle row
# ------------------------------------------------------------------
ma_path = "app/src/main/java/com/chargealarm/app/MainActivity.java"
with open(ma_path, "r", encoding="utf-8") as f:
    ma = f.read()

old_pg_read = "        boolean pubOn = prefs.getBoolean(Prefs.ANTITHEFT_ENABLED, false) && prefs.getBoolean(Prefs.MOTION_ALARM_ENABLED, false);"
new_pg_read = "        boolean pubOn = prefs.getBoolean(Prefs.PUBLIC_GUARD_ACTIVE, false) && prefs.getBoolean(Prefs.ANTITHEFT_ENABLED, false) && prefs.getBoolean(Prefs.MOTION_ALARM_ENABLED, false);"
assert old_pg_read in ma, "Public Guard read anchor not found"
ma = ma.replace(old_pg_read, new_pg_read, 1)

old_pg_write = """                    boolean nextOn = !(prefs.getBoolean(Prefs.ANTITHEFT_ENABLED, false) && prefs.getBoolean(Prefs.MOTION_ALARM_ENABLED, false));
                    prefs.edit()
                            .putBoolean(Prefs.ANTITHEFT_ENABLED, nextOn)
                            .putBoolean(Prefs.MOTION_ALARM_ENABLED, nextOn)
                            .putBoolean(Prefs.GUARD_ONLY_WHEN_LOCKED, true)
                            .apply();"""
new_pg_write = """                    boolean nextOn = !(prefs.getBoolean(Prefs.PUBLIC_GUARD_ACTIVE, false) && prefs.getBoolean(Prefs.ANTITHEFT_ENABLED, false) && prefs.getBoolean(Prefs.MOTION_ALARM_ENABLED, false));
                    prefs.edit()
                            .putBoolean(Prefs.PUBLIC_GUARD_ACTIVE, nextOn)
                            .putBoolean(Prefs.ANTITHEFT_ENABLED, nextOn)
                            .putBoolean(Prefs.MOTION_ALARM_ENABLED, nextOn)
                            .putBoolean(Prefs.GUARD_ONLY_WHEN_LOCKED, true)
                            .putBoolean(Prefs.SECURITY_DISARMED_SESSION, false)
                            .apply();"""
assert old_pg_write in ma, "Public Guard write anchor not found"
ma = ma.replace(old_pg_write, new_pg_write, 1)

old_safe_anchor = """                Prefs.GUARD_ONLY_WHEN_LOCKED, null);"""
new_safe_toggle = """                Prefs.GUARD_ONLY_WHEN_LOCKED, null);
        addSwitchRow(safeCard,
                tr("टारगेट पूरा होने पर सुरक्षा अलर्ट ऑटो-बंद", "Auto-disarm security alerts on target reached"),
                tr("टारगेट या 100% पूरा होने के बाद चार्जर हटाने/फोन उठाने पर एंटी-थेफ्ट व मोशन अलार्म न बजें (पब्लिक गार्ड में लागू नहीं)",
                   "Suppress Anti-Theft & Motion alarms after target/100% is reached (stays active in Public Guard)"),
                Prefs.AUTO_DISARM_ON_TARGET, null);"""
assert old_safe_anchor in ma, "GUARD_ONLY_WHEN_LOCKED switch anchor not found"
ma = ma.replace(old_safe_anchor, new_safe_toggle, 1)

with open(ma_path, "w", encoding="utf-8") as f:
    f.write(ma)
print("OK: MainActivity.java updated with Public Guard tracking & Auto-Disarm toggle")

# ------------------------------------------------------------------
# 5. SettingsSearchEngine.java — Index AUTO_DISARM_ON_TARGET
# ------------------------------------------------------------------
sse_path = "app/src/main/java/com/chargealarm/app/SettingsSearchEngine.java"
with open(sse_path, "r", encoding="utf-8") as f:
    sse = f.read()

old_sse = '        KEYWORD_BANK.put(Prefs.GUARD_ONLY_WHEN_LOCKED, "lock screen selfie photo camera");'
new_sse = """        KEYWORD_BANK.put(Prefs.GUARD_ONLY_WHEN_LOCKED, "lock screen selfie photo camera");
        KEYWORD_BANK.put(Prefs.AUTO_DISARM_ON_TARGET, "auto disarm target full charge stop security alarm antitheft motion public guard chori band hatana टारगेट फुल सुरक्षा अलर्ट ऑटो बंद एंटी थेफ्ट मोशन");"""
if "AUTO_DISARM_ON_TARGET" not in sse:
    assert old_sse in sse, "SettingsSearchEngine anchor not found"
    sse = sse.replace(old_sse, new_sse, 1)
    with open(sse_path, "w", encoding="utf-8") as f:
        f.write(sse)
print("OK: SettingsSearchEngine.java updated with AUTO_DISARM_ON_TARGET keywords")

# ------------------------------------------------------------------
# 6. Bump version to v25.2 (versionCode 35)
# ------------------------------------------------------------------
bg_path = "app/build.gradle"
with open(bg_path, "r", encoding="utf-8") as f:
    bg = f.read()
bg = bg.replace("versionCode 34", "versionCode 35").replace("versionName '25.1'", "versionName '25.2'")
with open(bg_path, "w", encoding="utf-8") as f:
    f.write(bg)

app_path = "app/src/main/java/com/chargealarm/app/ChargeAlarmApp.java"
with open(app_path, "r", encoding="utf-8") as f:
    app_src = f.read()
app_src = app_src.replace('pw.println("ChargeAlarm v25.1 Crash Report");', 'pw.println("ChargeAlarm v25.2 Crash Report");')
with open(app_path, "w", encoding="utf-8") as f:
    f.write(app_src)

print("OK: Bumped to v25.2 (versionCode 35)")
PYEOF
