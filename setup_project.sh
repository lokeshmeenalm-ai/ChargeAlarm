#!/usr/bin/env bash
set -euo pipefail

# 1. Update app/build.gradle (fixed applicationId, versionCode 8, versionName 8.0, persistent signingConfig)
cat > app/build.gradle << 'EOF_GRADLE'
plugins {
    id 'com.android.application'
}

android {
    namespace 'com.chargealarm.app'
    compileSdk 35

    defaultConfig {
        applicationId 'com.chargealarm.app'
        minSdk 23
        targetSdk 35
        versionCode 8
        versionName '8.0'
    }

    signingConfigs {
        persistent {
            storeFile file('chargealarm-signing.jks')
            storePassword 'ChargeAlarm2026!'
            keyAlias 'chargealarm'
            keyPassword 'ChargeAlarm2026!'
        }
    }

    buildTypes {
        debug {
            signingConfig signingConfigs.persistent
        }
        release {
            signingConfig signingConfigs.persistent
            minifyEnabled false
        }
    }

    compileOptions {
        sourceCompatibility JavaVersion.VERSION_17
        targetCompatibility JavaVersion.VERSION_17
    }
}

dependencies {
    implementation platform('org.jetbrains.kotlin:kotlin-bom:1.8.22')
    implementation 'androidx.core:core:1.15.0'
    implementation 'androidx.appcompat:appcompat:1.7.0'
    implementation 'com.google.android.material:material:1.12.0'
}
EOF_GRADLE

# 2. Create IntruderSelfieManager.java (Silent Front Camera2 capture + 100% local private log)
cat > app/src/main/java/com/chargealarm/app/IntruderSelfieManager.java << 'EOF_INTRUDER'
package com.chargealarm.app;

import android.Manifest;
import android.content.Context;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.ImageFormat;
import android.hardware.camera2.CameraCaptureSession;
import android.hardware.camera2.CameraCharacteristics;
import android.hardware.camera2.CameraDevice;
import android.hardware.camera2.CameraManager;
import android.hardware.camera2.CaptureRequest;
import android.hardware.camera2.params.StreamConfigurationMap;
import android.media.Image;
import android.media.ImageReader;
import android.os.Handler;
import android.os.HandlerThread;
import android.util.Size;

import androidx.annotation.NonNull;
import androidx.core.content.ContextCompat;

import org.json.JSONArray;
import org.json.JSONObject;

import java.io.File;
import java.io.FileOutputStream;
import java.nio.ByteBuffer;
import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Collections;
import java.util.Date;
import java.util.List;
import java.util.Locale;
import java.util.concurrent.atomic.AtomicBoolean;

public final class IntruderSelfieManager {

    private static final String PREF_NAME = "intruder_log";
    private static final String KEY_ENTRIES = "entries";
    private static final int MAX_ENTRIES = 25;
    private static volatile long lastCaptureMs = 0L;

    public static final class Entry {
        public final long timestamp;
        public final String filePath;
        public final String reasonHi;
        public final String reasonEn;

        public Entry(long timestamp, String filePath, String reasonHi, String reasonEn) {
            this.timestamp = timestamp;
            this.filePath = filePath;
            this.reasonHi = reasonHi;
            this.reasonEn = reasonEn;
        }

        public String formattedTime() {
            return new SimpleDateFormat("dd MMM yyyy, hh:mm:ss a", Locale.getDefault())
                    .format(new Date(timestamp));
        }
    }

    public static boolean hasCameraPermission(Context ctx) {
        return ContextCompat.checkSelfPermission(ctx, Manifest.permission.CAMERA)
                == PackageManager.PERMISSION_GRANTED;
    }

    public static void captureSilently(Context context, String reasonHi, String reasonEn) {
        Context appCtx = context.getApplicationContext();
        if (!Prefs.get(appCtx).getBoolean(Prefs.INTRUDER_SELFIE_ENABLED, false)) return;
        if (!hasCameraPermission(appCtx)) return;

        long now = System.currentTimeMillis();
        if (now - lastCaptureMs < 3500L) return;
        lastCaptureMs = now;

        try {
            CameraManager manager = (CameraManager) appCtx.getSystemService(Context.CAMERA_SERVICE);
            if (manager == null) return;

            String frontId = null;
            int sensorOrientation = 270;
            Size chosenSize = new Size(640, 480);

            for (String id : manager.getCameraIdList()) {
                CameraCharacteristics ch = manager.getCameraCharacteristics(id);
                Integer facing = ch.get(CameraCharacteristics.LENS_FACING);
                if (facing != null && facing == CameraCharacteristics.LENS_FACING_FRONT) {
                    frontId = id;
                    Integer orient = ch.get(CameraCharacteristics.SENSOR_ORIENTATION);
                    if (orient != null) sensorOrientation = orient;
                    StreamConfigurationMap map = ch.get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP);
                    if (map != null) {
                        Size[] sizes = map.getOutputSizes(ImageFormat.JPEG);
                        if (sizes != null && sizes.length > 0) {
                            chosenSize = pickBestSize(sizes);
                        }
                    }
                    break;
                }
            }
            if (frontId == null) return;

            final int finalOrientation = sensorOrientation;
            final HandlerThread thread = new HandlerThread("IntruderSelfieCam");
            thread.start();
            final Handler handler = new Handler(thread.getLooper());
            final ImageReader reader = ImageReader.newInstance(
                    chosenSize.getWidth(), chosenSize.getHeight(), ImageFormat.JPEG, 2);
            final AtomicBoolean finished = new AtomicBoolean(false);
            final CameraDevice[] deviceHolder = new CameraDevice[1];
            final CameraCaptureSession[] sessionHolder = new CameraCaptureSession[1];

            final Runnable cleanup = () -> {
                if (!finished.compareAndSet(false, true)) return;
                try { if (sessionHolder[0] != null) sessionHolder[0].close(); } catch (Exception ignored) {}
                try { if (deviceHolder[0] != null) deviceHolder[0].close(); } catch (Exception ignored) {}
                try { reader.close(); } catch (Exception ignored) {}
                try { thread.quitSafely(); } catch (Exception ignored) {}
            };

            handler.postDelayed(cleanup, 6000L);

            reader.setOnImageAvailableListener(r -> {
                Image img = null;
                try {
                    img = r.acquireLatestImage();
                    if (img != null) {
                        ByteBuffer buf = img.getPlanes()[0].getBuffer();
                        byte[] bytes = new byte[buf.remaining()];
                        buf.get(bytes);
                        saveLocalPhoto(appCtx, bytes, now, reasonHi, reasonEn);
                    }
                } catch (Exception ignored) {
                } finally {
                    if (img != null) try { img.close(); } catch (Exception ignored) {}
                    cleanup.run();
                }
            }, handler);

            manager.openCamera(frontId, new CameraDevice.StateCallback() {
                @Override
                public void onOpened(@NonNull CameraDevice camera) {
                    deviceHolder[0] = camera;
                    try {
                        camera.createCaptureSession(
                                Collections.singletonList(reader.getSurface()),
                                new CameraCaptureSession.StateCallback() {
                                    @Override
                                    public void onConfigured(@NonNull CameraCaptureSession session) {
                                        sessionHolder[0] = session;
                                        try {
                                            CaptureRequest.Builder req = camera.createCaptureRequest(
                                                    CameraDevice.TEMPLATE_STILL_CAPTURE);
                                            req.addTarget(reader.getSurface());
                                            req.set(CaptureRequest.CONTROL_MODE, CaptureRequest.CONTROL_MODE_AUTO);
                                            req.set(CaptureRequest.CONTROL_AE_MODE, CaptureRequest.CONTROL_AE_MODE_ON);
                                            req.set(CaptureRequest.JPEG_ORIENTATION, finalOrientation);
                                            req.set(CaptureRequest.JPEG_QUALITY, (byte) 80);
                                            session.capture(req.build(), null, handler);
                                        } catch (Exception e) {
                                            cleanup.run();
                                        }
                                    }

                                    @Override
                                    public void onConfigureFailed(@NonNull CameraCaptureSession session) {
                                        cleanup.run();
                                    }
                                },
                                handler);
                    } catch (Exception e) {
                        cleanup.run();
                    }
                }

                @Override
                public void onDisconnected(@NonNull CameraDevice camera) { cleanup.run(); }

                @Override
                public void onError(@NonNull CameraDevice camera, int error) { cleanup.run(); }
            }, handler);
        } catch (Exception ignored) {
        }
    }

    private static Size pickBestSize(Size[] sizes) {
        Size best = sizes[0];
        int bestDiff = Integer.MAX_VALUE;
        for (Size s : sizes) {
            if (s.getWidth() >= 320 && s.getWidth() <= 1280) {
                int diff = Math.abs(s.getWidth() - 640);
                if (diff < bestDiff) {
                    bestDiff = diff;
                    best = s;
                }
            }
        }
        return best;
    }

    private static synchronized void saveLocalPhoto(Context ctx, byte[] jpegBytes, long ts,
                                                    String reasonHi, String reasonEn) {
        try {
            File dir = new File(ctx.getFilesDir(), "intruder_logs");
            if (!dir.exists()) dir.mkdirs();
            File outFile = new File(dir, "intruder_" + ts + ".jpg");
            try (FileOutputStream fos = new FileOutputStream(outFile)) {
                fos.write(jpegBytes);
            }

            SharedPreferences sp = ctx.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE);
            JSONArray oldArr = new JSONArray(sp.getString(KEY_ENTRIES, "[]"));
            JSONArray newArr = new JSONArray();

            JSONObject obj = new JSONObject();
            obj.put("ts", ts);
            obj.put("file", outFile.getAbsolutePath());
            obj.put("rHi", reasonHi);
            obj.put("rEn", reasonEn);
            newArr.put(obj);

            for (int i = 0; i < oldArr.length(); i++) {
                JSONObject item = oldArr.optJSONObject(i);
                if (item == null) continue;
                if (newArr.length() < MAX_ENTRIES) {
                    newArr.put(item);
                } else {
                    String oldPath = item.optString("file", "");
                    if (!oldPath.isEmpty()) {
                        try { new File(oldPath).delete(); } catch (Exception ignored) {}
                    }
                }
            }
            sp.edit().putString(KEY_ENTRIES, newArr.toString()).apply();
        } catch (Exception ignored) {
        }
    }

    public static List<Entry> getEntries(Context ctx) {
        List<Entry> list = new ArrayList<>();
        try {
            SharedPreferences sp = ctx.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE);
            JSONArray arr = new JSONArray(sp.getString(KEY_ENTRIES, "[]"));
            for (int i = 0; i < arr.length(); i++) {
                JSONObject o = arr.optJSONObject(i);
                if (o == null) continue;
                String path = o.optString("file", "");
                if (!path.isEmpty() && new File(path).exists()) {
                    list.add(new Entry(
                            o.optLong("ts", 0L),
                            path,
                            o.optString("rHi", "छेड़छाड़ का प्रयास"),
                            o.optString("rEn", "Tamper attempt")
                    ));
                }
            }
        } catch (Exception ignored) {
        }
        return list;
    }

    public static int count(Context ctx) {
        return getEntries(ctx).size();
    }

    public static synchronized void clearAll(Context ctx) {
        try {
            File dir = new File(ctx.getFilesDir(), "intruder_logs");
            if (dir.exists() && dir.isDirectory()) {
                File[] files = dir.listFiles();
                if (files != null) {
                    for (File f : files) {
                        try { f.delete(); } catch (Exception ignored) {}
                    }
                }
            }
            ctx.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE)
                    .edit().remove(KEY_ENTRIES).apply();
        } catch (Exception ignored) {
        }
    }

    public static Bitmap loadScaledBitmap(String path, int maxDim) {
        try {
            BitmapFactory.Options opts = new BitmapFactory.Options();
            opts.inJustDecodeBounds = true;
            BitmapFactory.decodeFile(path, opts);
            int inSample = 1;
            int maxSide = Math.max(opts.outWidth, opts.outHeight);
            while (maxSide / inSample > maxDim * 2) {
                inSample *= 2;
            }
            opts.inJustDecodeBounds = false;
            opts.inSampleSize = inSample;
            return BitmapFactory.decodeFile(path, opts);
        } catch (Exception e) {
            return null;
        }
    }
}
EOF_INTRUDER

# 3. Patch existing v7.0 files cleanly
python3 - << 'EOF_PATCH'
import pathlib, re

def patch_file(path_str, replacements):
    p = pathlib.Path(path_str)
    txt = p.read_text(encoding="utf-8")
    for idx, (old, new) in enumerate(replacements):
        if old not in txt:
            raise RuntimeError(f"Patch failed on {path_str} step {idx}: anchor not found:\n{old}")
        txt = txt.replace(old, new, 1)
    p.write_text(txt, encoding="utf-8")

# AndroidManifest.xml
patch_file("app/src/main/AndroidManifest.xml", [
    (
        '<uses-permission android:name="android.permission.KILL_BACKGROUND_PROCESSES" />',
        '<uses-permission android:name="android.permission.KILL_BACKGROUND_PROCESSES" />\n'
        '    <uses-permission android:name="android.permission.CAMERA" />\n'
        '    <uses-feature android:name="android.hardware.camera.front" android:required="false" />'
    )
])

# Prefs.java
patch_file("app/src/main/java/com/chargealarm/app/Prefs.java", [
    (
        'public static final String ANTITHEFT_PIN = "antitheft_pin";',
        'public static final String ANTITHEFT_PIN = "antitheft_pin";\n'
        '    public static final String INTRUDER_SELFIE_ENABLED = "intruder_selfie_enabled";\n'
        '    public static final String LAST_UNPLUG_PCT = "last_unplug_pct";\n'
        '    public static final String LAST_UNPLUG_TIME = "last_unplug_time";'
    ),
    (
        'if (!p.contains(ANTITHEFT_PIN)) e.putString(ANTITHEFT_PIN, "1234");',
        'if (!p.contains(ANTITHEFT_PIN)) e.putString(ANTITHEFT_PIN, "1234");\n'
        '        if (!p.contains(INTRUDER_SELFIE_ENABLED)) e.putBoolean(INTRUDER_SELFIE_ENABLED, false);'
    )
])

# PowerReceiver.java
patch_file("app/src/main/java/com/chargealarm/app/PowerReceiver.java", [
    (
        'if (Intent.ACTION_POWER_CONNECTED.equals(action)) {',
        'if (Intent.ACTION_POWER_CONNECTED.equals(action)) {\n'
        '            long lastUnplugMs = Prefs.get(context).getLong(Prefs.LAST_UNPLUG_TIME, 0L);\n'
        '            int lastUnplugPct = Prefs.get(context).getInt(Prefs.LAST_UNPLUG_PCT, -1);\n'
        '            if (lastUnplugMs > 0L && lastUnplugPct >= 0) {\n'
        '                long nowMs = System.currentTimeMillis();\n'
        '                long durMs = nowMs - lastUnplugMs;\n'
        '                BatteryInfo nowBatt = BatteryInfo.read(context);\n'
        '                if (durMs >= 5L * 60_000L && durMs <= 14L * 86_400_000L && lastUnplugPct >= nowBatt.percent) {\n'
        '                    int drop = lastUnplugPct - nowBatt.percent;\n'
        '                    double hrs = durMs / 3_600_000.0;\n'
        '                    double rate = hrs > 0.0 ? (drop / hrs) : 0.0;\n'
        '                    new ChargeHistoryStore(context).addIdleDischarge(lastUnplugMs, nowMs, lastUnplugPct, nowBatt.percent, rate);\n'
        '                }\n'
        '                Prefs.get(context).edit().putLong(Prefs.LAST_UNPLUG_TIME, 0L).putInt(Prefs.LAST_UNPLUG_PCT, -1).apply();\n'
        '            }'
    ),
    (
        'else if (Intent.ACTION_POWER_DISCONNECTED.equals(action)) {',
        'else if (Intent.ACTION_POWER_DISCONNECTED.equals(action)) {\n'
        '            BatteryInfo unplugBatt = BatteryInfo.read(context);\n'
        '            Prefs.get(context).edit().putInt(Prefs.LAST_UNPLUG_PCT, unplugBatt.percent).putLong(Prefs.LAST_UNPLUG_TIME, System.currentTimeMillis()).apply();'
    )
])

# BatteryMonitorService.java
patch_file("app/src/main/java/com/chargealarm/app/BatteryMonitorService.java", [
    (
        'fireAlarm(b.percent, "theft");',
        'IntruderSelfieManager.captureSilently(this, "चार्जर हटाया गया (एंटी-थेफ्ट)", "Charger unplugged (Anti-Theft)");\n'
        '            fireAlarm(b.percent, "theft");'
    ),
    (
        'fireAlarm(BatteryInfo.read(this).percent, "motion");',
        'IntruderSelfieManager.captureSilently(this, "मोशन सेंसर ट्रिगर (फोन हिलाया गया)", "Motion sensor triggered");\n'
        '            fireAlarm(BatteryInfo.read(this).percent, "motion");'
    )
])

# AlarmActivity.java (wrong PIN intruder selfie)
alarm_p = pathlib.Path("app/src/main/java/com/chargealarm/app/AlarmActivity.java")
alarm_txt = alarm_p.read_text(encoding="utf-8")
pos = alarm_txt.find('if (expected.equals(pinInput.getText().toString().trim())) {')
assert pos != -1
else_pos = alarm_txt.find("} else {", pos)
assert else_pos != -1
ins = else_pos + len("} else {")
alarm_txt = alarm_txt[:ins] + '\n                IntruderSelfieManager.captureSilently(this, "गलत PIN प्रयास", "Wrong PIN attempt");' + alarm_txt[ins:]
alarm_p.write_text(alarm_txt, encoding="utf-8")

# ChargeHistoryStore.java
ch_p = pathlib.Path("app/src/main/java/com/chargealarm/app/ChargeHistoryStore.java")
ch_txt = ch_p.read_text(encoding="utf-8")
m_sp = re.search(r'SharedPreferences\s+(\w+)\s*;', ch_txt)
sp_field = m_sp.group(1) if m_sp else "prefs"
last_brace = ch_txt.rfind("}")
assert last_brace != -1

idle_code = """
    private static final String KEY_IDLE = "idle_records";

    public static final class MonthlySummary {
        public int sessionCount, avgStartPct, avgEndPct, avgGainPct, avgDurationMin, avgPeakTempC, overheatCount, acFastCount, usbCount, idleCount;
        public double latestIdleRate = -1.0, avgIdleRate = -1.0, bestIdleRate = -1.0, worstIdleRate = -1.0;
    }

    public void addIdleDischarge(long startMs, long endMs, int startPct, int endPct, double ratePerHour) {
        try {
            JSONArray oldArr = new JSONArray(SP_VAR.getString(KEY_IDLE, "[]"));
            JSONArray newArr = new JSONArray();
            JSONObject obj = new JSONObject();
            obj.put("start", startMs);
            obj.put("end", endMs);
            obj.put("sp", startPct);
            obj.put("ep", endPct);
            obj.put("drop", Math.max(0, startPct - endPct));
            obj.put("rate", Math.round(ratePerHour * 100.0) / 100.0);
            newArr.put(obj);
            for (int i = 0; i < oldArr.length() && newArr.length() < 60; i++) newArr.put(oldArr.getJSONObject(i));
            SP_VAR.edit().putString(KEY_IDLE, newArr.toString()).apply();
        } catch (Exception ignored) {}
    }

    public MonthlySummary getMonthlySummary() {
        MonthlySummary ms = new MonthlySummary();
        long cutoff = System.currentTimeMillis() - 30L * 86_400_000L;
        try {
            JSONArray arr = new JSONArray(SP_VAR.getString("sessions", "[]"));
            long sumStart = 0, sumEnd = 0, sumGain = 0, sumMin = 0, sumTemp = 0;
            for (int i = 0; i < arr.length(); i++) {
                JSONObject o = arr.optJSONObject(i);
                if (o == null) continue;
                long end = o.optLong("end", 0L);
                if (end < cutoff) continue;
                ms.sessionCount++;
                int sp = o.optInt("sp", 0), ep = o.optInt("ep", 0), pt = o.optInt("pt", 0);
                long durMin = Math.max(1L, (end - o.optLong("start", end)) / 60000L);
                sumStart += sp; sumEnd += ep; sumGain += Math.max(0, ep - sp); sumMin += durMin; sumTemp += pt;
                if (pt >= 43) ms.overheatCount++;
                if ("USB".equalsIgnoreCase(o.optString("pl", "AC"))) ms.usbCount++; else ms.acFastCount++;
            }
            if (ms.sessionCount > 0) {
                ms.avgStartPct = (int) (sumStart / ms.sessionCount);
                ms.avgEndPct = (int) (sumEnd / ms.sessionCount);
                ms.avgGainPct = (int) (sumGain / ms.sessionCount);
                ms.avgDurationMin = (int) (sumMin / ms.sessionCount);
                ms.avgPeakTempC = (int) (sumTemp / ms.sessionCount);
            }
        } catch (Exception ignored) {}
        try {
            JSONArray iArr = new JSONArray(SP_VAR.getString(KEY_IDLE, "[]"));
            double sumRate = 0.0, best = Double.MAX_VALUE, worst = -1.0;
            for (int i = 0; i < iArr.length(); i++) {
                JSONObject o = iArr.optJSONObject(i);
                if (o == null) continue;
                long end = o.optLong("end", 0L);
                if (end < cutoff) continue;
                double r = o.optDouble("rate", 0.0);
                if (ms.idleCount == 0) ms.latestIdleRate = r;
                ms.idleCount++; sumRate += r;
                if (r < best) best = r;
                if (r > worst) worst = r;
            }
            if (ms.idleCount > 0) {
                ms.avgIdleRate = sumRate / ms.idleCount;
                ms.bestIdleRate = best;
                ms.worstIdleRate = worst;
            }
        } catch (Exception ignored) {}
        return ms;
    }

    public List<String> formattedIdleRecords(Context c) {
        List<String> out = new ArrayList<>();
        boolean hi = Prefs.isHindi(c);
        SimpleDateFormat fmt = new SimpleDateFormat("dd MMM, hh:mm a", Locale.getDefault());
        try {
            JSONArray arr = new JSONArray(SP_VAR.getString(KEY_IDLE, "[]"));
            for (int i = 0; i < Math.min(arr.length(), 8); i++) {
                JSONObject o = arr.optJSONObject(i);
                if (o == null) continue;
                long st = o.optLong("start", 0L), en = o.optLong("end", 0L);
                int sp = o.optInt("sp", 0), ep = o.optInt("ep", 0), drop = o.optInt("drop", Math.max(0, sp - ep));
                double rate = o.optDouble("rate", 0.0);
                long mins = Math.max(1L, (en - st) / 60000L);
                String dur = mins >= 60 ? String.format(Locale.US, "%dh %dm", mins / 60, mins % 60) : (mins + "m");
                out.add(fmt.format(new Date(en)) + "\\n" + sp + "% → " + ep + "% (-" + drop + "% • " + dur
                        + (hi ? " अनप्लग • " + String.format(Locale.US, "%.2f%%/घंटा", rate)
                              : " unplugged • " + String.format(Locale.US, "%.2f%%/hr", rate)) + ")");
            }
        } catch (Exception ignored) {}
        return out;
    }
""".replace("SP_VAR", sp_field)
ch_p.write_text(ch_txt[:last_brace] + idle_code + "\n}\n", encoding="utf-8")

# MainActivity.java
ma_p = pathlib.Path("app/src/main/java/com/chargealarm/app/MainActivity.java")
ma_txt = ma_p.read_text(encoding="utf-8")
if "import android.widget.ImageView;" not in ma_txt:
    ma_txt = ma_txt.replace("import android.widget.LinearLayout;", "import android.widget.ImageView;\nimport android.widget.LinearLayout;", 1)
if "import android.graphics.Bitmap;" not in ma_txt:
    ma_txt = ma_txt.replace("import android.graphics.Typeface;", "import android.graphics.Bitmap;\nimport android.graphics.Typeface;", 1)
if "import java.util.Locale;" not in ma_txt:
    ma_txt = ma_txt.replace("import java.util.List;", "import java.util.List;\nimport java.util.Locale;", 1)

patch_file("app/src/main/java/com/chargealarm/app/MainActivity.java", [
    (
        "private LinearLayout historyContainer;",
        "private LinearLayout historyContainer, intruderLogContainer, idleLogContainer;\n"
        "    private TextView intruderCountPill, idleLatestVal, idleAvgVal, idleVerdictPill, idleLiveText;\n"
        "    private TextView monthlySessionsVal, monthlyRangeVal, monthlyTempVal, monthlyPlugVal, monthlyInsightText;"
    )
])

ma_txt = ma_p.read_text(encoding="utf-8")
if "import android.widget.ImageView;" not in ma_txt:
    ma_txt = ma_txt.replace("import android.widget.LinearLayout;", "import android.widget.ImageView;\nimport android.widget.LinearLayout;", 1)
if "import android.graphics.Bitmap;" not in ma_txt:
    ma_txt = ma_txt.replace("import android.graphics.Typeface;", "import android.graphics.Bitmap;\nimport android.graphics.Typeface;", 1)
if "import java.util.Locale;" not in ma_txt:
    ma_txt = ma_txt.replace("import java.util.List;", "import java.util.List;\nimport java.util.Locale;", 1)

cap_anchor = "        LinearLayout capCard = addCard(col, dp(18), dp(16), dp(12));"
assert cap_anchor in ma_txt
intruder_ui = """        LinearLayout intruderCard = addCard(col, dp(18), dp(16), dp(14));
        addCardHeader(intruderCard,
                tr("📸 इंट्रूडर सेल्फी (छेड़छाड़ पर फोटो)", "📸 Intruder Selfie (Tamper Photo)"),
                tr("गलत PIN, मोशन या एंटी-थेफ्ट ट्रिगर पर फ्रंट कैमरे से चुपचाप फोटो",
                   "Silently captures front-camera photo on wrong PIN, motion, or anti-theft trigger"));
        addSwitchRow(intruderCard,
                tr("इंट्रूडर सेल्फी चालू करें", "Enable Intruder Selfie"),
                tr("चार्जर गार्ड या मोशन अलार्म के दौरान छेड़छाड़ पर फोटो खींचें",
                   "Take silent selfie on tamper or wrong PIN attempt"),
                Prefs.INTRUDER_SELFIE_ENABLED, () -> {
                    if (prefs.getBoolean(Prefs.INTRUDER_SELFIE_ENABLED, false)
                            && !IntruderSelfieManager.hasCameraPermission(this)) {
                        ActivityCompat.requestPermissions(this, new String[]{Manifest.permission.CAMERA}, 102);
                    }
                    renderIntruderLogs();
                });
        intruderCountPill = new TextView(this);
        intruderCountPill.setTextSize(12f);
        intruderCountPill.setPadding(dp(12), dp(8), dp(12), dp(8));
        GradientDrawable ipBg = new GradientDrawable();
        ipBg.setColor(0x1A6366F1);
        ipBg.setCornerRadius(dp(14));
        intruderCountPill.setBackground(ipBg);
        LinearLayout.LayoutParams ipLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        ipLp.topMargin = dp(4); ipLp.bottomMargin = dp(8);
        intruderCard.addView(intruderCountPill, ipLp);
        intruderLogContainer = new LinearLayout(this);
        intruderLogContainer.setOrientation(LinearLayout.VERTICAL);
        intruderCard.addView(intruderLogContainer);
        LinearLayout intBtnRow = new LinearLayout(this);
        intBtnRow.setOrientation(LinearLayout.HORIZONTAL);
        MaterialButton refIntBtn = makePillOutlinedButton(tr("रीफ्रेश लॉग", "Refresh Log"));
        refIntBtn.setOnClickListener(v -> renderIntruderLogs());
        LinearLayout.LayoutParams b1Lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        b1Lp.rightMargin = dp(6);
        intBtnRow.addView(refIntBtn, b1Lp);
        MaterialButton clrIntBtn = makePillOutlinedButton(tr("सभी फोटो मिटाएं", "Clear Photos"));
        clrIntBtn.setTextColor(ACCENT_RED);
        clrIntBtn.setOnClickListener(v -> {
            IntruderSelfieManager.clearAll(this);
            renderIntruderLogs();
            Toast.makeText(this, tr("सभी इंट्रूडर फोटो मिटा दी गईं", "All intruder photos cleared"), Toast.LENGTH_SHORT).show();
        });
        LinearLayout.LayoutParams b2Lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        b2Lp.leftMargin = dp(6);
        intBtnRow.addView(clrIntBtn, b2Lp);
        intruderCard.addView(intBtnRow);
        renderIntruderLogs();

"""
ma_txt = ma_txt.replace(cap_anchor, intruder_ui + cap_anchor, 1)

advice_anchor = "        LinearLayout adviceCard = addCard(col, dp(18), dp(16), dp(14));"
assert advice_anchor in ma_txt
idle_ui = """        LinearLayout idleCard = addCard(col, dp(18), dp(16), dp(14));
        addCardHeader(idleCard,
                tr("🔋 आइडल डिस्चार्ज रेट (ज़ीरो-रैम)", "🔋 Idle Discharge Rate (Zero-RAM)"),
                tr("बिना बैकग्राउंड सर्विस के अनप्लग → प्लग-इन अंतर से बैटरी खपत की सटीक गणना",
                   "Calculated strictly from unplug → plug-in timestamps with 0 background RAM"));
        LinearLayout idleKpiRow = new LinearLayout(this);
        idleKpiRow.setOrientation(LinearLayout.HORIZONTAL);
        idleLatestVal = new TextView(this);
        idleAvgVal = new TextView(this);
        idleKpiRow.addView(makeKpi(tr("ताज़ा रेट", "LATEST RATE"), idleLatestVal, dp(4), 0));
        idleKpiRow.addView(makeKpi(tr("30-दिन औसत", "30D AVG RATE"), idleAvgVal, 0, dp(4)));
        idleCard.addView(idleKpiRow);
        idleVerdictPill = new TextView(this);
        idleVerdictPill.setTextSize(12.5f);
        idleVerdictPill.setTypeface(Typeface.DEFAULT_BOLD);
        idleVerdictPill.setPadding(dp(12), dp(8), dp(12), dp(8));
        GradientDrawable ivBg = new GradientDrawable();
        ivBg.setColor(0x1A10B981);
        ivBg.setCornerRadius(dp(14));
        idleVerdictPill.setBackground(ivBg);
        LinearLayout.LayoutParams ivLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        ivLp.topMargin = dp(8); ivLp.bottomMargin = dp(6);
        idleCard.addView(idleVerdictPill, ivLp);
        idleLiveText = new TextView(this);
        idleLiveText.setTextSize(12f);
        idleLiveText.setTextColor(textSub);
        idleLiveText.setPadding(dp(2), dp(2), dp(2), dp(6));
        idleCard.addView(idleLiveText);
        idleLogContainer = new LinearLayout(this);
        idleLogContainer.setOrientation(LinearLayout.VERTICAL);
        idleCard.addView(idleLogContainer);

        LinearLayout monthlyCard = addCard(col, dp(18), dp(16), dp(14));
        addCardHeader(monthlyCard,
                tr("📊 मासिक चार्जिंग विश्लेषण (पिछले 30 दिन)", "📊 Monthly Charging Analysis (Last 30 Days)"),
                tr("आपकी मासिक चार्जिंग आदतों, तापमान और चार्जर टाइप का सारांश",
                   "Summary of your 30-day charging habits, thermal trend & charger mix"));
        LinearLayout mRow1 = new LinearLayout(this);
        mRow1.setOrientation(LinearLayout.HORIZONTAL);
        monthlySessionsVal = new TextView(this);
        monthlyRangeVal = new TextView(this);
        mRow1.addView(makeKpi(tr("मासिक सेशन", "30D SESSIONS"), monthlySessionsVal, dp(4), 0));
        mRow1.addView(makeKpi(tr("औसत रेंज", "AVG RANGE"), monthlyRangeVal, 0, dp(4)));
        LinearLayout.LayoutParams mr1Lp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        mr1Lp.bottomMargin = dp(8);
        monthlyCard.addView(mRow1, mr1Lp);
        LinearLayout mRow2 = new LinearLayout(this);
        mRow2.setOrientation(LinearLayout.HORIZONTAL);
        monthlyTempVal = new TextView(this);
        monthlyPlugVal = new TextView(this);
        mRow2.addView(makeKpi(tr("औसत पीक ताप", "AVG PEAK TEMP"), monthlyTempVal, dp(4), 0));
        mRow2.addView(makeKpi(tr("AC / USB अनुपात", "AC / USB MIX"), monthlyPlugVal, 0, dp(4)));
        monthlyCard.addView(mRow2);
        monthlyInsightText = new TextView(this);
        monthlyInsightText.setTextSize(12.5f);
        monthlyInsightText.setTextColor(textPrimary);
        monthlyInsightText.setLineSpacing(dp(3), 1f);
        monthlyInsightText.setPadding(dp(2), dp(10), dp(2), dp(2));
        monthlyCard.addView(monthlyInsightText);

"""
ma_txt = ma_txt.replace(advice_anchor, idle_ui + advice_anchor, 1)

render_anchor = "        if (adviceText != null) {\n            adviceText.setText(store.generateSmartAdvice(this));\n        }"
assert render_anchor in ma_txt
ma_txt = ma_txt.replace(render_anchor, render_anchor + "\n        renderIdleAndMonthlyAnalytics(store);", 1)

resume_anchor = "    @Override\n    protected void onResume() {"
assert resume_anchor in ma_txt
helpers = """    private void renderIntruderLogs() {
        if (intruderLogContainer == null || intruderCountPill == null) return;
        boolean enabled = prefs.getBoolean(Prefs.INTRUDER_SELFIE_ENABLED, false);
        boolean hasPerm = IntruderSelfieManager.hasCameraPermission(this);
        List<IntruderSelfieManager.Entry> entries = IntruderSelfieManager.getEntries(this);
        String permNote = !enabled
                ? tr("स्थिति: बंद • चालू करने पर छेड़छाड़ की फोटो लोकल सेव होंगी", "Status: OFF • Enable to capture local tamper photos")
                : (hasPerm
                    ? tr("🔒 100% लोकल व सुरक्षित (ऑनलाइन अपलोड नहीं) • कुल फोटो: " + entries.size(),
                         "🔒 100% Local & Private (never uploaded) • Saved: " + entries.size())
                    : tr("⚠️ कैमरा अनुमति आवश्यक है — टॉगल दोबारा ऑन करें", "⚠️ Camera permission required — re-enable toggle"));
        intruderCountPill.setText(permNote);
        intruderCountPill.setTextColor(enabled && !hasPerm ? ACCENT_AMBER : textPrimary);
        intruderLogContainer.removeAllViews();
        if (entries.isEmpty()) {
            TextView empty = new TextView(this);
            empty.setText(tr("अभी तक कोई छेड़छाड़ फोटो दर्ज नहीं हुई है।", "No intruder photos logged yet."));
            empty.setTextSize(12.5f); empty.setTextColor(textSub);
            empty.setPadding(dp(2), dp(4), dp(2), dp(10));
            intruderLogContainer.addView(empty);
            return;
        }
        for (int i = 0; i < Math.min(entries.size(), 10); i++) {
            final IntruderSelfieManager.Entry e = entries.get(i);
            LinearLayout row = new LinearLayout(this);
            row.setOrientation(LinearLayout.HORIZONTAL);
            row.setGravity(Gravity.CENTER_VERTICAL);
            row.setPadding(dp(10), dp(8), dp(12), dp(8));
            GradientDrawable rBg = new GradientDrawable();
            rBg.setColor(bgTile); rBg.setCornerRadius(dp(16));
            row.setBackground(rBg);
            ImageView thumb = new ImageView(this);
            thumb.setScaleType(ImageView.ScaleType.CENTER_CROP);
            Bitmap bm = IntruderSelfieManager.loadScaledBitmap(e.filePath, 140);
            if (bm != null) thumb.setImageBitmap(bm);
            LinearLayout.LayoutParams tLp = new LinearLayout.LayoutParams(dp(48), dp(48));
            tLp.rightMargin = dp(12);
            row.addView(thumb, tLp);
            LinearLayout info = new LinearLayout(this);
            info.setOrientation(LinearLayout.VERTICAL);
            TextView rTv = new TextView(this);
            rTv.setText(isHi ? e.reasonHi : e.reasonEn);
            rTv.setTextSize(13f); rTv.setTypeface(Typeface.DEFAULT_BOLD); rTv.setTextColor(textPrimary);
            info.addView(rTv);
            TextView tTv = new TextView(this);
            tTv.setText(e.formattedTime());
            tTv.setTextSize(11.5f); tTv.setTextColor(textSub);
            info.addView(tTv);
            row.addView(info, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
            row.setOnClickListener(v -> showIntruderPhotoDialog(e));
            LinearLayout.LayoutParams rowLp = new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
            rowLp.bottomMargin = dp(8);
            intruderLogContainer.addView(row, rowLp);
        }
    }

    private void showIntruderPhotoDialog(IntruderSelfieManager.Entry e) {
        LinearLayout box = new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setPadding(dp(16), dp(12), dp(16), dp(8));
        ImageView full = new ImageView(this);
        full.setAdjustViewBounds(true);
        full.setScaleType(ImageView.ScaleType.FIT_CENTER);
        Bitmap bm = IntruderSelfieManager.loadScaledBitmap(e.filePath, 900);
        if (bm != null) full.setImageBitmap(bm);
        box.addView(full, new LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, dp(320)));
        TextView meta = new TextView(this);
        meta.setText((isHi ? e.reasonHi : e.reasonEn) + "\\n" + e.formattedTime()
                + "\\n" + tr("केवल इस फोन पर लोकल सेव्ड", "Stored strictly locally on this device"));
        meta.setTextSize(12.5f); meta.setPadding(0, dp(10), 0, 0);
        box.addView(meta);
        new AlertDialog.Builder(this)
                .setTitle(tr("इंट्रूडर फोटो लॉग", "Intruder Photo Log"))
                .setView(box)
                .setPositiveButton(tr("बंद करें", "Close"), null)
                .show();
    }

    private void renderIdleAndMonthlyAnalytics(ChargeHistoryStore store) {
        ChargeHistoryStore.MonthlySummary ms = store.getMonthlySummary();
        if (idleLatestVal != null) {
            idleLatestVal.setText(ms.latestIdleRate >= 0 ? String.format(Locale.US, "%.2f%%/h", ms.latestIdleRate) : "--");
            idleAvgVal.setText(ms.avgIdleRate >= 0 ? String.format(Locale.US, "%.2f%%/h", ms.avgIdleRate) : "--");
            if (ms.avgIdleRate < 0) {
                idleVerdictPill.setText(tr("स्थिति: पहला अनप्लग → प्लग-इन चक्र पूरा होते ही आइडल रेट दिखेगा",
                        "Status: Waiting for next unplug → plug-in cycle"));
                idleVerdictPill.setTextColor(textSub);
            } else if (ms.avgIdleRate <= 1.5) {
                idleVerdictPill.setText(tr("उत्कृष्ट स्टैंडबाय स्वास्थ्य (न्यूनतम: " + String.format(Locale.US, "%.2f", ms.bestIdleRate) + "%/घंटा)",
                        "Excellent Standby Health (Best: " + String.format(Locale.US, "%.2f", ms.bestIdleRate) + "%/hr)"));
                idleVerdictPill.setTextColor(ACCENT_GREEN);
            } else if (ms.avgIdleRate <= 3.5) {
                idleVerdictPill.setText(tr("सामान्य आइडल खपत (रेंज: " + String.format(Locale.US, "%.1f–%.1f", ms.bestIdleRate, ms.worstIdleRate) + "%/घंटा)",
                        "Normal Idle Drain (Range: " + String.format(Locale.US, "%.1f–%.1f", ms.bestIdleRate, ms.worstIdleRate) + "%/hr)"));
                idleVerdictPill.setTextColor(ACCENT_AMBER);
            } else {
                idleVerdictPill.setText(tr("अधिक आइडल डिस्चार्ज — बैकग्राउंड ऐप्स व नेटवर्क जांचें",
                        "High Idle Drain — Check background apps & signal"));
                idleVerdictPill.setTextColor(ACCENT_RED);
            }
            BatteryInfo cur = BatteryInfo.read(this);
            long lastUnplugMs = prefs.getLong(Prefs.LAST_UNPLUG_TIME, 0L);
            int lastUnplugPct = prefs.getInt(Prefs.LAST_UNPLUG_PCT, -1);
            if (!cur.charging && lastUnplugMs > 0L && lastUnplugPct >= 0) {
                long durMin = Math.max(1L, (System.currentTimeMillis() - lastUnplugMs) / 60000L);
                int drop = Math.max(0, lastUnplugPct - cur.percent);
                double rate = durMin >= 5 ? (drop / (durMin / 60.0)) : 0.0;
                idleLiveText.setText(tr(
                        "वर्तमान अनप्लग सेशन (" + durMin + " मिनट): " + lastUnplugPct + "% → " + cur.percent + "% (-" + drop + "% • " + String.format(Locale.US, "%.2f%%/घंटा", rate) + ")",
                        "Current unplugged session (" + durMin + "m): " + lastUnplugPct + "% → " + cur.percent + "% (-" + drop + "% • " + String.format(Locale.US, "%.2f%%/hr", rate) + ")"));
                idleLiveText.setVisibility(View.VISIBLE);
            } else {
                idleLiveText.setVisibility(View.GONE);
            }
            idleLogContainer.removeAllViews();
            List<String> idleItems = store.formattedIdleRecords(this);
            if (idleItems.isEmpty()) {
                TextView empty = new TextView(this);
                empty.setText(tr("कोई आइडल डिस्चार्ज रिकॉर्ड अभी नहीं है। चार्जर हटाने और अगली बार लगाने पर अपने आप दर्ज होगा।",
                        "No idle discharge logs yet. Recorded automatically on next unplug → plug-in."));
                empty.setTextSize(12f); empty.setTextColor(textSub);
                idleLogContainer.addView(empty);
            } else {
                for (String it : idleItems) {
                    TextView row = new TextView(this);
                    row.setText(it); row.setTextSize(12f); row.setTextColor(textPrimary);
                    row.setPadding(dp(12), dp(9), dp(12), dp(9));
                    GradientDrawable bg = new GradientDrawable();
                    bg.setColor(bgTile); bg.setCornerRadius(dp(14));
                    row.setBackground(bg);
                    LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                            LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
                    lp.bottomMargin = dp(6);
                    idleLogContainer.addView(row, lp);
                }
            }
        }
        if (monthlySessionsVal != null) {
            monthlySessionsVal.setText(ms.sessionCount + " (" + ms.avgDurationMin + "m)");
            monthlyRangeVal.setText(ms.sessionCount > 0 ? (ms.avgStartPct + "%→" + ms.avgEndPct + "%") : "--");
            monthlyTempVal.setText(ms.sessionCount > 0 ? (ms.avgPeakTempC + "°C") : "--");
            monthlyPlugVal.setText(ms.acFastCount + " / " + ms.usbCount);
            if (ms.sessionCount == 0) {
                monthlyInsightText.setText(tr(
                        "पिछले 30 दिनों का मासिक विश्लेषण तैयार होने के लिए कम से कम एक चार्जिंग सेशन पूरा करें।",
                        "Complete at least one charging session to unlock 30-day monthly habit insights."));
            } else {
                String heatNote = ms.overheatCount > 0
                        ? tr(" • ⚠️ " + ms.overheatCount + " बार ओवरहीट", " • ⚠️ " + ms.overheatCount + " overheat events")
                        : tr(" • तापमान सुरक्षित रहा", " • Thermal health stayed safe");
                monthlyInsightText.setText(tr(
                        "मासिक औसत गेन +" + ms.avgGainPct + "% प्रति सेशन रहा (" + ms.sessionCount + " सेशन, " + ms.idleCount + " आइडल चक्र)" + heatNote + "।",
                        "Monthly average gain was +" + ms.avgGainPct + "% per session (" + ms.sessionCount + " sessions, " + ms.idleCount + " idle cycles)" + heatNote + "."));
            }
        }
    }

    @Override
    public void onRequestPermissionsResult(int requestCode, String[] permissions, int[] grantResults) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults);
        if (requestCode == 102) {
            boolean granted = grantResults != null && grantResults.length > 0 && grantResults[0] == PackageManager.PERMISSION_GRANTED;
            if (!granted) {
                prefs.edit().putBoolean(Prefs.INTRUDER_SELFIE_ENABLED, false).apply();
                Toast.makeText(this, tr("इंट्रूडर सेल्फी के लिए कैमरा अनुमति आवश्यक है", "Camera permission is required for Intruder Selfie"), Toast.LENGTH_SHORT).show();
            } else {
                Toast.makeText(this, tr("इंट्रूडर सेल्फी सक्रिय हो गई है", "Intruder Selfie activated"), Toast.LENGTH_SHORT).show();
            }
            renderIntruderLogs();
        }
    }

"""
ma_txt = ma_txt.replace(resume_anchor, helpers + resume_anchor, 1)
ma_txt = ma_txt.replace("        updateScheduleSummary();", "        updateScheduleSummary();\n        renderIntruderLogs();\n        renderHistory();", 1)
ma_p.write_text(ma_txt, encoding="utf-8")
print("All v8.0 patches applied cleanly!")
EOF_PATCH
