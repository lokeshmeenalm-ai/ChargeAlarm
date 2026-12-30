package com.chargealarm.app;

import android.animation.ObjectAnimator;
import android.animation.ValueAnimator;
import android.app.AlarmManager;
import android.app.PendingIntent;
import android.content.Context;
import android.os.PowerManager;
import android.content.Intent;
import android.content.res.ColorStateList;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.hardware.camera2.CameraManager;
import android.media.AudioAttributes;
import android.media.AudioManager;
import android.media.MediaPlayer;
import android.media.RingtoneManager;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.os.VibrationEffect;
import android.os.Vibrator;
import android.os.VibratorManager;
import android.speech.tts.TextToSpeech;
import android.text.InputType;
import android.view.Gravity;
import android.view.WindowManager;
import android.widget.EditText;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.TextView;
import android.widget.Toast;

import androidx.annotation.NonNull;
import androidx.biometric.BiometricManager;
import androidx.biometric.BiometricPrompt;
import androidx.core.content.ContextCompat;
import androidx.appcompat.app.AppCompatActivity;
import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowInsetsCompat;

import com.google.android.material.button.MaterialButton;

public class AlarmActivity extends AppCompatActivity {

    private MediaPlayer player;
    private Vibrator vibrator;
    private CameraManager cameraManager;
    private TextToSpeech tts;
    private PowerManager.WakeLock alarmWakeLock;
    private String cameraId;
    private boolean torchOn;
    private float volume = 0.15f;
    private volatile boolean ttsDucking = false;

    private final Handler handler = new Handler(Looper.getMainLooper());
    private Runnable volumeUp, torchBlink, autoStop;

    private static volatile java.lang.ref.WeakReference<AlarmActivity> activeRef;

    private int value;
    private String type;
    private boolean quietMode;
    private boolean safePreviewVol;
    private int wrongPinAttempts = 0;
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
    }

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true);
            setTurnScreenOn(true);
        }
        try {
            PowerManager pm = (PowerManager) getSystemService(Context.POWER_SERVICE);
            if (pm != null) {
                alarmWakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "ChargeAlarm:AlarmActiveWL");
                alarmWakeLock.setReferenceCounted(false);
                alarmWakeLock.acquire(120_000L);
            }
        } catch (Exception ignored) {}
        activeRef = new java.lang.ref.WeakReference<>(this);
        startedWhileLocked = Prefs.isDeviceLocked(this);
        try {
            android.content.IntentFilter uf = new android.content.IntentFilter(Intent.ACTION_USER_PRESENT);
            ContextCompat.registerReceiver(this, unlockReceiver, uf, ContextCompat.RECEIVER_NOT_EXPORTED);
            unlockReceiverRegistered = true;
        } catch (Exception ignored) {}
        Prefs.ensureDefaults(this);
        showOverLockScreen();

        value = getIntent().getIntExtra("percent", 100);
        type = getIntent().getStringExtra("type");
        quietMode = getIntent().getBooleanExtra("quiet", false);
        safePreviewVol = getIntent().getBooleanExtra("preview_safe_vol", false);
        if (type == null) type = "charge";

        boolean handledBySvc = getIntent() != null && getIntent().getBooleanExtra("handled_by_service", false);
        boolean shouldPlayAudio = !handledBySvc && !quietMode && canPlaySoundNow();
        if (shouldPlayAudio) {
            startAlarmSound();
            startVoiceAnnouncement();
        }
        if (!handledBySvc) startVibration();
        startFlashlight();
        scheduleAutoStop();
        buildUi();
    }

    private boolean canPlaySoundNow() {
        if (!"test".equals(type) && Prefs.shouldSilenceForCall(this)) return false;
        boolean isCritical = "theft".equals(type) || "motion".equals(type) || "temp".equals(type);
        if (isCritical || Prefs.get(this).getBoolean(Prefs.OVERRIDE_SILENT_MODE, true)) return true;
        AudioManager am = (AudioManager) getSystemService(Context.AUDIO_SERVICE);
        return am == null || am.getRingerMode() == AudioManager.RINGER_MODE_NORMAL;
    }

    private void showOverLockScreen() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true);
            setTurnScreenOn(true);
        } else {
            getWindow().addFlags(
                    WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED
                            | WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
                            | WindowManager.LayoutParams.FLAG_DISMISS_KEYGUARD);
        }
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
    }

    private int dp(int v) {
        return Math.round(v * getResources().getDisplayMetrics().density);
    }

    private void buildUi() {
        boolean hi = Prefs.isHindi(this);
        boolean pinLocked = "theft".equals(type) || "motion".equals(type);
        boolean danger = pinLocked || "temp".equals(type) || "low".equals(type);
        int topColor = danger ? 0xFF3B0A14 : 0xFF0A192F;
        int bottomColor = 0xFF070B14;
        int accent = danger ? 0xFFEF4444 : 0xFF10B981;

        GradientDrawable bg = new GradientDrawable(
                GradientDrawable.Orientation.TOP_BOTTOM, new int[]{topColor, bottomColor});

        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setGravity(Gravity.CENTER);
        root.setPadding(dp(28), dp(40), dp(28), dp(40));
        root.setBackground(bg);

        ViewCompat.setOnApplyWindowInsetsListener(root, (v, insets) -> {
            Insets sb = insets.getInsets(WindowInsetsCompat.Type.systemBars());
            v.setPadding(dp(28), dp(36) + sb.top, dp(28), dp(36) + sb.bottom);
            return insets;
        });

        FrameLayout ringWrap = new FrameLayout(this);
        LinearLayout.LayoutParams rlp = new LinearLayout.LayoutParams(dp(180), dp(180));
        rlp.bottomMargin = dp(28);
        ringWrap.setLayoutParams(rlp);

        TextView pulseRing = new TextView(this);
        GradientDrawable pulseBg = new GradientDrawable();
        pulseBg.setShape(GradientDrawable.OVAL);
        pulseBg.setColor((accent & 0x00FFFFFF) | 0x33000000);
        pulseRing.setBackground(pulseBg);
        ringWrap.addView(pulseRing, new FrameLayout.LayoutParams(dp(180), dp(180), Gravity.CENTER));

        ObjectAnimator sx = ObjectAnimator.ofFloat(pulseRing, "scaleX", 0.9f, 1.15f);
        sx.setDuration(900);
        sx.setRepeatCount(ValueAnimator.INFINITE);
        sx.setRepeatMode(ValueAnimator.REVERSE);
        sx.start();
        ObjectAnimator sy = ObjectAnimator.ofFloat(pulseRing, "scaleY", 0.9f, 1.15f);
        sy.setDuration(900);
        sy.setRepeatCount(ValueAnimator.INFINITE);
        sy.setRepeatMode(ValueAnimator.REVERSE);
        sy.start();

        TextView badge = new TextView(this);
        GradientDrawable innerBg = new GradientDrawable();
        innerBg.setShape(GradientDrawable.OVAL);
        innerBg.setColor(0xFF131C31);
        innerBg.setStroke(dp(3), accent);
        badge.setBackground(innerBg);
        badge.setText("temp".equals(type) ? (value + "°C") : ("motion".equals(type) ? "!" : (value + "%")));
        badge.setTextSize(38);
        badge.setTextColor(0xFFF8FAFC);
        badge.setTypeface(Typeface.DEFAULT_BOLD);
        badge.setGravity(Gravity.CENTER);
        ringWrap.addView(badge, new FrameLayout.LayoutParams(dp(146), dp(146), Gravity.CENTER));
        root.addView(ringWrap);

        TextView title = new TextView(this);
        title.setText(BatteryMonitorService.titleFor(this, type, value));
        title.setTextSize(25);
        title.setTypeface(Typeface.DEFAULT_BOLD);
        title.setTextColor(0xFFF8FAFC);
        title.setGravity(Gravity.CENTER);
        root.addView(title);

        TextView msg = new TextView(this);
        msg.setText(VoiceAnnouncer.alarmSpokenText(this, type, value));
        msg.setTextSize(15);
        msg.setTextColor(0xFFCBD5E1);
        msg.setGravity(Gravity.CENTER);
        msg.setPadding(0, dp(10), 0, dp(32));
        root.addView(msg);

        if (pinLocked) {
            boolean useDeviceLock = Prefs.get(this).getBoolean(Prefs.USE_DEVICE_LOCK, true);
            int authenticators = BiometricManager.Authenticators.BIOMETRIC_STRONG
                    | BiometricManager.Authenticators.BIOMETRIC_WEAK
                    | BiometricManager.Authenticators.DEVICE_CREDENTIAL;
            boolean canUseDeviceLock = useDeviceLock && BiometricManager.from(this)
                    .canAuthenticate(authenticators) == BiometricManager.BIOMETRIC_SUCCESS;
            if (canUseDeviceLock) {
                MaterialButton bioBtn = new MaterialButton(this);
                bioBtn.setText(hi ? "फोन लॉक से अनलॉक करें (फिंगरप्रिंट / फेस / PIN)"
                        : "Unlock with Phone Lock (Fingerprint / Face / PIN)");
                bioBtn.setIconResource(R.drawable.ic_ui_unlock);
                bioBtn.setIconTint(ColorStateList.valueOf(0xFFFFFFFF));
                bioBtn.setTextSize(15);
                bioBtn.setCornerRadius(dp(28));
                bioBtn.setBackgroundTintList(ColorStateList.valueOf(0xFF10B981));
                bioBtn.setTextColor(0xFFFFFFFF);
                bioBtn.setPadding(dp(14), dp(14), dp(14), dp(14));
                bioBtn.setOnClickListener(v -> launchDeviceUnlock(hi, authenticators));
                LinearLayout.LayoutParams blp = new LinearLayout.LayoutParams(
                        LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
                blp.bottomMargin = dp(14);
                root.addView(bioBtn, blp);
            }
            EditText pinInput = new EditText(this);
            pinInput.setHint(hi ? "सुरक्षा PIN दर्ज करें" : "Enter Security PIN");
            pinInput.setHintTextColor(0xFF94A3B8);
            pinInput.setTextColor(0xFFF8FAFC);
            pinInput.setGravity(Gravity.CENTER);
            pinInput.setInputType(InputType.TYPE_CLASS_NUMBER | InputType.TYPE_NUMBER_VARIATION_PASSWORD);
            GradientDrawable inputBg = new GradientDrawable();
            inputBg.setColor(0xFF1E293B);
            inputBg.setCornerRadius(dp(20));
            inputBg.setStroke(dp(1), 0xFF334155);
            pinInput.setBackground(inputBg);
            pinInput.setPadding(dp(16), dp(14), dp(16), dp(14));
            LinearLayout.LayoutParams plp = new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
            plp.bottomMargin = dp(16);
            root.addView(pinInput, plp);

            MaterialButton unlock = new MaterialButton(this);
            unlock.setText(hi ? "अनलॉक करें और अलार्म बंद करें" : "Unlock & Stop Alarm");
            unlock.setTextSize(16);
            unlock.setCornerRadius(dp(28));
            unlock.setBackgroundTintList(ColorStateList.valueOf(accent));
            unlock.setTextColor(0xFFFFFFFF);
            unlock.setPadding(0, dp(14), 0, dp(14));
            unlock.setOnClickListener(v -> {
                String expected = Prefs.get(this).getString(Prefs.ANTITHEFT_PIN, "1234");
                if (expected.equals(pinInput.getText().toString().trim())) {
                    stopAll();
                    if (!BatteryInfo.read(this).charging) {
                        stopService(new Intent(this, BatteryMonitorService.class));
                    }
                    finish();
                } else {
                wrongPinAttempts++;
                try { new ChargeHistoryStore(this).addSecurityAlert("wrong_pin", BatteryInfo.read(this).percent); } catch (Exception ignored) {}
                int selfieLimit = Math.max(1, Prefs.get(this).getInt(Prefs.INTRUDER_WRONG_LIMIT, 2));
                if (wrongPinAttempts >= selfieLimit) {
                    IntruderSelfieManager.captureSilently(this, "गलत PIN प्रयास (" + wrongPinAttempts + ")", "Wrong PIN attempt #" + wrongPinAttempts);
                }
                    Toast.makeText(this, hi ? "गलत PIN! फिर से प्रयास करें" : "Wrong PIN! Try again", Toast.LENGTH_SHORT).show();
                }
            });
            root.addView(unlock, new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));
        } else {
            MaterialButton stop = new MaterialButton(this);
            stop.setText(hi ? "अलार्म बंद करें" : "Dismiss Alarm");
            stop.setTextSize(17);
            stop.setCornerRadius(dp(28));
            stop.setBackgroundTintList(ColorStateList.valueOf(accent));
            stop.setTextColor(0xFF061523);
            stop.setPadding(0, dp(15), 0, dp(15));
            stop.setOnClickListener(v -> { stopAll(); finish(); });
            root.addView(stop, new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));

            int snoozeMin = Prefs.get(this).getInt(Prefs.SNOOZE_MINUTES, 5);
            MaterialButton snooze = new MaterialButton(this, null, com.google.android.material.R.attr.materialButtonOutlinedStyle);
            snooze.setText((hi ? "स्नूज़ (" : "Snooze (") + snoozeMin + (hi ? " मिनट)" : " min)"));
            snooze.setTextSize(15);
            snooze.setCornerRadius(dp(28));
            snooze.setTextColor(0xFFE2E8F0);
            snooze.setStrokeColor(ColorStateList.valueOf(0xFF334155));
            snooze.setPadding(0, dp(13), 0, dp(13));
            snooze.setOnClickListener(v -> { scheduleSnooze(snoozeMin); stopAll(); finish(); });
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
            lp.topMargin = dp(14);
            root.addView(snooze, lp);
        }

        setContentView(root);
    }

    private void launchDeviceUnlock(boolean hi, int authenticators) {
        try {
            BiometricPrompt prompt = new BiometricPrompt(this, ContextCompat.getMainExecutor(this),
                    new BiometricPrompt.AuthenticationCallback() {
                        @Override
                        public void onAuthenticationSucceeded(@NonNull BiometricPrompt.AuthenticationResult result) {
                            stopAll();
                            if (!BatteryInfo.read(AlarmActivity.this).charging) {
                                stopService(new Intent(AlarmActivity.this, BatteryMonitorService.class));
                            }
                            finish();
                        }
                        @Override
                        public void onAuthenticationFailed() {
                            wrongPinAttempts++;
                            int selfieLimit = Math.max(1, Prefs.get(AlarmActivity.this).getInt(Prefs.INTRUDER_WRONG_LIMIT, 2));
                            if (wrongPinAttempts >= selfieLimit) {
                                IntruderSelfieManager.captureSilently(AlarmActivity.this,
                                        "गलत बायोमेट्रिक / लॉक प्रयास", "Failed device unlock attempt");
                            }
                        }
                        @Override
                        public void onAuthenticationError(int errorCode, @NonNull CharSequence errString) {
                            Toast.makeText(AlarmActivity.this, errString, Toast.LENGTH_SHORT).show();
                        }
                    });
            BiometricPrompt.PromptInfo info = new BiometricPrompt.PromptInfo.Builder()
                    .setTitle(hi ? "चार्ज अलार्म अनलॉक करें" : "Unlock ChargeAlarm")
                    .setSubtitle(hi ? "अलार्म बंद करने के लिए फोन का फिंगरप्रिंट, फेस, पैटर्न या PIN उपयोग करें"
                            : "Use your phone fingerprint, face, pattern, or PIN to stop alarm")
                    .setAllowedAuthenticators(authenticators)
                    .build();
            prompt.authenticate(info);
        } catch (Exception e) {
            Toast.makeText(this, hi ? "डिवाइस लॉक उपलब्ध नहीं है, बैकअप PIN डालें" : "Device lock unavailable, use backup PIN", Toast.LENGTH_SHORT).show();
        }
    }

    private void startVoiceAnnouncement() {
        int aMode = Prefs.getAlertMode(this, type);
        if (aMode == Prefs.ALERT_MODE_ALARM_ONLY) return;
        if (aMode != Prefs.ALERT_MODE_TTS_ONLY && !Prefs.get(this).getBoolean(Prefs.VOICE_ANNOUNCE_ENABLED, true)) return;
        final boolean isSecurity = "theft".equals(type) || "motion".equals(type);
        tts = new TextToSpeech(getApplicationContext(), status -> {
            if (isFinishing() || isDestroyed()) {
                try { if (tts != null) { tts.stop(); tts.shutdown(); tts = null; } } catch (Exception ignored) {}
                return;
            }
            if (status == TextToSpeech.SUCCESS && tts != null) {
                VoiceAnnouncer.applySettings(this, tts);
                try {
                    tts.setAudioAttributes(new AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_ALARM)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                            .build());
                } catch (Exception ignored) {}
                final String msg = VoiceAnnouncer.alarmSpokenText(this, type, value);
                final Bundle params = new Bundle();
                params.putInt(TextToSpeech.Engine.KEY_PARAM_STREAM, AudioManager.STREAM_ALARM);
                params.putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, safePreviewVol ? Math.min(0.38f, Prefs.getEffectiveVoiceVolumeFloat(AlarmActivity.this)) : Prefs.getEffectiveVoiceVolumeFloat(AlarmActivity.this));
                if (player != null) {
                    try {
                        tts.setOnUtteranceProgressListener(new android.speech.tts.UtteranceProgressListener() {
                            @Override public void onStart(String utteranceId) {
                                ttsDucking = true;
                                try { if (player != null) player.setVolume(volume * 0.28f, volume * 0.28f); } catch (Exception ignored) {}
                            }
                            @Override public void onDone(String utteranceId) {
                                ttsDucking = false;
                                try { if (player != null) player.setVolume(volume, volume); } catch (Exception ignored) {}
                            }
                            @Override public void onError(String utteranceId) {
                                ttsDucking = false;
                                try { if (player != null) player.setVolume(volume, volume); } catch (Exception ignored) {}
                            }
                        });
                    } catch (Exception ignored) {}
                }
                tts.speak(msg, TextToSpeech.QUEUE_FLUSH, params, "charge_alarm_tts");
                if (isSecurity) {
                    Runnable repeatTts = new Runnable() {
                        @Override public void run() {
                            if (tts != null && !isFinishing() && !isDestroyed()) {
                                tts.speak(msg, TextToSpeech.QUEUE_FLUSH, params, "charge_alarm_tts_rep");
                                long repMs = Math.max(4, Math.min(20, Prefs.get(AlarmActivity.this).getInt(Prefs.SECURITY_TTS_REPEAT_SEC, 7))) * 1000L;
                                handler.postDelayed(this, repMs);
                            }
                        }
                    };
                    long initRepMs = Math.max(4, Math.min(20, Prefs.get(AlarmActivity.this).getInt(Prefs.SECURITY_TTS_REPEAT_SEC, 7))) * 1000L;
                    handler.postDelayed(repeatTts, initRepMs);
                }
            }
        });
    }

    private void startAlarmSound() {
        if (Prefs.getAlertMode(this, type) == Prefs.ALERT_MODE_TTS_ONLY) return;
        try {
            boolean forceSpeaker = Prefs.get(this).getBoolean(Prefs.FORCE_SPEAKER_ENABLED, true);
            AudioManager am = (AudioManager) getSystemService(Context.AUDIO_SERVICE);
            boolean thermalBoost = "temp".equals(type) && Prefs.get(this).getBoolean(Prefs.THERMAL_FORCE_MAX_VOL, true);
            if (!safePreviewVol && am != null && (thermalBoost || Prefs.get(this).getBoolean(Prefs.OVERRIDE_SILENT_MODE, true))) {
                am.setStreamVolume(AudioManager.STREAM_ALARM,
                        am.getStreamMaxVolume(AudioManager.STREAM_ALARM), 0);
            }

            String customUri = Prefs.get(this).getString(Prefs.ALARM_RINGTONE_URI, "");
            Uri uri = (customUri != null && !customUri.isEmpty())
                    ? Uri.parse(customUri)
                    : RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM);
            if (uri == null) uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION);

            player = new MediaPlayer();
            try {
                player.setDataSource(this, uri);
            } catch (Exception uriErr) {
                Uri fallback = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM);
                if (fallback == null) fallback = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION);
                if (fallback != null) player.setDataSource(this, fallback);
                else throw uriErr;
            }
            player.setAudioAttributes(new AudioAttributes.Builder()
                    .setUsage(forceSpeaker ? AudioAttributes.USAGE_ALARM : AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build());
            player.setLooping(true);

            final float maxCap = safePreviewVol ? 0.35f : 1.0f;
            boolean rising = !safePreviewVol && Prefs.get(this).getBoolean(Prefs.RISING_VOLUME, true);
            if (rising) {
                player.setVolume(volume, volume);
                volumeUp = new Runnable() {
                    @Override public void run() {
                        volume = Math.min(maxCap, volume + 0.1f);
                        float applied = ttsDucking ? (volume * 0.28f) : volume;
                        try { if (player != null) player.setVolume(applied, applied); } catch (Exception ignored) {}
                        if (volume < maxCap) handler.postDelayed(this, 2000);
                    }
                };
                handler.postDelayed(volumeUp, 2000);
            } else if (safePreviewVol) {
                volume = maxCap;
                player.setVolume(maxCap, maxCap);
            }
            player.prepare();
            player.start();
        } catch (Exception e) { e.printStackTrace(); }
    }

    private void startVibration() {
        if (!Prefs.get(this).getBoolean(Prefs.VIBRATE_ENABLED, true)) return;
        long[] pattern = Prefs.getVibrationPattern(this);
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            VibratorManager vm = (VibratorManager) getSystemService(VIBRATOR_MANAGER_SERVICE);
            vibrator = (vm != null) ? vm.getDefaultVibrator() : null;
        } else {
            vibrator = (Vibrator) getSystemService(VIBRATOR_SERVICE);
        }
        if (vibrator == null) return;
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
            vibrator.vibrate(VibrationEffect.createWaveform(pattern, 0));
        else vibrator.vibrate(pattern, 0);
    }

    private void startFlashlight() {
        if (!Prefs.get(this).getBoolean(Prefs.FLASHLIGHT_ENABLED, false)) return;
        try {
            cameraManager = (CameraManager) getSystemService(Context.CAMERA_SERVICE);
            cameraId = cameraManager.getCameraIdList()[0];
            torchBlink = new Runnable() {
                @Override public void run() {
                    try {
                        torchOn = !torchOn;
                        cameraManager.setTorchMode(cameraId, torchOn);
                    } catch (Exception ignored) {}
                    handler.postDelayed(this, 500);
                }
            };
            handler.post(torchBlink);
        } catch (Exception ignored) {}
    }

    private void scheduleAutoStop() {
        int seconds = Prefs.get(this).getInt(Prefs.AUTO_STOP_SECONDS, 120);
        if (seconds <= 0) return;
        autoStop = () -> { stopAll(); finish(); };
        handler.postDelayed(autoStop, seconds * 1000L);
    }

    private void scheduleSnooze(int minutes) {
        AlarmManager am = (AlarmManager) getSystemService(Context.ALARM_SERVICE);
        if (am == null) return;
        Intent i = new Intent(this, SnoozeReceiver.class);
        i.putExtra("percent", value);
        i.putExtra("type", type);
        PendingIntent pi = PendingIntent.getBroadcast(this, 7, i,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
        long at = System.currentTimeMillis() + minutes * 60000L;
        try { am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi); }
        catch (Exception e) { am.set(AlarmManager.RTC_WAKEUP, at, pi); }
    }

    private void stopAll() {
        try {
            Intent stopSvc = new Intent(this, BatteryMonitorService.class);
            stopSvc.setAction(BatteryMonitorService.ACTION_STOP_ALARM);
            startService(stopSvc);
        } catch (Exception ignored) {}
        try { if (alarmWakeLock != null && alarmWakeLock.isHeld()) alarmWakeLock.release(); } catch (Exception ignored) {}
        handler.removeCallbacksAndMessages(null);
        try { if (player != null) { player.stop(); player.release(); player = null; } } catch (Exception ignored) {}
        try { if (vibrator != null) vibrator.cancel(); } catch (Exception ignored) {}
        try { if (cameraManager != null && cameraId != null) cameraManager.setTorchMode(cameraId, false); } catch (Exception ignored) {}
        try { if (tts != null) { tts.stop(); tts.shutdown(); tts = null; } } catch (Exception ignored) {}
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
    }
}
