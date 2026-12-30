package com.chargealarm.app;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.app.Service;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.graphics.Bitmap;
import android.speech.tts.TextToSpeech;
import android.os.Vibrator;
import android.os.VibrationEffect;
import android.os.Bundle;
import android.net.Uri;
import android.media.RingtoneManager;
import android.media.MediaPlayer;
import android.media.AudioManager;
import android.media.AudioFocusRequest;
import android.media.AudioAttributes;
import android.os.Looper;
import android.os.Handler;
import android.content.Intent;
import android.content.IntentFilter;
import android.content.SharedPreferences;
import android.hardware.Sensor;
import android.hardware.SensorEvent;
import android.hardware.SensorEventListener;
import android.hardware.SensorManager;
import android.os.Build;
import android.os.IBinder;
import android.os.PowerManager;

import androidx.core.app.NotificationCompat;

import java.util.HashSet;
import java.util.Locale;
import java.util.Set;

public class BatteryMonitorService extends Service implements SensorEventListener {

    public static final String ACTION_START = "ACTION_START";
    public static final String ACTION_STOP = "ACTION_STOP";
    public static final String ACTION_THEFT = "ACTION_THEFT";
    public static final String ACTION_STOP_ALARM = "com.chargealarm.app.STOP_ALARM";
    public static final String ACTION_TOGGLE_MUTE_SESSION = "com.chargealarm.app.TOGGLE_MUTE_SESSION";

    private static final String CH_MONITOR = "charging_monitor";
    private static final String CH_ALARM = "charging_alarm";
    private static final String CH_CALL_SILENT = "charging_alarm_call_silent";
    private static final int N_MONITOR = 2001;
    private static final int N_ALARM = 2002;
    private static final int N_SLOW = 2003;
    private static final int N_COOLDOWN = 2004;

    private boolean registered = false;
    private boolean monitoringActive = false;
    private boolean theftFired = false;
    private boolean securityDisarmedForSession = false;
    private PowerManager.WakeLock motionWakeLock;
    private PowerManager.WakeLock graceWakeLock;
    private final Handler graceHandler = new Handler(Looper.getMainLooper());
    private boolean graceActive = false;
    private int graceRemaining = 0;
    private int motionHitCount = 0;
    private MediaPlayer svcPlayer;
    private Vibrator svcVibrator;
    private TextToSpeech svcTts;
    private PowerManager.WakeLock svcAlarmWakeLock;
    private AudioManager svcAudioManager;
    private AudioFocusRequest svcFocusRequest;
    private final Handler svcAlarmHandler = new Handler(Looper.getMainLooper());
    private volatile long svcAlarmSessionId = 0L;
    private long motionWindowStart = 0L;
    private long lastMotionSampleMs = 0L;
    private boolean sensorRegistered = false;
    private boolean targetFired, fullFired, overFired, tempFired, slowFired, motionFired, nightFired;
    private boolean sessionSaved = false;
    private long sessionStart;
    private long lastRepeatTime = 0;
    private int repeatCountFired = 0;
    private int sessionStartPct;
    private int peakTempC;
    private String sessionPlug = "AC";
    private final Set<Integer> firedMilestones = new HashSet<>();

    private SharedPreferences prefs;
    private ChargeHistoryStore history;
    private SensorManager sensorManager;

    private static volatile java.lang.ref.WeakReference<BatteryMonitorService> activeInstance;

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
    };

    @Override
    public void onCreate() {
        super.onCreate();
        activeInstance = new java.lang.ref.WeakReference<>(this);
        Prefs.ensureDefaults(this);
        prefs = Prefs.get(this);
        history = new ChargeHistoryStore(this);
        sensorManager = (SensorManager) getSystemService(Context.SENSOR_SERVICE);
        createChannels();
    }

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        String action = intent != null ? intent.getAction() : ACTION_START;
        if (ACTION_TOGGLE_MUTE_SESSION.equals(action)) {
            boolean nextMuted = !prefs.getBoolean(Prefs.SESSION_MUTED, false);
            prefs.edit().putBoolean(Prefs.SESSION_MUTED, nextMuted).apply();
            if (nextMuted) {
                stopServiceAlarmPlayback();
                VoiceAnnouncer.stopSpeaking();
            }
            BatteryInfo cur = BatteryInfo.read(this);
            if (cur.charging) safeStartForeground(N_MONITOR, monitorNotification(cur));
            return START_NOT_STICKY;
        }
        if (ACTION_STOP_ALARM.equals(action)) {
            stopServiceAlarmPlayback();
            if (!BatteryInfo.read(this).charging) {
                stopMonitoring();
            }
            return START_NOT_STICKY;
        }
        if (ACTION_STOP.equals(action)) {
            stopMonitoring();
            return START_NOT_STICKY;
        }
        if (ACTION_THEFT.equals(action)) {
            BatteryInfo b = BatteryInfo.read(this);
            startTheftGraceOrFire(b);
            return START_NOT_STICKY;
        }
        BatteryInfo b = BatteryInfo.read(this);
        if (!b.charging) {
            stopMonitoring();
            return START_NOT_STICKY;
        }
        startMonitoring(b);
        return START_NOT_STICKY;
    }

    private void startMonitoring(BatteryInfo b) {
        boolean alreadyRunning = monitoringActive;
        monitoringActive = true;
        theftFired = false;
        targetFired = fullFired = overFired = tempFired = slowFired = motionFired = nightFired = false;
        firedMilestones.clear();
        sessionSaved = false;
        sessionStart = System.currentTimeMillis();
        lastRepeatTime = 0;
        repeatCountFired = 0;
        sessionStartPct = b.percent;
        peakTempC = b.temperatureC;
        sessionPlug = b.plugText();
        prefs.edit().putBoolean(Prefs.SERVICE_RUNNING, true).putBoolean(Prefs.SESSION_MUTED, false).apply();

        if (!registered) {
            try {
                androidx.core.content.ContextCompat.registerReceiver(this, batteryReceiver,
                        buildMonitorFilter(),
                        androidx.core.content.ContextCompat.RECEIVER_NOT_EXPORTED);
            } catch (Exception ignored) {}
            registered = true;
        }
        syncMotionSensor();
        safeStartForeground(N_MONITOR, monitorNotification(b));

        if (!alreadyRunning) {
            if (prefs.getBoolean(Prefs.AUTO_BG_CLEAN_ENABLED, true)) {
                BackgroundTaskOptimizer.clean(this);
            }
            if (prefs.getBoolean(Prefs.PLUG_VOICE_ENABLED, true) && !Prefs.isQuietNow(this) && !Prefs.isGeneralAlertSilencedByRinger(this)) {
                int target = Prefs.effectiveTargetPercent(this);
                VoiceAnnouncer.speakOnce(this, VoiceAnnouncer.connectedText(
                        this, b.estimatedMinutesToTarget(target), target, b.estimatedMinutesToTarget(100)));
            }
        }
    }

    private void syncMotionSensor() {
        if (sensorManager == null) return;
        boolean suppressed = securityDisarmedForSession || Prefs.shouldSuppressSecurityAfterTarget(this);
        boolean wantMotion = prefs.getBoolean(Prefs.MOTION_ALARM_ENABLED, false) && !suppressed;
        if (wantMotion && !sensorRegistered) {
            Sensor accel = sensorManager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER);
            if (accel != null) {
                sensorManager.registerListener(this, accel, DeviceCompat.sensorSamplingDelay(this));
                sensorRegistered = true;
                acquireMotionWakeLock();
            }
        } else if (!wantMotion && sensorRegistered) {
            sensorManager.unregisterListener(this);
            sensorRegistered = false;
            releaseMotionWakeLock();
        }
    }

    @Override
    public void onSensorChanged(SensorEvent event) {
        if (motionFired || !prefs.getBoolean(Prefs.MOTION_ALARM_ENABLED, false)) return;
        if (securityDisarmedForSession || Prefs.shouldSuppressSecurityAfterTarget(this)) {
            motionHitCount = 0;
            return;
        }
        if (!Prefs.isDeviceLocked(this) || DeviceCompat.isInActiveCall(this) || graceActive) {
            motionHitCount = 0;
            return;
        }
        int delaySec = Math.max(2, prefs.getInt(Prefs.MOTION_DELAY_SECONDS, 5));
        long now = System.currentTimeMillis();
        if (now - sessionStart < delaySec * 1000L) return;

        float x = event.values[0], y = event.values[1], z = event.values[2];
        double mag = Math.sqrt(x * x + y * y + z * z);
        double delta = Math.abs(mag - SensorManager.GRAVITY_EARTH);

        int sens = prefs.getInt(Prefs.MOTION_SENSITIVITY, 1);
        double threshold = (sens == 0) ? 5.2 : (sens == 2 ? 2.8 : 3.8);
        int neededHits = (sens == 0) ? 4 : (sens == 2 ? 2 : 3);

        // Filter out short high-frequency call/notification vibration buzzes (require >=90ms spaced sustained lift)
        if (delta > threshold && (now - lastMotionSampleMs) >= 90L) {
            lastMotionSampleMs = now;
            if (motionHitCount == 0 || now - motionWindowStart > 1200L) {
                motionWindowStart = now;
                motionHitCount = 1;
            } else {
                motionHitCount++;
            }
            if (motionHitCount >= neededHits) {
                motionHitCount = 0;
                startMotionGraceOrFire(BatteryInfo.read(this));
            }
        }
    }

    @Override public void onAccuracyChanged(Sensor sensor, int accuracy) {}

    private void saveHistoryOnce() {
        if (!sessionSaved && sessionStart > 0) {
            sessionSaved = true;
            BatteryInfo b = BatteryInfo.read(this);
            history.addSession(sessionStart, System.currentTimeMillis(),
                    sessionStartPct, b.percent, peakTempC, sessionPlug);
            int score = computeHealthScore(b, peakTempC);
            history.recordHealthSnapshot(score, peakTempC);
        }
    }

    public static int computeHealthScore(BatteryInfo b, int peakTemp) {
        int score = 96;
        if (!"Good".equals(b.healthText())) score -= 18;
        if (peakTemp >= 45) score -= 8;
        else if (peakTemp >= 41) score -= 4;
        return Math.max(60, Math.min(100, score));
    }

    private IntentFilter buildMonitorFilter() {
        IntentFilter f = new IntentFilter(Intent.ACTION_BATTERY_CHANGED);
        f.addAction(Intent.ACTION_POWER_DISCONNECTED);
        f.addAction(Intent.ACTION_USER_PRESENT);
        return f;
    }

    private void acquireMotionWakeLock() {
        try {
            if (motionWakeLock == null) {
                PowerManager pm = (PowerManager) getSystemService(Context.POWER_SERVICE);
                if (pm != null) {
                    motionWakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "ChargeAlarm:MotionGuardWL");
                    motionWakeLock.setReferenceCounted(false);
                }
            }
            if (motionWakeLock != null && !motionWakeLock.isHeld()) {
                motionWakeLock.acquire(8L * 3_600_000L);
            }
        } catch (Exception ignored) {}
    }

    private void cancelGraceCountdown() {
        graceActive = false;
        graceHandler.removeCallbacksAndMessages(null);
        try {
            if (graceWakeLock != null && graceWakeLock.isHeld()) graceWakeLock.release();
        } catch (Exception ignored) {}
    }

    private void autoDisarmSecurityIfAllowed() {
        if (!prefs.getBoolean(Prefs.AUTO_DISARM_ON_TARGET, true)) return;
        if (prefs.getBoolean(Prefs.PUBLIC_GUARD_ACTIVE, false)) return;
        securityDisarmedForSession = true;
        prefs.edit().putBoolean(Prefs.SECURITY_DISARMED_SESSION, true).apply();
        cancelGraceCountdown();
        syncMotionSensor();
    }

    private void playGentleWarningPulse() {
        try {
            Vibrator v = (Vibrator) getSystemService(Context.VIBRATOR_SERVICE);
            if (v != null && v.hasVibrator()) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    v.vibrate(VibrationEffect.createOneShot(120L, VibrationEffect.DEFAULT_AMPLITUDE));
                } else {
                    v.vibrate(120L);
                }
            }
        } catch (Exception ignored) {}
    }

    private void startMotionGraceOrFire(BatteryInfo b) {
        if (motionFired || graceActive) return;
        int graceSec = Math.max(0, prefs.getInt(Prefs.MOTION_GRACE_SECONDS, 3));
        if (graceSec <= 0) {
            motionFired = true;
            IntruderSelfieManager.captureSilently(this, "मोशन सेंसर ट्रिगर (फोन उठाया गया)", "Motion sensor triggered");
            fireAlarm(b.percent, "motion");
            return;
        }
        graceActive = true;
        graceRemaining = graceSec;
        playGentleWarningPulse();
        playGentleWarningPulse();
        Runnable tick = new Runnable() {
            @Override public void run() {
                if (!graceActive) return;
                if (!Prefs.isDeviceLocked(BatteryMonitorService.this)) {
                    cancelGraceCountdown();
                    return;
                }
                if (graceRemaining <= 0) {
                    cancelGraceCountdown();
                    motionFired = true;
                    IntruderSelfieManager.captureSilently(BatteryMonitorService.this,
                            "मोशन सेंसर ट्रिगर (फोन उठाया गया)", "Motion sensor triggered");
                    fireAlarm(BatteryInfo.read(BatteryMonitorService.this).percent, "motion");
                    return;
                }
                boolean hi = Prefs.isHindi(BatteryMonitorService.this);
                Notification n = new NotificationCompat.Builder(BatteryMonitorService.this, CH_MONITOR)
                        .setSmallIcon(R.drawable.ic_notification)
                        .setContentTitle(hi ? ("मोशन चेतावनी (" + graceRemaining + " सेकंड)") : ("Motion Warning (" + graceRemaining + "s)"))
                        .setContentText(hi ? "अलार्म रोकने के लिए फोन अनलॉक करें।" : "Unlock phone to cancel motion alarm.")
                        .setOngoing(true).setOnlyAlertOnce(true).build();
                safeStartForeground(N_MONITOR, n);
                graceRemaining--;
                graceHandler.postDelayed(this, 1000L);
            }
        };
        graceHandler.post(tick);
    }

    private void startTheftGraceOrFire(BatteryInfo b) {
        if (theftFired || graceActive) return;
        if (securityDisarmedForSession || Prefs.shouldSuppressSecurityAfterTarget(this)) {
            CloudBackupManager.runScheduledBackupOnUnplug(this);
            stopMonitoring();
            return;
        }
        if (!Prefs.isDeviceLocked(this)) {
            CloudBackupManager.runScheduledBackupOnUnplug(this);
            stopMonitoring();
            return;
        }
        int graceSec = Math.max(0, prefs.getInt(Prefs.ANTITHEFT_GRACE_SECONDS, 10));
        safeStartForeground(N_MONITOR, monitorNotification(b));
        if (graceSec <= 0) {
            theftFired = true;
            IntruderSelfieManager.captureSilently(this, "चार्जर हटाया गया (एंटी-थेफ्ट)", "Charger unplugged (Anti-Theft)");
            fireAlarm(b.percent, "theft");
            return;
        }
        graceActive = true;
        graceRemaining = graceSec;
        try {
            PowerManager pm = (PowerManager) getSystemService(Context.POWER_SERVICE);
            if (pm != null) {
                graceWakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "ChargeAlarm:TheftGraceWL");
                graceWakeLock.setReferenceCounted(false);
                graceWakeLock.acquire((graceSec + 8) * 1000L);
            }
        } catch (Exception ignored) {}
        Runnable tick = new Runnable() {
            @Override public void run() {
                if (!graceActive) return;
                BatteryInfo cur = BatteryInfo.read(BatteryMonitorService.this);
                if (cur.charging) {
                    cancelGraceCountdown();
                    safeStartForeground(N_MONITOR, monitorNotification(cur));
                    return;
                }
                if (!Prefs.isDeviceLocked(BatteryMonitorService.this)) {
                    cancelGraceCountdown();
                    stopMonitoring();
                    return;
                }
                if (graceRemaining <= 0) {
                    cancelGraceCountdown();
                    theftFired = true;
                    IntruderSelfieManager.captureSilently(BatteryMonitorService.this,
                            "चार्जर हटाया गया (एंटी-थेफ्ट)", "Charger unplugged (Anti-Theft)");
                    fireAlarm(cur.percent, "theft");
                    return;
                }
                boolean hi = Prefs.isHindi(BatteryMonitorService.this);
                String title = hi ? ("एंटी-थेफ्ट अलर्ट (" + graceRemaining + " सेकंड)")
                        : ("Anti-Theft Grace (" + graceRemaining + "s)");
                String body = hi ? "अलार्म रोकने के लिए फोन अनलॉक करें या चार्जर वापस लगाएं।"
                        : "Unlock phone or reconnect charger to cancel alarm.";
                Notification n = new NotificationCompat.Builder(BatteryMonitorService.this, CH_MONITOR)
                        .setSmallIcon(R.drawable.ic_notification)
                        .setContentTitle(title).setContentText(body)
                        .setOngoing(true).setOnlyAlertOnce(true).build();
                safeStartForeground(N_MONITOR, n);
                graceRemaining--;
                graceHandler.postDelayed(this, 1000L);
            }
        };
        graceHandler.post(tick);
    }

    private void releaseMotionWakeLock() {
        try {
            if (motionWakeLock != null && motionWakeLock.isHeld()) {
                motionWakeLock.release();
            }
        } catch (Exception ignored) {}
    }

    private void safeStartForeground(int id, Notification n) {
        try {
            if (Build.VERSION.SDK_INT >= 34) {
                androidx.core.app.ServiceCompat.startForeground(this, id, n,
                        android.content.pm.ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE);
            } else {
                startForeground(id, n);
            }
        } catch (Throwable ignored) {}
    }

    private void stopMonitoring() {
        monitoringActive = false;
        cancelGraceCountdown();
        stopServiceAlarmPlayback();
        releaseMotionWakeLock();
        LockScreenChartRenderer.clear();
        if (!BatteryInfo.read(this).charging) ChargerTriggerJobService.schedule(this);
        saveHistoryOnce();
        securityDisarmedForSession = false;
        prefs.edit()
                .putBoolean(Prefs.SERVICE_RUNNING, false)
                .putBoolean(Prefs.SECURITY_DISARMED_SESSION, false)
                .apply();
        if (registered) {
            try { unregisterReceiver(batteryReceiver); } catch (Exception ignored) {}
            registered = false;
        }
        if (sensorRegistered && sensorManager != null) {
            try { sensorManager.unregisterListener(this); } catch (Exception ignored) {}
            sensorRegistered = false;
        }
        stopForeground(STOP_FOREGROUND_REMOVE);
        stopSelf();
    }

    @Override
    public void onDestroy() {
        cancelGraceCountdown();
        stopServiceAlarmPlayback();
        releaseMotionWakeLock();
        LockScreenChartRenderer.clear();
        saveHistoryOnce();
        prefs.edit().putBoolean(Prefs.SERVICE_RUNNING, false).apply();
        if (registered) {
            try { unregisterReceiver(batteryReceiver); } catch (Exception ignored) {}
            registered = false;
        }
        if (sensorRegistered && sensorManager != null) {
            try { sensorManager.unregisterListener(this); } catch (Exception ignored) {}
            sensorRegistered = false;
        }
        java.lang.ref.WeakReference<BatteryMonitorService> ref = activeInstance;
        if (ref != null && ref.get() == this) activeInstance = null;
        super.onDestroy();
    }

    private void handle(Intent intent) {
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
        boolean unpluggedBroadcast = intent != null && Intent.ACTION_POWER_DISCONNECTED.equals(intent.getAction());
        BatteryInfo b = unpluggedBroadcast ? BatteryInfo.read(this) : BatteryInfo.from(this, intent);
        if (b.temperatureC > peakTempC) peakTempC = b.temperatureC;

                if (unpluggedBroadcast || !b.charging) {
            long nowMs = System.currentTimeMillis();
            long prevUnplug = prefs.getLong(Prefs.LAST_UNPLUG_TIME, 0L);
            if (nowMs - prevUnplug > 3000L) {
                prefs.edit().putInt(Prefs.LAST_UNPLUG_PCT, b.percent).putLong(Prefs.LAST_UNPLUG_TIME, nowMs).apply();
            }
            ChargerTriggerJobService.schedule(this);
            if (prefs.getBoolean(Prefs.ANTITHEFT_ENABLED, false)) {
                if (Prefs.isDeviceLocked(this) && !securityDisarmedForSession && !Prefs.shouldSuppressSecurityAfterTarget(this)) {
                    startTheftGraceOrFire(b);
                    return;
                }
            }
            if (prefs.getBoolean(Prefs.PLUG_VOICE_ENABLED, true) && !Prefs.isQuietNow(this)) {
                VoiceAnnouncer.speakOnce(this, VoiceAnnouncer.disconnectedText(this));
            }
            if (prefs.getBoolean(Prefs.AUTO_CLOSE_ON_UNPLUG, true)) {
                Intent closeI = new Intent(Prefs.ACTION_CLOSE_APP);
                closeI.setPackage(getPackageName());
                sendBroadcast(closeI);
            }
            stopMonitoring();
            return;
        }

        syncMotionSensor();
        safeStartForeground(N_MONITOR, monitorNotification(b));

        boolean monitor = prefs.getBoolean(Prefs.MONITOR_ENABLED, true);
        int target = Prefs.effectiveTargetPercent(this);
        int tempLimit = prefs.getInt(Prefs.TEMP_WARNING_LEVEL, 45);

        int nightTarget = Math.max(70, Math.min(95, prefs.getInt(Prefs.NIGHT_LIMIT_PERCENT, 80)));
        if (prefs.getBoolean(Prefs.SMART_NIGHT_LIMIT, false) && Prefs.isNightNow()) {
            if (!nightFired && b.percent >= nightTarget) {
                nightFired = true;
                lastRepeatTime = System.currentTimeMillis();
                fireAlarm(b.percent, "night_limit");
            }
        }

        boolean fullEnabled = prefs.getBoolean(Prefs.FULL_CHARGE_ALARM, true);
        if (fullEnabled && !fullFired && b.percent >= 100) {
            fullFired = true;
            if (target >= 100) targetFired = true;
            autoDisarmSecurityIfAllowed();
            lastRepeatTime = System.currentTimeMillis();
            fireAlarm(100, "full");
        } else if (monitor && !targetFired && b.percent >= target) {
            targetFired = true;
            autoDisarmSecurityIfAllowed();
            lastRepeatTime = System.currentTimeMillis();
            fireAlarm(b.percent, "charge");
        }
        int overStep = Math.max(2, Math.min(15, prefs.getInt(Prefs.OVERCHARGE_STEP_PCT, 5)));
        if (prefs.getBoolean(Prefs.OVERCHARGE_REMINDER, true) && targetFired && !overFired
                && b.percent >= Math.min(100, target + overStep)) {
            overFired = true;
            fireAlarm(b.percent, "over");
        }

        // Repeat Reminder if charger is still plugged in after target/full
        int maxReps = Math.max(1, Math.min(10, prefs.getInt(Prefs.MAX_REPEAT_COUNT, 5)));
        if (prefs.getBoolean(Prefs.REPEAT_REMINDER_ENABLED, true) && (targetFired || fullFired) && repeatCountFired < maxReps) {
            long intervalMs = Math.max(1, prefs.getInt(Prefs.REPEAT_INTERVAL_MIN, 3)) * 60000L;
            long now = System.currentTimeMillis();
            if (lastRepeatTime > 0 && (now - lastRepeatTime) >= intervalMs) {
                lastRepeatTime = now;
                repeatCountFired++;
                if (!Prefs.isQuietNow(this)) {
                    VoiceAnnouncer.speakOnce(this, VoiceAnnouncer.repeatReminderText(this, b.percent));
                }
            }
        }

        // Overheat & Cool-Down Alert
        if (prefs.getBoolean(Prefs.TEMP_WARNING_ENABLED, true) && !tempFired && b.temperatureC >= tempLimit) {
            tempFired = true;
            fireAlarm(b.temperatureC, "temp");
        } else if (tempFired && b.temperatureC <= (tempLimit - Math.max(2, Math.min(8, prefs.getInt(Prefs.COOLDOWN_DROP_C, 4))))) {
            tempFired = false;
            if (prefs.getBoolean(Prefs.COOLDOWN_ALERT_ENABLED, true)) {
                notifyCooldown(b.temperatureC);
            }
        }

        if (prefs.getBoolean(Prefs.CUSTOM_ALERTS_ENABLED, true)) {
            for (int lvl : Prefs.getCustomAlertLevels(this)) {
                if (lvl != target && lvl > sessionStartPct && b.percent >= lvl && !firedMilestones.contains(lvl)) {
                    firedMilestones.add(lvl);
                    fireAlarm(lvl, "milestone");
                }
            }
        }

        int slowMa = Math.max(200, Math.min(900, prefs.getInt(Prefs.SLOW_CHARGER_MA_LIMIT, 450)));
        if (prefs.getBoolean(Prefs.SLOW_CHARGER_ALERT, true) && !slowFired
                && (System.currentTimeMillis() - sessionStart) > 30000
                && b.percent < 90 && b.currentNowMa > 0 && b.currentNowMa < slowMa) {
            slowFired = true;
            notifySlowCharger(b.currentNowMa);
        }
    }

    private void notifyCooldown(int tempC) {
        if (prefs != null && prefs.getBoolean(Prefs.SESSION_MUTED, false)) return;
        boolean hi = Prefs.isHindi(this);
        Notification n = new NotificationCompat.Builder(this, CH_MONITOR)
                .setSmallIcon(R.drawable.ic_notification)
                .setContentTitle(hi ? ("तापमान सामान्य (" + tempC + "°C)") : ("Temperature Normal (" + tempC + "°C)"))
                .setContentText(VoiceAnnouncer.cooldownText(this))
                .setPriority(NotificationCompat.PRIORITY_DEFAULT)
                .setAutoCancel(true)
                .build();
        int cdMode = Prefs.getAlertMode(this, "cooldown");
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
            if (!Prefs.isQuietNow(this)) VoiceAnnouncer.speakOnce(this, VoiceAnnouncer.cooldownText(this));
        } else if (cdMode == Prefs.ALERT_MODE_BOTH) {
            if (!Prefs.isQuietNow(this)) VoiceAnnouncer.speakOnce(this, VoiceAnnouncer.cooldownText(this));
        }
        NotificationManager _nm = getSystemService(NotificationManager.class); if (_nm != null) _nm.notify(N_COOLDOWN, n);
    }

    private void notifySlowCharger(int ma) {
        if (prefs != null && prefs.getBoolean(Prefs.SESSION_MUTED, false)) return;
        boolean hi = Prefs.isHindi(this);
        Notification n = new NotificationCompat.Builder(this, CH_ALARM)
                .setSmallIcon(R.drawable.ic_notification)
                .setContentTitle(hi ? ("धीमी चार्जिंग मिली (" + ma + " mA)") : ("Slow Charging (" + ma + " mA)"))
                .setContentText(hi ? "आपका केबल या एडॉप्टर बहुत धीमा चार्ज कर रहा है।" : "Your cable or adapter is charging very slowly.")
                .setPriority(NotificationCompat.PRIORITY_DEFAULT)
                .setAutoCancel(true)
                .build();
        int slowMode = Prefs.getAlertMode(this, "slow");
        boolean silencedSlow = Prefs.shouldSilenceForCall(this) || Prefs.isGeneralAlertSilencedByRinger(this);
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
        NotificationManager _nm = getSystemService(NotificationManager.class); if (_nm != null) _nm.notify(N_SLOW, n);
    }

    private void fireAlarm(int value, String type) {
        if (("theft".equals(type) || "motion".equals(type))
                && (!Prefs.isDeviceLocked(this) || securityDisarmedForSession || Prefs.shouldSuppressSecurityAfterTarget(this))) {
            return;
        }
        if (!"test".equals(type) && prefs.getBoolean(Prefs.SESSION_MUTED, false)) {
            return;
        }
        boolean isGeneralAlert = "milestone".equals(type) || "slow".equals(type) || "cooldown".equals(type);
        boolean mediaSilent = Prefs.isMediaPlaying(this) && prefs.getInt(Prefs.MEDIA_AUDIO_MODE, 0) == 1
                && !("theft".equals(type) || "motion".equals(type) || "temp".equals(type));
        if (!"test".equals(type) && (Prefs.shouldSilenceForCall(this) || mediaSilent
                || (isGeneralAlert && Prefs.isGeneralAlertSilencedByRinger(this)))) {
            if ("motion".equals(type) || "theft".equals(type) || "temp".equals(type) || "slow".equals(type)) {
                try { if (history != null) history.addSecurityAlert(type, BatteryInfo.read(this).percent); } catch (Exception ignored) {}
            }
            stopServiceAlarmPlayback();
            String title = titleFor(this, type, value);
            boolean hi = Prefs.isHindi(this);
            Intent openMain = new Intent(this, MainActivity.class);
            openMain.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);
            PendingIntent pi = PendingIntent.getActivity(this, type.hashCode(), openMain,
                    PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
            Notification n = new NotificationCompat.Builder(this, CH_CALL_SILENT)
                    .setSmallIcon(R.drawable.ic_notification)
                    .setContentTitle(title)
                    .setContentText(hi ? "कॉल के दौरान अलार्म साइलेंट रखा गया" : "Alarm silenced during active call")
                    .setPriority(NotificationCompat.PRIORITY_DEFAULT)
                    .setSilent(true)
                    .setContentIntent(pi)
                    .setAutoCancel(true)
                    .build();
            NotificationManager nm = (NotificationManager) getSystemService(Context.NOTIFICATION_SERVICE);
            if (nm != null) nm.notify(N_ALARM, n);
            return;
        }
        boolean isCritical = "theft".equals(type) || "motion".equals(type) || "temp".equals(type);
        boolean quiet = !isCritical && Prefs.isQuietNow(this);

        if ("motion".equals(type) || "theft".equals(type) || "temp".equals(type) || "slow".equals(type)) {
            try { if (history != null) history.addSecurityAlert(type, BatteryInfo.read(this).percent); } catch (Exception ignored) {}
        }
        startServiceAlarmPlayback(type, value, quiet);
        Intent alarmIntent = new Intent(this, AlarmActivity.class);
        alarmIntent.putExtra("handled_by_service", true);
        alarmIntent.putExtra("percent", value);
        alarmIntent.putExtra("type", type);
        alarmIntent.putExtra("quiet", quiet);
        alarmIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);

        PendingIntent pi = PendingIntent.getActivity(this, type.hashCode(), alarmIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

        String title = titleFor(this, type, value);
        boolean hi = Prefs.isHindi(this);
        Notification n = new NotificationCompat.Builder(this, CH_ALARM)
                .setSmallIcon(R.drawable.ic_notification)
                .setContentTitle(title)
                .setContentText(hi ? "बंद करने के लिए टैप करें" : "Tap to dismiss alarm")
                .setPriority(NotificationCompat.PRIORITY_MAX)
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setFullScreenIntent(pi, true)
                .setContentIntent(pi)
                .setAutoCancel(true)
                .build();

        NotificationManager _nm = getSystemService(NotificationManager.class); if (_nm != null) _nm.notify(N_ALARM, n);

        if (PowerReceiver.canAutoLaunch(this)) {
            try { startActivity(alarmIntent); } catch (Exception ignored) {}
        }
    }

    static String titleFor(Context c, String type, int value) {
        boolean hi = Prefs.isHindi(c);
        switch (type) {
            case "full": return hi ? "बैटरी 100% फुल हो गई" : "Battery 100% Full";
            case "over": return hi ? (value + "% — ओवरचार्जिंग अलर्ट") : (value + "% — Overcharging");
            case "temp": return hi ? ("ओवरहीट अलर्ट: " + value + "°C") : ("Overheat Alert: " + value + "°C");
            case "theft": return hi ? "चार्जर हटा दिया गया!" : "Charger Unplugged!";
            case "motion": return hi ? "मोशन अलर्ट: फोन हिलाया गया!" : "Motion Alert: Phone Moved!";
            case "night_limit": return hi ? ("स्मार्ट नाइट लिमिट (" + value + "%)") : ("Smart Night Limit (" + value + "%)");
            case "milestone": return hi ? ("कस्टम अलर्ट: बैटरी " + value + "%") : ("Custom Alert: " + value + "% Reached");
            case "low": return hi ? ("लो बैटरी अलर्ट: " + value + "%") : ("Low Battery: " + value + "%");
            case "test": return hi ? ("टेस्ट अलार्म (" + value + "%)") : ("Test Alarm (" + value + "%)");
            default: return hi ? ("निर्धारित स्तर पूरा: " + value + "%") : (value + "% Target Reached");
        }
    }

    private void startServiceAlarmPlayback(String type, int value, boolean quiet) {
        stopServiceAlarmPlayback();
        if (!"test".equals(type) && Prefs.shouldSilenceForCall(this)) return;
        final boolean dndQuiet = Prefs.isDndSyncedQuiet(this);
        if (quiet && !dndQuiet) return;
        final int alertMode = Prefs.getAlertMode(this, type);
        final boolean playTone = (alertMode != Prefs.ALERT_MODE_TTS_ONLY);
        final boolean playTts = (alertMode != Prefs.ALERT_MODE_ALARM_ONLY)
                && (alertMode == Prefs.ALERT_MODE_TTS_ONLY || prefs.getBoolean(Prefs.VOICE_ANNOUNCE_ENABLED, true));
        try {
            PowerManager pm = (PowerManager) getSystemService(Context.POWER_SERVICE);
            if (pm != null) {
                svcAlarmWakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "ChargeAlarm:SvcAlarmWL");
                svcAlarmWakeLock.setReferenceCounted(false);
                svcAlarmWakeLock.acquire(130_000L);
            }
        } catch (Exception ignored) {}
        try {
            svcAudioManager = (AudioManager) getSystemService(Context.AUDIO_SERVICE);
            if (svcAudioManager != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                AudioAttributes aa = new AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build();
                svcFocusRequest = new AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
                        .setAudioAttributes(aa).build();
                svcAudioManager.requestAudioFocus(svcFocusRequest);
            }
        } catch (Exception ignored) {}
        final float targetMaxVol = Prefs.getEffectiveAlarmVolumeFloat(this);
        if (playTone) try {
            String customUri = prefs.getString(Prefs.ALARM_RINGTONE_URI, "");
            Uri uri = !customUri.isEmpty() ? Uri.parse(customUri) : RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM);
            if (uri == null) uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION);
            if (uri != null) {
                svcPlayer = new MediaPlayer();
                try {
                    svcPlayer.setDataSource(this, uri);
                } catch (Exception uriErr) {
                    Uri fallback = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM);
                    if (fallback == null) fallback = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION);
                    if (fallback != null) svcPlayer.setDataSource(this, fallback);
                    else throw uriErr;
                }
                svcPlayer.setAudioAttributes(new AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build());
                svcPlayer.setLooping(true);
                svcPlayer.prepare();
                final float maxVol = Prefs.getEffectiveAlarmVolumeFloat(this);
                boolean rising = !dndQuiet && prefs.getBoolean(Prefs.RISING_VOLUME, true);
                if (rising) {
                    svcPlayer.setVolume(maxVol * 0.25f, maxVol * 0.25f);
                    svcAlarmHandler.postDelayed(() -> { try { if (svcPlayer != null) svcPlayer.setVolume(maxVol * 0.6f, maxVol * 0.6f); } catch (Exception ignored) {} }, 2500L);
                    svcAlarmHandler.postDelayed(() -> { try { if (svcPlayer != null) svcPlayer.setVolume(maxVol, maxVol); } catch (Exception ignored) {} }, 5500L);
                } else {
                    svcPlayer.setVolume(maxVol, maxVol);
                }
                svcPlayer.start();
            }
        } catch (Exception ignored) {}
        try {
            if (prefs.getBoolean(Prefs.VIBRATE_ENABLED, true)) {
                svcVibrator = (Vibrator) getSystemService(Context.VIBRATOR_SERVICE);
                long[] pat = Prefs.getVibrationPattern(this);
                if (svcVibrator != null && svcVibrator.hasVibrator()) {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        svcVibrator.vibrate(VibrationEffect.createWaveform(pat, 0));
                    } else {
                        svcVibrator.vibrate(pat, 0);
                    }
                }
            }
        } catch (Exception ignored) {}
        try {
            boolean skipVoice = !playTts || ("milestone".equals(type) && alertMode == Prefs.ALERT_MODE_ALARM_ONLY);
            if (!skipVoice) {
                final boolean isSecurity = "theft".equals(type) || "motion".equals(type);
                final long myAlarmSession = ++svcAlarmSessionId;
                final TextToSpeech[] ttsHolder = new TextToSpeech[1];
                ttsHolder[0] = new TextToSpeech(getApplicationContext(), status -> {
                    TextToSpeech eng = ttsHolder[0];
                    if (myAlarmSession != svcAlarmSessionId) {
                        try { if (eng != null) { eng.stop(); eng.shutdown(); } } catch (Exception ignored) {}
                        return;
                    }
                    svcTts = eng;
                    if (status == TextToSpeech.SUCCESS && svcTts != null) {
                        VoiceAnnouncer.applySettings(this, svcTts);
                        try {
                            svcTts.setAudioAttributes(new AudioAttributes.Builder()
                                    .setUsage(AudioAttributes.USAGE_ALARM)
                                    .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                                    .build());
                        } catch (Exception ignored) {}
                        final String msg = VoiceAnnouncer.alarmSpokenText(this, type, value);
                        final Bundle params = new Bundle();
                        params.putInt(TextToSpeech.Engine.KEY_PARAM_STREAM, AudioManager.STREAM_ALARM);
                        params.putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, Prefs.getEffectiveVoiceVolumeFloat(this));
                        if (playTone && svcPlayer != null) {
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
                        svcTts.speak(msg, TextToSpeech.QUEUE_FLUSH, params, "svc_alarm_tts");
                        if (isSecurity) {
                            final long repMs = Math.max(4, Math.min(20, prefs.getInt(Prefs.SECURITY_TTS_REPEAT_SEC, 7))) * 1000L;
                            Runnable rep = new Runnable() {
                                @Override public void run() {
                                    if (myAlarmSession != svcAlarmSessionId || svcTts == null) return;
                                    if (Prefs.shouldSilenceForCall(BatteryMonitorService.this)) {
                                        stopServiceAlarmPlayback();
                                        return;
                                    }
                                    try { svcTts.speak(msg, TextToSpeech.QUEUE_FLUSH, params, "svc_alarm_tts_rep"); } catch (Exception ignored) {}
                                    svcAlarmHandler.postDelayed(this, repMs);
                                }
                            };
                            svcAlarmHandler.postDelayed(rep, repMs);
                        }
                    }
                });
            }
        } catch (Exception ignored) {}
        int autoStopSec = Math.max(15, prefs.getInt(Prefs.AUTO_STOP_SECONDS, 120));
        svcAlarmHandler.postDelayed(this::stopServiceAlarmPlayback, autoStopSec * 1000L);
    }

    private void stopServiceAlarmPlayback() {
        svcAlarmSessionId++;
        svcAlarmHandler.removeCallbacksAndMessages(null);
        try { if (svcPlayer != null) { if (svcPlayer.isPlaying()) svcPlayer.stop(); svcPlayer.release(); svcPlayer = null; } } catch (Exception ignored) { svcPlayer = null; }
        try { if (svcVibrator != null) { svcVibrator.cancel(); svcVibrator = null; } } catch (Exception ignored) { svcVibrator = null; }
        try { if (svcTts != null) { svcTts.stop(); svcTts.shutdown(); svcTts = null; } } catch (Exception ignored) { svcTts = null; }
        try { if (svcAudioManager != null && svcFocusRequest != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) { svcAudioManager.abandonAudioFocusRequest(svcFocusRequest); } } catch (Exception ignored) {}
        try { if (svcAlarmWakeLock != null && svcAlarmWakeLock.isHeld()) svcAlarmWakeLock.release(); } catch (Exception ignored) {}
    }

    private Notification monitorNotification(BatteryInfo b) {
        PendingIntent pi = PendingIntent.getActivity(this, 1,
                new Intent(this, MainActivity.class),
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

        int target = Prefs.effectiveTargetPercent(this);
        boolean hi = Prefs.isHindi(this);
        String schedTag = Prefs.isInScheduleWindow(this) ? (hi ? " • शेड्यूल" : " • Sched") : "";
        String wattTag = b.wattageW > 0.2 ? String.format(Locale.US, " • %.1fW", b.wattageW) : "";
        String text = String.format(Locale.US, "%d%%%s • %.1f°C • %s • Target %d%%%s",
                b.percent, wattTag, b.temperatureExactC, b.speedLabel(), target, schedTag);
        int eta = b.estimatedMinutesToTarget(target);
        if (eta > 0) text += " • ~" + eta + "m";

        NotificationCompat.Builder _nb = new NotificationCompat.Builder(this, CH_MONITOR)
                .setSmallIcon(R.drawable.ic_notification)
                .setContentTitle(hi ? "चार्ज अलार्म चालू (हटाते ही बंद)" : "ChargeAlarm Active (Zero-RAM)")
                .setContentText(text)
                .setOngoing(true)
                .setPriority(NotificationCompat.PRIORITY_LOW)
                .setContentIntent(pi)
                
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC);
        try {
            boolean mutedNow = prefs != null && prefs.getBoolean(Prefs.SESSION_MUTED, false);
            Intent muteI = new Intent(this, BatteryMonitorService.class);
            muteI.setAction(ACTION_TOGGLE_MUTE_SESSION);
            PendingIntent mutePi = PendingIntent.getService(this, 19, muteI,
                    PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
            _nb.addAction(0,
                    mutedNow ? (hi ? "अनम्यूट करें" : "Unmute Session")
                             : (hi ? "इस सेशन को शांत करें" : "Mute This Session"),
                    mutePi);
        } catch (Throwable ignored) {}
        try {
            if (b != null && b.charging && prefs != null && prefs.getBoolean(Prefs.LOCKSCREEN_WIDGET_ENABLED, true)) {
                int _tgt = Prefs.effectiveTargetPercent(this);
                float _tempVal = (float) b.temperatureC;
                double _minPerPct = (b.currentNowMa >= 200) ? Math.max(0.4, Math.min(3.5, 2400.0 / b.currentNowMa)) : 1.2;
                int _etaT = Math.max(0, (int) Math.round(Math.max(0, _tgt - b.percent) * _minPerPct));
                int _etaF = Math.max(0, (int) Math.round(Math.max(0, 100 - b.percent) * _minPerPct));
                LockScreenChartRenderer.recordPoint(_tempVal, _etaF);
                boolean _alarmOn = prefs.getBoolean(Prefs.MONITOR_ENABLED, true) || prefs.getBoolean(Prefs.FULL_CHARGE_ALARM, true);
                boolean _motionOn = prefs.getBoolean(Prefs.MOTION_ALARM_ENABLED, false);
                boolean _theftOn = prefs.getBoolean(Prefs.ANTITHEFT_ENABLED, false);
                boolean _lockOnly = prefs.getBoolean(Prefs.GUARD_ONLY_WHEN_LOCKED, true);
                Bitmap _chart = LockScreenChartRenderer.render(this, b.percent, _tempVal, _etaT, _etaF,
                        _alarmOn, _tgt, _motionOn, _theftOn, _lockOnly);
                if (_chart != null) {
                    _nb.setStyle(new NotificationCompat.BigPictureStyle()
                            .bigPicture(_chart)
                            .setBigContentTitle(Prefs.isHindi(this)
                                    ? ("स्मार्ट चार्जिंग विजेट • " + b.percent + "%")
                                    : ("Smart Charging Widget • " + b.percent + "%"))
                            .setSummaryText(Prefs.isHindi(this)
                                    ? ("तापमान, फुल ETA व सुरक्षा स्थिति ग्राफ")
                                    : ("Temp, Full ETA & Protection Status Graph")));
                }
            }
        } catch (Throwable ignored) {}
        return _nb.build();
    }

    private void createChannels() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            NotificationManager m = getSystemService(NotificationManager.class);
            if (m == null) return;
            m.createNotificationChannel(new NotificationChannel(
                    CH_MONITOR, "Charging Monitor", NotificationManager.IMPORTANCE_LOW));
            NotificationChannel alarm = new NotificationChannel(
                    CH_ALARM, "Charge Alarm", NotificationManager.IMPORTANCE_HIGH);
            alarm.enableVibration(true);
            alarm.setLockscreenVisibility(Notification.VISIBILITY_PUBLIC);
            m.createNotificationChannel(alarm);
            NotificationChannel callSilent = new NotificationChannel(
                    CH_CALL_SILENT, "Call Silent Alerts", NotificationManager.IMPORTANCE_DEFAULT);
            callSilent.setSound(null, null);
            callSilent.enableVibration(false);
            m.createNotificationChannel(callSilent);
        }
    }

    @Override public IBinder onBind(Intent intent) { return null; }
}
