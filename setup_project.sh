#!/usr/bin/env bash
set -euo pipefail

python3 - << 'EOF_PATCH'
import pathlib

def patch_file(path_str, replacements):
    p = pathlib.Path(path_str)
    txt = p.read_text(encoding="utf-8")
    for idx, (old, new) in enumerate(replacements):
        if old not in txt:
            raise RuntimeError(f"Patch failed on {path_str} step {idx}: anchor not found:\n{old}")
        txt = txt.replace(old, new, 1)
    p.write_text(txt, encoding="utf-8")

# 1. app/build.gradle: bump versionCode 12 -> 13, versionName 8.4 -> 8.5, add androidx.biometric
patch_file("app/build.gradle", [
    ("versionCode 12", "versionCode 13"),
    ("versionName '8.4'", "versionName '8.5'"),
    (
        "implementation 'com.google.android.material:material:1.12.0'",
        "implementation 'com.google.android.material:material:1.12.0'\n"
        "    implementation 'androidx.biometric:biometric:1.1.0'"
    )
])

# 2. Prefs.java: add USE_DEVICE_LOCK & CUSTOM_ALERT_MODE
patch_file("app/src/main/java/com/chargealarm/app/Prefs.java", [
    (
        'public static final String INTRUDER_SELFIE_ENABLED = "intruder_selfie_enabled";',
        'public static final String INTRUDER_SELFIE_ENABLED = "intruder_selfie_enabled";\n'
        '    public static final String USE_DEVICE_LOCK = "use_device_lock";\n'
        '    public static final String CUSTOM_ALERT_MODE = "custom_alert_mode";'
    ),
    (
        'if (!p.contains(INTRUDER_SELFIE_ENABLED)) e.putBoolean(INTRUDER_SELFIE_ENABLED, false);',
        'if (!p.contains(INTRUDER_SELFIE_ENABLED)) e.putBoolean(INTRUDER_SELFIE_ENABLED, false);\n'
        '        if (!p.contains(USE_DEVICE_LOCK)) e.putBoolean(USE_DEVICE_LOCK, true);\n'
        '        if (!p.contains(CUSTOM_ALERT_MODE)) e.putInt(CUSTOM_ALERT_MODE, 0);'
    )
])

# 3. IntruderSelfieManager.java: also save captured selfie to Gallery (Pictures/ChargeAlarm) via MediaStore
ism_p = pathlib.Path("app/src/main/java/com/chargealarm/app/IntruderSelfieManager.java")
ism_txt = ism_p.read_text(encoding="utf-8")
extra_imports = (
    "import android.content.ContentResolver;\n"
    "import android.content.ContentValues;\n"
    "import android.media.MediaScannerConnection;\n"
    "import android.net.Uri;\n"
    "import android.os.Build;\n"
    "import android.os.Environment;\n"
    "import android.provider.MediaStore;\n"
    "import java.io.OutputStream;\n"
)
if "android.provider.MediaStore" not in ism_txt:
    ism_txt = ism_txt.replace("import android.os.Handler;", extra_imports + "import android.os.Handler;", 1)

old_save_marker = """            try (FileOutputStream fos = new FileOutputStream(outFile)) {
                fos.write(jpegBytes);
            }"""
assert old_save_marker in ism_txt, "IntruderSelfieManager save marker not found"
new_save_block = """            try (FileOutputStream fos = new FileOutputStream(outFile)) {
                fos.write(jpegBytes);
            }
            saveToGallery(ctx, jpegBytes, ts);"""
ism_txt = ism_txt.replace(old_save_marker, new_save_block, 1)

gallery_helper = """
    private static void saveToGallery(Context ctx, byte[] jpegBytes, long ts) {
        String fileName = "ChargeAlarm_Intruder_" + ts + ".jpg";
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                ContentValues values = new ContentValues();
                values.put(MediaStore.Images.Media.DISPLAY_NAME, fileName);
                values.put(MediaStore.Images.Media.MIME_TYPE, "image/jpeg");
                values.put(MediaStore.Images.Media.RELATIVE_PATH, Environment.DIRECTORY_PICTURES + "/ChargeAlarm");
                values.put(MediaStore.Images.Media.IS_PENDING, 1);
                ContentResolver resolver = ctx.getContentResolver();
                Uri uri = resolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values);
                if (uri != null) {
                    try (OutputStream os = resolver.openOutputStream(uri)) {
                        if (os != null) os.write(jpegBytes);
                    }
                    values.clear();
                    values.put(MediaStore.Images.Media.IS_PENDING, 0);
                    resolver.update(uri, values, null, null);
                }
            } else {
                File pubDir = new File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_PICTURES), "ChargeAlarm");
                if (!pubDir.exists()) pubDir.mkdirs();
                File pubFile = new File(pubDir, fileName);
                try (FileOutputStream fos = new FileOutputStream(pubFile)) {
                    fos.write(jpegBytes);
                }
                MediaScannerConnection.scanFile(ctx, new String[]{pubFile.getAbsolutePath()}, new String[]{"image/jpeg"}, null);
            }
        } catch (Exception ignored) {
        }
    }
"""
last_b = ism_txt.rfind("}")
assert last_b != -1
ism_txt = ism_txt[:last_b] + gallery_helper + "\n}\n"
ism_p.write_text(ism_txt, encoding="utf-8")

# 4. BatteryMonitorService.java:
#   - Acquire PARTIAL_WAKE_LOCK while motion sensor is armed (releases cleanly on disarm / unplug / destroy)
#   - Respect Prefs.CUSTOM_ALERT_MODE for custom milestone alerts (2 = Voice Only without ringing AlarmActivity)
bms_p = pathlib.Path("app/src/main/java/com/chargealarm/app/BatteryMonitorService.java")
bms_txt = bms_p.read_text(encoding="utf-8")
if "import android.os.PowerManager;" not in bms_txt:
    bms_txt = bms_txt.replace("import android.os.IBinder;", "import android.os.IBinder;\nimport android.os.PowerManager;", 1)
bms_p.write_text(bms_txt, encoding="utf-8")

patch_file("app/src/main/java/com/chargealarm/app/BatteryMonitorService.java", [
    (
        "private boolean theftFired = false;",
        "private boolean theftFired = false;\n    private PowerManager.WakeLock motionWakeLock;"
    ),
    (
        "if (wantMotion && !sensorRegistered) {\n"
        "            Sensor accel = sensorManager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER);\n"
        "            if (accel != null) {\n"
        "                sensorManager.registerListener(this, accel, SensorManager.SENSOR_DELAY_NORMAL);\n"
        "                sensorRegistered = true;\n"
        "            }\n"
        "        } else if (!wantMotion && sensorRegistered) {\n"
        "            sensorManager.unregisterListener(this);\n"
        "            sensorRegistered = false;\n"
        "        }",
        "if (wantMotion && !sensorRegistered) {\n"
        "            Sensor accel = sensorManager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER);\n"
        "            if (accel != null) {\n"
        "                sensorManager.registerListener(this, accel, SensorManager.SENSOR_DELAY_UI);\n"
        "                sensorRegistered = true;\n"
        "                acquireMotionWakeLock();\n"
        "            }\n"
        "        } else if (!wantMotion && sensorRegistered) {\n"
        "            sensorManager.unregisterListener(this);\n"
        "            sensorRegistered = false;\n"
        "            releaseMotionWakeLock();\n"
        "        }"
    ),
    (
        "private void stopMonitoring() {\n"
        "        monitoringActive = false;",
        "private void acquireMotionWakeLock() {\n"
        "        try {\n"
        "            if (motionWakeLock == null) {\n"
        "                PowerManager pm = (PowerManager) getSystemService(Context.POWER_SERVICE);\n"
        "                if (pm != null) {\n"
        "                    motionWakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, \"ChargeAlarm:MotionGuardWL\");\n"
        "                    motionWakeLock.setReferenceCounted(false);\n"
        "                }\n"
        "            }\n"
        "            if (motionWakeLock != null && !motionWakeLock.isHeld()) {\n"
        "                motionWakeLock.acquire(8L * 3_600_000L);\n"
        "            }\n"
        "        } catch (Exception ignored) {}\n"
        "    }\n\n"
        "    private void releaseMotionWakeLock() {\n"
        "        try {\n"
        "            if (motionWakeLock != null && motionWakeLock.isHeld()) {\n"
        "                motionWakeLock.release();\n"
        "            }\n"
        "        } catch (Exception ignored) {}\n"
        "    }\n\n"
        "    private void stopMonitoring() {\n"
        "        monitoringActive = false;\n"
        "        releaseMotionWakeLock();"
    ),
    (
        "public void onDestroy() {",
        "public void onDestroy() {\n        releaseMotionWakeLock();"
    ),
    (
        'if (lvl != target && lvl > sessionStartPct && b.percent >= lvl && !firedMilestones.contains(lvl)) {\n'
        '                    firedMilestones.add(lvl);\n'
        '                    fireAlarm(lvl, "milestone");\n'
        '                }',
        'if (lvl != target && lvl > sessionStartPct && b.percent >= lvl && !firedMilestones.contains(lvl)) {\n'
        '                    firedMilestones.add(lvl);\n'
        '                    int customMode = prefs.getInt(Prefs.CUSTOM_ALERT_MODE, 0);\n'
        '                    if (customMode == 2) {\n'
        '                        if (!Prefs.isQuietNow(this)) {\n'
        '                            VoiceAnnouncer.speakOnce(this, VoiceAnnouncer.alarmSpokenText(this, "milestone", lvl));\n'
        '                        }\n'
        '                    } else {\n'
        '                        fireAlarm(lvl, "milestone");\n'
        '                    }\n'
        '                }'
    )
])

# 5. AlarmActivity.java:
#   - Add BiometricPrompt (Fingerprint / Face / Pattern / Device PIN) unified unlock for pinLocked alarms
#   - Respect Prefs.CUSTOM_ALERT_MODE == 1 (Alarm Sound Only) by skipping TTS voice for milestone alarms
aa_p = pathlib.Path("app/src/main/java/com/chargealarm/app/AlarmActivity.java")
aa_txt = aa_p.read_text(encoding="utf-8")
bio_imports = (
    "import androidx.annotation.NonNull;\n"
    "import androidx.biometric.BiometricManager;\n"
    "import androidx.biometric.BiometricPrompt;\n"
    "import androidx.core.content.ContextCompat;\n"
)
if "androidx.biometric.BiometricPrompt" not in aa_txt:
    aa_txt = aa_txt.replace("import androidx.appcompat.app.AppCompatActivity;", bio_imports + "import androidx.appcompat.app.AppCompatActivity;", 1)
aa_p.write_text(aa_txt, encoding="utf-8")

patch_file("app/src/main/java/com/chargealarm/app/AlarmActivity.java", [
    (
        "        if (pinLocked) {\n"
        "            EditText pinInput = new EditText(this);",
        "        if (pinLocked) {\n"
        "            boolean useDeviceLock = Prefs.get(this).getBoolean(Prefs.USE_DEVICE_LOCK, true);\n"
        "            int authenticators = BiometricManager.Authenticators.BIOMETRIC_STRONG\n"
        "                    | BiometricManager.Authenticators.BIOMETRIC_WEAK\n"
        "                    | BiometricManager.Authenticators.DEVICE_CREDENTIAL;\n"
        "            boolean canUseDeviceLock = useDeviceLock && BiometricManager.from(this)\n"
        "                    .canAuthenticate(authenticators) == BiometricManager.BIOMETRIC_SUCCESS;\n"
        "            if (canUseDeviceLock) {\n"
        "                MaterialButton bioBtn = new MaterialButton(this);\n"
        "                bioBtn.setText(hi ? \"🔓 फोन लॉक से अनलॉक करें (फिंगरप्रिंट / फेस / PIN)\"\n"
        "                        : \"🔓 Unlock with Phone Lock (Fingerprint / Face / PIN)\");\n"
        "                bioBtn.setTextSize(15);\n"
        "                bioBtn.setCornerRadius(dp(28));\n"
        "                bioBtn.setBackgroundTintList(ColorStateList.valueOf(0xFF10B981));\n"
        "                bioBtn.setTextColor(0xFFFFFFFF);\n"
        "                bioBtn.setPadding(dp(14), dp(14), dp(14), dp(14));\n"
        "                bioBtn.setOnClickListener(v -> launchDeviceUnlock(hi, authenticators));\n"
        "                LinearLayout.LayoutParams blp = new LinearLayout.LayoutParams(\n"
        "                        LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);\n"
        "                blp.bottomMargin = dp(14);\n"
        "                root.addView(bioBtn, blp);\n"
        "            }\n"
        "            EditText pinInput = new EditText(this);"
    ),
    (
        "    private void startVoiceAnnouncement() {\n"
        "        if (!Prefs.get(this).getBoolean(Prefs.VOICE_ANNOUNCE_ENABLED, true)) return;",
        "    private void launchDeviceUnlock(boolean hi, int authenticators) {\n"
        "        try {\n"
        "            BiometricPrompt prompt = new BiometricPrompt(this, ContextCompat.getMainExecutor(this),\n"
        "                    new BiometricPrompt.AuthenticationCallback() {\n"
        "                        @Override\n"
        "                        public void onAuthenticationSucceeded(@NonNull BiometricPrompt.AuthenticationResult result) {\n"
        "                            stopAll();\n"
        "                            if (!BatteryInfo.read(AlarmActivity.this).charging) {\n"
        "                                stopService(new Intent(AlarmActivity.this, BatteryMonitorService.class));\n"
        "                            }\n"
        "                            finish();\n"
        "                        }\n"
        "                        @Override\n"
        "                        public void onAuthenticationFailed() {\n"
        "                            IntruderSelfieManager.captureSilently(AlarmActivity.this,\n"
        "                                    \"गलत बायोमेट्रिक / लॉक प्रयास\", \"Failed device unlock attempt\");\n"
        "                        }\n"
        "                        @Override\n"
        "                        public void onAuthenticationError(int errorCode, @NonNull CharSequence errString) {\n"
        "                            Toast.makeText(AlarmActivity.this, errString, Toast.LENGTH_SHORT).show();\n"
        "                        }\n"
        "                    });\n"
        "            BiometricPrompt.PromptInfo info = new BiometricPrompt.PromptInfo.Builder()\n"
        "                    .setTitle(hi ? \"चार्ज अलार्म अनलॉक करें\" : \"Unlock ChargeAlarm\")\n"
        "                    .setSubtitle(hi ? \"अलार्म बंद करने के लिए फोन का फिंगरप्रिंट, फेस, पैटर्न या PIN उपयोग करें\"\n"
        "                            : \"Use your phone fingerprint, face, pattern, or PIN to stop alarm\")\n"
        "                    .setAllowedAuthenticators(authenticators)\n"
        "                    .build();\n"
        "            prompt.authenticate(info);\n"
        "        } catch (Exception e) {\n"
        "            Toast.makeText(this, hi ? \"डिवाइस लॉक उपलब्ध नहीं है, बैकअप PIN डालें\" : \"Device lock unavailable, use backup PIN\", Toast.LENGTH_SHORT).show();\n"
        "        }\n"
        "    }\n\n"
        "    private void startVoiceAnnouncement() {\n"
        "        if (\"milestone\".equals(type) && Prefs.get(this).getInt(Prefs.CUSTOM_ALERT_MODE, 0) == 1) return;\n"
        "        if (!Prefs.get(this).getBoolean(Prefs.VOICE_ANNOUNCE_ENABLED, true)) return;"
    )
])

# 6. MainActivity.java:
#   - Save & restore currentTabId across recreate() (Dark Mode / Dynamic Color / Language toggles stay in Settings tab!)
#   - Add Custom % Alert Type selector (Sound Only / Voice Only / Both) in Alarms tab
#   - Add Unified Device Lock toggle in Security tab
#   - Show Gallery path (Pictures/ChargeAlarm) in Intruder Selfie card & photo dialog
#   - Update version label v8.4 -> v8.5
patch_file("app/src/main/java/com/chargealarm/app/MainActivity.java", [
    (
        "private boolean closeReceiverRegistered = false;",
        "private boolean closeReceiverRegistered = false;\n"
        "    private int currentTabId = R.id.nav_monitor;\n"
        "    private TextView customAlertModeLabel;"
    ),
    (
        "    @Override\n"
        "    protected void onCreate(Bundle savedInstanceState) {",
        "    @Override\n"
        "    protected void onSaveInstanceState(Bundle outState) {\n"
        "        super.onSaveInstanceState(outState);\n"
        "        outState.putInt(\"active_tab_id\", currentTabId);\n"
        "    }\n\n"
        "    @Override\n"
        "    protected void onCreate(Bundle savedInstanceState) {\n"
        "        if (savedInstanceState != null) {\n"
        "            currentTabId = savedInstanceState.getInt(\"active_tab_id\", R.id.nav_monitor);\n"
        "        }"
    ),
    (
        "        nav.setOnItemSelectedListener(item -> {\n"
        "            int id = item.getItemId();",
        "        nav.setOnItemSelectedListener(item -> {\n"
        "            int id = item.getItemId();\n"
        "            currentTabId = id;"
    ),
    (
        "        shell.addView(nav, new LinearLayout.LayoutParams(\n"
        "                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));",
        "        shell.addView(nav, new LinearLayout.LayoutParams(\n"
        "                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));\n"
        "        if (currentTabId != R.id.nav_monitor) {\n"
        "            nav.setSelectedItemId(currentTabId);\n"
        "        }"
    ),
    (
        "        addCustomBtn.setOnClickListener(v -> showAddCustomAlertDialog());\n"
        "        customCard.addView(addCustomBtn);",
        "        addCustomBtn.setOnClickListener(v -> showAddCustomAlertDialog());\n"
        "        customCard.addView(addCustomBtn);\n"
        "        customAlertModeLabel = new TextView(this);\n"
        "        customAlertModeLabel.setTextSize(12.5f);\n"
        "        customAlertModeLabel.setTextColor(accentPrimary);\n"
        "        customAlertModeLabel.setPadding(0, dp(10), 0, dp(4));\n"
        "        updateCustomAlertModeLabel();\n"
        "        customCard.addView(customAlertModeLabel);\n"
        "        MaterialButton customModeBtn = makePillOutlinedButton(tr(\"अलर्ट प्रकार चुनें (साउंड / वॉइस / दोनों)\", \"Choose Alert Type (Sound / Voice / Both)\"));\n"
        "        customModeBtn.setOnClickListener(v -> showCustomAlertModeDialog());\n"
        "        customCard.addView(customModeBtn);"
    ),
    (
        "        MaterialButton pinBtn = makePillOutlinedButton(",
        "        addSwitchRow(safeCard,\n"
        "                tr(\"फोन का मुख्य लॉक इस्तेमाल करें\", \"Use Phone Lock (Fingerprint / Face / PIN)\"),\n"
        "                tr(\"एंटी-थेफ्ट और मोशन अलार्म बंद करने के लिए फिंगरप्रिंट, फेस, पैटर्न या फोन PIN उपयोग करें\",\n"
        "                   \"Unlock Anti-Theft & Motion alarm using fingerprint, face, pattern, or device PIN\"),\n"
        "                Prefs.USE_DEVICE_LOCK, null);\n"
        "        MaterialButton pinBtn = makePillOutlinedButton("
    ),
    (
        'tr("🔒 100% लोकल व सुरक्षित (ऑनलाइन अपलोड नहीं) • कुल फोटो: " + entries.size(),\n'
        '                         "🔒 100% Local & Private (never uploaded) • Saved: " + entries.size())',
        'tr("🔒 100% लोकल • गैलरी: Pictures/ChargeAlarm • कुल फोटो: " + entries.size(),\n'
        '                         "🔒 100% Local • Gallery: Pictures/ChargeAlarm • Saved: " + entries.size())'
    ),
    (
        'tr("केवल इस फोन पर लोकल सेव्ड", "Stored strictly locally on this device")',
        'tr("📁 गैलरी में सेव्ड: Pictures/ChargeAlarm (केवल इस फोन पर लोकल)", "📁 Saved in Gallery: Pictures/ChargeAlarm (Local only)")'
    ),
    (
        "    private void renderIntruderLogs() {",
        "    private void updateCustomAlertModeLabel() {\n"
        "        if (customAlertModeLabel == null) return;\n"
        "        int m = prefs.getInt(Prefs.CUSTOM_ALERT_MODE, 0);\n"
        "        String modeText = m == 1\n"
        "                ? tr(\"केवल अलार्म साउंड\", \"Alarm Sound Only\")\n"
        "                : (m == 2 ? tr(\"केवल वॉइस अनाउंसमेंट\", \"Voice Announcement Only\")\n"
        "                : tr(\"दोनों (अलार्म + वॉइस)\", \"Both (Alarm + Voice)\"));\n"
        "        customAlertModeLabel.setText(tr(\"चुना गया अलर्ट प्रकार: \", \"Selected Alert Type: \") + modeText);\n"
        "    }\n\n"
        "    private void showCustomAlertModeDialog() {\n"
        "        String[] opts = new String[]{\n"
        "                tr(\"दोनों (अलार्म + वॉइस)\", \"Both (Alarm + Voice)\"),\n"
        "                tr(\"केवल अलार्म साउंड\", \"Alarm Sound Only\"),\n"
        "                tr(\"केवल वॉइस अनाउंसमेंट\", \"Voice Announcement Only\")\n"
        "        };\n"
        "        int cur = prefs.getInt(Prefs.CUSTOM_ALERT_MODE, 0);\n"
        "        new AlertDialog.Builder(this)\n"
        "                .setTitle(tr(\"कस्टम प्रतिशत अलर्ट प्रकार\", \"Custom % Alert Type\"))\n"
        "                .setSingleChoiceItems(opts, cur, (d, which) -> {\n"
        "                    prefs.edit().putInt(Prefs.CUSTOM_ALERT_MODE, which).apply();\n"
        "                    updateCustomAlertModeLabel();\n"
        "                    d.dismiss();\n"
        "                })\n"
        "                .setNegativeButton(tr(\"रद्द करें\", \"Cancel\"), null)\n"
        "                .show();\n"
        "    }\n\n"
        "    private void renderIntruderLogs() {"
    ),
    (
        "Material You v8.4",
        "Material You v8.5"
    )
])
print("All v8.5 bug fixes and features applied cleanly!")
EOF_PATCH
