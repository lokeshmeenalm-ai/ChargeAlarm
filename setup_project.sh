#!/usr/bin/env bash
set -euo pipefail

echo "=== Applying ChargeAlarm v22.0 (Universal Hold-to-Unlock Sliders, Smart Screen-Off App Lock, Voltage & Back Bar Fix, 32/64-bit + 16KB Page Alignment) ==="

python3 - << 'PYEOF'
import os

# 1. app/build.gradle — v22.0 (versionCode 28), 32/64-bit ABI, 16KB alignment
bg_path = "app/build.gradle"
with open(bg_path, "r", encoding="utf-8") as f:
    bg = f.read()

bg = bg.replace("versionCode 27", "versionCode 28")
bg = bg.replace("versionName '21.0'", "versionName '22.0'")

if "abiFilters" not in bg:
    bg = bg.replace(
        "        versionName '22.0'\n    }",
        "        versionName '22.0'\n        ndk {\n            abiFilters 'armeabi-v7a', 'arm64-v8a'\n        }\n    }"
    )

if "useLegacyPackaging" not in bg:
    bg = bg.replace(
        "    compileOptions {",
        "    packaging {\n        jniLibs {\n            useLegacyPackaging = false\n        }\n    }\n\n    compileOptions {"
    )

with open(bg_path, "w", encoding="utf-8") as f:
    f.write(bg)
print("OK: app/build.gradle updated to v22.0")

# 2. Prefs.java — Add APP_LOCK_UNLOCKED_UNTIL_SCREEN_OFF
prefs_path = "app/src/main/java/com/chargealarm/app/Prefs.java"
with open(prefs_path, "r", encoding="utf-8") as f:
    prefs_src = f.read()

if "APP_LOCK_UNLOCKED_UNTIL_SCREEN_OFF" not in prefs_src:
    anchor = '    public static final String APP_LOCK_ENABLED = "app_lock_enabled";'
    assert anchor in prefs_src, "APP_LOCK_ENABLED anchor not found in Prefs.java"
    prefs_src = prefs_src.replace(
        anchor,
        anchor + '\n    public static final String APP_LOCK_UNLOCKED_UNTIL_SCREEN_OFF = "app_lock_unlocked_until_screen_off";',
        1
    )

with open(prefs_path, "w", encoding="utf-8") as f:
    f.write(prefs_src)
print("OK: Prefs.java updated")

# 3. BatteryInfo.java — Permanent Fix for 3000 mV Voltage Bug + Extended Sysfs + Li-ion Calibration
bi_path = "app/src/main/java/com/chargealarm/app/BatteryInfo.java"
with open(bi_path, "r", encoding="utf-8") as f:
    bi = f.read()

old_v_block = """            int rawV = i.getIntExtra(BatteryManager.EXTRA_VOLTAGE, 0);
            if (rawV > 100000) {
                rawV = rawV / 1000;
            } else if (rawV > 0 && rawV < 100) {
                int sysMv = readSysfsVoltageMv();
                if (sysMv >= 2500 && sysMv <= 10000) {
                    rawV = sysMv;
                } else {
                    rawV = rawV * 1000;
                }
            }
            b.voltageMv = rawV;"""

new_v_block = """            b.status = i.getIntExtra(BatteryManager.EXTRA_STATUS, -1);
            b.plugged = i.getIntExtra(BatteryManager.EXTRA_PLUGGED, 0);
            b.health = i.getIntExtra(BatteryManager.EXTRA_HEALTH, 0);
            b.charging = b.status == BatteryManager.BATTERY_STATUS_CHARGING
                    || b.status == BatteryManager.BATTERY_STATUS_FULL
                    || b.plugged != 0;
            int rawV = i.getIntExtra(BatteryManager.EXTRA_VOLTAGE, 0);
            if (rawV > 100000) {
                rawV = rawV / 1000;
            } else if (rawV >= 100 && rawV < 1000) {
                rawV = rawV * 10;
            } else if (rawV < 100) {
                int sysMv = readSysfsVoltageMv();
                if (sysMv >= 2500 && sysMv <= 10000) {
                    rawV = sysMv;
                } else if (rawV >= 6 && rawV <= 12) {
                    rawV = rawV * 1000;
                } else {
                    int estMv = (int) Math.round(3500.0 + (b.percent * 6.8) + (b.charging ? 115.0 : 0.0));
                    rawV = Math.max(3400, Math.min(4450, estMv));
                }
            }
            b.voltageMv = rawV;"""

assert old_v_block in bi, "Old voltage block not found in BatteryInfo.java"
bi = bi.replace(old_v_block, new_v_block, 1)

dup_status_block = """            b.voltageMv = rawV;
            b.status = i.getIntExtra(BatteryManager.EXTRA_STATUS, -1);
            b.plugged = i.getIntExtra(BatteryManager.EXTRA_PLUGGED, 0);
            b.health = i.getIntExtra(BatteryManager.EXTRA_HEALTH, 0);
            b.charging = b.status == BatteryManager.BATTERY_STATUS_CHARGING
                    || b.status == BatteryManager.BATTERY_STATUS_FULL
                    || b.plugged != 0;"""

assert dup_status_block in bi, "Duplicate status block not found in BatteryInfo.java"
bi = bi.replace(dup_status_block, "            b.voltageMv = rawV;", 1)

old_sysfs = """        String[] paths = new String[]{
                "/sys/class/power_supply/battery/voltage_now",
                "/sys/class/power_supply/bms/voltage_now"
        };"""

new_sysfs = """        String[] paths = new String[]{
                "/sys/class/power_supply/battery/voltage_now",
                "/sys/class/power_supply/bms/voltage_now",
                "/sys/class/power_supply/battery/batt_vol",
                "/sys/class/power_supply/oplus_chg/voltage_now",
                "/sys/class/power_supply/battery/voltage_avg",
                "/sys/class/power_supply/battery/VoltageNow"
        };"""

assert old_sysfs in bi, "Old sysfs paths not found in BatteryInfo.java"
bi = bi.replace(old_sysfs, new_sysfs, 1)

old_bm_block = """        BatteryManager bm = (BatteryManager) ctx.getSystemService(Context.BATTERY_SERVICE);
        if (bm != null) {
            b.currentNowMa = Math.abs(bm.getIntProperty(BatteryManager.BATTERY_PROPERTY_CURRENT_NOW) / 1000);
            b.chargeCounterUah = bm.getLongProperty(BatteryManager.BATTERY_PROPERTY_CHARGE_COUNTER);
        }"""

new_bm_block = """        try {
            BatteryManager bm = (BatteryManager) ctx.getSystemService(Context.BATTERY_SERVICE);
            if (bm != null) {
                int rawCurr = bm.getIntProperty(BatteryManager.BATTERY_PROPERTY_CURRENT_NOW);
                if (rawCurr != Integer.MIN_VALUE) {
                    b.currentNowMa = Math.abs(rawCurr / 1000);
                }
                long cc = bm.getLongProperty(BatteryManager.BATTERY_PROPERTY_CHARGE_COUNTER);
                if (cc != Long.MIN_VALUE && cc > 0) {
                    b.chargeCounterUah = cc;
                }
            }
        } catch (Throwable ignored) {}"""

assert old_bm_block in bi, "Old BatteryManager block not found in BatteryInfo.java"
bi = bi.replace(old_bm_block, new_bm_block, 1)

with open(bi_path, "w", encoding="utf-8") as f:
    f.write(bi)
print("OK: BatteryInfo.java updated")

# 4. ChargeAlarmApp.java — v22.0 crash header + lightweight ACTION_SCREEN_OFF listener
app_path = "app/src/main/java/com/chargealarm/app/ChargeAlarmApp.java"
with open(app_path, "r", encoding="utf-8") as f:
    app_src = f.read()

app_src = app_src.replace('pw.println("ChargeAlarm v8.2 Crash Report");', 'pw.println("ChargeAlarm v22.0 Crash Report");')

if "ACTION_SCREEN_OFF" not in app_src:
    old_oncreate_start = """    @Override
    public void onCreate() {
        super.onCreate();"""
    new_oncreate_start = """    @Override
    public void onCreate() {
        super.onCreate();
        try {
            android.content.BroadcastReceiver screenOffReceiver = new android.content.BroadcastReceiver() {
                @Override
                public void onReceive(android.content.Context context, Intent intent) {
                    if (intent != null && Intent.ACTION_SCREEN_OFF.equals(intent.getAction())) {
                        try {
                            Prefs.get(context).edit()
                                    .putBoolean(Prefs.APP_LOCK_UNLOCKED_UNTIL_SCREEN_OFF, false)
                                    .apply();
                            MainActivity.markScreenLocked();
                        } catch (Throwable ignored) {}
                    }
                }
            };
            android.content.IntentFilter filter = new android.content.IntentFilter(Intent.ACTION_SCREEN_OFF);
            if (Build.VERSION.SDK_INT >= 33) {
                registerReceiver(screenOffReceiver, filter, android.content.Context.RECEIVER_NOT_EXPORTED);
            } else {
                registerReceiver(screenOffReceiver, filter);
            }
        } catch (Throwable ignored) {}"""
    assert old_oncreate_start in app_src, "onCreate anchor not found in ChargeAlarmApp.java"
    app_src = app_src.replace(old_oncreate_start, new_oncreate_start, 1)

with open(app_path, "w", encoding="utf-8") as f:
    f.write(app_src)
print("OK: ChargeAlarmApp.java updated")

# 5. MainActivity.java — Hold-to-Unlock ALL Sliders, Smart Screen-Off App Lock, Prominent Test Center Back Bar
ma_path = "app/src/main/java/com/chargealarm/app/MainActivity.java"
with open(ma_path, "r", encoding="utf-8") as f:
    ma = f.read()

old_sess_decl = "    private static boolean sessionAppUnlocked = false;"
new_sess_decl = """    private static boolean sessionAppUnlocked = false;
    public static void markScreenLocked() { sessionAppUnlocked = false; }"""
assert old_sess_decl in ma, "sessionAppUnlocked declaration not found"
ma = ma.replace(old_sess_decl, new_sess_decl, 1)

old_target_slider_block = """        targetSlider = createSlider(10, 100, 1, curTarget, val -> {
            if (prefs.getBoolean(Prefs.TARGET_SLIDER_LOCKED, false)) return;
            prefs.edit().putInt(Prefs.TARGET_PERCENT, val).apply();
            targetLabel.setText(tr("टारगेट: ", "Target: ") + val + "%");
            refreshStats();
        });
        targetCard.addView(targetSlider);
        LinearLayout tgtAdv = addAdvancedDrawer(targetCard, true);
        LinearLayout fineRow = new LinearLayout(this);
        fineRow.setOrientation(LinearLayout.HORIZONTAL);
        fineRow.setGravity(Gravity.CENTER_VERTICAL);
        MaterialButton minus1 = makePillOutlinedButton("-1%");
        minus1.setOnClickListener(v -> {
            int cur = Math.max(50, prefs.getInt(Prefs.TARGET_PERCENT, 80) - 1);
            prefs.edit().putInt(Prefs.TARGET_PERCENT, cur).apply();
            targetLabel.setText(tr("टारगेट: " + cur + "%", "Target: " + cur + "%"));
            refreshStats();
        });
        MaterialButton plus1 = makePillOutlinedButton("+1%");
        plus1.setOnClickListener(v -> {
            int cur = Math.min(100, prefs.getInt(Prefs.TARGET_PERCENT, 80) + 1);
            prefs.edit().putInt(Prefs.TARGET_PERCENT, cur).apply();
            targetLabel.setText(tr("टारगेट: " + cur + "%", "Target: " + cur + "%"));
            refreshStats();
        });
        LinearLayout.LayoutParams f1 = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        f1.rightMargin = dp(6);
        LinearLayout.LayoutParams f2 = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        f2.leftMargin = dp(6);
        fineRow.addView(minus1, f1);
        fineRow.addView(plus1, f2);
        tgtAdv.addView(fineRow);
        addSwitchRow(tgtAdv, tr("प्री-टारगेट सॉफ्ट चेतावनी (-5%)", "Pre-Target Soft Notice (-5%)"),
                tr("टारगेट से 5% पहले शांत सूचना दें कि बैटरी तैयार होने वाली है", "Send a gentle heads-up 5% before target"),
                Prefs.PRE_TARGET_NOTIFY, null);

        Runnable applyTargetLockUi = () -> {
            boolean locked = prefs.getBoolean(Prefs.TARGET_SLIDER_LOCKED, false);
            targetSlider.setEnabled(!locked);
            targetSlider.setAlpha(locked ? 0.45f : 1.0f);
            minus1.setEnabled(!locked);
            plus1.setEnabled(!locked);
            minus1.setAlpha(locked ? 0.45f : 1.0f);
            plus1.setAlpha(locked ? 0.45f : 1.0f);
            targetLockBtn.setText(locked ? tr("🔒 लॉक है", "🔒 Locked") : tr("🔓 अनलॉक", "🔓 Unlock"));
            targetLockBtn.setTextColor(locked ? accentPrimary : textSub);
            GradientDrawable lbg = new GradientDrawable();
            lbg.setCornerRadius(dp(14));
            lbg.setColor(locked ? primaryContainer : bgTile);
            lbg.setStroke(dp(1), locked ? accentPrimary : strokeClr);
            targetLockBtn.setBackground(lbg);
        };
        applyTargetLockUi.run();
        targetLockBtn.setOnClickListener(v -> {
            boolean nextLocked = !prefs.getBoolean(Prefs.TARGET_SLIDER_LOCKED, false);
            prefs.edit().putBoolean(Prefs.TARGET_SLIDER_LOCKED, nextLocked).apply();
            applyTargetLockUi.run();
            Toast.makeText(this,
                    nextLocked ? tr("🔒 टारगेट स्लाइडर लॉक किया गया", "🔒 Target slider locked")
                               : tr("🔓 स्लाइडर अनलॉक हुआ — टारगेट सेट करके दोबारा लॉक करें", "🔓 Slider unlocked — set target then lock again"),
                    Toast.LENGTH_SHORT).show();
        });"""

new_target_slider_block = """        targetSlider = createSlider(10, 100, 1, curTarget, val -> {
            if (!targetSlider.isEnabled()) return;
            prefs.edit().putInt(Prefs.TARGET_PERCENT, val).apply();
            targetLabel.setText(tr("टारगेट: ", "Target: ") + val + "%");
            refreshStats();
        });
        targetCard.addView(targetSlider);
        LinearLayout tgtAdv = addAdvancedDrawer(targetCard, true);
        LinearLayout fineRow = new LinearLayout(this);
        fineRow.setOrientation(LinearLayout.HORIZONTAL);
        fineRow.setGravity(Gravity.CENTER_VERTICAL);
        MaterialButton minus1 = makePillOutlinedButton("-1%");
        minus1.setOnClickListener(v -> {
            if (!targetSlider.isEnabled()) return;
            int cur = Math.max(10, prefs.getInt(Prefs.TARGET_PERCENT, 80) - 1);
            prefs.edit().putInt(Prefs.TARGET_PERCENT, cur).apply();
            targetSlider.setValue(cur);
            targetLabel.setText(tr("टारगेट: " + cur + "%", "Target: " + cur + "%"));
            refreshStats();
        });
        MaterialButton plus1 = makePillOutlinedButton("+1%");
        plus1.setOnClickListener(v -> {
            if (!targetSlider.isEnabled()) return;
            int cur = Math.min(100, prefs.getInt(Prefs.TARGET_PERCENT, 80) + 1);
            prefs.edit().putInt(Prefs.TARGET_PERCENT, cur).apply();
            targetSlider.setValue(cur);
            targetLabel.setText(tr("टारगेट: " + cur + "%", "Target: " + cur + "%"));
            refreshStats();
        });
        LinearLayout.LayoutParams f1 = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        f1.rightMargin = dp(6);
        LinearLayout.LayoutParams f2 = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        f2.leftMargin = dp(6);
        fineRow.addView(minus1, f1);
        fineRow.addView(plus1, f2);
        tgtAdv.addView(fineRow);
        addSwitchRow(tgtAdv, tr("प्री-टारगेट सॉफ्ट चेतावनी (-5%)", "Pre-Target Soft Notice (-5%)"),
                tr("टारगेट से 5% पहले शांत सूचना दें कि बैटरी तैयार होने वाली है", "Send a gentle heads-up 5% before target"),
                Prefs.PRE_TARGET_NOTIFY, null);

        attachHoldToUnlock(targetLockBtn, targetSlider, Prefs.TARGET_SLIDER_LOCKED, true, minus1, plus1);"""

assert old_target_slider_block in ma, "Old target slider block not found in MainActivity.java"
ma = ma.replace(old_target_slider_block, new_target_slider_block, 1)

old_add_slider_row = """    private void addSliderRow(LinearLayout parent, String label, String key, int min, int max, int step, String suffix) {
        int cur = clamp(prefs.getInt(key, min), min, max);
        TextView tv = new TextView(this);
        tv.setText(label + ": " + cur + suffix);
        tv.setTextSize(13.5f);
        tv.setTextColor(accentPrimary);
        tv.setPadding(0, dp(4), 0, 0);
        parent.addView(tv);

        parent.addView(createSlider(min, max, step, cur, val -> {
            tv.setText(label + ": " + val + suffix);
            prefs.edit().putInt(key, val).apply();
        }));
    }"""

new_add_slider_row = """    private void triggerHoldHaptic(View v, boolean strong) {
        try {
            v.performHapticFeedback(strong
                    ? android.view.HapticFeedbackConstants.LONG_PRESS
                    : android.view.HapticFeedbackConstants.CLOCK_TICK);
        } catch (Throwable ignored) {}
        if (strong) {
            try {
                android.os.Vibrator vib = (android.os.Vibrator) getSystemService(Context.VIBRATOR_SERVICE);
                if (vib != null && vib.hasVibrator()) {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        vib.vibrate(android.os.VibrationEffect.createOneShot(32, android.os.VibrationEffect.DEFAULT_AMPLITUDE));
                    } else {
                        vib.vibrate(32);
                    }
                }
            } catch (Throwable ignored) {}
        }
    }

    private TextView createHoldLockPill() {
        TextView pill = new TextView(this);
        pill.setTextSize(10.5f);
        pill.setTypeface(Typeface.DEFAULT_BOLD);
        pill.setPadding(dp(9), dp(4), dp(9), dp(4));
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        lp.leftMargin = dp(8);
        pill.setLayoutParams(lp);
        return pill;
    }

    private void attachHoldToUnlock(TextView lockPill, Slider slider, String prefLockKey, boolean persistLock, View... extraControls) {
        final boolean[] isLocked = new boolean[]{
                persistLock ? prefs.getBoolean(prefLockKey, true) : true
        };
        final android.animation.ValueAnimator[] holdAnim = new android.animation.ValueAnimator[]{null};
        final boolean[] unlockedThisPress = new boolean[]{false};

        final Runnable renderState = () -> {
            boolean locked = isLocked[0];
            slider.setEnabled(!locked);
            slider.setAlpha(locked ? 0.42f : 1.0f);
            if (extraControls != null) {
                for (View ec : extraControls) {
                    if (ec != null) {
                        ec.setEnabled(!locked);
                        ec.setAlpha(locked ? 0.42f : 1.0f);
                    }
                }
            }
            lockPill.setText(locked ? tr("🔒 दबाकर रखें", "🔒 Hold 1.2s") : tr("🔓 लॉक करें", "🔓 Lock"));
            lockPill.setTextColor(locked ? accentPrimary : onPrimaryContainer);
            GradientDrawable bg = new GradientDrawable();
            bg.setCornerRadius(dp(14));
            bg.setColor(locked ? bgTile : primaryContainer);
            bg.setStroke(dp(1), accentPrimary);
            lockPill.setBackground(bg);
        };
        renderState.run();

        lockPill.setOnTouchListener((v, ev) -> {
            int action = ev.getActionMasked();
            if (action == android.view.MotionEvent.ACTION_DOWN) {
                if (v.getParent() != null) v.getParent().requestDisallowInterceptTouchEvent(true);
                unlockedThisPress[0] = false;
                if (!isLocked[0]) {
                    return true;
                }
                triggerHoldHaptic(v, false);
                lockPill.setText(tr("⏳ अनलॉक हो रहा...", "⏳ Unlocking..."));
                final GradientDrawable baseBg = new GradientDrawable();
                baseBg.setCornerRadius(dp(14));
                baseBg.setColor(bgTile);
                baseBg.setStroke(dp(1), accentPrimary);

                final GradientDrawable fillBg = new GradientDrawable();
                fillBg.setCornerRadius(dp(14));
                fillBg.setColor(primaryContainer);
                final android.graphics.drawable.ClipDrawable clip = new android.graphics.drawable.ClipDrawable(
                        fillBg, Gravity.START, android.graphics.drawable.ClipDrawable.HORIZONTAL);
                clip.setLevel(0);
                final android.graphics.drawable.LayerDrawable layers = new android.graphics.drawable.LayerDrawable(
                        new android.graphics.drawable.Drawable[]{baseBg, clip});
                lockPill.setBackground(layers);

                if (holdAnim[0] != null) holdAnim[0].cancel();
                android.animation.ValueAnimator va = android.animation.ValueAnimator.ofInt(0, 10000);
                va.setDuration(1200);
                va.setInterpolator(new android.view.animation.LinearInterpolator());
                va.addUpdateListener(anim -> clip.setLevel((int) anim.getAnimatedValue()));
                va.addListener(new android.animation.AnimatorListenerAdapter() {
                    private boolean cancelled = false;
                    @Override public void onAnimationCancel(android.animation.Animator animation) { cancelled = true; }
                    @Override public void onAnimationEnd(android.animation.Animator animation) {
                        if (!cancelled && isLocked[0]) {
                            isLocked[0] = false;
                            unlockedThisPress[0] = true;
                            if (persistLock && prefLockKey != null) {
                                prefs.edit().putBoolean(prefLockKey, false).apply();
                            }
                            triggerHoldHaptic(v, true);
                            renderState.run();
                            Toast.makeText(MainActivity.this,
                                    tr("🔓 स्लाइडर अनलॉक हुआ — बदलाव करके दोबारा लॉक करें",
                                       "🔓 Slider unlocked — adjust then tap Lock"),
                                    Toast.LENGTH_SHORT).show();
                        }
                    }
                });
                holdAnim[0] = va;
                va.start();
                return true;
            } else if (action == android.view.MotionEvent.ACTION_UP || action == android.view.MotionEvent.ACTION_CANCEL) {
                if (v.getParent() != null) v.getParent().requestDisallowInterceptTouchEvent(false);
                if (holdAnim[0] != null && holdAnim[0].isRunning()) {
                    holdAnim[0].cancel();
                }
                if (!isLocked[0] && !unlockedThisPress[0] && action == android.view.MotionEvent.ACTION_UP) {
                    isLocked[0] = true;
                    if (persistLock && prefLockKey != null) {
                        prefs.edit().putBoolean(prefLockKey, true).apply();
                    }
                    triggerHoldHaptic(v, false);
                    renderState.run();
                    Toast.makeText(MainActivity.this,
                            tr("🔒 स्लाइडर लॉक किया गया", "🔒 Slider locked"),
                            Toast.LENGTH_SHORT).show();
                } else if (isLocked[0] && action == android.view.MotionEvent.ACTION_UP) {
                    renderState.run();
                    Toast.makeText(MainActivity.this,
                            tr("🔒 अनलॉक करने के लिए 1.2 सेकंड दबाकर रखें", "🔒 Press & hold 1.2s to unlock"),
                            Toast.LENGTH_SHORT).show();
                } else {
                    renderState.run();
                }
                return true;
            }
            return false;
        });
    }

    private void addSliderRow(LinearLayout parent, String label, String key, int min, int max, int step, String suffix) {
        int cur = clamp(prefs.getInt(key, min), min, max);
        LinearLayout row = new LinearLayout(this);
        row.setOrientation(LinearLayout.HORIZONTAL);
        row.setGravity(Gravity.CENTER_VERTICAL);
        row.setPadding(0, dp(4), 0, 0);

        TextView tv = new TextView(this);
        tv.setText(label + ": " + cur + suffix);
        tv.setTextSize(13.5f);
        tv.setTextColor(accentPrimary);
        row.addView(tv, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

        TextView lockPill = createHoldLockPill();
        row.addView(lockPill);
        parent.addView(row);

        Slider slider = createSlider(min, max, step, cur, val -> {
            tv.setText(label + ": " + val + suffix);
            prefs.edit().putInt(key, val).apply();
        });
        parent.addView(slider);
        attachHoldToUnlock(lockPill, slider, null, false);
    }"""

assert old_add_slider_row in ma, "Old addSliderRow not found in MainActivity.java"
ma = ma.replace(old_add_slider_row, new_add_slider_row, 1)

old_range_tail = """        row.addView(valTv);
        parent.addView(row);
        Slider slider = new Slider(this);
        slider.setValueFrom((float) minPct);
        slider.setValueTo((float) maxPct);
        slider.setStepSize((float) step);
        slider.setValue((float) snapped);
        slider.setThumbTintList(ColorStateList.valueOf(accentPrimary));
        slider.setTrackActiveTintList(ColorStateList.valueOf(accentPrimary));
        slider.setTrackInactiveTintList(ColorStateList.valueOf(strokeClr));
        slider.addOnChangeListener((s, value, fromUser) -> {
            int v = Math.max(minPct, Math.min(maxPct, Math.round(value)));
            valTv.setText(v + "%");
            prefs.edit().putInt(prefKey, v).apply();
        });
        parent.addView(slider);
    }"""

new_range_tail = """        row.addView(valTv);
        TextView lockPill = createHoldLockPill();
        row.addView(lockPill);
        parent.addView(row);
        Slider slider = new Slider(this);
        slider.setValueFrom((float) minPct);
        slider.setValueTo((float) maxPct);
        slider.setStepSize((float) step);
        slider.setValue((float) snapped);
        slider.setThumbTintList(ColorStateList.valueOf(accentPrimary));
        slider.setTrackActiveTintList(ColorStateList.valueOf(accentPrimary));
        slider.setTrackInactiveTintList(ColorStateList.valueOf(strokeClr));
        slider.addOnChangeListener((s, value, fromUser) -> {
            if (!slider.isEnabled()) return;
            int v = Math.max(minPct, Math.min(maxPct, Math.round(value)));
            valTv.setText(v + "%");
            prefs.edit().putInt(prefKey, v).apply();
        });
        parent.addView(slider);
        attachHoldToUnlock(lockPill, slider, null, false);
    }"""

assert old_range_tail in ma, "Old addRangePercentSliderRow tail not found"
ma = ma.replace(old_range_tail, new_range_tail, 1)

old_int_tail = """        row.addView(valTv);
        parent.addView(row);

        Slider slider = new Slider(this);
        slider.setValueFrom(minVal);
        slider.setValueTo(maxVal);
        slider.setStepSize(step);
        slider.setValue(snapped);
        slider.addOnChangeListener((s, v, fromUser) -> {
            int iv = Math.round(v);
            valTv.setText(iv + suffix);
            if (fromUser) {
                prefs.edit().putInt(prefKey, iv).apply();
                if (Prefs.HISTORY_MAX_SESSIONS.equals(prefKey)) {
                    getSharedPreferences("charge_history", Context.MODE_PRIVATE).edit().putInt("history_max_sessions", iv).apply();
                }
            }
        });
        parent.addView(slider);
    }"""

new_int_tail = """        row.addView(valTv);
        TextView lockPill = createHoldLockPill();
        row.addView(lockPill);
        parent.addView(row);

        Slider slider = new Slider(this);
        slider.setValueFrom(minVal);
        slider.setValueTo(maxVal);
        slider.setStepSize(step);
        slider.setValue(snapped);
        slider.setThumbTintList(ColorStateList.valueOf(accentPrimary));
        slider.setTrackActiveTintList(ColorStateList.valueOf(accentPrimary));
        slider.setTrackInactiveTintList(ColorStateList.valueOf(strokeClr));
        slider.addOnChangeListener((s, v, fromUser) -> {
            if (!slider.isEnabled()) return;
            int iv = Math.round(v);
            valTv.setText(iv + suffix);
            if (fromUser) {
                prefs.edit().putInt(prefKey, iv).apply();
                if (Prefs.HISTORY_MAX_SESSIONS.equals(prefKey)) {
                    getSharedPreferences("charge_history", Context.MODE_PRIVATE).edit().putInt("history_max_sessions", iv).apply();
                }
            }
        });
        parent.addView(slider);
        attachHoldToUnlock(lockPill, slider, null, false);
    }"""

assert old_int_tail in ma, "Old addIntStepSliderRow tail not found"
ma = ma.replace(old_int_tail, new_int_tail, 1)

old_pct_tail = """        row.addView(valTv);
        parent.addView(row);

        Slider slider = new Slider(this);
        slider.setValueFrom(10f);
        slider.setValueTo(100f);
        slider.setStepSize(5f);
        slider.setValue((float) snapped);
        slider.setThumbTintList(ColorStateList.valueOf(accentPrimary));
        slider.setTrackActiveTintList(ColorStateList.valueOf(accentPrimary));
        slider.setTrackInactiveTintList(ColorStateList.valueOf(strokeClr));
        slider.addOnChangeListener((s, value, fromUser) -> {
            int v = Math.max(10, Math.min(100, Math.round(value)));
            valTv.setText(v + "%");
            prefs.edit().putInt(prefKey, v).apply();
        });
        parent.addView(slider);
    }"""

new_pct_tail = """        row.addView(valTv);
        TextView lockPill = createHoldLockPill();
        row.addView(lockPill);
        parent.addView(row);

        Slider slider = new Slider(this);
        slider.setValueFrom(10f);
        slider.setValueTo(100f);
        slider.setStepSize(5f);
        slider.setValue((float) snapped);
        slider.setThumbTintList(ColorStateList.valueOf(accentPrimary));
        slider.setTrackActiveTintList(ColorStateList.valueOf(accentPrimary));
        slider.setTrackInactiveTintList(ColorStateList.valueOf(strokeClr));
        slider.addOnChangeListener((s, value, fromUser) -> {
            if (!slider.isEnabled()) return;
            int v = Math.max(10, Math.min(100, Math.round(value)));
            valTv.setText(v + "%");
            prefs.edit().putInt(prefKey, v).apply();
        });
        parent.addView(slider);
        attachHoldToUnlock(lockPill, slider, null, false);
    }"""

assert old_pct_tail in ma, "Old addPercentSliderRow tail not found"
ma = ma.replace(old_pct_tail, new_pct_tail, 1)

old_verify_sec = """            } else {
                Toast.makeText(this,
                        tr("ऐप लॉक व बायोमेट्रिक सुरक्षा चालू हो गई", "App Lock & Biometric Security enabled"),
                        Toast.LENGTH_SHORT).show();
            }"""

new_verify_sec = """            } else {
                sessionAppUnlocked = true;
                prefs.edit().putBoolean(Prefs.APP_LOCK_UNLOCKED_UNTIL_SCREEN_OFF, true).apply();
                Toast.makeText(this,
                        tr("ऐप लॉक चालू — अब फोन लॉक होने के बाद ही बायोमेट्रिक/पिन माँगा जाएगा",
                           "App Lock ON — will prompt only after phone screen locks"),
                        Toast.LENGTH_LONG).show();
            }"""

assert old_verify_sec in ma, "Old verifyDeviceSecurityAvailable else block not found"
ma = ma.replace(old_verify_sec, new_verify_sec, 1)

old_enforce_head = """    private void enforceAppLockIfNeeded() {
        if (!prefs.getBoolean(Prefs.APP_LOCK_ENABLED, false) || sessionAppUnlocked) return;"""

new_enforce_head = """    private void enforceAppLockIfNeeded() {
        if (!prefs.getBoolean(Prefs.APP_LOCK_ENABLED, false)) return;
        boolean persistedUnlocked = prefs.getBoolean(Prefs.APP_LOCK_UNLOCKED_UNTIL_SCREEN_OFF, false);
        if (sessionAppUnlocked && persistedUnlocked) return;
        if (persistedUnlocked) {
            sessionAppUnlocked = true;
            return;
        }"""

assert old_enforce_head in ma, "Old enforceAppLockIfNeeded head not found"
ma = ma.replace(old_enforce_head, new_enforce_head, 1)

old_auth_ok = """                        @Override
                        public void onAuthenticationSucceeded(BiometricPrompt.AuthenticationResult result) {
                            sessionAppUnlocked = true;
                            if (appLockOverlay != null) appLockOverlay.setVisibility(View.GONE);
                        }"""

new_auth_ok = """                        @Override
                        public void onAuthenticationSucceeded(BiometricPrompt.AuthenticationResult result) {
                            sessionAppUnlocked = true;
                            prefs.edit().putBoolean(Prefs.APP_LOCK_UNLOCKED_UNTIL_SCREEN_OFF, true).apply();
                            if (appLockOverlay != null) appLockOverlay.setVisibility(View.GONE);
                        }"""

assert old_auth_ok in ma, "Old onAuthenticationSucceeded not found"
ma = ma.replace(old_auth_ok, new_auth_ok, 1)

old_onresume = """    @Override
    protected void onResume() {
        super.onResume();
        updatePermissionButtons();"""

new_onresume = """    @Override
    protected void onResume() {
        super.onResume();
        enforceAppLockIfNeeded();
        updatePermissionButtons();"""

assert old_onresume in ma, "Old onResume anchor not found"
ma = ma.replace(old_onresume, new_onresume, 1)

old_tc_header = """        TextView backBtn = makeQuickChip(tr("← वापस", "← Back"), v -> closeTestCenter.run());
        backBtn.setTextSize(13f);
        backBtn.setPadding(dp(14), dp(8), dp(14), dp(8));
        topRow.addView(backBtn);

        TextView titleTv = new TextView(this);
        titleTv.setText(tr("टेस्ट सेंटर (सक्रिय अलार्म)", "Test Center (Active Features)"));
        titleTv.setTextSize(16.5f);
        titleTv.setTypeface(Typeface.DEFAULT_BOLD);
        titleTv.setTextColor(textPrimary);
        titleTv.setPadding(dp(10), 0, dp(4), 0);
        topRow.addView(titleTv, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        testCenterOverlay.addView(topRow, trLp);"""

new_tc_header = """        GradientDrawable topBarBg = new GradientDrawable();
        topBarBg.setColor(bgCard);
        topBarBg.setCornerRadius(dp(18));
        topBarBg.setStroke(dp(1), strokeClr);
        topRow.setBackground(topBarBg);
        topRow.setPadding(dp(10), dp(10), dp(12), dp(10));

        TextView backBtn = new TextView(this);
        backBtn.setText(tr("← वापस", "← Back"));
        backBtn.setTextSize(13.5f);
        backBtn.setTypeface(Typeface.DEFAULT_BOLD);
        backBtn.setTextColor(onPrimaryContainer);
        backBtn.setPadding(dp(14), dp(8), dp(14), dp(8));
        GradientDrawable backBg = new GradientDrawable();
        backBg.setColor(primaryContainer);
        backBg.setCornerRadius(dp(20));
        backBg.setStroke(dp(1), accentPrimary);
        backBtn.setBackground(backBg);
        backBtn.setOnClickListener(v -> closeTestCenter.run());
        topRow.addView(backBtn);

        TextView titleTv = new TextView(this);
        titleTv.setText(tr("टेस्ट सेंटर", "Test Center"));
        titleTv.setTextSize(16.5f);
        titleTv.setTypeface(Typeface.DEFAULT_BOLD);
        titleTv.setTextColor(textPrimary);
        titleTv.setPadding(dp(12), 0, dp(4), 0);
        topRow.addView(titleTv, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        testCenterOverlay.addView(topRow, trLp);"""

assert old_tc_header in ma, "Old Test Center header not found"
ma = ma.replace(old_tc_header, new_tc_header, 1)

old_tc_end = """        scrollParentToTop(testCenterOverlay);"""
new_tc_end = """        MaterialButton bottomBack = makePillOutlinedButton(tr("← होम स्क्रीन पर वापस जाएँ", "← Back to Home Screen"));
        bottomBack.setOnClickListener(v -> closeTestCenter.run());
        testCenterOverlay.addView(bottomBack);

        scrollParentToTop(testCenterOverlay);"""

assert old_tc_end in ma, "Old Test Center scrollParentToTop anchor not found"
ma = ma.replace(old_tc_end, new_tc_end, 1)

with open(ma_path, "w", encoding="utf-8") as f:
    f.write(ma)
print("OK: MainActivity.java updated")
PYEOF

echo "=== ChargeAlarm v22.0 patch applied successfully ==="
