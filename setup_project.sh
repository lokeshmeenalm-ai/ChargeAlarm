#!/usr/bin/env bash
set -euo pipefail

echo "=== Applying ChargeAlarm v23.0 (Scroll Preservation, Sticky Sub-Headers, Theme/Language State Preservation, Duplicate & Blank-Space Fix, Material 3 Vector Icons) ==="

python3 - << 'PYEOF'
import os

# 1. Create clean Material 3 Vector Drawables for all remaining UI icons
DRAWABLE_DIR = "app/src/main/res/drawable"
os.makedirs(DRAWABLE_DIR, exist_ok=True)

vectors = {
    "ic_ui_moon.xml": "M12,3a9,9 0 1,0 9,9c0,-0.46 -0.04,-0.92 -0.1,-1.36a5.389,5.389 0 0,1 -4.4,2.26 5.403,5.403 0 0,1 -3.14,-9.8c-0.44,-0.06 -0.9,-0.1 -1.36,-0.1z",
    "ic_ui_info.xml": "M12,2C6.48,2 2,6.48 2,12s4.48,10 10,10 10,-4.48 10,-10S17.52,2 12,2zm1,15h-2v-6h2v6zm0,-8h-2V7h2v2z",
    "ic_ui_phone.xml": "M17,1.01L7,1c-1.1,0 -2,0.9 -2,2v18c0,1.1 0.9,2 2,2h10c1.1,0 2,-0.9 2,-2V3c0,-1.1 -0.9,-1.99 -2,-1.99zM17,19H7V5h10v14z",
    "ic_ui_lock.xml": "M18,8h-1V6c0,-2.76 -2.24,-5 -5,-5S7,3.24 7,6v2H6c-1.1,0 -2,0.9 -2,2v10c0,1.1 0.9,2 2,2h12c1.1,0 2,-0.9 2,-2V10c0,-1.1 -0.9,-2 -2,-2zm-6,9c-1.1,0 -2,-0.9 -2,-2s0.9,-2 2,-2 2,0.9 2,2 -0.9,2 -2,2zm3.1,-9H8.9V6c0,-1.71 1.39,-3.1 3.1,-3.1 1.71,0 3.1,1.39 3.1,3.1v2z",
    "ic_ui_unlock.xml": "M12,17c1.1,0 2,-0.9 2,-2s-0.9,-2 -2,-2 -2,0.9 -2,2 0.9,2 2,2zm6,-9h-1V6c0,-2.76 -2.24,-5 -5,-5 -2.28,0 -4.27,1.54 -4.84,3.75l1.94,0.5C9.44,3.92 10.63,3 12,3c1.66,0 3,1.34 3,3v2H6c-1.1,0 -2,0.9 -2,2v10c0,1.1 0.9,2 2,2h12c1.1,0 2,-0.9 2,-2V10c0,-1.1 -0.9,-2 -2,-2zm0,12H6V10h12v10z",
    "ic_ui_bolt.xml": "M11,21h-1l1,-7H7.5c-0.88,0 -0.33,-0.75 -0.31,-0.78C8.48,10.94 10.42,7.54 13.01,3h1l-1,7h3.51c0.4,0 0.62,0.19 0.4,0.66C12.97,17.55 11,21 11,21z",
    "ic_ui_copy.xml": "M16,1H4c-1.1,0 -2,0.9 -2,2v14h2V3h12V1zm3,4H8c-1.1,0 -2,0.9 -2,2v14c0,1.1 0.9,2 2,2h11c1.1,0 2,-0.9 2,-2V7c0,-1.1 -0.9,-2 -2,-2zm0,16H8V7h11v14z",
    "ic_ui_delete.xml": "M6,19c0,1.1 0.9,2 2,2h8c1.1,0 2,-0.9 2,-2V7H6v12zM19,4h-3.5l-1,-1h-5l-1,1H5v2h14V4z",
    "ic_ui_volume.xml": "M3,9v6h4l5,5V4L7,9H3zm13.5,3c0,-1.77 -1.02,-3.29 -2.5,-4.03v8.05c1.48,-0.73 2.5,-2.25 2.5,-4.02zM14,3.23v2.06c2.89,0.86 5,3.54 5,6.71s-2.11,5.85 -5,6.71v2.06c4.01,-0.91 7,-4.49 7,-8.77s-2.99,-7.86 -7,-8.77z",
    "ic_ui_play.xml": "M8,5v14l11,-7z",
    "ic_ui_folder.xml": "M10,4H4c-1.1,0 -1.99,0.9 -1.99,2L2,18c0,1.1 0.9,2 2,2h16c1.1,0 2,-0.9 2,-2V8c0,-1.1 -0.9,-2 -2,-2h-8l-2,-2z",
}

for fname, path_d in vectors.items():
    xml = f"""<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp"
    android:height="24dp"
    android:viewportWidth="24"
    android:viewportHeight="24">
    <path
        android:fillColor="#FFFFFFFF"
        android:pathData="{path_d}" />
</vector>
"""
    with open(os.path.join(DRAWABLE_DIR, fname), "w", encoding="utf-8") as f:
        f.write(xml)
print(f"OK: Created {len(vectors)} Material 3 UI vector drawables")

# 2. app/build.gradle — v23.0 (versionCode 29)
bg_path = "app/build.gradle"
with open(bg_path, "r", encoding="utf-8") as f:
    bg = f.read()
bg = bg.replace("versionCode 28", "versionCode 29")
bg = bg.replace("versionName '22.0'", "versionName '23.0'")
with open(bg_path, "w", encoding="utf-8") as f:
    f.write(bg)
print("OK: app/build.gradle updated to v23.0 (vc 29)")

# 3. ChargeAlarmApp.java — v23.0 crash header
app_path = "app/src/main/java/com/chargealarm/app/ChargeAlarmApp.java"
with open(app_path, "r", encoding="utf-8") as f:
    app_src = f.read()
app_src = app_src.replace('pw.println("ChargeAlarm v22.0 Crash Report");', 'pw.println("ChargeAlarm v23.0 Crash Report");')
with open(app_path, "w", encoding="utf-8") as f:
    f.write(app_src)
print("OK: ChargeAlarmApp.java updated to v23.0")

# 4. MainActivity.java — Full v23.0 upgrades
ma_path = "app/src/main/java/com/chargealarm/app/MainActivity.java"
with open(ma_path, "r", encoding="utf-8") as f:
    ma = f.read()

old_state_anchor = """    private static boolean sessionAppUnlocked = false;
    public static void markScreenLocked() { sessionAppUnlocked = false; }"""

new_state_anchor = """    private static boolean sessionAppUnlocked = false;
    public static void markScreenLocked() { sessionAppUnlocked = false; }

    private static int savedTabId = R.id.nav_monitor;
    private static String savedSubSectionKey = null;
    private static int savedSubPageScrollY = 0;
    private static final java.util.Map<Integer, Integer> savedTabScrollY = new java.util.HashMap<>();
    private final java.util.Map<Integer, ScrollView> tabScrollViews = new java.util.HashMap<>();
    private final java.util.Map<String, Runnable> subSectionOpeners = new java.util.HashMap<>();
    private boolean restoringStateOnCreate = false;
    private LinearLayout testCenterRoot;
    private ScrollView testCenterScroll;
    private ScrollView monitorMainScroll;"""

assert old_state_anchor in ma, "State anchor not found"
ma = ma.replace(old_state_anchor, new_state_anchor, 1)

old_onresume_anchor = """    @Override
    protected void onResume() {"""

new_helpers_and_onresume = """    private void captureNavStateForRecreate() {
        savedTabId = currentTabId;
        ScrollView activeSv = tabScrollViews.get(currentTabId);
        if ("__TEST_CENTER__".equals(savedSubSectionKey) && testCenterScroll != null) {
            savedSubPageScrollY = testCenterScroll.getScrollY();
            if (monitorMainScroll != null) savedTabScrollY.put(R.id.nav_monitor, monitorMainScroll.getScrollY());
        } else if (savedSubSectionKey != null && activeSv != null) {
            savedSubPageScrollY = activeSv.getScrollY();
        } else if (activeSv != null) {
            savedTabScrollY.put(currentTabId, activeSv.getScrollY());
            savedSubPageScrollY = 0;
        }
    }

    private void recreatePreservingState() {
        captureNavStateForRecreate();
        recreate();
    }

    @Override
    protected void onSaveInstanceState(Bundle outState) {
        captureNavStateForRecreate();
        outState.putInt("nav_saved_tab_id", savedTabId);
        if (savedSubSectionKey != null) {
            outState.putString("nav_saved_sub_key", savedSubSectionKey);
            outState.putInt("nav_saved_sub_scroll_y", savedSubPageScrollY);
        }
        super.onSaveInstanceState(outState);
    }

    private void setLeadingIcon(TextView tv, int drawableRes, int sizeDp, int tintColor) {
        try {
            android.graphics.drawable.Drawable d = ContextCompat.getDrawable(this, drawableRes);
            if (d != null) {
                d = d.mutate();
                d.setTint(tintColor);
                int px = dp(sizeDp);
                d.setBounds(0, 0, px, px);
                tv.setCompoundDrawablesRelative(d, null, null, null);
                tv.setCompoundDrawablePadding(dp(6));
            }
        } catch (Throwable ignored) {}
    }

    private void setButtonIcon(MaterialButton btn, int drawableRes, int tintColor) {
        try {
            btn.setIconResource(drawableRes);
            btn.setIconSize(dp(18));
            btn.setIconPadding(dp(8));
            btn.setIconGravity(MaterialButton.ICON_GRAVITY_TEXT_START);
            btn.setIconTint(ColorStateList.valueOf(tintColor));
        } catch (Throwable ignored) {}
    }

    @Override
    protected void onResume() {"""

assert old_onresume_anchor in ma, "onResume anchor not found"
ma = ma.replace(old_onresume_anchor, new_helpers_and_onresume, 1)

ma = ma.replace("this::recreate", "this::recreatePreservingState")
ma = ma.replace("        recreate();", "        recreatePreservingState();")
ma = ma.replace("            recreate();", "            recreatePreservingState();")
ma = ma.replace("                recreate();", "                recreatePreservingState();")
ma = ma.replace("                    recreate();", "                    recreatePreservingState();")
ma = ma.replace("                        recreate();", "                        recreatePreservingState();")
ma = ma.replace("                            recreate();", "                            recreatePreservingState();")

old_oncreate_nav = """        nav.setOnItemSelectedListener(item -> {
            int id = item.getItemId();
            if (activeSubPageCloseAction != null) activeSubPageCloseAction.run();
            currentTabId = id;"""

new_oncreate_nav = """        nav.setOnItemSelectedListener(item -> {
            int id = item.getItemId();
            if (!restoringStateOnCreate && activeSubPageCloseAction != null) {
                activeSubPageCloseAction.run();
            }
            currentTabId = id;
            savedTabId = id;"""

assert old_oncreate_nav in ma, "nav listener anchor not found"
ma = ma.replace(old_oncreate_nav, new_oncreate_nav, 1)

old_voice_guide_call = "            VoiceGuideManager.speakTabGuide(this, id);"
new_voice_guide_call = "            if (!restoringStateOnCreate) VoiceGuideManager.speakTabGuide(this, id);"
assert old_voice_guide_call in ma, "VoiceGuideManager call not found"
ma = ma.replace(old_voice_guide_call, new_voice_guide_call, 1)

old_restore_block = """        if (currentTabId != R.id.nav_monitor) {
            if (currentTabId == R.id.nav_settings) {
            openSettingsTab();
        } else {
            nav.setSelectedItemId(currentTabId);
        }
        }

        ViewCompat.setOnApplyWindowInsetsListener(shell, (v, insets) -> {
            Insets sb = insets.getInsets(WindowInsetsCompat.Type.systemBars());
            topBar.setPadding(dp(20), dp(12) + sb.top, dp(20), dp(8));
            nav.setPadding(0, 0, 0, sb.bottom);
            return insets;
        });

        setContentView(shell);
        enforceAppLockIfNeeded();"""

new_restore_block = """        if (savedInstanceState != null) {
            savedTabId = savedInstanceState.getInt("nav_saved_tab_id", savedTabId);
            if (savedInstanceState.containsKey("nav_saved_sub_key")) {
                savedSubSectionKey = savedInstanceState.getString("nav_saved_sub_key", savedSubSectionKey);
                savedSubPageScrollY = savedInstanceState.getInt("nav_saved_sub_scroll_y", savedSubPageScrollY);
            }
        }
        currentTabId = savedTabId;

        ViewCompat.setOnApplyWindowInsetsListener(shell, (v, insets) -> {
            Insets sb = insets.getInsets(WindowInsetsCompat.Type.systemBars());
            topBar.setPadding(dp(20), dp(12) + sb.top, dp(20), dp(8));
            nav.setPadding(0, 0, 0, sb.bottom);
            return insets;
        });

        setContentView(shell);

        restoringStateOnCreate = true;
        try {
            if (currentTabId == R.id.nav_settings) {
                openSettingsTab();
            } else if (currentTabId != R.id.nav_monitor) {
                nav.setSelectedItemId(currentTabId);
            }
            if (savedSubSectionKey != null) {
                final int restoreSubY = savedSubPageScrollY;
                if ("__TEST_CENTER__".equals(savedSubSectionKey) && currentTabId == R.id.nav_monitor) {
                    openDynamicTestCenter(false);
                    if (testCenterScroll != null && restoreSubY > 0) {
                        testCenterScroll.post(() -> testCenterScroll.scrollTo(0, restoreSubY));
                    }
                } else {
                    Runnable opener = subSectionOpeners.get(savedSubSectionKey);
                    if (opener != null) {
                        opener.run();
                        ScrollView activeSv = tabScrollViews.get(currentTabId);
                        if (activeSv != null && restoreSubY > 0) {
                            activeSv.post(() -> activeSv.scrollTo(0, restoreSubY));
                        }
                    } else {
                        savedSubSectionKey = null;
                    }
                }
            } else {
                Integer savedY = savedTabScrollY.get(currentTabId);
                ScrollView activeSv = tabScrollViews.get(currentTabId);
                if (activeSv != null && savedY != null && savedY > 0) {
                    final int y = savedY;
                    activeSv.post(() -> activeSv.scrollTo(0, y));
                }
            }
        } finally {
            restoringStateOnCreate = false;
        }
        enforceAppLockIfNeeded();"""

assert old_restore_block in ma, "Restore block anchor not found"
ma = ma.replace(old_restore_block, new_restore_block, 1)

old_open_settings = """    private void openSettingsTab() {
        if (activeSubPageCloseAction != null) activeSubPageCloseAction.run();
        currentTabId = R.id.nav_settings;"""

new_open_settings = """    private void openSettingsTab() {
        if (!restoringStateOnCreate && activeSubPageCloseAction != null) activeSubPageCloseAction.run();
        currentTabId = R.id.nav_settings;
        savedTabId = R.id.nav_settings;"""

assert old_open_settings in ma, "openSettingsTab anchor not found"
ma = ma.replace(old_open_settings, new_open_settings, 1)

old_mon_start = """    private View buildMonitorTab() {
        ScrollView sv = new ScrollView(this);
        sv.setFillViewport(true);
        sv.setVerticalScrollBarEnabled(false);
        FrameLayout monRoot = new FrameLayout(this);
        LinearLayout col = new LinearLayout(this);"""

new_mon_start = """    private View buildMonitorTab() {
        FrameLayout monShell = new FrameLayout(this);
        ScrollView sv = new ScrollView(this);
        monitorMainScroll = sv;
        tabScrollViews.put(R.id.nav_monitor, sv);
        sv.setVerticalScrollBarEnabled(false);
        LinearLayout col = new LinearLayout(this);"""

assert old_mon_start in ma, "buildMonitorTab start anchor not found"
ma = ma.replace(old_mon_start, new_mon_start, 1)

old_mon_end = """        testHomeBtn.setOnClickListener(v -> openDynamicTestCenter());
        col.addView(testHomeBtn, thLp);

        testCenterOverlay = new LinearLayout(this);
        testCenterOverlay.setOrientation(LinearLayout.VERTICAL);
        testCenterOverlay.setPadding(dp(14), dp(6), dp(14), dp(24));
        testCenterOverlay.setVisibility(View.GONE);

        monRoot.addView(col, new FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.WRAP_CONTENT));
        monRoot.addView(testCenterOverlay, new FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.WRAP_CONTENT));
        updateProfileAvatarViews();
        sv.addView(monRoot);
        return sv;
    }"""

new_mon_end = """        testHomeBtn.setOnClickListener(v -> openDynamicTestCenter(true));
        col.addView(testHomeBtn, thLp);

        sv.addView(col, new FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.WRAP_CONTENT));

        testCenterRoot = new LinearLayout(this);
        testCenterRoot.setOrientation(LinearLayout.VERTICAL);
        testCenterRoot.setVisibility(View.GONE);

        testCenterScroll = new ScrollView(this);
        testCenterScroll.setClipToPadding(false);
        testCenterOverlay = new LinearLayout(this);
        testCenterOverlay.setOrientation(LinearLayout.VERTICAL);
        testCenterOverlay.setPadding(dp(14), dp(6), dp(14), dp(24));
        testCenterScroll.addView(testCenterOverlay, new FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.WRAP_CONTENT));

        monShell.addView(sv, new FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT));
        monShell.addView(testCenterRoot, new FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT));
        updateProfileAvatarViews();
        return monShell;
    }"""

assert old_mon_end in ma, "buildMonitorTab end anchor not found"
ma = ma.replace(old_mon_end, new_mon_end, 1)

old_tc_open = """    private void openDynamicTestCenter() {
        if (monitorMainCol == null || testCenterOverlay == null) return;
        testCenterOverlay.removeAllViews();

        LinearLayout topRow = new LinearLayout(this);
        topRow.setOrientation(LinearLayout.HORIZONTAL);
        topRow.setGravity(Gravity.CENTER_VERTICAL);
        LinearLayout.LayoutParams trLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        trLp.bottomMargin = dp(12);

        Runnable closeTestCenter = () -> {
            testCenterOverlay.setVisibility(View.GONE);
            monitorMainCol.setVisibility(View.VISIBLE);
            activeSubPageCloseAction = null;
            scrollParentToTop(monitorMainCol);
            int animMs = DeviceCompat.tabAnimDurationMs(this);
            if (animMs > 0) {
                monitorMainCol.setAlpha(0f);
                monitorMainCol.setTranslationX(-dp(18));
                monitorMainCol.animate().alpha(1f).translationX(0f).setDuration(animMs)
                        .setInterpolator(new android.view.animation.DecelerateInterpolator()).start();
            } else {
                monitorMainCol.setAlpha(1f);
                monitorMainCol.setTranslationX(0f);
            }
        };

        GradientDrawable topBarBg = new GradientDrawable();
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

new_tc_open = """    private void openDynamicTestCenter() {
        openDynamicTestCenter(true);
    }

    private void openDynamicTestCenter(boolean animate) {
        if (monitorMainScroll == null || testCenterRoot == null || testCenterOverlay == null) return;
        final int savedMonScrollY = monitorMainScroll.getScrollY();
        savedTabScrollY.put(R.id.nav_monitor, savedMonScrollY);
        savedSubSectionKey = "__TEST_CENTER__";

        testCenterRoot.removeAllViews();
        testCenterOverlay.removeAllViews();

        LinearLayout topRow = new LinearLayout(this);
        topRow.setOrientation(LinearLayout.HORIZONTAL);
        topRow.setGravity(Gravity.CENTER_VERTICAL);
        LinearLayout.LayoutParams trLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        trLp.setMargins(dp(14), dp(6), dp(14), dp(6));

        Runnable closeTestCenter = () -> {
            testCenterRoot.setVisibility(View.GONE);
            monitorMainScroll.setVisibility(View.VISIBLE);
            activeSubPageCloseAction = null;
            if ("__TEST_CENTER__".equals(savedSubSectionKey)) savedSubSectionKey = null;
            monitorMainScroll.post(() -> monitorMainScroll.scrollTo(0, savedMonScrollY));
            int animMs = DeviceCompat.tabAnimDurationMs(this);
            if (animMs > 0) {
                monitorMainScroll.setAlpha(0f);
                monitorMainScroll.setTranslationX(-dp(18));
                monitorMainScroll.animate().alpha(1f).translationX(0f).setDuration(animMs)
                        .setInterpolator(new android.view.animation.DecelerateInterpolator()).start();
            } else {
                monitorMainScroll.setAlpha(1f);
                monitorMainScroll.setTranslationX(0f);
            }
        };

        GradientDrawable topBarBg = new GradientDrawable();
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
        testCenterRoot.addView(topRow, trLp);
        testCenterRoot.addView(testCenterScroll, new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, 0, 1f));"""

assert old_tc_open in ma, "Old openDynamicTestCenter head not found"
ma = ma.replace(old_tc_open, new_tc_open, 1)

old_tc_tail = """        monitorMainCol.setVisibility(View.GONE);
        testCenterOverlay.setVisibility(View.VISIBLE);
        activeSubPageCloseAction = closeTestCenter;
        MaterialButton bottomBack = makePillOutlinedButton(tr("← होम स्क्रीन पर वापस जाएँ", "← Back to Home Screen"));
        bottomBack.setOnClickListener(v -> closeTestCenter.run());
        testCenterOverlay.addView(bottomBack);

        scrollParentToTop(testCenterOverlay);

        int animMs = DeviceCompat.tabAnimDurationMs(this);
        if (animMs > 0) {
            testCenterOverlay.setAlpha(0f);
            testCenterOverlay.setTranslationX(dp(26));
            testCenterOverlay.animate().alpha(1f).translationX(0f).setDuration(animMs + 30)
                    .setInterpolator(new android.view.animation.DecelerateInterpolator()).start();
        } else {
            testCenterOverlay.setAlpha(1f);
            testCenterOverlay.setTranslationX(0f);
        }"""

new_tc_tail = """        monitorMainScroll.setVisibility(View.GONE);
        testCenterRoot.setVisibility(View.VISIBLE);
        activeSubPageCloseAction = closeTestCenter;
        if (testCenterScroll != null) testCenterScroll.scrollTo(0, 0);

        int animMs = animate ? DeviceCompat.tabAnimDurationMs(this) : 0;
        if (animMs > 0) {
            testCenterRoot.setAlpha(0f);
            testCenterRoot.setTranslationX(dp(26));
            testCenterRoot.animate().alpha(1f).translationX(0f).setDuration(animMs + 30)
                    .setInterpolator(new android.view.animation.DecelerateInterpolator()).start();
        } else {
            testCenterRoot.setAlpha(1f);
            testCenterRoot.setTranslationX(0f);
        }"""

assert old_tc_tail in ma, "Old openDynamicTestCenter tail not found"
ma = ma.replace(old_tc_tail, new_tc_tail, 1)

ma = ma.replace(
    "        applyCollapsibleLayout(col, 1);\n        return sv;\n    }\n\n    // TAB 3: Auto & Safe",
    "        return wrapTabWithStickySubPage(sv, col, R.id.nav_alarms);\n    }\n\n    // TAB 3: Auto & Safe",
    1
)
ma = ma.replace(
    "        applyCollapsibleLayout(col, 1);\n        return sv;\n    }\n\n    // TAB 4: History",
    "        return wrapTabWithStickySubPage(sv, col, R.id.nav_safety);\n    }\n\n    // TAB 4: History",
    1
)
ma = ma.replace(
    "        applyCollapsibleLayout(histChargingContainer, 1);\n        return sv;\n    }\n\n    // TAB 5: Settings",
    "        return wrapTabWithStickySubPage(sv, histChargingContainer, R.id.nav_history);\n    }\n\n    // TAB 5: Settings",
    1
)
ma = ma.replace(
    "        applyCollapsibleLayout(col, 1);\n        return sv;\n    }\n\n    private void showVoicePickerDialog()",
    "        return wrapTabWithStickySubPage(sv, col, R.id.nav_settings);\n    }\n\n    private void showVoicePickerDialog()",
    1
)

old_acl_start = "    private void applyCollapsibleLayout(LinearLayout container, int defaultExpandedCount) {"
idx_acl_start = ma.index(old_acl_start)
idx_acl_end = ma.index("    private File getProfileAvatarFile() {", idx_acl_start)

new_wrap_method = """    private interface BoolAction { void run(boolean animate); }

    private View wrapTabWithStickySubPage(ScrollView sv, LinearLayout container, int tabId) {
        tabScrollViews.put(tabId, sv);
        LinearLayout tabShell = new LinearLayout(this);
        tabShell.setOrientation(LinearLayout.VERTICAL);

        LinearLayout subPageBar = new LinearLayout(this);
        subPageBar.setOrientation(LinearLayout.HORIZONTAL);
        subPageBar.setGravity(Gravity.CENTER_VERTICAL);
        subPageBar.setVisibility(View.GONE);
        GradientDrawable barBg = new GradientDrawable();
        barBg.setColor(bgCard);
        barBg.setCornerRadius(dp(18));
        barBg.setStroke(dp(1), strokeClr);
        subPageBar.setBackground(barBg);
        subPageBar.setPadding(dp(10), dp(10), dp(12), dp(10));
        LinearLayout.LayoutParams spbLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        spbLp.setMargins(dp(14), dp(6), dp(14), dp(6));

        TextView backChip = new TextView(this);
        backChip.setText(tr("← वापस", "← Back"));
        backChip.setTextSize(13.5f);
        backChip.setTypeface(Typeface.DEFAULT_BOLD);
        backChip.setTextColor(onPrimaryContainer);
        backChip.setPadding(dp(14), dp(8), dp(14), dp(8));
        GradientDrawable backBg = new GradientDrawable();
        backBg.setColor(primaryContainer);
        backBg.setCornerRadius(dp(20));
        backBg.setStroke(dp(1), accentPrimary);
        backChip.setBackground(backBg);
        subPageBar.addView(backChip);

        TextView subPageTitle = new TextView(this);
        subPageTitle.setTextSize(16.5f);
        subPageTitle.setTypeface(Typeface.DEFAULT_BOLD);
        subPageTitle.setTextColor(textPrimary);
        subPageTitle.setPadding(dp(12), 0, dp(4), 0);
        subPageBar.addView(subPageTitle, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

        tabShell.addView(subPageBar, spbLp);
        tabShell.addView(sv, new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, 0, 1f));

        if (container == null) return tabShell;

        final java.util.List<View> allOriginalChildren = new java.util.ArrayList<>();
        for (int i = 0; i < container.getChildCount(); i++) {
            allOriginalChildren.add(container.getChildAt(i));
        }

        final View[] openedChildRef = new View[]{null};
        final View[] openedBodyRef = new View[]{null};
        final View[] openedArrowRef = new View[]{null};
        final View[] openedHeaderRef = new View[]{null};
        final int[] savedParentScrollRef = new int[]{0};
        final java.util.Map<View, Integer> savedVisibilities = new java.util.HashMap<>();

        final Runnable closeSubPage = () -> {
            if (openedChildRef[0] == null) return;
            subPageBar.setVisibility(View.GONE);
            if (openedBodyRef[0] != null) openedBodyRef[0].setVisibility(View.GONE);
            if (openedArrowRef[0] != null) openedArrowRef[0].setVisibility(View.VISIBLE);
            if (openedHeaderRef[0] != null) openedHeaderRef[0].setVisibility(View.VISIBLE);
            for (View sib : allOriginalChildren) {
                Integer prevVis = savedVisibilities.get(sib);
                sib.setVisibility(prevVis != null ? prevVis : View.VISIBLE);
            }
            openedChildRef[0] = null;
            openedBodyRef[0] = null;
            openedArrowRef[0] = null;
            openedHeaderRef[0] = null;
            savedVisibilities.clear();
            activeSubPageCloseAction = null;
            savedSubSectionKey = null;
            savedSubPageScrollY = 0;

            final int restoreY = savedParentScrollRef[0];
            sv.post(() -> sv.scrollTo(0, restoreY));

            int animMs = DeviceCompat.tabAnimDurationMs(this);
            if (animMs > 0) {
                container.setAlpha(0f);
                container.setTranslationX(-dp(18));
                container.animate()
                        .alpha(1f)
                        .translationX(0f)
                        .setDuration(animMs)
                        .setInterpolator(new android.view.animation.DecelerateInterpolator())
                        .start();
            } else {
                container.setAlpha(1f);
                container.setTranslationX(0f);
            }
        };

        backChip.setOnClickListener(v -> closeSubPage.run());

        int sectionIndex = 0;
        for (View child : allOriginalChildren) {
            LinearLayout card = findCollapsibleInner(child);
            if (card == null) continue;
            final int secIdx = sectionIndex++;

            card.setPadding(dp(16), dp(18), dp(16), dp(18));
            if (child.getLayoutParams() instanceof LinearLayout.LayoutParams) {
                ((LinearLayout.LayoutParams) child.getLayoutParams()).bottomMargin = dp(12);
            }

            View first = card.getChildAt(0);
            first.setPadding(dp(2), dp(8), dp(2), dp(8));
            final String sectionTitle = extractCardTitle(first);
            final String sectionKey = tabId + "::sec_" + secIdx;

            View textCol = first.findViewWithTag("CARD_TEXT_COL");
            if (textCol instanceof android.view.ViewGroup) {
                android.view.ViewGroup tcg = (android.view.ViewGroup) textCol;
                if (tcg.getChildCount() > 0 && tcg.getChildAt(0) instanceof TextView) {
                    ((TextView) tcg.getChildAt(0)).setTextSize(16f);
                }
                if (tcg.getChildCount() > 1 && tcg.getChildAt(1) instanceof TextView) {
                    TextView subTv = (TextView) tcg.getChildAt(1);
                    subTv.setTextSize(12.5f);
                    subTv.setPadding(0, dp(4), 0, 0);
                }
            }

            View arrowView = first.findViewWithTag("CARD_ARROW");
            LinearLayout bodyBox = new LinearLayout(this);
            bodyBox.setOrientation(LinearLayout.VERTICAL);
            bodyBox.setPadding(0, dp(4), 0, dp(4));

            java.util.List<View> toMove = new java.util.ArrayList<>();
            java.util.List<android.view.ViewGroup.LayoutParams> lps = new java.util.ArrayList<>();
            for (int c = 1; c < card.getChildCount(); c++) {
                View v = card.getChildAt(c);
                toMove.add(v);
                lps.add(v.getLayoutParams());
            }
            for (int c = card.getChildCount() - 1; c >= 1; c--) {
                card.removeViewAt(c);
            }
            for (int k = 0; k < toMove.size(); k++) {
                if (lps.get(k) != null) bodyBox.addView(toMove.get(k), lps.get(k));
                else bodyBox.addView(toMove.get(k));
            }

            bodyBox.setVisibility(View.GONE);
            card.addView(bodyBox, new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));

            if (arrowView instanceof TextView) {
                arrowView.setVisibility(View.VISIBLE);
                ((TextView) arrowView).setText("›");
                ((TextView) arrowView).setTextSize(22f);
                ((TextView) arrowView).setPadding(dp(12), dp(2), dp(4), dp(2));
            }

            final BoolAction openAction = animate -> {
                if (openedChildRef[0] == child) return;
                if (activeSubPageCloseAction != null) {
                    activeSubPageCloseAction.run();
                }
                if (animate) {
                    savedParentScrollRef[0] = sv.getScrollY();
                    savedTabScrollY.put(tabId, savedParentScrollRef[0]);
                } else {
                    Integer prevY = savedTabScrollY.get(tabId);
                    savedParentScrollRef[0] = prevY != null ? prevY : 0;
                }
                savedVisibilities.clear();
                for (View sib : allOriginalChildren) {
                    savedVisibilities.put(sib, sib.getVisibility());
                    if (sib != child) sib.setVisibility(View.GONE);
                }
                child.setVisibility(View.VISIBLE);
                first.setVisibility(View.GONE);
                if (arrowView != null) arrowView.setVisibility(View.GONE);
                bodyBox.setVisibility(View.VISIBLE);
                subPageTitle.setText(sectionTitle.isEmpty() ? tr("सेटिंग्स", "Settings") : sectionTitle);
                subPageBar.setVisibility(View.VISIBLE);

                openedChildRef[0] = child;
                openedBodyRef[0] = bodyBox;
                openedArrowRef[0] = arrowView;
                openedHeaderRef[0] = first;
                activeSubPageCloseAction = closeSubPage;
                savedSubSectionKey = sectionKey;
                sv.scrollTo(0, 0);

                int animMs = animate ? DeviceCompat.tabAnimDurationMs(this) : 0;
                if (animMs > 0) {
                    container.setAlpha(0f);
                    container.setTranslationX(dp(26));
                    container.animate()
                            .alpha(1f)
                            .translationX(0f)
                            .setDuration(animMs + 30)
                            .setInterpolator(new android.view.animation.DecelerateInterpolator())
                            .start();
                } else {
                    container.setAlpha(1f);
                    container.setTranslationX(0f);
                }
            };

            subSectionOpeners.put(sectionKey, () -> openAction.run(false));

            View.OnClickListener openSubPage = v -> openAction.run(true);
            first.setClickable(true);
            first.setFocusable(true);
            first.setOnClickListener(openSubPage);
            child.setClickable(true);
            child.setOnClickListener(openSubPage);
        }
        return tabShell;
    }

"""
ma = ma[:idx_acl_start] + new_wrap_method + ma[idx_acl_end:]

old_dup_widget = """        addSwitchRow(rulesCard,
                tr("📊 लॉक स्क्रीन स्मार्ट चार्जिंग विजेट", "📊 Lock Screen Smart Charging Widget"),
                tr("केवल चार्जिंग के दौरान लॉक स्क्रीन पर तापमान और समय का लाइव ग्राफ (अनप्लग पर 0 RAM)",
                   "Shows live Temperature & ETA graph on Lock Screen while charging only (0 RAM unplugged)"),
                Prefs.LOCKSCREEN_WIDGET_ENABLED, null);"""
assert old_dup_widget in ma, "Duplicate LOCKSCREEN_WIDGET_ENABLED row in Alarms not found"
ma = ma.replace(old_dup_widget, "", 1)

old_adv_toggle = """        TextView toggle = new TextView(this);
        toggle.setText(tr("⚙️ एडवांस सेटिंग्स  ▾", "⚙️ Advanced Settings  ▾"));"""
new_adv_toggle = """        TextView toggle = new TextView(this);
        toggle.setText(tr("एडवांस सेटिंग्स  ▾", "Advanced Settings  ▾"));
        setLeadingIcon(toggle, R.drawable.ic_sec_tune, compact ? 14 : 16, accentPrimary);"""
assert old_adv_toggle in ma, "addAdvancedDrawer toggle anchor not found"
ma = ma.replace(old_adv_toggle, new_adv_toggle, 1)

old_adv_click = """        toggle.setOnClickListener(v -> {
            try {
                if (DeviceCompat.isSafeForTransitions(this)) {
                    android.transition.TransitionManager.beginDelayedTransition(wrap);
                }
            } catch (Exception ignored) {}
            boolean open = content.getVisibility() != View.VISIBLE;
            content.setVisibility(open ? View.VISIBLE : View.GONE);
            toggle.setText(open
                    ? tr("⚙️ एडवांस सेटिंग्स  ▴", "⚙️ Advanced Settings  ▴")
                    : tr("⚙️ एडवांस सेटिंग्स  ▾", "⚙️ Advanced Settings  ▾"));"""

new_adv_click = """        toggle.setOnClickListener(v -> {
            boolean open = content.getVisibility() != View.VISIBLE;
            content.setVisibility(open ? View.VISIBLE : View.GONE);
            toggle.setText(open
                    ? tr("एडवांस सेटिंग्स  ▴", "Advanced Settings  ▴")
                    : tr("एडवांस सेटिंग्स  ▾", "Advanced Settings  ▾"));
            if (parentCard != null) parentCard.requestLayout();"""
assert old_adv_click in ma, "addAdvancedDrawer click anchor not found"
ma = ma.replace(old_adv_click, new_adv_click, 1)

old_lock_pill_text = '            lockPill.setText(locked ? tr("🔒 दबाकर रखें", "🔒 Hold 1.2s") : tr("🔓 लॉक करें", "🔓 Lock"));'
new_lock_pill_text = '''            lockPill.setText(locked ? tr("दबाकर रखें", "Hold 1.2s") : tr("लॉक करें", "Lock"));
            setLeadingIcon(lockPill, locked ? R.drawable.ic_ui_lock : R.drawable.ic_ui_unlock, 13, locked ? accentPrimary : onPrimaryContainer);'''
assert old_lock_pill_text in ma, "lockPill text anchor not found"
ma = ma.replace(old_lock_pill_text, new_lock_pill_text, 1)

ma = ma.replace('lockPill.setText(tr("⏳ अनलॉक हो रहा...", "⏳ Unlocking..."));',
                'lockPill.setText(tr("अनलॉक हो रहा...", "Unlocking..."));')
ma = ma.replace('tr("🔓 स्लाइडर अनलॉक हुआ — बदलाव करके दोबारा लॉक करें",',
                'tr("स्लाइडर अनलॉक हुआ — बदलाव करके दोबारा लॉक करें",')
ma = ma.replace('"🔓 Slider unlocked — adjust then tap Lock"),',
                '"Slider unlocked — adjust then tap Lock"),')
ma = ma.replace('tr("🔒 स्लाइडर लॉक किया गया", "🔒 Slider locked"),',
                'tr("स्लाइडर लॉक किया गया", "Slider locked"),')
ma = ma.replace('tr("🔒 अनलॉक करने के लिए 1.2 सेकंड दबाकर रखें", "🔒 Press & hold 1.2s to unlock"),',
                'tr("अनलॉक करने के लिए 1.2 सेकंड दबाकर रखें", "Press & hold 1.2s to unlock"),')

old_applock_ico = """                TextView ico = new TextView(this);
                ico.setText("🔐");
                ico.setTextSize(42f);
                ico.setGravity(Gravity.CENTER);
                appLockOverlay.addView(ico);"""
new_applock_ico = """                ImageView ico = new ImageView(this);
                ico.setImageResource(R.drawable.ic_ui_lock);
                ico.setColorFilter(accentPrimary);
                appLockOverlay.addView(ico, new LinearLayout.LayoutParams(dp(56), dp(56)));"""
assert old_applock_ico in ma, "App lock overlay ico anchor not found"
ma = ma.replace(old_applock_ico, new_applock_ico, 1)

btn_replacements = [
    ('MaterialButton mahBtn = makePillOutlinedButton(tr("⚡ बैटरी डिज़ाइन क्षमता (mAh) सेट करें", "⚡ Set Design Capacity (mAh)"));',
     'MaterialButton mahBtn = makePillOutlinedButton(tr("बैटरी डिज़ाइन क्षमता (mAh) सेट करें", "Set Design Capacity (mAh)"));\n        setButtonIcon(mahBtn, R.drawable.ic_ui_bolt, accentPrimary);'),
    ('MaterialButton copyMonthlyBtn = makePillOutlinedButton(tr("📋 मासिक रिपोर्ट कॉपी करें", "📋 Copy 30-Day Report"));',
     'MaterialButton copyMonthlyBtn = makePillOutlinedButton(tr("मासिक रिपोर्ट कॉपी करें", "Copy 30-Day Report"));\n        setButtonIcon(copyMonthlyBtn, R.drawable.ic_ui_copy, accentPrimary);'),
    ('MaterialButton clearBtn = makePillOutlinedButton(tr("🗑️ सेशन हिस्ट्री साफ़ करें", "🗑️ Clear Session History"));',
     'MaterialButton clearBtn = makePillOutlinedButton(tr("सेशन हिस्ट्री साफ़ करें", "Clear Session History"));\n        setButtonIcon(clearBtn, R.drawable.ic_ui_delete, accentPrimary);'),
    ('MaterialButton pickPhotoBtn = makePillOutlinedButton(tr("📷 फ़ोटो चुनें / बदलें", "📷 Add / Change Photo"));',
     'MaterialButton pickPhotoBtn = makePillOutlinedButton(tr("फ़ोटो चुनें / बदलें", "Add / Change Photo"));\n        setButtonIcon(pickPhotoBtn, R.drawable.ic_sec_camera, accentPrimary);'),
    ('MaterialButton gDriveSaveBtn = makePillOutlinedButton(tr("☁️ Google Drive बैकअप", "☁️ Google Drive Backup"));',
     'MaterialButton gDriveSaveBtn = makePillOutlinedButton(tr("Google Drive बैकअप", "Google Drive Backup"));\n        setButtonIcon(gDriveSaveBtn, R.drawable.ic_sec_cloud, accentPrimary);'),
    ('MaterialButton manageFilesBtn = makePillOutlinedButton(tr("📂 बैकअप फ़ाइल मैनेजर", "📂 Manage Backups"));',
     'MaterialButton manageFilesBtn = makePillOutlinedButton(tr("बैकअप फ़ाइल मैनेजर", "Manage Backups"));\n        setButtonIcon(manageFilesBtn, R.drawable.ic_ui_folder, accentPrimary);'),
    ('MaterialButton playGuideBtn = makePillOutlinedButton(tr("🔊 पूरा ऐप ट्यूटोरियल सुनें", "🔊 Play Full App Guide"));',
     'MaterialButton playGuideBtn = makePillOutlinedButton(tr("पूरा ऐप ट्यूटोरियल सुनें", "Play Full App Guide"));\n        setButtonIcon(playGuideBtn, R.drawable.ic_ui_volume, accentPrimary);'),
    ('MaterialButton unlockBtn = makePillOutlinedButton(tr("🔓 अनलॉक करें", "🔓 Unlock App"));',
     'MaterialButton unlockBtn = makePillOutlinedButton(tr("अनलॉक करें", "Unlock App"));\n                setButtonIcon(unlockBtn, R.drawable.ic_ui_unlock, accentPrimary);'),
    ('testVoiceBtn.setText(tr("🔊 सुनकर जांचें (Test Voice)", "🔊 Test Voice"));',
     'testVoiceBtn.setText(tr("सुनकर जांचें (Test Voice)", "Test Voice"));\n        setButtonIcon(testVoiceBtn, R.drawable.ic_ui_volume, accentPrimary);'),
    ('TextView btn = makeQuickChip(tr("▶ टेस्ट", "▶ Test"), v -> onTest.run());',
     'TextView btn = makeQuickChip(tr("टेस्ट", "Test"), v -> onTest.run());\n        setLeadingIcon(btn, R.drawable.ic_ui_play, 14, onPrimaryContainer);'),
    ('histSegChargingBtn.setText(tr("⚡ चार्जिंग सेशन", "⚡ Charging Sessions"));',
     'histSegChargingBtn.setText(tr("चार्जिंग सेशन", "Charging Sessions"));\n        setLeadingIcon(histSegChargingBtn, R.drawable.ic_ui_bolt, 15, accentPrimary);'),
]
for old_s, new_s in btn_replacements:
    assert old_s in ma, f"Button replacement anchor not found: {old_s[:60]}"
    ma = ma.replace(old_s, new_s, 1)

text_cleanups = [
    ('tr("🌙 फोन DND व स्लीप मोड ऑटो-सिंक", "🌙 Auto-Sync with Phone DND & Sleep Mode")',
     'tr("फोन DND व स्लीप मोड ऑटो-सिंक", "Auto-Sync with Phone DND & Sleep Mode")'),
    ('tr("🌙 फोन DND / स्लीप मोड अभी सक्रिय है — अलार्म धीमे वॉल्यूम पर ही बजेगा", "🌙 Phone DND / Sleep Mode is currently ACTIVE — alarm stays capped at low volume")',
     'tr("फोन DND / स्लीप मोड अभी सक्रिय है — अलार्म धीमे वॉल्यूम पर ही बजेगा", "Phone DND / Sleep Mode is currently ACTIVE — alarm stays capped at low volume")'),
    ('tr("ℹ️ DND चालू होने पर अलार्म धीरे से बढ़कर तेज़ नहीं होगा, चुने गए % पर ही सीमित रहेगा", "ℹ️ When DND is ON, alarm will NOT ramp up and stays capped at your selected %")',
     'tr("DND चालू होने पर अलार्म धीरे से बढ़कर तेज़ नहीं होगा, चुने गए % पर ही सीमित रहेगा", "When DND is ON, alarm will NOT ramp up and stays capped at your selected %")'),
    ('tr("🔊 अलार्म वॉल्यूम", "🔊 Alarm Volume")', 'tr("अलार्म वॉल्यूम", "Alarm Volume")'),
    ('tr("📊 मासिक चार्जिंग विश्लेषण (पिछले 30 दिन)", "📊 Monthly Charging Analysis (Last 30 Days)")',
     'tr("मासिक चार्जिंग विश्लेषण (पिछले 30 दिन)", "Monthly Charging Analysis (Last 30 Days)")'),
    ('tr("🌙 डार्क मोड (प्रोफ़ाइल से सीधा बदलाव)", "🌙 Dark Mode (Direct Toggle)")',
     'tr("डार्क मोड (प्रोफ़ाइल से सीधा बदलाव)", "Dark Mode (Direct Toggle)")'),
    ('tr("🔐 ऐप लॉक व बायोमेट्रिक सुरक्षा", "🔐 App Lock & Biometric Security")',
     'tr("ऐप लॉक व बायोमेट्रिक सुरक्षा", "App Lock & Biometric Security")'),
    ('tr("☁️ क्लाउड बैकअप और डेटा सिंक", "☁️ Cloud Backup & Data Sync")',
     'tr("क्लाउड बैकअप और डेटा सिंक", "Cloud Backup & Data Sync")'),
    ('tr("🔊 आवाज़ का वॉल्यूम (टीटीएस वॉल्यूम)", "🔊 Voice Volume (TTS Volume)")',
     'tr("आवाज़ का वॉल्यूम (टीटीएस वॉल्यूम)", "Voice Volume (TTS Volume)")'),
    ('tr("☁️ क्लाउड बैकअप सफलतापूर्वक सेव हुआ (" + count + " सेटिंग्स व रिकॉर्ड)",',
     'tr("क्लाउड बैकअप सफलतापूर्वक सेव हुआ (" + count + " सेटिंग्स व रिकॉर्ड)",'),
    ('"☁️ Cloud backup saved successfully (" + count + " items)")',
     '"Cloud backup saved successfully (" + count + " items)")'),
    ('tr("☁️ डेटा Google क्लाउड सिंक के लिए अपडेट हो गया",',
     'tr("डेटा Google क्लाउड सिंक के लिए अपडेट हो गया",'),
    ('"☁️ Settings queued for Google Cloud Auto-Sync")',
     '"Settings queued for Google Cloud Auto-Sync")'),
    ('tr("☁️ Google Drive खुल रहा है — \'Save\' पर टैप करके बैकअप अपलोड करें",',
     'tr("Google Drive खुल रहा है — \'Save\' पर टैप करके बैकअप अपलोड करें",'),
    ('"☁️ Opening Google Drive — tap Save to upload your backup")',
     '"Opening Google Drive — tap Save to upload your backup")'),
    ('tr("⚡ त्वरित लोकल बैकअप (ऐप फ़ाइल मैनेजर में सेव करें)", "⚡ Quick Local Backup (Save in App Manager)")',
     'tr("त्वरित लोकल बैकअप (ऐप फ़ाइल मैनेजर में सेव करें)", "Quick Local Backup (Save in App Manager)")'),
    ('tr("☁️ Google Drive से रीस्टोर करें (Drive फ़ाइल चुनें)", "☁️ Restore from Google Drive")',
     'tr("Google Drive से रीस्टोर करें (Drive फ़ाइल चुनें)", "Restore from Google Drive")'),
    ('tr("📂 सेव किए गए लोकल बैकअप से 1-टैप रीस्टोर", "📂 1-Tap Restore from Managed Local Backups")',
     'tr("सेव किए गए लोकल बैकअप से 1-टैप रीस्टोर", "1-Tap Restore from Managed Local Backups")'),
    ('tr("☁️ Google Drive पर अपलोड करें", "☁️ Upload to Google Drive")',
     'tr("Google Drive पर अपलोड करें", "Upload to Google Drive")'),
    ('tr("🗑️ यह फ़ाइल डिलीट करें", "🗑️ Delete This File")',
     'tr("यह फ़ाइल डिलीट करें", "Delete This File")'),
    ('tr("🔒 100% लोकल • गैलरी: Pictures/ChargeAlarm • कुल फोटो: " + entries.size(),',
     'tr("100% लोकल • गैलरी: Pictures/ChargeAlarm • कुल फोटो: " + entries.size(),'),
    ('"🔒 100% Local • Gallery: Pictures/ChargeAlarm • Saved: " + entries.size())',
     '"100% Local • Gallery: Pictures/ChargeAlarm • Saved: " + entries.size())'),
    ('tr("⚡ फास्ट चार्जिंग डिटेक्टर तैयार — चार्जर जोड़ें", "⚡ Fast Charging Detector Ready — Plug in charger")',
     'tr("फास्ट चार्जिंग डिटेक्टर तैयार — चार्जर जोड़ें", "Fast Charging Detector Ready — Plug in charger")'),
    ('tr("⚡ सुपर फास्ट चार्जिंग", "⚡ Super Fast Charging")',
     'tr("सुपर फास्ट चार्जिंग", "Super Fast Charging")'),
    ('tr("⚡ फास्ट चार्जिंग चालू है", "⚡ Fast Charging")',
     'tr("फास्ट चार्जिंग चालू है", "Fast Charging")'),
]
for old_t, new_t in text_cleanups:
    if old_t in ma:
        ma = ma.replace(old_t, new_t)

with open(ma_path, "w", encoding="utf-8") as f:
    f.write(ma)
print("OK: MainActivity.java updated for v23.0")
PYEOF

echo "=== ChargeAlarm v23.0 patch applied successfully ==="
