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
        try {
            JSONArray arr = new JSONArray(prefs.getString("sessions", "[]"));
            JSONObject o = new JSONObject();
            o.put("start", start);
            o.put("end", end);
            o.put("sp", startPct);
            o.put("ep", endPct);
            o.put("pt", peakTempC);
            o.put("pl", plug != null ? plug : "AC");
            JSONArray out = new JSONArray();
            out.put(o);
            for (int i = 0; i < arr.length() && i < 49; i++) out.put(arr.get(i));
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
}
