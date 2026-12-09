package com.chargealarm.app;

import android.content.Context;
import android.os.Bundle;
import android.speech.tts.TextToSpeech;

public final class VoiceGuideManager {

    private static TextToSpeech guideTts;

    private VoiceGuideManager() {}

    public static boolean isEnabled(Context ctx) {
        return Prefs.get(ctx).getBoolean(Prefs.GUIDED_MODE_ENABLED, false);
    }

    public static void speak(Context ctx, String textHi, String textEn) {
        if (ctx == null || !isEnabled(ctx)) return;
        speakNow(ctx, Prefs.isHindi(ctx) ? textHi : textEn);
    }

    public static void speakFullTutorial(Context ctx) {
        if (ctx == null) return;
        String hi = "नमस्ते! चार्ज अलार्म गाइड में आपका स्वागत है। "
                + "यह ऐप ज़ीरो-रैम नियम पर चलता है, यानी बिना चार्जर के बैकग्राउंड में कोई सर्विस नहीं चलती। "
                + "मॉनिटर टैब पर आपको बैटरी प्रतिशत, तापमान, वोल्टेज, टारगेट व फुल चार्ज का समय और एक्टिव स्टेटस डैशबोर्ड दिखता है। "
                + "अलार्म टैब में आप टारगेट अलार्म, 100 प्रतिशत फुल चार्ज, कस्टम प्रतिशत अलर्ट और साउंड या वॉइस प्रकार चुन सकते हैं। "
                + "सुरक्षा टैब में मोशन सेंसर सेंसिटिविटी, एंटी-थेफ्ट ग्रेस पीरियड, लॉक-ओनली गार्ड, फोन के फिंगरप्रिंट लॉक से अनलॉक और इंट्रूडर सेल्फी मिलती है, जो सीधे गैलरी में सेव होती है। "
                + "हिस्ट्री टैब अब दो भागों में है: चार्जिंग सेशन और डिटेक्शन व सुरक्षा अलर्ट। "
                + "सेटिंग्स टैब में आप प्रोफ़ाइल फ़ोटो, नाम, कस्टम चार्जिंग संदेश, 6 कलर पैलेट और प्योर ब्लैक AMOLED डार्क मोड चुन सकते हैं।";
        String en = "Welcome to the ChargeAlarm Voice Guide. "
                + "This app follows a strict Zero-RAM rule, meaning no background service runs while unplugged. "
                + "The Monitor tab shows live battery stats, dual ETA, and the Active Status Dashboard. "
                + "The Alarms tab lets you configure target, full 100 percent, and custom percentage alerts with sound or voice mode. "
                + "The Safety tab includes Motion Sensitivity, Anti-Theft Grace Period, Lock-Only Guard, Phone Lock unlock, and Intruder Selfie saved locally to Gallery. "
                + "The History tab is now split into two sections: Charging Sessions and Detection & Security Alerts. "
                + "In Settings, you can set a Profile Photo, custom charging messages, 6 color palettes, and Pure Black AMOLED dark mode.";
        speakNow(ctx, Prefs.isHindi(ctx) ? hi : en);
    }

    public static void speakTabGuide(Context ctx, int tabId) {
        if (!isEnabled(ctx)) return;
        if (tabId == R.id.nav_monitor) {
            speak(ctx,
                    "मॉनिटर टैब। यहाँ लाइव चार्जिंग स्पीड, टारगेट और 100 प्रतिशत का समय, और एक्टिव स्टेटस डैशबोर्ड दिखता है।",
                    "Monitor tab. View live charging speed, dual ETA, and your Active Status Dashboard.");
        } else if (tabId == R.id.nav_alarms) {
            speak(ctx,
                    "अलार्म टैब। यहाँ आप टारगेट प्रतिशत, 100 प्रतिशत फुल चार्ज, क्वाइट आवर्स और कस्टम प्रतिशत अलर्ट सेट कर सकते हैं।",
                    "Alarms tab. Configure target percent, 100 percent full alarm, quiet hours, and custom level alerts.");
        } else if (tabId == R.id.nav_safety) {
            speak(ctx,
                    "सुरक्षा टैब। यहाँ मोशन सेंसर सेंसिटिविटी, एंटी-थेफ्ट ग्रेस पीरियड, केवल लॉक रहने पर अलार्म, और इंट्रूडर सेल्फी की सेटिंग्स हैं।",
                    "Safety tab. Manage motion sensitivity, anti-theft grace period, lock-only guard, and intruder selfie.");
        } else if (tabId == R.id.nav_history) {
            speak(ctx,
                    "हिस्ट्री टैब। यहाँ साप्ताहिक बैटरी हेल्थ चार्ट, आइडल डिस्चार्ज रेट और 30 दिनों का मासिक विश्लेषण दिखता है।",
                    "History tab. View your weekly battery health chart, idle discharge rate, and 30-day monthly analysis.");
        } else if (tabId == R.id.nav_settings) {
            speak(ctx,
                    "सेटिंग्स टैब। यहाँ आप अपना नाम, संबोधन, गाइड मोड, थीम, और वॉइस सेटिंग्स बदल सकते हैं।",
                    "Settings tab. Customize your User Profile, Guided Mode, theme, and voice settings.");
        }
    }

    public static synchronized void speakNow(Context ctx, String text) {
        if (ctx == null || text == null || text.trim().isEmpty()) return;
        final Context appCtx = ctx.getApplicationContext();
        stop();
        try {
            guideTts = new TextToSpeech(appCtx, status -> {
                if (status == TextToSpeech.SUCCESS && guideTts != null) {
                    VoiceAnnouncer.applySettings(appCtx, guideTts);
                    Bundle params = new Bundle();
                    params.putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, Prefs.getVoiceVolumeFloat(appCtx));
                    guideTts.speak(text, TextToSpeech.QUEUE_FLUSH, params, "charge_alarm_guide");
                }
            });
        } catch (Exception ignored) {}
    }

    public static synchronized void stop() {
        try {
            if (guideTts != null) {
                guideTts.stop();
                guideTts.shutdown();
                guideTts = null;
            }
        } catch (Exception ignored) {
            guideTts = null;
        }
    }
}
