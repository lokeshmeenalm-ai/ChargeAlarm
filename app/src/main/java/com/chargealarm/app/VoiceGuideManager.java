package com.chargealarm.app;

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
