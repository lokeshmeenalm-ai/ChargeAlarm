package com.chargealarm.app;

import android.content.Context;
import android.media.AudioAttributes;
import android.os.Handler;
import android.os.Looper;
import android.speech.tts.TextToSpeech;
import android.speech.tts.UtteranceProgressListener;

import java.util.Locale;

public class VoiceAnnouncer {

    public static void speakOnce(Context context, String text) {
        if (context == null || text == null || text.isEmpty()) return;
        if (!Prefs.get(context).getBoolean(Prefs.VOICE_ANNOUNCE_ENABLED, true)) return;

        final Context appCtx = context.getApplicationContext();
        final boolean hi = Prefs.isHindi(appCtx);
        final TextToSpeech[] holder = new TextToSpeech[1];
        final Handler h = new Handler(Looper.getMainLooper());

        holder[0] = new TextToSpeech(appCtx, status -> {
            TextToSpeech engine = holder[0];
            if (status == TextToSpeech.SUCCESS && engine != null) {
                Locale loc = hi ? new Locale("hi", "IN") : Locale.US;
                int res = engine.setLanguage(loc);
                if (res == TextToSpeech.LANG_MISSING_DATA || res == TextToSpeech.LANG_NOT_SUPPORTED) {
                    engine.setLanguage(Locale.US);
                }
                engine.setAudioAttributes(new AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                        .build());
                engine.setOnUtteranceProgressListener(new UtteranceProgressListener() {
                    @Override public void onStart(String utteranceId) {}
                    @Override public void onDone(String utteranceId) { safeShutdown(engine); }
                    @Override public void onError(String utteranceId) { safeShutdown(engine); }
                });
                engine.speak(text, TextToSpeech.QUEUE_FLUSH, null, "ca_once_" + System.currentTimeMillis());
                h.postDelayed(() -> safeShutdown(engine), 9000);
            } else {
                safeShutdown(engine);
            }
        });
    }

    private static void safeShutdown(TextToSpeech engine) {
        try {
            if (engine != null) {
                engine.stop();
                engine.shutdown();
            }
        } catch (Exception ignored) {}
    }

    public static String connectedText(Context c, int etaMinutes) {
        if (Prefs.isHindi(c)) {
            String base = "नमस्ते, आपका चार्जर जुड़ गया है। अब बैटरी चार्ज हो रही है।";
            if (etaMinutes > 0) {
                base += " फुल चार्ज होने में लगभग " + etaMinutes + " मिनट लगेंगे।";
            }
            return base;
        }
        String base = "Hello, your charger is connected. Charging has started.";
        if (etaMinutes > 0) base += " Estimated time to full charge is about " + etaMinutes + " minutes.";
        return base;
    }

    public static String disconnectedText(Context c) {
        if (Prefs.isHindi(c)) {
            return "चार्जर हटा दिया गया है, चार्जिंग बंद हो गई है।";
        }
        return "Charger disconnected. Charging has stopped.";
    }

    public static String lowBatteryText(Context c, int pct) {
        if (Prefs.isHindi(c)) {
            return "कृपया ध्यान दें, बैटरी कम होकर " + pct + " प्रतिशत रह गई है, कृपया फोन को चार्ज पर लगा लें।";
        }
        return "Attention please, battery has dropped to " + pct + " percent. Please connect your charger.";
    }

    public static String standbyDrainText(Context c, int dropPct) {
        if (Prefs.isHindi(c)) {
            return "कृपया ध्यान दें, स्क्रीन बंद होने पर बैटरी अचानक " + dropPct + " प्रतिशत घट गई है। कृपया फोन की जाँच करें या चार्ज पर लगा लें।";
        }
        return "Attention please, abnormal standby drain of " + dropPct + " percent detected. Please check your phone.";
    }

    public static String alarmSpokenText(Context c, String type, int value) {
        if (Prefs.isHindi(c)) {
            switch (type) {
                case "full":
                    return "कृपया ध्यान दें, बैटरी पूरी हो गई है, सुरक्षित रहने के लिए चार्जर हटा लें।";
                case "over":
                    return "कृपया ध्यान दें, बैटरी " + value + " प्रतिशत से ज़्यादा ओवरचार्ज हो रही है, कृपया चार्जर हटा लें।";
                case "temp":
                    return "आपका ध्यान चाहते हैं, बैटरी गर्म हो रही है, कृपया जाँच लें।";
                case "theft":
                    return "सावधान! आपका चार्जर हटा दिया गया है। कृपया तुरंत जाँच करें।";
                case "motion":
                    return "सावधान! किसी ने आपका फोन हिलाया है। कृपया तुरंत जाँच करें।";
                case "night_limit":
                    return "कृपया ध्यान दें, स्मार्ट नाइट चार्जिंग सीमा " + value + " प्रतिशत तक पहुँच गई है। कृपया चार्जर बंद कर दें।";
                case "milestone":
                    return "बैटरी आपके कस्टम स्तर, " + value + " प्रतिशत तक पहुँच गई है।";
                case "low":
                    return lowBatteryText(c, value);
                case "test":
                    return "नमस्ते, यह चार्ज अलार्म का सम्मानजनक वॉयस टेस्ट है। अभी बैटरी " + value + " प्रतिशत है।";
                default:
                    return "बैटरी आपके निर्धारित स्तर, " + value + " प्रतिशत तक पहुँच गई है। कृपया चार्ज बंद कर दें।";
            }
        }
        switch (type) {
            case "full": return "Attention please, your battery is completely full. Please unplug the charger to stay safe.";
            case "temp": return "Attention please, your battery is getting warm. Please check your phone.";
            case "theft": return "Alert! Your charger has been unplugged.";
            case "motion": return "Alert! Someone moved your phone while charging.";
            case "low": return lowBatteryText(c, value);
            default: return "Your battery has reached your target level of " + value + " percent. Please turn off charging.";
        }
    }
}
