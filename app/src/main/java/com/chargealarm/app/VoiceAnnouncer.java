package com.chargealarm.app;

import android.content.Context;
import android.content.SharedPreferences;
import android.media.AudioAttributes;
import android.os.Handler;
import android.os.Looper;
import android.os.PowerManager;
import android.speech.tts.TextToSpeech;
import android.speech.tts.UtteranceProgressListener;
import android.speech.tts.Voice;

import java.util.Locale;
import java.util.Set;

public class VoiceAnnouncer {

    private static volatile TextToSpeech activeEngine;
    private static volatile android.media.AudioManager activeAudioManager;
    private static volatile android.media.AudioFocusRequest activeDuckRequest;
    private static volatile long speakSessionId = 0L;
    private static final Handler activeHandler = new Handler(Looper.getMainLooper());

    public static void stopSpeaking() {
        speakSessionId++;
        try { activeHandler.removeCallbacksAndMessages(null); } catch (Exception ignored) {}
        TextToSpeech eng = activeEngine;
        activeEngine = null;
        if (eng != null) {
            safeShutdown(eng);
        }
    }

    public static void applySettings(Context ctx, TextToSpeech engine) {
        if (ctx == null || engine == null) return;
        SharedPreferences p = Prefs.get(ctx);
        boolean hi = Prefs.isHindi(ctx);

        Locale loc = hi ? new Locale("hi", "IN") : Locale.US;
        int res = engine.setLanguage(loc);
        if (res == TextToSpeech.LANG_MISSING_DATA || res == TextToSpeech.LANG_NOT_SUPPORTED) {
            engine.setLanguage(Locale.US);
        }

        // Apply saved custom voice if selected
        String savedVoice = p.getString(Prefs.TTS_VOICE_NAME, "");
        if (savedVoice != null && !savedVoice.isEmpty()) {
            try {
                Set<Voice> voices = engine.getVoices();
                if (voices != null) {
                    for (Voice v : voices) {
                        if (savedVoice.equals(v.getName())) {
                            engine.setVoice(v);
                            break;
                        }
                    }
                }
            } catch (Exception ignored) {}
        }

        float speed = Math.max(0.5f, Math.min(2.0f, p.getInt(Prefs.TTS_SPEED_PCT, 100) / 100f));
        float pitch = Math.max(0.5f, Math.min(2.0f, p.getInt(Prefs.TTS_PITCH_PCT, 100) / 100f));
        engine.setSpeechRate(speed);
        engine.setPitch(pitch);

        boolean forceSpeaker = p.getBoolean(Prefs.FORCE_SPEAKER_ENABLED, true);
        engine.setAudioAttributes(new AudioAttributes.Builder()
                .setUsage(forceSpeaker ? AudioAttributes.USAGE_ALARM : AudioAttributes.USAGE_MEDIA)
                .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                .build());
    }

    public static void speakOnce(Context context, String text) {
        if (context == null || text == null || text.isEmpty()) return;
        if (Prefs.shouldSilenceForCall(context)) return;
        if (Prefs.get(context).getBoolean(Prefs.SESSION_MUTED, false)) return;
        if (!Prefs.get(context).getBoolean(Prefs.VOICE_ANNOUNCE_ENABLED, true)) return;
        if (Prefs.isMediaPlaying(context) && Prefs.get(context).getInt(Prefs.MEDIA_AUDIO_MODE, 0) == 1) {
            return; // Media Guard: Silent Notification Only
        }
        speakForce(context, text);
    }

    public static void speakForce(Context context, String text) {
        try {
            PowerManager pm = (PowerManager) context.getApplicationContext().getSystemService(Context.POWER_SERVICE);
            if (pm != null) {
                PowerManager.WakeLock wl = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "ChargeAlarm:TTSWakeLock");
                wl.setReferenceCounted(false);
                wl.acquire(12_000L);
            }
        } catch (Exception ignored) {}
        if (context == null || text == null || text.isEmpty()) return;
        stopSpeaking();
        final long mySession = ++speakSessionId;
        final Context appCtx = context.getApplicationContext();
        final TextToSpeech[] holder = new TextToSpeech[1];

        holder[0] = new TextToSpeech(appCtx, status -> {
            TextToSpeech engine = holder[0];
            if (mySession != speakSessionId) {
                safeShutdown(engine);
                return;
            }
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
                try {
                    if (Prefs.isMediaPlaying(appCtx) && Prefs.get(appCtx).getInt(Prefs.MEDIA_AUDIO_MODE, 0) == 0) {
                        android.media.AudioManager am = (android.media.AudioManager) appCtx.getSystemService(Context.AUDIO_SERVICE);
                        if (am != null) {
                            activeAudioManager = am;
                            if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
                                android.media.AudioFocusRequest req = new android.media.AudioFocusRequest.Builder(
                                        android.media.AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK)
                                        .setAudioAttributes(new AudioAttributes.Builder()
                                                .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                                                .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build())
                                        .build();
                                activeDuckRequest = req;
                                am.requestAudioFocus(req);
                            }
                        }
                    }
                } catch (Throwable ignored) {}
                engine.speak(text, TextToSpeech.QUEUE_FLUSH, volumeBundle(appCtx), "ca_once_" + System.currentTimeMillis());
                activeHandler.postDelayed(() -> {
                    if (activeEngine == engine) activeEngine = null;
                    safeShutdown(engine);
                }, 10000);
            } else {
                if (activeEngine == engine) activeEngine = null;
                safeShutdown(engine);
            }
        });
    }
    private static android.os.Bundle volumeBundle(Context c) {
        android.os.Bundle b = new android.os.Bundle();
        b.putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, Prefs.getVoiceVolumeFloat(c));
        return b;
    }
    
    private static void safeShutdown(TextToSpeech engine) {
        try {
            if (activeAudioManager != null && activeDuckRequest != null
                    && android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
                activeAudioManager.abandonAudioFocusRequest(activeDuckRequest);
                activeDuckRequest = null;
            }
        } catch (Throwable ignored) {}
        try {
            if (engine != null) {
                engine.stop();
                engine.shutdown();
            }
        } catch (Exception ignored) {}
    }

    private static String withGreeting(Context c, String msg) {
        if (c == null || msg == null) return msg;
        String g = Prefs.formatUserGreeting(c);
        if (g.isEmpty()) return msg;
        return g + ", " + msg;
    }

    public static String connectedText(Context c, int etaTarget, int targetPct, int etaFull) {
        String base = connectedTextBody(c, etaTarget, targetPct, etaFull);
        if (c != null && Prefs.get(c).getBoolean(Prefs.PROFILE_PERSONAL_VOICE, true)) {
            String custom = Prefs.get(c).getString(Prefs.CUSTOM_PLUG_GREETING, "").trim();
            if (!custom.isEmpty()) return withGreeting(c, custom);
        }
        return withGreeting(c, base);
    }

    private static String connectedTextBody(Context c, int etaTarget, int targetPct, int etaFull) {
        if (Prefs.isHindi(c)) {
            String base = "नमस्ते, आपका चार्जर जुड़ गया है। अब बैटरी चार्ज हो रही है।";
            if (etaTarget > 0) base += " " + targetPct + " प्रतिशत तक लगभग " + etaTarget + " मिनट लगेंगे।";
            else if (etaFull > 0) base += " फुल चार्ज होने में लगभग " + etaFull + " मिनट लगेंगे।";
            return base;
        }
        String base = "Hello, your charger is connected. Charging has started.";
        if (etaTarget > 0) base += " Estimated time to " + targetPct + " percent is about " + etaTarget + " minutes.";
        else if (etaFull > 0) base += " Estimated time to full charge is about " + etaFull + " minutes.";
        return base;
    }

    public static String disconnectedText(Context c) {
        if (c != null && Prefs.get(c).getBoolean(Prefs.PROFILE_PERSONAL_VOICE, true)) {
            String custom = Prefs.get(c).getString(Prefs.CUSTOM_UNPLUG_GREETING, "").trim();
            if (!custom.isEmpty()) return withGreeting(c, custom);
        }
        return withGreeting(c, Prefs.isHindi(c)
                ? "चार्जर हटा दिया गया है, चार्जिंग बंद हो गई है।"
                : "Charger disconnected. Charging has stopped.");
    }

    public static String cooldownText(Context c) {
        return withGreeting(c, Prefs.isHindi(c)
                ? "अब आपका फोन सामान्य तापमान पर आ गया है, चार्जिंग सुरक्षित रूप से चल रही है।"
                : "Your phone has cooled down to a safe temperature. Charging is continuing safely.");
    }

    public static String repeatReminderText(Context c, int pct) {
        return withGreeting(c, Prefs.isHindi(c)
                ? ("कृपया ध्यान दें, बैटरी " + pct + " प्रतिशत तक चार्ज हो चुकी है। सुरक्षित रहने के लिए कृपया चार्जर हटा लें।")
                : ("Gentle reminder: battery is at " + pct + " percent. Please unplug your charger."));
    }

    public static String testVoiceSample(Context c) {
        return Prefs.isHindi(c)
                ? "नमस्ते! यह चार्ज अलार्म की चुनी हुई हिंदी आवाज़ है। आपकी बैटरी की सुरक्षा के लिए मैं तैयार हूँ।"
                : "Hello! This is your selected ChargeAlarm voice. Ready to protect your battery.";
    }

    public static String lowBatteryText(Context c, int pct) {
        return withGreeting(c, Prefs.isHindi(c)
                ? ("कृपया ध्यान दें, बैटरी कम होकर " + pct + " प्रतिशत रह गई है, कृपया फोन को चार्ज पर लगा लें।")
                : ("Attention please, battery has dropped to " + pct + " percent. Please connect your charger."));
    }

    public static String standbyDrainText(Context c, int dropPct) {
        return withGreeting(c, Prefs.isHindi(c)
                ? ("कृपया ध्यान दें, स्क्रीन बंद होने पर बैटरी अचानक " + dropPct + " प्रतिशत घट गई है। कृपया फोन की जाँच करें या चार्ज पर लगा लें।")
                : ("Attention please, abnormal standby drain of " + dropPct + " percent detected."));
    }

    public static String alarmSpokenText(Context c, String type, int value) {
        return withGreeting(c, alarmSpokenBody(c, type, value));
    }

    private static String alarmSpokenBody(Context c, String type, int value) {
        if (Prefs.isHindi(c)) {
            switch (type) {
                case "full": return "कृपया ध्यान दें, बैटरी पूरी हो गई है, सुरक्षित रहने के लिए चार्जर हटा लें।";
                case "over": return "कृपया ध्यान दें, बैटरी " + value + " प्रतिशत से ज़्यादा ओवरचार्ज हो रही है, कृपया चार्जर हटा लें।";
                case "temp": return "आपका ध्यान चाहते हैं, बैटरी गर्म हो रही है, कृपया जाँच लें।";
                case "theft": return "सावधान! आपका चार्जर हटा दिया गया है। कृपया तुरंत जाँच करें।";
                case "motion": return "सावधान! किसी ने आपका फोन हिलाया है। कृपया तुरंत जाँच करें।";
                case "night_limit": return "कृपया ध्यान दें, स्मार्ट नाइट चार्जिंग सीमा " + value + " प्रतिशत तक पहुँच गई है। कृपया चार्ज बंद कर दें।";
                case "milestone": return "बैटरी आपके कस्टम स्तर, " + value + " प्रतिशत तक पहुँच गई है।";
                case "low": return "कृपया ध्यान दें, बैटरी कम होकर " + value + " प्रतिशत रह गई है, कृपया फोन को चार्ज पर लगा लें।";
                case "test": return testVoiceSample(c);
                default: return "बैटरी आपके निर्धारित स्तर, " + value + " प्रतिशत तक पहुँच गई है। कृपया चार्ज बंद कर दें।";
            }
        }
        switch (type) {
            case "full": return "Attention please, your battery is full. Please unplug the charger to stay safe.";
            case "over": return "Attention please, your battery is overcharging past " + value + " percent. Please unplug the charger.";
            case "temp": return "Attention please, your battery is getting warm. Please check your phone.";
            case "theft": return "Alert! Your charger has been unplugged.";
            case "motion": return "Alert! Someone moved your phone while charging.";
            case "night_limit": return "Attention please, smart night charging limit of " + value + " percent reached. Please turn off charging.";
            case "milestone": return "Battery reached your custom alert level of " + value + " percent.";
            case "low": return "Attention please, battery has dropped to " + value + " percent. Please connect your charger.";
            case "test": return testVoiceSample(c);
            default: return "Battery reached your target level of " + value + " percent. Please turn off charging.";
        }
    }
}
