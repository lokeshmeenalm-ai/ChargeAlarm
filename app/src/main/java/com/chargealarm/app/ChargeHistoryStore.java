package com.chargealarm.app;

import android.content.Context;
import android.content.SharedPreferences;

import org.json.JSONArray;
import org.json.JSONObject;

import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Date;
import java.util.List;
import java.util.Locale;

public class ChargeHistoryStore {
    private final SharedPreferences prefs;

    public ChargeHistoryStore(Context c) {
        prefs = c.getSharedPreferences("charge_history", Context.MODE_PRIVATE);
    }

    public void addSession(long start, long end, int startPct, int endPct, int peakTempC, String plug) {
        if (end <= start) return;
        if (prefs.getBoolean("ignore_tiny_sessions", true) && (endPct - startPct) < 2) return;
        try {
            JSONArray arr = new JSONArray(prefs.getString("sessions", "[]"));
            if (arr.length() > 0 && Math.abs(arr.getJSONObject(0).optLong("start", -1L) - start) < 5000L) return;
            JSONObject o = new JSONObject();
            o.put("start", start);
            o.put("end", end);
            o.put("sp", startPct);
            o.put("ep", endPct);
            o.put("pt", peakTempC);
            o.put("pl", plug != null ? plug : "AC");
            JSONArray out = new JSONArray();
            out.put(o);
            int maxKeep = Math.max(20, Math.min(100, prefs.getInt("history_max_sessions", 50))) - 1;
            for (int i = 0; i < arr.length() && i < maxKeep; i++) out.put(arr.get(i));
            prefs.edit().putString("sessions", out.toString()).apply();
        } catch (Exception ignored) {}
    }

    public void recordHealthSnapshot(int score, int tempC) {
        try {
            int clamped = Math.max(50, Math.min(100, score));
            String dayKey = new SimpleDateFormat("dd MMM", Locale.US).format(new Date());
            JSONArray arr = new JSONArray(prefs.getString("health_points", "[]"));
            JSONArray out = new JSONArray();
            boolean updated = false;
            for (int i = 0; i < arr.length(); i++) {
                JSONObject o = arr.getJSONObject(i);
                if (dayKey.equals(o.optString("d"))) {
                    o.put("s", clamped);
                    o.put("t", tempC);
                    updated = true;
                }
                out.put(o);
            }
            if (!updated) {
                JSONObject n = new JSONObject();
                n.put("d", dayKey);
                n.put("s", clamped);
                n.put("t", tempC);
                out.put(n);
            }
            JSONArray trimmed = new JSONArray();
            int start = Math.max(0, out.length() - 7);
            for (int i = start; i < out.length(); i++) trimmed.put(out.get(i));
            prefs.edit().putString("health_points", trimmed.toString()).apply();
        } catch (Exception ignored) {}
    }

    public List<String> getHealthLabels() {
        List<String> labels = new ArrayList<>();
        try {
            JSONArray arr = new JSONArray(prefs.getString("health_points", "[]"));
            for (int i = 0; i < arr.length(); i++) {
                labels.add(arr.getJSONObject(i).optString("d", "D" + (i + 1)));
            }
        } catch (Exception ignored) {}
        return labels;
    }

    public List<Integer> getHealthScores() {
        List<Integer> scores = new ArrayList<>();
        try {
            JSONArray arr = new JSONArray(prefs.getString("health_points", "[]"));
            for (int i = 0; i < arr.length(); i++) {
                scores.add(arr.getJSONObject(i).optInt("s", 95));
            }
        } catch (Exception ignored) {}
        return scores;
    }

    public String generateSmartAdvice(Context c) {
        boolean hi = Prefs.isHindi(c);
        try {
            JSONArray arr = new JSONArray(prefs.getString("sessions", "[]"));
            if (arr.length() == 0) {
                return hi
                        ? "• अभी चार्जिंग डेटा कम है। 2–3 सेशन पूरे होने पर यहाँ आपकी आदतों के अनुसार स्मार्ट सुझाव दिखेंगे।\n• टिप: बैटरी की लंबी उम्र के लिए 20% से 85% के बीच चार्ज करना सबसे बेहतर होता है।"
                        : "• Not enough sessions yet. Complete 2–3 charges for personalized insights.\n• Tip: Keeping battery between 20% and 85% maximizes long-term health.";
            }
            int fullCount = 0, hotCount = 0, shortCount = 0, deepDischarge = 0;
            for (int i = 0; i < arr.length() && i < 15; i++) {
                JSONObject o = arr.getJSONObject(i);
                int sp = o.optInt("sp", 50);
                int ep = o.optInt("ep", 80);
                int pt = o.optInt("pt", 34);
                long mins = Math.max(0, (o.optLong("end") - o.optLong("start")) / 60000);
                if (ep >= 98 || mins >= 180) fullCount++;
                if (pt >= 42) hotCount++;
                if (ep - sp > 0 && ep - sp < 18) shortCount++;
                if (sp <= 12) deepDischarge++;
            }
            StringBuilder sb = new StringBuilder();
            if (fullCount >= 2) {
                sb.append(hi
                        ? "• रात भर या बार-बार 100% तक चार्ज करने से बैटरी पर तनाव पड़ता है। टारगेट 80%–85% और 'स्मार्ट नाइट लिमिट' चालू रखें।\n"
                        : "• Frequent 100% or overnight charges increase battery wear. Set target to 80%–85% and enable Smart Night Limit.\n");
            }
            if (hotCount >= 1) {
                sb.append(hi
                        ? "• चार्जिंग के दौरान तापमान 42°C+ गया है। तेज़ चार्जिंग के समय मोटा बैक कवर हटा दें और फोन इस्तेमाल न करें।\n"
                        : "• High charging temperatures (42°C+) detected. Remove thick cases and avoid heavy use while charging.\n");
            }
            if (shortCount >= 3) {
                sb.append(hi
                        ? "• आप बार-बार कम समय के लिए चार्जर लगा रहे हैं। नियमित चार्जिंग शेड्यूल से बैटरी हेल्थ बेहतर रहती है।\n"
                        : "• Frequent short top-ups detected. Using the Smart Charging Scheduler keeps cycles healthier.\n");
            }
            if (deepDischarge >= 2) {
                sb.append(hi
                        ? "• बैटरी कई बार 12% से नीचे गई है। 'लो बैटरी अलर्ट' 15%–20% पर सेट रखें।\n"
                        : "• Battery dropped below 12% multiple times. Keep Low Battery Alert enabled at 15%–20%.\n");
            }
            if (sb.length() == 0) {
                sb.append(hi
                        ? "• बहुत बढ़िया! आपकी चार्जिंग आदतें और बैटरी का तापमान बिल्कुल सुरक्षित दायरे में हैं। इसी तरह 20%–85% नियम बनाए रखें।"
                        : "• Great job! Your charging habits and temperatures are in the optimal healthy range.");
            }
            return sb.toString().trim();
        } catch (Exception e) {
            return hi ? "• बैटरी की सेहत के लिए 20% से 85% के बीच चार्ज करें।" : "• Charge between 20% and 85% for optimal longevity.";
        }
    }

    public void clear() {
        prefs.edit().remove("sessions").apply();
    }

    public int count() {
        try {
            return new JSONArray(prefs.getString("sessions", "[]")).length();
        } catch (Exception e) {
            return 0;
        }
    }

    public int averageGain() {
        try {
            JSONArray arr = new JSONArray(prefs.getString("sessions", "[]"));
            if (arr.length() == 0) return 0;
            int total = 0;
            for (int i = 0; i < arr.length(); i++) {
                JSONObject o = arr.getJSONObject(i);
                total += Math.max(0, o.getInt("ep") - o.getInt("sp"));
            }
            return Math.round((float) total / arr.length());
        } catch (Exception e) {
            return 0;
        }
    }

    public int averageMinutes() {
        try {
            JSONArray arr = new JSONArray(prefs.getString("sessions", "[]"));
            if (arr.length() == 0) return 0;
            long total = 0;
            for (int i = 0; i < arr.length(); i++) {
                JSONObject o = arr.getJSONObject(i);
                total += Math.max(0, (o.getLong("end") - o.getLong("start")) / 60000);
            }
            return (int) Math.round((double) total / arr.length());
        } catch (Exception e) {
            return 0;
        }
    }

    public List<String> formatted() {
        List<String> list = new ArrayList<>();
        SimpleDateFormat sdf = new SimpleDateFormat("dd MMM, HH:mm", Locale.getDefault());
        try {
            JSONArray arr = new JSONArray(prefs.getString("sessions", "[]"));
            for (int i = 0; i < arr.length(); i++) {
                JSONObject o = arr.getJSONObject(i);
                long mins = Math.max(0, (o.getLong("end") - o.getLong("start")) / 60000);
                int sp = o.getInt("sp");
                int ep = o.getInt("ep");
                int gain = ep - sp;
                String gainStr = gain >= 0 ? ("+" + gain + "%") : (gain + "%");
                int pt = o.optInt("pt", 0);
                String ptStr = pt > 0 ? (" • Max " + pt + "°C") : "";
                list.add(sdf.format(new Date(o.getLong("start"))) + "\n"
                        + sp + "% → " + ep + "% (" + gainStr + ")  •  " + mins + " min" + ptStr);
            }
        } catch (Exception ignored) {}
        return list;
    }

    private static final String KEY_IDLE = "idle_records";

    public static final class MonthlySummary {
        public int sessionCount, avgStartPct, avgEndPct, avgGainPct, avgDurationMin, avgPeakTempC, overheatCount, acFastCount, usbCount, idleCount;
        public double latestIdleRate = -1.0, avgIdleRate = -1.0, bestIdleRate = -1.0, worstIdleRate = -1.0;
    }

    public void addIdleDischarge(long startMs, long endMs, int startPct, int endPct, double ratePerHour) {
        try {
            JSONArray oldArr = new JSONArray(prefs.getString(KEY_IDLE, "[]"));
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
            prefs.edit().putString(KEY_IDLE, newArr.toString()).apply();
        } catch (Exception ignored) {}
    }

    public MonthlySummary getMonthlySummary() {
        MonthlySummary ms = new MonthlySummary();
        long cutoff = System.currentTimeMillis() - 30L * 86_400_000L;
        try {
            JSONArray arr = new JSONArray(prefs.getString("sessions", "[]"));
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
            JSONArray iArr = new JSONArray(prefs.getString(KEY_IDLE, "[]"));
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
            JSONArray arr = new JSONArray(prefs.getString(KEY_IDLE, "[]"));
            for (int i = 0; i < Math.min(arr.length(), 8); i++) {
                JSONObject o = arr.optJSONObject(i);
                if (o == null) continue;
                long st = o.optLong("start", 0L), en = o.optLong("end", 0L);
                int sp = o.optInt("sp", 0), ep = o.optInt("ep", 0), drop = o.optInt("drop", Math.max(0, sp - ep));
                double rate = o.optDouble("rate", 0.0);
                long mins = Math.max(1L, (en - st) / 60000L);
                String dur = mins >= 60 ? String.format(Locale.US, "%dh %dm", mins / 60, mins % 60) : (mins + "m");
                out.add(fmt.format(new Date(en)) + "\n" + sp + "% → " + ep + "% (-" + drop + "% • " + dur
                        + (hi ? " अनप्लग • " + String.format(Locale.US, "%.2f%%/घंटा", rate)
                              : " unplugged • " + String.format(Locale.US, "%.2f%%/hr", rate)) + ")");
            }
        } catch (Exception ignored) {}
        return out;
    }


    private static final String KEY_ALERTS = "security_alerts";

    public void addSecurityAlert(String type, int batteryPct) {
        try {
            long nowMs = System.currentTimeMillis();
            String safeType = (type == null ? "alert" : type);
            JSONArray oldArr = new JSONArray(prefs.getString(KEY_ALERTS, "[]"));
            if (oldArr.length() > 0) {
                JSONObject last = oldArr.optJSONObject(0);
                if (last != null && safeType.equals(last.optString("type")) && Math.abs(nowMs - last.optLong("t", 0L)) < 3000L) {
                    return;
                }
            }
            JSONArray newArr = new JSONArray();
            JSONObject obj = new JSONObject();
            obj.put("t", nowMs);
            obj.put("type", type == null ? "alert" : type);
            obj.put("pct", batteryPct);
            newArr.put(obj);
            int limit = Math.min(oldArr.length(), 79);
            for (int i = 0; i < limit; i++) {
                newArr.put(oldArr.get(i));
            }
            prefs.edit().putString(KEY_ALERTS, newArr.toString()).apply();
        } catch (Exception ignored) {}
    }

    public int securityAlertCount() {
        try {
            return new JSONArray(prefs.getString(KEY_ALERTS, "[]")).length();
        } catch (Exception e) {
            return 0;
        }
    }

    public java.util.List<String> formattedSecurityAlerts(Context c) {
        java.util.List<String> out = new java.util.ArrayList<>();
        try {
            JSONArray arr = new JSONArray(prefs.getString(KEY_ALERTS, "[]"));
            boolean hi = Prefs.isHindi(c);
            java.text.SimpleDateFormat sdf = new java.text.SimpleDateFormat("dd MMM, hh:mm a", java.util.Locale.getDefault());
            for (int i = 0; i < arr.length(); i++) {
                JSONObject o = arr.getJSONObject(i);
                long ts = o.optLong("t", 0L);
                String type = o.optString("type", "alert");
                int pct = o.optInt("pct", -1);
                String label;
                if ("motion".equals(type)) {
                    label = hi ? "मोशन डिटेक्शन अलर्ट (फोन हिलाया गया)" : "Motion Detection Alert (Phone moved)";
                } else if ("theft".equals(type)) {
                    label = hi ? "एंटी-थेफ्ट अलर्ट (चार्जर हटाया गया)" : "Anti-Theft Alert (Charger unplugged)";
                } else if ("wrong_pin".equals(type)) {
                    label = hi ? "गलत पिन / अनलॉक प्रयास" : "Wrong PIN / Unlock Attempt";
                } else if ("temp".equals(type)) {
                    label = hi ? "बैटरी ओवरहीट चेतावनी" : "Battery Overheat Warning";
                } else if ("slow".equals(type)) {
                    label = hi ? "स्लो चार्जर / केबल अलर्ट" : "Slow Charger / Cable Alert";
                } else {
                    label = hi ? "सुरक्षा अलर्ट" : "Security Alert";
                }
                String pctStr = pct >= 0 ? (" • " + pct + "%") : "";
                String timeStr = ts > 0 ? sdf.format(new java.util.Date(ts)) : "";
                out.add(label + "\n" + timeStr + pctStr);
            }
        } catch (Exception ignored) {}
        return out;
    }

    public void clearSecurityAlerts() {
        prefs.edit().remove(KEY_ALERTS).apply();
    }

}
