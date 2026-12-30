package com.chargealarm.app;

import android.Manifest;
import android.content.BroadcastReceiver;
import android.content.Context;
import androidx.biometric.BiometricPrompt;
import androidx.biometric.BiometricManager;
import java.io.InputStream;
import java.io.FileOutputStream;
import java.io.File;
import android.view.ViewOutlineProvider;
import android.graphics.Outline;
import android.graphics.BitmapFactory;
import android.content.Intent;
import android.content.IntentFilter;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.content.res.ColorStateList;
import android.graphics.Bitmap;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.media.Ringtone;
import android.media.RingtoneManager;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.os.PowerManager;
import android.provider.Settings;
import android.speech.tts.TextToSpeech;
import android.speech.tts.Voice;
import android.text.InputType;
import android.view.Gravity;
import android.view.View;
import android.widget.EditText;
import android.widget.FrameLayout;
import android.widget.ImageView;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;

import androidx.activity.result.ActivityResultLauncher;
import androidx.activity.result.contract.ActivityResultContracts;
import androidx.appcompat.app.AlertDialog;
import androidx.appcompat.app.AppCompatActivity;
import androidx.core.app.ActivityCompat;
import androidx.core.content.ContextCompat;
import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowInsetsCompat;
import androidx.core.view.WindowInsetsControllerCompat;

import com.google.android.material.bottomnavigation.BottomNavigationView;
import com.google.android.material.button.MaterialButton;
import com.google.android.material.card.MaterialCardView;
import com.google.android.material.chip.Chip;
import com.google.android.material.chip.ChipGroup;
import com.google.android.material.color.DynamicColors;
import com.google.android.material.color.MaterialColors;
import com.google.android.material.materialswitch.MaterialSwitch;
import com.google.android.material.navigation.NavigationBarView;
import com.google.android.material.slider.Slider;

import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.Set;

public class MainActivity extends AppCompatActivity {

    private int bgMain, bgNav, bgCard, bgTile, strokeClr, textPrimary, textSub, accentPrimary, primaryContainer, onPrimaryContainer;
    private static final int ACCENT_GREEN = 0xFF10B981;
    private static final int ACCENT_AMBER = 0xFFF59E0B;
    private static final int ACCENT_RED = 0xFFEF4444;

    private boolean isDark, isHi;
    private SharedPreferences prefs;
    private BatteryGaugeView gaugeView;
    private HealthChartView healthChartView;
    private TextView statusPill, ramStatusText, capacityText, speedBanner, adviceText, schedSummaryText;
    private TextView etaTargetLbl, etaTargetVal, etaFullLbl, etaFullVal;
    private TextView tempVal, tempSub, powerVal, powerSub, voltVal, voltSub, healthVal, healthSub;
    private TextView targetLabel, ringtoneLabel, vibPatternLabel, voiceLabel;
    private TextView kpiSessions, kpiGain, kpiAvgTime;
    private Slider targetSlider;
    private ChipGroup customAlertsGroup;
    private MaterialButton overlayBtn, battOptBtn;
    private LinearLayout historyContainer, intruderLogContainer, idleLogContainer;
    private TextView intruderCountPill, idleLatestVal, idleAvgVal, idleVerdictPill, idleLiveText;
    private TextView monthlySessionsVal, monthlyRangeVal, monthlyTempVal, monthlyPlugVal, monthlyInsightText;

    private View tabMonitor, tabAlarms, tabSafety, tabHistory, tabSettings;
    private TextToSpeech voiceQueryTts;

    private final Handler handler = new Handler(Looper.getMainLooper());
    private Runnable statsTicker;
    private boolean closeReceiverRegistered = false;
    private int currentTabId = R.id.nav_monitor;
    private TextView customAlertModeLabel, motionSensLabel;
    private TextView activeDashSafety, activeDashAlarms, activeDashVoice;
    private LinearLayout activeDashPillsRow;
    private LinearLayout mainTopBar;
    private View histSegBar;
    private boolean isAmoled;
    private int systemBarTopInset = 0;
    private final java.util.List<View> subTopBars = new java.util.ArrayList<>();
    private TextView profileSummaryLabel, profileNameHeading, cloudBackupStatusLabel;
    private ImageView profileAvatarView, monitorAvatarView, topProfileAvatar;
    private MaterialButton settingsTopBtn;
    private BottomNavigationView bottomNavView;
    private int lastMainTabId = R.id.nav_monitor;
    private static boolean sessionAppUnlocked = false;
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
    private ScrollView monitorMainScroll;
    private FrameLayout rootHostFrame;
    private LinearLayout searchOverlay;
    private EditText searchInputBox;
    private LinearLayout searchResultsCol;
    private LinearLayout searchQuickChipsCol;
    private final java.util.List<SettingsSearchEngine.SearchEntry> searchIndex = new java.util.ArrayList<>();
    private LinearLayout appLockOverlay;
    private TextView monitorGreetingBanner;
    private LinearLayout monitorProfileBar;
    private MaterialButton removePhotoBtn;
    private LinearLayout histChargingContainer, histAlertsContainer, alertsListBox;
    private TextView histSegChargingBtn, histSegAlertsBtn, alertsCountLabel;
    private int activeHistorySubTab = 0;
    private Runnable activeSubPageCloseAction = null;
    private LinearLayout monitorMainCol, testCenterOverlay;
    private TextView targetLockBtn;
    private final ActivityResultLauncher<String> profilePhotoPicker =
            registerForActivityResult(new ActivityResultContracts.GetContent(), uri -> {
                if (uri != null) saveProfilePhotoFromUri(uri);
            });

    private final BroadcastReceiver closeAppReceiver = new BroadcastReceiver() {
        @Override
        public void onReceive(Context context, Intent intent) {
            if (Prefs.ACTION_CLOSE_APP.equals(intent.getAction())) {
                finishAndRemoveTask();
            }
        }
    };

    private final ActivityResultLauncher<Intent> ringtoneLauncher =
            registerForActivityResult(new ActivityResultContracts.StartActivityForResult(), res -> {
                if (res.getResultCode() == RESULT_OK && res.getData() != null) {
                    Uri uri = res.getData().getParcelableExtra(RingtoneManager.EXTRA_RINGTONE_PICKED_URI);
                    String val = uri != null ? uri.toString() : "";
                    prefs.edit().putString(Prefs.ALARM_RINGTONE_URI, val).apply();
                    updateRingtoneLabel();
                }
            });

    private final ActivityResultLauncher<Intent> cloudBackupCreateLauncher =
            registerForActivityResult(new ActivityResultContracts.StartActivityForResult(), res -> {
                if (res.getResultCode() == RESULT_OK && res.getData() != null && res.getData().getData() != null) {
                    try {
                        int count = CloudBackupManager.exportToUri(this, res.getData().getData(), "Local");
                        updateCloudBackupStatusLabel();
                        Toast.makeText(this,
                                tr("क्लाउड बैकअप सफलतापूर्वक सेव हुआ (" + count + " सेटिंग्स व रिकॉर्ड)",
                                   "Cloud backup saved successfully (" + count + " items)"),
                                Toast.LENGTH_LONG).show();
                    } catch (Exception e) {
                        Toast.makeText(this,
                                tr("बैकअप सेव करने में त्रुटि: " + e.getMessage(),
                                   "Backup failed: " + e.getMessage()),
                                Toast.LENGTH_LONG).show();
                    }
                }
            });

    private final ActivityResultLauncher<Intent> cloudBackupRestoreLauncher =
            registerForActivityResult(new ActivityResultContracts.StartActivityForResult(), res -> {
                if (res.getResultCode() == RESULT_OK && res.getData() != null && res.getData().getData() != null) {
                    try {
                        int count = CloudBackupManager.importFromUri(this, res.getData().getData(), "Cloud/Local");
                        Toast.makeText(this,
                                tr("क्लाउड बैकअप रीस्टोर हुआ (" + count + " आइटम) — ऐप अपडेट हो रहा है",
                                   "Cloud backup restored (" + count + " items) — refreshing app"),
                                Toast.LENGTH_LONG).show();
                        recreatePreservingState();
                    } catch (Exception e) {
                        Toast.makeText(this,
                                tr("बैकअप रीस्टोर नहीं हो सका: मान्य ChargeAlarm बैकअप फ़ाइल चुनें",
                                   "Restore failed: please choose a valid ChargeAlarm backup file"),
                                Toast.LENGTH_LONG).show();
                    }
                }
            });

    @Override
    protected void onSaveInstanceState(Bundle outState) {
        captureNavStateForRecreate();
        super.onSaveInstanceState(outState);
        outState.putInt("active_tab_id", savedTabId);
        outState.putInt("nav_saved_tab_id", savedTabId);
        if (savedSubSectionKey != null) {
            outState.putString("nav_saved_sub_key", savedSubSectionKey);
            outState.putInt("nav_saved_sub_scroll_y", savedSubPageScrollY);
        }
    }

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        if (savedInstanceState != null) {
            savedTabId = savedInstanceState.getInt("nav_saved_tab_id",
                    savedInstanceState.getInt("active_tab_id", savedTabId));
            currentTabId = savedTabId;
            if (savedInstanceState.containsKey("nav_saved_sub_key")) {
                savedSubSectionKey = savedInstanceState.getString("nav_saved_sub_key", savedSubSectionKey);
                savedSubPageScrollY = savedInstanceState.getInt("nav_saved_sub_scroll_y", savedSubPageScrollY);
            }
        }
        getOnBackPressedDispatcher().addCallback(this, new androidx.activity.OnBackPressedCallback(true) {
            @Override
            public void handleOnBackPressed() {
                if (searchOverlay != null && searchOverlay.getVisibility() == View.VISIBLE) {
                    closeSearchOverlay();
                    return;
                }
                if (activeSubPageCloseAction != null) {
                    Runnable close = activeSubPageCloseAction;
                    activeSubPageCloseAction = null;
                    close.run();
                } else if (currentTabId == R.id.nav_settings) {
                    returnFromSettingsTab();
                } else {
                    setEnabled(false);
                    getOnBackPressedDispatcher().onBackPressed();
                    setEnabled(true);
                }
            }
        });
        Prefs.ensureDefaults(this);
        prefs = Prefs.get(this);
        isDark = Prefs.isDark(this);
        isHi = Prefs.isHindi(this);

        // Material 3 (Material You) Theme + Android 12+ Dynamic Color (crash-safe)
        setTheme(isDark ? R.style.Theme_ChargeAlarm_Dark : R.style.Theme_ChargeAlarm_Light);
        try {
            if (prefs.getBoolean(Prefs.DYNAMIC_COLOR_ENABLED, true)) {
                DynamicColors.applyToActivityIfAvailable(this);
            }
        } catch (Throwable ignored) {}
        super.onCreate(savedInstanceState);

        try { resolveMaterial3Colors(); } catch (Throwable ignored) {}
        try { askNotificationPermission(); } catch (Throwable ignored) {}
        try { syncServiceWithChargerState(); } catch (Throwable ignored) {}
        try { BatteryCheckReceiver.syncSchedule(this); } catch (Throwable ignored) {}

        try {
            BatteryInfo b = BatteryInfo.read(this);
            new ChargeHistoryStore(this).recordHealthSnapshot(
                    BatteryMonitorService.computeHealthScore(b, b.temperatureC), b.temperatureC);
        } catch (Throwable ignored) {}

        buildUi();

        try {
            ContextCompat.registerReceiver(this, closeAppReceiver,
                    new IntentFilter(Prefs.ACTION_CLOSE_APP), ContextCompat.RECEIVER_NOT_EXPORTED);
            closeReceiverRegistered = true;
        } catch (Throwable ignored) {}
    }

    private void resolveMaterial3Colors() {
        accentPrimary = MaterialColors.getColor(this, com.google.android.material.R.attr.colorPrimary,
                isDark ? 0xFF7DD3FC : 0xFF0284C7);
        primaryContainer = MaterialColors.getColor(this, com.google.android.material.R.attr.colorPrimaryContainer,
                isDark ? 0xFF004D66 : 0xFFE0F2FE);
        onPrimaryContainer = MaterialColors.getColor(this, com.google.android.material.R.attr.colorOnPrimaryContainer,
                isDark ? 0xFFC4E7FF : 0xFF075985);
        bgMain = MaterialColors.getColor(this, com.google.android.material.R.attr.colorSurfaceContainerLowest,
                isDark ? 0xFF0D111A : 0xFFF3F6FB);
        bgCard = MaterialColors.getColor(this, com.google.android.material.R.attr.colorSurfaceContainerLow,
                isDark ? 0xFF161D2B : 0xFFFFFFFF);
        bgTile = MaterialColors.getColor(this, com.google.android.material.R.attr.colorSurfaceContainerHigh,
                isDark ? 0xFF202A3D : 0xFFEAF0F8);
        bgNav = MaterialColors.getColor(this, com.google.android.material.R.attr.colorSurfaceContainer,
                isDark ? 0xFF121824 : 0xFFFFFFFF);
        strokeClr = MaterialColors.getColor(this, com.google.android.material.R.attr.colorOutlineVariant,
                isDark ? 0xFF23324D : 0xFFCBD5E1);
        textPrimary = MaterialColors.getColor(this, com.google.android.material.R.attr.colorOnSurface,
                isDark ? 0xFFF8FAFC : 0xFF0F172A);
        textSub = MaterialColors.getColor(this, com.google.android.material.R.attr.colorOnSurfaceVariant,
                isDark ? 0xFF94A3B8 : 0xFF475569);

        getWindow().setStatusBarColor(bgMain);
        getWindow().setNavigationBarColor(bgNav);
        WindowInsetsControllerCompat ctrl = new WindowInsetsControllerCompat(getWindow(), getWindow().getDecorView());
        ctrl.setAppearanceLightStatusBars(!isDark);
        ctrl.setAppearanceLightNavigationBars(!isDark);
    
        boolean isDarkModeNow = isDark;
        boolean useDyn = prefs.getBoolean(Prefs.DYNAMIC_COLOR_ENABLED, true) && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S;
        if (!useDyn) {
            int pal = prefs.getInt(Prefs.THEME_PALETTE, 0);
            int[] lightAccent = new int[]{0xFF1A73E8, 0xFF0F9D58, 0xFF7C3AED, 0xFFD97706, 0xFFE11D48, 0xFF0D9488};
            int[] darkAccent  = new int[]{0xFF8AB4F8, 0xFF81C995, 0xFFC4B5FD, 0xFFFCD34D, 0xFFFDA4AF, 0xFF5EEAD4};
            int[] lightCont   = new int[]{0xFFD3E3FD, 0xFFD1FAE5, 0xFFEDE9FE, 0xFFFEF3C7, 0xFFFFE4E6, 0xFFCCFBF1};
            int[] darkCont    = new int[]{0xFF1E3A5F, 0xFF064E3B, 0xFF4C1D95, 0xFF78350F, 0xFF881337, 0xFF134E4A};
            int[] lightOnCont = new int[]{0xFF041E49, 0xFF064E3B, 0xFF2E1065, 0xFF451A03, 0xFF4C0519, 0xFF042F2E};
            int[] darkOnCont  = new int[]{0xFFD3E3FD, 0xFFD1FAE5, 0xFFEDE9FE, 0xFFFEF3C7, 0xFFFFE4E6, 0xFFCCFBF1};
            if (pal >= 0 && pal < lightAccent.length) {
                accentPrimary = isDarkModeNow ? darkAccent[pal] : lightAccent[pal];
                primaryContainer = isDarkModeNow ? darkCont[pal] : lightCont[pal];
                onPrimaryContainer = isDarkModeNow ? darkOnCont[pal] : lightOnCont[pal];
            }
        }
        isAmoled = isDarkModeNow && prefs.getBoolean(Prefs.AMOLED_DARK_MODE, false);
        if (isAmoled) {
            bgMain = 0xFF000000;
            bgNav = 0xFF000000;
            bgCard = 0xFF0B0C10;
            bgTile = 0xFF151820;
            strokeClr = 0x24FFFFFF;
            try {
                getWindow().setStatusBarColor(0xFF000000);
                getWindow().setNavigationBarColor(0xFF000000);
            } catch (Exception ignored) {}
        }
}

    private String tr(String hi, String en) {
        return isHi ? hi : en;
    }

    @Override
    protected void onDestroy() {
        if (closeReceiverRegistered) {
            try { unregisterReceiver(closeAppReceiver); } catch (Exception ignored) {}
            closeReceiverRegistered = false;
        }
        try { if (voiceQueryTts != null) { voiceQueryTts.stop(); voiceQueryTts.shutdown(); } } catch (Exception ignored) {}
        VoiceGuideManager.stop();
        super.onDestroy();
    }

    private int dp(int v) {
        return Math.round(v * getResources().getDisplayMetrics().density);
    }

    private void buildUi() {
        LinearLayout shell = new LinearLayout(this);
        shell.setOrientation(LinearLayout.VERTICAL);
        shell.setBackgroundColor(bgMain);

        // 1. Material 3 Top Header Bar
        LinearLayout topBar = new LinearLayout(this);
        mainTopBar = topBar;
        topBar.setOrientation(LinearLayout.HORIZONTAL);
        topBar.setGravity(Gravity.CENTER_VERTICAL);
        topBar.setPadding(dp(16), dp(6), dp(16), dp(2));

        LinearLayout titleCol = new LinearLayout(this);
        titleCol.setOrientation(LinearLayout.VERTICAL);
        titleCol.setLayoutParams(new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

        TextView appTitle = new TextView(this);
        appTitle.setText(tr("चार्ज अलार्म", "ChargeAlarm"));
        appTitle.setTextSize(22);
        appTitle.setTypeface(Typeface.DEFAULT_BOLD);
        appTitle.setTextColor(textPrimary);
        titleCol.addView(appTitle);

        TextView appSub = new TextView(this);
        boolean devMode = prefs.getBoolean(Prefs.DEVELOPER_OPTIONS_ENABLED, false);
        appSub.setText(devMode
                ? tr("ज़ीरो-रैम • Material You v13.0", "Zero-RAM • Material You v9.0")
                : tr("स्मार्ट बैटरी सुरक्षा", "Smart Battery Protection"));
        appSub.setTextSize(11.5f);
        appSub.setTextColor(textSub);
        titleCol.addView(appSub);
        topBar.addView(titleCol);

        statusPill = null;

        ImageView topSearchBtn = new ImageView(this);
        topSearchBtn.setImageResource(R.drawable.ic_ui_search);
        topSearchBtn.setColorFilter(textPrimary);
        topSearchBtn.setPadding(dp(9), dp(9), dp(9), dp(9));
        topSearchBtn.setContentDescription(tr("सेटिंग्स खोजें", "Search Settings"));
        GradientDrawable tsBg = new GradientDrawable();
        tsBg.setShape(GradientDrawable.OVAL);
        tsBg.setColor(bgCard);
        if (isAmoled) tsBg.setStroke(Math.max(1, dp(1) / 2), 0x24FFFFFF);
        topSearchBtn.setBackground(tsBg);
        topSearchBtn.setOnClickListener(v -> openSearchOverlay());
        LinearLayout.LayoutParams tsLp = new LinearLayout.LayoutParams(dp(38), dp(38));
        tsLp.leftMargin = dp(8);
        topBar.addView(topSearchBtn, tsLp);

        topProfileAvatar = createCircularAvatarView(dp(38));
        topProfileAvatar.setContentDescription(tr("प्रोफ़ाइल और सभी सेटिंग्स", "Profile & All Settings"));
        topProfileAvatar.setOnClickListener(v -> {
            if (currentTabId == R.id.nav_settings) {
                returnFromSettingsTab();
            } else {
                openSettingsTab();
            }
        });
        LinearLayout.LayoutParams tpaLp = new LinearLayout.LayoutParams(dp(38), dp(38));
        tpaLp.leftMargin = dp(8);
        topBar.addView(topProfileAvatar, tpaLp);
        shell.addView(topBar);

        // 2. Tab Content Container
        FrameLayout content = new FrameLayout(this);
        content.setLayoutParams(new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, 0, 1f));

        tabMonitor = buildMonitorTab();
        tabAlarms = buildAlarmsTab();
        tabSafety = buildSafetyTab();
        tabHistory = buildHistoryTab();
        tabSettings = buildSettingsTab();

        tabAlarms.setVisibility(View.GONE);
        tabSafety.setVisibility(View.GONE);
        tabHistory.setVisibility(View.GONE);
        tabSettings.setVisibility(View.GONE);

        content.addView(tabMonitor);
        content.addView(tabAlarms);
        content.addView(tabSafety);
        content.addView(tabHistory);
        content.addView(tabSettings);
        shell.addView(content);

        // 3. Modern Material 3 Bottom Navigation Bar
        View divider = new View(this);
        divider.setBackgroundColor(strokeClr);
        shell.addView(divider, new LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, dp(1)));

        BottomNavigationView nav = new BottomNavigationView(this);
        bottomNavView = nav;
        nav.setBackgroundColor(bgNav);
        nav.inflateMenu(R.menu.bottom_nav_menu);
        nav.getMenu().findItem(R.id.nav_monitor).setTitle(tr("मॉनिटर", "Monitor"));
        nav.getMenu().findItem(R.id.nav_alarms).setTitle(tr("अलार्म", "Alarms"));
        nav.getMenu().findItem(R.id.nav_safety).setTitle(tr("सुरक्षा", "Safety"));
        nav.getMenu().findItem(R.id.nav_history).setTitle(tr("हिस्ट्री", "History"));

        nav.setLabelVisibilityMode(NavigationBarView.LABEL_VISIBILITY_LABELED);
        int[][] states = new int[][]{new int[]{android.R.attr.state_checked}, new int[]{}};
        int[] colors = new int[]{onPrimaryContainer, textSub};
        ColorStateList navColors = new ColorStateList(states, colors);
        nav.setItemIconTintList(navColors);
        nav.setItemTextColor(navColors);
        nav.setItemActiveIndicatorColor(ColorStateList.valueOf(primaryContainer));

        nav.setOnItemSelectedListener(item -> {
            int id = item.getItemId();
            if (!restoringStateOnCreate && activeSubPageCloseAction != null) {
                activeSubPageCloseAction.run();
            }
            currentTabId = id;
            savedTabId = id;
            if (id != R.id.nav_settings) lastMainTabId = id;
            View next = tabMonitor;
            if (id == R.id.nav_alarms) next = tabAlarms;
            else if (id == R.id.nav_safety) next = tabSafety;
            else if (id == R.id.nav_history) next = tabHistory;
            else if (id == R.id.nav_settings) next = tabSettings;

            tabMonitor.setVisibility(next == tabMonitor ? View.VISIBLE : View.GONE);
            tabAlarms.setVisibility(next == tabAlarms ? View.VISIBLE : View.GONE);
            tabSafety.setVisibility(next == tabSafety ? View.VISIBLE : View.GONE);
            tabHistory.setVisibility(next == tabHistory ? View.VISIBLE : View.GONE);
            tabSettings.setVisibility(next == tabSettings ? View.VISIBLE : View.GONE);
            updateSettingsTopBtnStyle(false);

            // Smooth Material 3 micro-animation on tab switch
            int animMs = DeviceCompat.tabAnimDurationMs(this);
            if (animMs > 0) {
                next.setAlpha(0f);
                next.animate().alpha(1f).setDuration(animMs).start();
            } else {
                next.setAlpha(1f);
            }
            if (!restoringStateOnCreate) VoiceGuideManager.speakTabGuide(this, id);

            if (id == R.id.nav_history) renderHistory();
            if (id == R.id.nav_safety) { updatePermissionButtons(); updateScheduleSummary(); }
            if (id == R.id.nav_settings) { updateRingtoneLabel(); updateVibLabel(); updateVoiceLabel(); }
            return true;
        });
        shell.addView(nav, new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));
        
        currentTabId = savedTabId;

        ViewCompat.setOnApplyWindowInsetsListener(shell, (v, insets) -> {
            Insets sb = insets.getInsets(WindowInsetsCompat.Type.systemBars());
            systemBarTopInset = sb.top;
            topBar.setPadding(dp(20), dp(12) + sb.top, dp(20), dp(8));
            for (View bar : subTopBars) {
                if (bar != null) bar.setPadding(dp(12), dp(8) + sb.top, dp(16), dp(10));
            }
            nav.setPadding(0, 0, 0, sb.bottom);
            if (searchOverlay != null) {
                searchOverlay.setPadding(0, sb.top, 0, sb.bottom);
            }
            return insets;
        });

        rootHostFrame = new FrameLayout(this);
        rootHostFrame.addView(shell, new FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT));
        buildSearchOverlay();
        rootHostFrame.addView(searchOverlay, new FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT));
        indexAllSettings();
        setContentView(rootHostFrame);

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
        enforceAppLockIfNeeded();
    }

    // TAB 1: Zero-Scroll Material 3 Dashboard + Fast Charge Banner + Dual ETA (Target & 100%)
    private View buildMonitorTab() {
        FrameLayout monShell = new FrameLayout(this);
        ScrollView sv = new ScrollView(this);
        monitorMainScroll = sv;
        tabScrollViews.put(R.id.nav_monitor, sv);
        sv.setVerticalScrollBarEnabled(false);
        LinearLayout col = new LinearLayout(this);
        monitorMainCol = col;
        col.setClipToPadding(false);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setPadding(dp(12), dp(0), dp(12), dp(4));
        col.setGravity(Gravity.CENTER_HORIZONTAL);

        LinearLayout heroCard = addCard(col, dp(10), dp(4), dp(4));
        heroCard.setGravity(Gravity.CENTER_HORIZONTAL);
        GradientDrawable heroGrad = new GradientDrawable(
                GradientDrawable.Orientation.TOP_BOTTOM,
                new int[]{bgCard, bgCard});
        heroGrad.setCornerRadius(dp(22));
        if (isAmoled) heroGrad.setStroke(Math.max(1, dp(1) / 2), 0x24FFFFFF);
        heroCard.setBackground(heroGrad);
        LinearLayout gaugeWrap = new LinearLayout(this);
        gaugeWrap.setGravity(Gravity.CENTER);
        int gSize = DeviceCompat.isLowSpecDevice(this) ? dp(116) : dp(132);
        gaugeWrap.setLayoutParams(new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, gSize));
        gaugeView = new BatteryGaugeView(this);
        gaugeView.setThemeColors(isDark, accentPrimary, textPrimary, textSub, bgTile);
        gaugeWrap.addView(gaugeView, new LinearLayout.LayoutParams(gSize, gSize));
        heroCard.addView(gaugeWrap);

        // Compact Status Pills Strip (Zero-Scroll Flagship Home)
        LinearLayout dashCard = addCard(col, dp(10), dp(6), dp(4));
        android.widget.HorizontalScrollView pillsHsv = new android.widget.HorizontalScrollView(this);
        pillsHsv.setHorizontalScrollBarEnabled(false);
        activeDashPillsRow = new LinearLayout(this);
        activeDashPillsRow.setOrientation(LinearLayout.HORIZONTAL);
        activeDashPillsRow.setGravity(Gravity.CENTER_VERTICAL);
        pillsHsv.addView(activeDashPillsRow);
        dashCard.addView(pillsHsv, new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));
        activeDashSafety = null;
        activeDashAlarms = null;
        activeDashVoice = null;

        LinearLayout etaRow = new LinearLayout(this);
        etaRow.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams elp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        elp.bottomMargin = dp(4);
        etaRow.setLayoutParams(elp);

        etaTargetLbl = new TextView(this); etaTargetVal = new TextView(this);
        etaFullLbl = new TextView(this); etaFullVal = new TextView(this);
        etaRow.addView(makeEtaPill(etaTargetLbl, etaTargetVal, dp(4), 0));
        etaRow.addView(makeEtaPill(etaFullLbl, etaFullVal, 0, dp(4)));
        col.addView(etaRow);

        LinearLayout row1 = new LinearLayout(this);
        row1.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams r1lp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        r1lp.bottomMargin = dp(4);
        row1.setLayoutParams(r1lp);

        tempVal = new TextView(this); tempSub = new TextView(this);
        powerVal = new TextView(this); powerSub = new TextView(this);
        row1.addView(makeTileWithIcon(R.drawable.ic_ui_temp, tr("तापमान", "TEMP"), tempVal, tempSub, dp(4), 0));
        row1.addView(makeTileWithIcon(R.drawable.ic_ui_bolt, tr("पावर", "POWER"), powerVal, powerSub, 0, dp(4)));
        col.addView(row1);

        LinearLayout row2 = new LinearLayout(this);
        row2.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams r2lp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        r2lp.bottomMargin = dp(4);
        row2.setLayoutParams(r2lp);

        voltVal = new TextView(this); voltSub = new TextView(this);
        healthVal = new TextView(this); healthSub = new TextView(this);
        row2.addView(makeTileWithIcon(R.drawable.ic_ui_volt, tr("वोल्टेज", "VOLTAGE"), voltVal, voltSub, dp(4), 0));
        row2.addView(makeTileWithIcon(R.drawable.ic_ui_health, tr("हेल्थ", "HEALTH"), healthVal, healthSub, 0, dp(4)));
        col.addView(row2);
        LinearLayout monAdv = addAdvancedDrawer(dashCard, true);
        addSwitchRow(monAdv, tr("वोल्टेज mV में दिखाएँ", "Show Voltage in mV"),
                tr("4.20 V की बजाय सटीक 4200 mV रीडिंग दिखाएँ", "Display precise millivolt reading instead of Volts"),
                Prefs.MONITOR_SHOW_MV, this::refreshStats);
        addSwitchRow(monAdv, tr("तापमान °F (फ़ारेनहाइट) में", "Temperature in °F"),
                tr("सेल्सियस (°C) की बजाय फ़ारेनहाइट (°F) में तापमान दिखाएँ", "Show battery temperature in Fahrenheit"),
                Prefs.TEMP_UNIT_FAHRENHEIT, this::refreshStats);
        addSwitchRow(monAdv, tr("चार्जिंग पावर (W) दशमलव में", "Exact Charging Wattage (0.1W)"),
                tr("पावर को 18W की बजाय सटीक 18.4 W में दिखाएँ", "Show precise decimal wattage during charging"),
                Prefs.SHOW_EXACT_WATTS, this::refreshStats);
        addSwitchRow(monAdv, tr("लॉक स्क्रीन स्मार्ट विजेट", "Lock Screen Smart Widget"),
                tr("चार्जिंग के दौरान लॉक स्क्रीन पर लाइव ग्राफ़ व स्टेटस दिखाएँ", "Show live charging graph & status on Lock Screen"),
                Prefs.LOCKSCREEN_WIDGET_ENABLED, null);

        LinearLayout targetCard = addCard(col, dp(12), dp(5), 0);
        LinearLayout topTarget = new LinearLayout(this);
        topTarget.setOrientation(LinearLayout.HORIZONTAL);
        topTarget.setGravity(Gravity.CENTER_VERTICAL);

        int curTarget = clamp(prefs.getInt(Prefs.TARGET_PERCENT, 80), 10, 100);
        targetLabel = new TextView(this);
        targetLabel.setText(tr("टारगेट: ", "Target: ") + curTarget + "%");
        targetLabel.setTextSize(13.5f);
        targetLabel.setTypeface(Typeface.DEFAULT_BOLD);
        targetLabel.setTextColor(accentPrimary);
        topTarget.addView(targetLabel, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

        targetLockBtn = new TextView(this);
        targetLockBtn.setTextSize(11f);
        targetLockBtn.setTypeface(Typeface.DEFAULT_BOLD);
        targetLockBtn.setPadding(dp(10), dp(4), dp(10), dp(4));
        topTarget.addView(targetLockBtn);

        targetCard.addView(topTarget);

        targetSlider = createSlider(10, 100, 1, curTarget, val -> {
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

        attachHoldToUnlock(targetLockBtn, targetSlider, Prefs.TARGET_SLIDER_LOCKED, true, minus1, plus1);
        targetCard.setTag(new String[]{"SEARCH_ITEM", tr("टारगेट चार्ज % स्लाइडर", "Target Charge % Slider"), tr("बैटरी चार्ज अलार्म लक्ष्य प्रतिशत सेट करें", "Set target battery charge alarm percentage"), Prefs.TARGET_PERCENT});

        // Dedicated Home Screen 'टेस्ट करें / Test' Button
        LinearLayout testHomeBtn = new LinearLayout(this);
        testHomeBtn.setOrientation(LinearLayout.HORIZONTAL);
        testHomeBtn.setGravity(Gravity.CENTER);
        testHomeBtn.setPadding(dp(16), dp(10), dp(16), dp(10));
        GradientDrawable thBg = new GradientDrawable();
        thBg.setColor(primaryContainer);
        thBg.setCornerRadius(dp(20));
        thBg.setStroke(dp(1), accentPrimary);
        testHomeBtn.setBackground(thBg);
        LinearLayout.LayoutParams thLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        thLp.topMargin = dp(6);
        thLp.bottomMargin = dp(2);

        ImageView testIcon = new ImageView(this);
        testIcon.setImageResource(R.drawable.ic_sec_test);
        testIcon.setColorFilter(accentPrimary);
        LinearLayout.LayoutParams tiLp = new LinearLayout.LayoutParams(dp(18), dp(18));
        tiLp.rightMargin = dp(8);
        testHomeBtn.addView(testIcon, tiLp);

        TextView testHomeTxt = new TextView(this);
        testHomeTxt.setText(tr("टेस्ट करें", "Test"));
        testHomeTxt.setTextSize(13.5f);
        testHomeTxt.setTypeface(Typeface.DEFAULT_BOLD);
        testHomeTxt.setTextColor(accentPrimary);
        testHomeBtn.addView(testHomeTxt);

        testHomeBtn.setOnClickListener(v -> openDynamicTestCenter(true));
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
    }

    private View makeEtaPill(TextView lbl, TextView val, int rm, int lm) {
        LinearLayout box = new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setGravity(Gravity.CENTER);
        box.setPadding(dp(10), dp(7), dp(10), dp(7));
        GradientDrawable bg = new GradientDrawable();
        bg.setColor(primaryContainer);
        bg.setCornerRadius(dp(18));
        if (isAmoled) bg.setStroke(Math.max(1, dp(1) / 2), 0x24FFFFFF);
        box.setBackground(bg);

        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        lp.rightMargin = rm;
        lp.leftMargin = lm;
        box.setLayoutParams(lp);

        lbl.setTextSize(10.5f);
        lbl.setTextColor(onPrimaryContainer);
        box.addView(lbl);

        val.setTextSize(14);
        val.setTypeface(Typeface.DEFAULT_BOLD);
        val.setTextColor(onPrimaryContainer);
        box.addView(val);
        return box;
    }

    // TAB 2: Alarms, Smart Alarm Logic (Gradual, Repeat, Silent Bypass, Cool-Down), Low Battery & Custom %
    private View buildAlarmsTab() {
        ScrollView sv = new ScrollView(this);
        sv.setClipToPadding(false);
        LinearLayout col = new LinearLayout(this);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setPadding(dp(16), dp(6), dp(16), dp(56));
        sv.addView(col);


        TextView alarmSecTitle = new TextView(this);
        alarmSecTitle.setText(tr("अलार्म और नोटिफिकेशन नियंत्रण", "Alarm & Notification Controls"));
        alarmSecTitle.setTextSize(14f);
        alarmSecTitle.setTypeface(Typeface.DEFAULT_BOLD);
        alarmSecTitle.setTextColor(textPrimary);
        alarmSecTitle.setPadding(dp(4), dp(2), dp(4), dp(8));
        col.addView(alarmSecTitle);
        LinearLayout rulesCard = addCard(col, dp(18), dp(16), dp(14));
        addCardHeader(rulesCard, tr("चार्जिंग अलार्म कंट्रोल", "Charging Alarm Controls"),
                tr("हर फीचर के लिए अलग Material 3 ऑन/ऑफ स्विच", "Dedicated Material 3 toggle for every alert"));
        addSwitchRow(rulesCard, tr("टारगेट चार्ज अलार्म", "Target Charge Alarm"),
                tr("तय % पर पहुँचते ही विनम्र अलार्म बजे", "Alert when target % is reached"), Prefs.MONITOR_ENABLED, null);
        addAlertModeSelector(rulesCard, "charge", tr("टारगेट चार्ज अलार्म", "Target Charge Alarm"));
        addSwitchRow(rulesCard, tr("फुल चार्ज (100%) अलार्म", "Full Charge (100%) Alarm"),
                tr("100% पूरा होने पर सुरक्षित अलर्ट", "Alert when battery reaches 100%"), Prefs.FULL_CHARGE_ALARM, null);
        addAlertModeSelector(rulesCard, "full", tr("फुल चार्ज (100%) अलार्म", "Full Charge (100%) Alarm"));
        addSwitchRow(rulesCard, tr("ओवरचार्ज रिमाइंडर", "Overcharge Reminder"),
                tr("टारगेट से +5% ज़्यादा होने पर याद दिलाए", "Remind at +5% past target"), Prefs.OVERCHARGE_REMINDER, null);
        addAlertModeSelector(rulesCard, "over", tr("ओवरचार्ज रिमाइंडर", "Overcharge Reminder"));
        addSwitchRow(rulesCard, tr("स्लो चार्जर अलर्ट", "Slow Charger Alert"),
                tr("केबल धीमा हो (<450mA) तो चेतावनी", "Warn if charging current <450mA"), Prefs.SLOW_CHARGER_ALERT, null);
        addAlertModeSelector(rulesCard, "slow", tr("स्लो चार्जर अलर्ट", "Slow Charger Alert"));
        addSwitchRow(rulesCard, tr("कूल-डाउन अलर्ट", "Cool-Down Alert"),
                tr("गर्म होने के बाद तापमान सामान्य होने पर सूचना", "Notify when phone returns to safe temperature"), Prefs.COOLDOWN_ALERT_ENABLED, null);
        addAlertModeSelector(rulesCard, "cooldown", tr("कूल-डाउन अलर्ट", "Cool-Down Alert"));
        addSwitchRow(rulesCard, tr("क्वाइट आवर्स (11 PM – 7 AM)", "Quiet Hours (11 PM – 7 AM)"),
                tr("रात में तेज़ सायरन की जगह शांत वाइब्रेशन", "Gentle vibration during sleep hours"), Prefs.QUIET_HOURS_ENABLED, null);
        addSwitchRow(rulesCard,
                tr("फोन DND व स्लीप मोड ऑटो-सिंक", "Auto-Sync with Phone DND & Sleep Mode"),
                tr("फोन का DND या स्लीप मोड चालू होते ही रात वाला साइलेंट मोड अपने-आप सिंक होगा",
                   "Automatically syncs Quiet Hours whenever phone DND or Sleep Mode is active"),
                Prefs.QUIET_AUTO_SYNC_DND, this::refreshStats);
        addRangePercentSliderRow(rulesCard,
                tr("DND / स्लीप मोड अधिकतम अलार्म वॉल्यूम", "DND / Sleep Mode Max Alarm Volume"),
                Prefs.DND_MAX_VOLUME, 5, 60, 5, 25);
        TextView dndLiveHint = new TextView(this);
        dndLiveHint.setTextSize(11f);
        dndLiveHint.setTextColor(Prefs.isSystemDndOrSleepActive(this) ? accentPrimary : textSub);
        dndLiveHint.setPadding(0, 0, 0, dp(4));
        dndLiveHint.setText(Prefs.isSystemDndOrSleepActive(this)
                ? tr("फोन DND / स्लीप मोड अभी सक्रिय है — अलार्म धीमे वॉल्यूम पर ही बजेगा", "Phone DND / Sleep Mode is currently ACTIVE — alarm stays capped at low volume")
                : tr("DND चालू होने पर अलार्म धीरे से बढ़कर तेज़ नहीं होगा, चुने गए % पर ही सीमित रहेगा", "When DND is ON, alarm will NOT ramp up and stays capped at your selected %"));
        rulesCard.addView(dndLiveHint);
        LinearLayout rulesAdv = addAdvancedDrawer(rulesCard);
        addRangePercentSliderRow(rulesAdv, tr("ओवरचार्ज रिमाइंडर गैप (+%)", "Overcharge Gap (+%)"),
                Prefs.OVERCHARGE_STEP_PCT, 2, 15, 1, 5);
        addIntStepSliderRow(rulesAdv, tr("स्लो चार्जर सीमा (mA)", "Slow Charger Threshold (mA)"),
                Prefs.SLOW_CHARGER_MA_LIMIT, 200, 900, 50, 450, " mA");
        addIntStepSliderRow(rulesAdv, tr("रिपीट रिमाइंडर अधिकतम सीमा", "Max Repeat Reminder Count"),
                Prefs.MAX_REPEAT_COUNT, 1, 10, 1, 5, "x");
        addIntStepSliderRow(rulesAdv, tr("कूल-डाउन ड्रॉप (°C)", "Cool-Down Drop (°C)"),
                Prefs.COOLDOWN_DROP_C, 2, 8, 1, 4, "°C");


        // Smart Alarm Logic Card (Gradual, Repeat Interval, Silent Mode Bypass)
        LinearLayout smartCard = addCard(col, dp(18), dp(16), dp(14));
        addCardHeader(smartCard, tr("स्मार्ट अलार्म लॉजिक", "Smart Alarm Logic"),
                tr("स्टेप-बाय-स्टेप आवाज़, रिपीट रिमाइंडर और साइलेंट बाईपास", "Gradual volume, repeat reminders & silent bypass"));
        addSwitchRow(smartCard,
                tr("कॉल के दौरान साइलेंट मोड (केवल नोटिफिकेशन)", "Silent During Calls (Notification Only)"),
                tr("SIM या सोशल मीडिया कॉल (WhatsApp/Instagram आदि) के दौरान अलार्म व वॉइस बंद रखकर केवल साइलेंट नोटिफिकेशन दिखाए",
                   "Keeps alarms & voice silent during any SIM or social media call, showing only a silent notification"),
                Prefs.SILENT_DURING_CALL, null);
        addSwitchRow(smartCard, tr("धीरे-धीरे तेज़ होने वाला अलार्म", "Gradual Rising Alarm"),
                tr("पहले धीमी आवाज़, फिर धीरे-धीरे फुल वॉल्यूम", "Starts softly and increases step-by-step"), Prefs.RISING_VOLUME, null);
        addPercentSliderRow(smartCard, tr("अलार्म वॉल्यूम", "Alarm Volume"), Prefs.ALARM_VOLUME, 100);
        addSwitchRow(smartCard, tr("रिपीट रिमाइंडर", "Repeat Reminder"),
                tr("चार्जर न हटाने पर तय अंतराल पर दोबारा याद दिलाए", "Politely remind again until unplugged"), Prefs.REPEAT_REMINDER_ENABLED, null);
        addSliderRow(smartCard, tr("रिपीट अंतराल", "Repeat Interval"), Prefs.REPEAT_INTERVAL_MIN, 1, 15, 1, tr(" मिनट", " min"));
        addSegmentedOptionRow(smartCard,
                tr("मीडिया / वीडियो चलते समय व्यवहार", "Media / Video Audio Etiquette"),
                tr("YouTube, गाने, रील्स या गेम चलते समय अलर्ट कैसे व्यवहार करे", "Choose how alerts behave while music, videos, or games play"),
                Prefs.MEDIA_AUDIO_MODE,
                new String[]{tr("ऑडियो डकिंग", "Audio Duck"), tr("साइलेंट केवल", "Silent Only"), tr("सामान्य", "Normal")},
                new int[]{0, 1, 2}, 0, null);
        addSwitchRow(smartCard,
                tr("सामान्य अलर्ट साइलेंट/वाइब्रेट मोड मानें", "Respect Silent Mode for General Alerts"),
                tr("फ़ोन साइलेंट होने पर प्लग-इन, कस्टम % और स्लो चार्जर अलर्ट चुप रहें", "Keep plug-in, custom %, and slow charger quiet in Silent/Vibrate"),
                Prefs.SILENT_RESPECT_GENERAL_ALERTS, null);
        addSwitchRow(smartCard, tr("टारगेट / एंटी-थेफ्ट के लिए साइलेंट बाईपास", "Override Silent (Target / Anti-Theft)"),
                tr("केवल टारगेट, फुल 100% व सुरक्षा अलार्म साइलेंट मोड में भी बजें", "Allow critical Target, Full 100% & Anti-Theft alarms to bypass Silent"), Prefs.OVERRIDE_SILENT_MODE, null);

        // Low Battery Card
        LinearLayout smartAdv = addAdvancedDrawer(smartCard);
        addRangePercentSliderRow(smartAdv, tr("स्मार्ट नाइट लिमिट टारगेट", "Smart Night Limit Target"),
                Prefs.NIGHT_LIMIT_PERCENT, 70, 95, 5, 80);
        addAlertModeSelector(smartAdv, "night_limit", tr("स्मार्ट नाइट लिमिट", "Smart Night Limit"));
        addIntStepSliderRow(smartAdv, tr("अलार्म स्मूथ फेड-इन अवधि", "Smooth Alarm Fade-In Duration"),
                Prefs.GENTLE_FADE_IN_SEC, 0, 15, 1, 3, "s");
        addSwitchRow(smartAdv, tr("अलार्म पर लॉक स्क्रीन तुरंत जगाएँ", "Instant Wake Lock Screen on Alarm"),
                tr("स्क्रीन बंद रहने पर भी फुल-स्क्रीन अलार्म डिस्प्ले ऑन करें", "Turn screen on immediately for lock-screen alarms"),
                Prefs.ALARM_WAKE_SCREEN, null);

        LinearLayout lowCard = addCard(col, dp(18), dp(16), dp(14));
        addCardHeader(lowCard, tr("लो बैटरी चार्जिंग अलर्ट", "Low Battery Charging Alert"),
                tr("तय न्यूनतम % पर पहुँचते ही चार्ज लगाने का विनम्र अलर्ट", "Respectful alert when battery is low"));
        addSwitchRow(lowCard, tr("लो बैटरी अलर्ट चालू रखें", "Enable Low Battery Alert"),
                tr("तय स्तर से नीचे आते ही वॉयस व नोटिफिकेशन", "Voice & notification below limit"),
                Prefs.LOW_BATTERY_ENABLED, () -> BatteryCheckReceiver.syncSchedule(this));
        addAlertModeSelector(lowCard, "low", tr("लो बैटरी अलर्ट", "Low Battery Alert"));
        addSliderRow(lowCard, tr("न्यूनतम बैटरी स्तर", "Low Battery Level"), Prefs.LOW_BATTERY_PERCENT, 5, 40, 1, "%");

        // Custom % Alerts Card
        LinearLayout lowAdv = addAdvancedDrawer(lowCard);
        addSwitchRow(lowAdv, tr("चार्जर जुड़ते ही लो-बैटरी अलर्ट साफ़ करें", "Auto-Clear Low Alert on Plug-In"),
                tr("चार्जर लगते ही लो-बैटरी चेतावनी अपने-आप हट जाए", "Clear low-battery alert immediately on charging"),
                Prefs.AUTO_CLEAR_LOW_ON_PLUG, null);
        addSwitchRow(lowAdv, tr("केवल वॉइस लो-बैटरी अलर्ट", "Voice-Only Low Battery Alert"),
                tr("फुल-स्क्रीन अलार्म की बजाय केवल स्पष्ट वॉइस रिमाइंडर बोलें", "Speak a clean voice alert instead of full-screen alarm"),
                Prefs.LOW_BATT_VOICE_ONLY, null);

        LinearLayout customCard = addCard(col, dp(18), dp(16), dp(14));
        addCardHeader(customCard, tr("कस्टम प्रतिशत अलर्ट", "Custom % Alerts"),
                tr("10%, 50%, 60% या किसी भी स्तर पर अलर्ट", "Alerts at any custom battery %"));
        addSwitchRow(customCard, tr("कस्टम प्रतिशत अलर्ट चालू रखें", "Enable Custom % Alerts"),
                tr("नीचे चुने गए सभी % स्तरों पर अलर्ट", "Trigger alerts at levels below"), Prefs.CUSTOM_ALERTS_ENABLED, null);
        addAlertModeSelector(customCard, "milestone", tr("कस्टम % अलर्ट", "Custom % Alert"));

        customAlertsGroup = new ChipGroup(this);
        customAlertsGroup.setChipSpacingHorizontal(dp(6));
        customCard.addView(customAlertsGroup);
        renderCustomAlertChips();

        MaterialButton addCustomBtn = makePillOutlinedButton(tr("+ नया कस्टम % जोड़ें", "+ Add Custom % Level"));
        addCustomBtn.setOnClickListener(v -> showAddCustomAlertDialog());
        customCard.addView(addCustomBtn);
        customAlertModeLabel = null;
        LinearLayout customAdv = addAdvancedDrawer(customCard);
        addSwitchRow(customAdv, tr("माइलस्टोन पर हल्की वाइब्रेशन", "Gentle Pulse Vibration on Milestones"),
                tr("कस्टम % पूरा होने पर छोटा वाइब्रेशन पल्स दें", "Add a subtle vibration pulse at custom % milestones"),
                Prefs.MILESTONE_VIBRATE, null);

        // Voice, Vibration & Timers Card
        LinearLayout expCard = addCard(col, dp(18), dp(16), dp(16));
        addCardHeader(expCard, tr("वॉयस, वाइब्रेशन और टाइमर", "Voice, Vibration & Timers"),
                tr("विनम्र वॉइस अलर्ट, फ्लैश और स्नूज़", "Polite Hindi voice, flashlight & timers"));
        addSwitchRow(expCard, tr("वॉइस अनाउंसमेंट", "Respectful Voice Alerts"),
                tr("अलार्म के साथ विनम्र हिंदी/अंग्रेज़ी में बोलकर बताए", "Polite spoken alerts for all events"), Prefs.VOICE_ANNOUNCE_ENABLED, null);
        addSwitchRow(expCard, tr("चार्जर जोड़ने/हटाने पर वॉयस", "Plug / Unplug Voice Greeting"),
                tr("चार्जर जुड़ने पर 'नमस्ते' व ETA और हटाने पर सूचना", "Polite greeting with ETA on connect/disconnect"), Prefs.PLUG_VOICE_ENABLED, null);
        addSwitchRow(expCard, tr("वाइब्रेशन", "Vibration"),
                tr("अलार्म के साथ वाइब्रेट करे", "Vibrate during alarm"), Prefs.VIBRATE_ENABLED, null);
        addSwitchRow(expCard, tr("फ्लैशलाइट ब्लिंक", "Flashlight Blink"),
                tr("अलार्म के समय कैमरा फ्लैश ब्लिंक करे", "Blink camera torch on alarm"), Prefs.FLASHLIGHT_ENABLED, null);
        addSliderRow(expCard, tr("ऑटो-स्टॉप टाइमर", "Auto-Stop"), Prefs.AUTO_STOP_SECONDS, 15, 300, 15, "s");
        addSliderRow(expCard, tr("स्नूज़ समय", "Snooze"), Prefs.SNOOZE_MINUTES, 1, 30, 1, tr(" मिनट", " min"));

        LinearLayout expAdv = addAdvancedDrawer(expCard);
        addIntStepSliderRow(expAdv, tr("सुरक्षा वॉइस रिपीट अंतराल", "Security Voice Repeat Interval"),
                Prefs.SECURITY_TTS_REPEAT_SEC, 4, 20, 1, 7, "s");
        addSwitchRow(expAdv, tr("अनप्लग पर अलार्म ऑटो-डिसमिस", "Auto-Dismiss Charge Alarm on Unplug"),
                tr("चार्ज अलार्म बजते समय चार्जर निकालते ही अलार्म बंद हो जाए", "Automatically stop charge alarm when charger is unplugged"),
                Prefs.AUTO_DISMISS_ON_UNPLUG, null);

        return wrapTabWithStickySubPage(sv, col, R.id.nav_alarms);
    }

    // TAB 3: Auto & Safe
    private View buildSafetyTab() {
        ScrollView sv = new ScrollView(this);
        sv.setClipToPadding(false);
        LinearLayout col = new LinearLayout(this);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setPadding(dp(16), dp(6), dp(16), dp(56));
        sv.addView(col);


        LinearLayout safetyQuickBar = new LinearLayout(this);
        safetyQuickBar.setOrientation(LinearLayout.HORIZONTAL);
        safetyQuickBar.setGravity(Gravity.CENTER_VERTICAL);
        LinearLayout.LayoutParams sqbLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        sqbLp.bottomMargin = dp(8);

        boolean pubOn = prefs.getBoolean(Prefs.PUBLIC_GUARD_ACTIVE, false) && prefs.getBoolean(Prefs.ANTITHEFT_ENABLED, false) && prefs.getBoolean(Prefs.MOTION_ALARM_ENABLED, false);
        safetyQuickBar.addView(makeQuickChip(
                pubOn ? tr("पब्लिक गार्ड: चालू ✓", "Public Guard: ON ✓") : tr("पब्लिक गार्ड चालू करें", "Enable Public Guard"),
                v -> {
                    boolean nextOn = !(prefs.getBoolean(Prefs.PUBLIC_GUARD_ACTIVE, false) && prefs.getBoolean(Prefs.ANTITHEFT_ENABLED, false) && prefs.getBoolean(Prefs.MOTION_ALARM_ENABLED, false));
                    prefs.edit()
                            .putBoolean(Prefs.PUBLIC_GUARD_ACTIVE, nextOn)
                            .putBoolean(Prefs.ANTITHEFT_ENABLED, nextOn)
                            .putBoolean(Prefs.MOTION_ALARM_ENABLED, nextOn)
                            .putBoolean(Prefs.GUARD_ONLY_WHEN_LOCKED, true)
                            .putBoolean(Prefs.SECURITY_DISARMED_SESSION, false)
                            .apply();
                    Toast.makeText(this,
                            nextOn ? tr("पब्लिक गार्ड चालू (एंटी-थेफ्ट + मोशन + लॉक-ओनली)", "Public Guard ON (Anti-Theft + Motion + Lock-Only)")
                                   : tr("पब्लिक गार्ड बंद किया गया", "Public Guard turned OFF"),
                            Toast.LENGTH_SHORT).show();
                    recreatePreservingState();
                }));
        int curPreset = prefs.getInt(Prefs.ACTIVE_PROFILE_PRESET, 0);
        safetyQuickBar.addView(makeQuickChip(
                (curPreset == 1 ? "• " : "") + tr("होम मोड", "Home Mode"),
                v -> applySmartProfilePreset(1)));
        safetyQuickBar.addView(makeQuickChip(
                (curPreset == 2 ? "• " : "") + tr("पब्लिक / ट्रैवल", "Public / Travel"),
                v -> applySmartProfilePreset(2)));
        safetyQuickBar.addView(makeQuickChip(
                (curPreset == 3 ? "• " : "") + tr("नाइट / शांत", "Night / Quiet"),
                v -> applySmartProfilePreset(3)));
        safetyQuickBar.addView(makeQuickChip(
                (curPreset == 0 ? "• " : "") + tr("कस्टम", "Custom"),
                v -> applySmartProfilePreset(0)));
        android.widget.HorizontalScrollView sqHsv = new android.widget.HorizontalScrollView(this);
        sqHsv.setHorizontalScrollBarEnabled(false);
        sqHsv.addView(safetyQuickBar);
        col.addView(sqHsv, sqbLp);

        speedBanner = new TextView(this);
        { if (speedBanner != null) speedBanner.setTextSize(12f); }
        { if (speedBanner != null) speedBanner.setTypeface(Typeface.DEFAULT_BOLD); }
        { if (speedBanner != null) speedBanner.setGravity(Gravity.CENTER); }
        { if (speedBanner != null) speedBanner.setPadding(dp(12), dp(8), dp(12), dp(8)); }
        LinearLayout.LayoutParams sblp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        sblp.bottomMargin = dp(8);
        { if (speedBanner != null) speedBanner.setLayoutParams(sblp); }
        { if (speedBanner != null) speedBanner.setVisibility(View.GONE); }
        col.addView(speedBanner);
        LinearLayout autoCard = addCard(col, dp(18), dp(16), dp(14));
        addCardHeader(autoCard, (prefs.getBoolean(Prefs.DEVELOPER_OPTIONS_ENABLED, false) ? tr("ज़ीरो-रैम और ऑटो कंट्रोल", "Zero-RAM & Auto Controls") : tr("ऑटो चार्जिंग कंट्रोल", "Auto Charging Controls")),
                tr("चार्जर लगते ही चालू, हटते ही बंद — 0 बैकग्राउंड RAM", "Starts on plug-in, shuts down on unplug"));

        ramStatusText = new TextView(this);
        ramStatusText.setTextSize(12.5f);
        ramStatusText.setPadding(dp(14), dp(9), dp(14), dp(9));
        GradientDrawable rbg = new GradientDrawable();
        rbg.setColor(0x1A10B981);
        rbg.setCornerRadius(dp(16));
        ramStatusText.setBackground(rbg);
        ramStatusText.setVisibility(prefs.getBoolean(Prefs.DEVELOPER_OPTIONS_ENABLED, false) ? View.VISIBLE : View.GONE);
        autoCard.addView(ramStatusText);

        addSegmentedOptionRow(autoCard,
                tr("चार्जर लगाते ही ऑटो-ओपन मोड", "Auto-Open Mode on Plug-in"),
                tr("लॉक स्क्रीन केवल चुनने से गेम, कॉल या पेमेंट के बीच रुकावट नहीं आती", "Lock-Screen Only prevents interrupting games, calls, or payments"),
                Prefs.AUTO_OPEN_MODE,
                new String[]{tr("केवल लॉक स्क्रीन", "Lock Only"), tr("हमेशा खोलें", "Always"), tr("बैकग्राउंड केवल", "Background")},
                new int[]{0, 1, 2}, 0, () -> {
                    int m = prefs.getInt(Prefs.AUTO_OPEN_MODE, 0);
                    prefs.edit().putBoolean(Prefs.AUTO_OPEN_ON_PLUG, m != 2).apply();
                    updatePermissionButtons();
                });
        addSwitchRow(autoCard, tr("चार्जर हटाते ही ऑटो-बंद", "Auto-Close on Unplug"),
                tr("अनप्लग होते ही ऐप और सर्विस पूरी तरह बंद", "Close app & service immediately on unplug"), Prefs.AUTO_CLOSE_ON_UNPLUG, null);
        addSwitchRow(autoCard, tr("ऑटो बैकग्राउंड टास्क कंट्रोल", "Auto Background Task Control"),
                tr("चार्जर जुड़ते ही अनावश्यक बैकग्राउंड प्रोसेस बंद करे", "Clean background tasks on plug-in"), Prefs.AUTO_BG_CLEAN_ENABLED, null);
        addSwitchRow(autoCard, tr("फास्ट चार्जिंग डिटेक्टर", "Fast Charging Detector"),
                tr("डैशबोर्ड पर Fast / Slow चार्जिंग की लाइव पहचान", "Show live Fast / Slow detector banner"),
                Prefs.FAST_CHARGE_DETECTOR_ENABLED, this::refreshStats);
        addSwitchRow(autoCard, tr("स्टैंडबाय ड्रेन अलर्ट", "Standby Drain Alert"),
                tr("स्क्रीन बंद होने पर बैटरी तेज़ी से घटे तो तुरंत अलर्ट", "Alert on abnormal screen-off drain"),
                Prefs.STANDBY_DRAIN_ENABLED, () -> BatteryCheckReceiver.syncSchedule(this));

        overlayBtn = makePillOutlinedButton(tr("ऑटो-ओपन परमिशन चालू करें", "Enable Auto-Open Permission"));
        overlayBtn.setOnClickListener(v -> openOverlaySettings());
        autoCard.addView(overlayBtn);

        if (Build.VERSION.SDK_INT >= 34) {
            MaterialButton fsiBtn = makePillOutlinedButton(tr("लॉक स्क्रीन अलार्म अनुमति (Android 14+)", "Lock-Screen Alarm Permission (Android 14+)"));
            fsiBtn.setOnClickListener(v -> openFullScreenIntentSettings());
            autoCard.addView(fsiBtn);
        }

        battOptBtn = makePillOutlinedButton(tr("बैटरी ऑप्टिमाइज़ेशन बंद करें", "Disable Battery Optimization"));
        battOptBtn.setOnClickListener(v -> openBatterySettings());
        autoCard.addView(battOptBtn);

        TextView remindLaterPerm = new TextView(this);
        remindLaterPerm.setText(tr("परमिशन बैनर बाद में याद दिलाएँ (7 दिन छिपाएँ)", "Remind me later about permissions (Hide 7 days)"));
        remindLaterPerm.setTextSize(11.5f);
        remindLaterPerm.setTextColor(textSub);
        remindLaterPerm.setGravity(Gravity.CENTER);
        remindLaterPerm.setPadding(dp(8), dp(6), dp(8), dp(6));
        remindLaterPerm.setOnClickListener(v -> {
            prefs.edit().putLong(Prefs.DISMISS_PERM_UNTIL, System.currentTimeMillis() + 7L * 86_400_000L).apply();
            updatePermissionButtons();
            Toast.makeText(this, tr("गैर-ज़रूरी परमिशन बैनर 7 दिन के लिए छिपाए गए", "Permission banners snoozed for 7 days"), Toast.LENGTH_SHORT).show();
        });
        autoCard.addView(remindLaterPerm);
        LinearLayout autoAdv = addAdvancedDrawer(autoCard);
        addSwitchRow(autoAdv, tr("USB पोर्ट धीमी चार्जिंग सूचना", "USB Port Slow Charging Notice"),
                tr("कंप्यूटर/USB पोर्ट से चार्ज होने पर तुरंत सूचना दें", "Notify when connected to a slow USB port"),
                Prefs.USB_SLOW_NOTICE, null);
        addIntStepSliderRow(autoAdv, tr("अनप्लग शटडाउन डिले (0 RAM)", "Unplug Shutdown Delay (0 RAM)"),
                Prefs.UNPLUG_STOP_DELAY_SEC, 0, 10, 1, 0, "s");

        LinearLayout schedCard = addCard(col, dp(18), dp(16), dp(14));
        addCardHeader(schedCard, tr("स्मार्ट चार्जिंग शेड्यूलर", "Smart Charging Scheduler"),
                tr("अपनी रोज़ाना दिनचर्या के अनुसार चार्जिंग समय तय करें", "Schedule charging target for your daily routine"));
        addSwitchRow(schedCard, tr("स्मार्ट शेड्यूलर चालू रखें", "Enable Smart Scheduler"),
                tr("तय समय पर अपने-आप शेड्यूल्ड टारगेट % लागू होगा", "Auto-apply scheduled target during set hours"),
                Prefs.SCHEDULER_ENABLED, this::updateScheduleSummary);

        schedSummaryText = new TextView(this);
        schedSummaryText.setTextSize(12.5f);
        schedSummaryText.setTextColor(accentPrimary);
        schedSummaryText.setPadding(0, dp(4), 0, dp(4));
        updateScheduleSummary();
        schedCard.addView(schedSummaryText);

        MaterialButton editSchedBtn = makePillOutlinedButton(tr("शेड्यूल समय और % बदलें", "Edit Schedule Hours & Target"));
        editSchedBtn.setOnClickListener(v -> showSchedulerDialog());
        schedCard.addView(editSchedBtn);
        LinearLayout schedAdv = addAdvancedDrawer(schedCard);
        addSwitchRow(schedAdv, tr("केवल कार्यदिवस (सोम–शुक्र) शेड्यूल", "Weekdays Only (Mon–Fri) Schedule"),
                tr("शनिवार-रविवार को सामान्य टारगेट लागू रखें", "Keep regular target on weekends"),
                Prefs.SCHED_WEEKDAYS_ONLY, null);

        LinearLayout safeCard = addCard(col, dp(18), dp(16), dp(14));
        addCardHeader(safeCard, tr("सुरक्षा और ओवरहीट गार्ड", "Security & Thermal Guard"),
                tr("मोशन सेंसर, एंटी-थेफ्ट PIN और नाइट प्रोटेक्शन", "Motion guard, anti-theft PIN & overheat protection"));
        addSwitchRow(safeCard, tr("मोशन सेंसर अलार्म (PIN लॉक)", "Motion Sensor Alarm (PIN)"),
                tr("चार्जर लगे होने पर भी फोन हिलाने पर अलार्म बजे", "Rings with PIN lock if phone is moved"), Prefs.MOTION_ALARM_ENABLED, null);
        addAlertModeSelector(safeCard, "motion", tr("मोशन अलर्ट", "Motion Alert"));
        addSwitchRow(safeCard, tr("एंटी-थेफ्ट चार्जर गार्ड (PIN लॉक)", "Anti-Theft Unplug Guard (PIN)"),
                tr("चार्जर निकलते ही PIN-लॉक अलार्म बजे", "Rings with PIN lock on unplug"), Prefs.ANTITHEFT_ENABLED, null);
        addAlertModeSelector(safeCard, "theft", tr("एंटी-थेफ्ट अलार्म", "Anti-Theft Alarm"));

        addSwitchRow(safeCard,
                tr("केवल फोन लॉक होने पर सक्रिय", "Active Only When Phone Locked"),
                tr("अनलॉक रहने पर मोशन और एंटी-थेफ्ट अलार्म नहीं बजेंगे",
                   "Motion & Anti-Theft alarms only trigger while device is locked"),
                Prefs.GUARD_ONLY_WHEN_LOCKED, null);
        addSwitchRow(safeCard,
                tr("टारगेट पूरा होने पर सुरक्षा अलर्ट ऑटो-बंद", "Auto-disarm security alerts on target reached"),
                tr("टारगेट या 100% पूरा होने के बाद चार्जर हटाने/फोन उठाने पर एंटी-थेफ्ट व मोशन अलार्म न बजें (पब्लिक गार्ड में लागू नहीं)",
                   "Suppress Anti-Theft & Motion alarms after target/100% is reached (stays active in Public Guard)"),
                Prefs.AUTO_DISARM_ON_TARGET, null);
        addSwitchRow(safeCard,
                tr("पब्लिक गार्ड मोड (बाहरी सुरक्षा)", "Public Guard Mode (Outdoor Security)"),
                tr("चालू होने पर एंटी-थेफ्ट व मोशन अलार्म सक्रिय रहते हैं और टारगेट पूरा होने पर भी ऑटो-बंद नहीं होते",
                   "Keeps Anti-Theft & Motion active even after target/100% is reached (stops only on unlock)"),
                Prefs.PUBLIC_GUARD_ACTIVE, () -> {
                    boolean pgOn = prefs.getBoolean(Prefs.PUBLIC_GUARD_ACTIVE, false);
                    prefs.edit()
                            .putBoolean(Prefs.ANTITHEFT_ENABLED, pgOn)
                            .putBoolean(Prefs.MOTION_ALARM_ENABLED, pgOn)
                            .putBoolean(Prefs.GUARD_ONLY_WHEN_LOCKED, true)
                            .putBoolean(Prefs.SECURITY_DISARMED_SESSION, false)
                            .apply();
                    Toast.makeText(this,
                            pgOn ? tr("पब्लिक गार्ड चालू (एंटी-थेफ्ट + मोशन सक्रिय)", "Public Guard ON (Anti-Theft + Motion Active)")
                                 : tr("पब्लिक गार्ड बंद किया गया", "Public Guard turned OFF"),
                            Toast.LENGTH_SHORT).show();
                    recreatePreservingState();
                });
        addSegmentedOptionRow(safeCard,
                tr("एंटी-थेफ्ट ग्रेस डिले", "Anti-Theft Grace Delay"),
                tr("फुल सायरन से पहले हल्की चेतावनी ताकि मालिक अनलॉक कर सके", "Gentle warning pulse before full siren so owner can unlock"),
                Prefs.ANTITHEFT_GRACE_SECONDS,
                new String[]{tr("0s (तुरंत)", "0s Now"), "3s", "5s", "10s"},
                new int[]{0, 3, 5, 10}, 10, null);
        addSegmentedOptionRow(safeCard,
                tr("मोशन अलार्म ग्रेस डिले", "Motion Alarm Grace Delay"),
                tr("कॉल/नोटिफिकेशन वाइब्रेशन फ़िल्टर सक्रिय; फुल सायरन से पहले चेतावनी", "Call/notification vibration filtered; gentle warning before siren"),
                Prefs.MOTION_GRACE_SECONDS,
                new String[]{tr("0s (तुरंत)", "0s Now"), "3s", "5s", "10s"},
                new int[]{0, 3, 5, 10}, 3, null);
        motionSensLabel = new TextView(this);
        motionSensLabel.setTextSize(12.5f);
        motionSensLabel.setTextColor(accentPrimary);
        motionSensLabel.setPadding(0, dp(8), 0, dp(4));
        updateMotionSensLabel();
        safeCard.addView(motionSensLabel);
        MaterialButton motionSensBtn = makePillOutlinedButton(tr("मोशन सेंसिटिविटी चुनें (कम / मध्यम / अधिक)", "Motion Sensitivity (Low / Medium / High)"));
        motionSensBtn.setOnClickListener(v -> showMotionSensDialog());
        safeCard.addView(motionSensBtn);
        addSliderRow(safeCard,
                tr("मोशन अलार्म डिले", "Motion Alarm Delay"),
                Prefs.MOTION_DELAY_SECONDS, 0, 30, 5, "s");
        addSwitchRow(safeCard,
                tr("फोन का मुख्य लॉक इस्तेमाल करें", "Use Phone Lock (Fingerprint / Face / PIN)"),
                tr("एंटी-थेफ्ट और मोशन अलार्म बंद करने के लिए फिंगरप्रिंट, फेस, पैटर्न या फोन PIN उपयोग करें",
                   "Unlock Anti-Theft & Motion alarm using fingerprint, face, pattern, or device PIN"),
                Prefs.USE_DEVICE_LOCK, null);
        MaterialButton pinBtn = makePillOutlinedButton(tr("सुरक्षा PIN बदलें (डिफ़ॉल्ट: 1234)", "Change Security PIN (Default: 1234)"));
        pinBtn.setOnClickListener(v -> showPinDialog());
        safeCard.addView(pinBtn);
        LinearLayout safeAdv = addAdvancedDrawer(safeCard);
        addIntStepSliderRow(safeAdv, tr("गलत PIN लॉग थ्रेशोल्ड", "Wrong PIN Alert Threshold"),
                Prefs.WRONG_PIN_ALERT_COUNT, 1, 5, 1, 2, "x");
        addSwitchRow(safeAdv, tr("दोबारा प्लग-इन पर थेफ्ट ग्रेस रद्द", "Cancel Theft Grace on Re-Plug"),
                tr("गलती से केबल ढीली होकर दोबारा जुड़ जाए तो ग्रेस टाइमर रुक जाए", "Auto-cancel theft grace timer if cable reconnects"),
                Prefs.CANCEL_THEFT_ON_REPLUG, null);
        addSwitchRow(safeAdv, tr("ओवरहीट पर अधिकतम वॉल्यूम बूस्ट", "Thermal Critical Max-Volume Boost"),
                tr("बैटरी ज़्यादा गर्म होने पर DND में भी तेज़ अलार्म बजाएँ", "Override DND cap if battery hits overheat limit"),
                Prefs.THERMAL_FORCE_MAX_VOL, null);

        addSwitchRow(safeCard, tr("स्मार्ट नाइट लिमिट (80% सुरक्षा)", "Smart Overnight Limit (80%)"),
                tr("रात 10 PM – 7 AM में 80% पर सुरक्षा अलर्ट", "Protects battery overnight at 80% cap"), Prefs.SMART_NIGHT_LIMIT, null);
        addSwitchRow(safeCard, tr("ओवरहीट चेतावनी", "Overheat Warning"),
                tr("बैटरी ज़्यादा गरम होने पर अलार्म", "Alert when battery gets too hot"), Prefs.TEMP_WARNING_ENABLED, null);
        addAlertModeSelector(safeCard, "temp", tr("ओवरहीट अलर्ट", "Overheat Alert"));
        addSliderRow(safeCard, tr("तापमान सीमा", "Temp Limit"), Prefs.TEMP_WARNING_LEVEL, 35, 60, 1, "°C");

        LinearLayout intruderCard = addCard(col, dp(18), dp(16), dp(14));
        addCardHeader(intruderCard,
                tr("इंट्रूडर सेल्फी (छेड़छाड़ पर फोटो)", "Intruder Selfie (Tamper Photo)"),
                tr("गलत PIN, मोशन या एंटी-थेफ्ट ट्रिगर पर फ्रंट कैमरे से चुपचाप फोटो",
                   "Silently captures front-camera photo on wrong PIN, motion, or anti-theft trigger"));
        addSwitchRow(intruderCard,
                tr("इंट्रूडर सेल्फी चालू करें", "Enable Intruder Selfie"),
                tr("चार्जर गार्ड या मोशन अलार्म के दौरान छेड़छाड़ पर फोटो खींचें",
                   "Take silent selfie on tamper or wrong PIN attempt"),
                Prefs.INTRUDER_SELFIE_ENABLED, () -> {
                    if (prefs.getBoolean(Prefs.INTRUDER_SELFIE_ENABLED, false)
                            && !IntruderSelfieManager.hasCameraPermission(this)) {
                        ActivityCompat.requestPermissions(this, new String[]{Manifest.permission.CAMERA}, 102);
                    }
                    renderIntruderLogs();
                });
        addSegmentedOptionRow(intruderCard,
                tr("गलत प्रयास सीमा (सेल्फी के लिए)", "Wrong Attempt Threshold (Selfie)"),
                tr("कितने गलत PIN/लॉक प्रयास के बाद सेल्फी खींची जाए", "Number of failed unlock attempts before taking selfie"),
                Prefs.INTRUDER_WRONG_LIMIT,
                new String[]{tr("1 प्रयास", "1 Try"), tr("2 प्रयास", "2 Tries"), tr("3 प्रयास", "3 Tries")},
                new int[]{1, 2, 3}, 2, null);
        addSegmentedOptionRow(intruderCard,
                tr("पुरानी सेल्फी ऑटो-क्लीनअप", "Auto-Cleanup Old Selfies"),
                tr("तय दिनों के बाद पुरानी सेल्फी अपने आप हट जाएँ", "Automatically delete old intruder photos after set days"),
                Prefs.INTRUDER_AUTO_CLEAN_DAYS,
                new String[]{tr("7 दिन", "7 Days"), tr("30 दिन", "30 Days"), tr("कभी नहीं", "Never")},
                new int[]{7, 30, 0}, 30, () -> {
                    IntruderSelfieManager.pruneOldEntries(this);
                    renderIntruderLogs();
                });
        intruderCountPill = new TextView(this);
        intruderCountPill.setTextSize(12f);
        intruderCountPill.setPadding(dp(12), dp(8), dp(12), dp(8));
        GradientDrawable ipBg = new GradientDrawable();
        ipBg.setColor(0x1A6366F1);
        ipBg.setCornerRadius(dp(14));
        intruderCountPill.setBackground(ipBg);
        LinearLayout.LayoutParams ipLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        ipLp.topMargin = dp(4); ipLp.bottomMargin = dp(8);
        intruderCard.addView(intruderCountPill, ipLp);
        intruderLogContainer = new LinearLayout(this);
        intruderLogContainer.setOrientation(LinearLayout.VERTICAL);
        intruderCard.addView(intruderLogContainer);
        LinearLayout intBtnRow = new LinearLayout(this);
        intBtnRow.setOrientation(LinearLayout.HORIZONTAL);
        MaterialButton refIntBtn = makePillOutlinedButton(tr("रीफ्रेश लॉग", "Refresh Log"));
        refIntBtn.setOnClickListener(v -> renderIntruderLogs());
        LinearLayout.LayoutParams b1Lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        b1Lp.rightMargin = dp(6);
        intBtnRow.addView(refIntBtn, b1Lp);
        MaterialButton clrIntBtn = makePillOutlinedButton(tr("सभी फोटो मिटाएं", "Clear Photos"));
        clrIntBtn.setTextColor(ACCENT_RED);
        clrIntBtn.setOnClickListener(v -> {
            IntruderSelfieManager.clearAll(this);
            renderIntruderLogs();
            Toast.makeText(this, tr("सभी इंट्रूडर फोटो मिटा दी गईं", "All intruder photos cleared"), Toast.LENGTH_SHORT).show();
        });
        LinearLayout.LayoutParams b2Lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        b2Lp.leftMargin = dp(6);
        intBtnRow.addView(clrIntBtn, b2Lp);
        intruderCard.addView(intBtnRow);
        renderIntruderLogs();
        LinearLayout intruderAdv = addAdvancedDrawer(intruderCard);
        addIntStepSliderRow(intruderAdv, tr("अधिकतम सेल्फी स्टोरेज सीमा", "Max Intruder Selfie Retention"),
                Prefs.MAX_INTRUDER_PHOTOS, 5, 30, 5, 15, "");

        LinearLayout capCard = addCard(col, dp(18), dp(16), dp(12));
        addCardHeader(capCard, tr("बैटरी डायग्नोस्टिक्स", "Battery Diagnostics"),
                tr("हार्डवेयर से अनुमानित क्षमता", "Hardware capacity readout"));
        capacityText = new TextView(this);
        capacityText.setTextSize(13.5f);
        capacityText.setTextColor(textPrimary);
        capCard.addView(capacityText);
        LinearLayout capAdv = addAdvancedDrawer(capCard);
        MaterialButton mahBtn = makePillOutlinedButton(tr("बैटरी डिज़ाइन क्षमता (mAh) सेट करें", "Set Design Capacity (mAh)"));
        setButtonIcon(mahBtn, R.drawable.ic_ui_bolt, accentPrimary);
        mahBtn.setOnClickListener(v -> showDesignCapacityDialog());
        capAdv.addView(mahBtn);

        return wrapTabWithStickySubPage(sv, col, R.id.nav_safety);
    }

    // TAB 4: History, Weekly Battery Health Chart + Smart Suggestions Panel
    private View buildHistoryTab() {
        ScrollView sv = new ScrollView(this);
        sv.setClipToPadding(true);
        sv.setClipChildren(true);
        sv.setOverScrollMode(View.OVER_SCROLL_IF_CONTENT_SCROLLS);
        LinearLayout col = new LinearLayout(this);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setPadding(dp(14), dp(6), dp(14), dp(28));
        sv.addView(col);

        LinearLayout segWrap = new LinearLayout(this);
        histSegBar = segWrap;
        segWrap.setOrientation(LinearLayout.HORIZONTAL);
        segWrap.setPadding(dp(4), dp(4), dp(4), dp(4));
        GradientDrawable segBg = new GradientDrawable();
        segBg.setColor(bgTile);
        segBg.setCornerRadius(dp(20));
        if (isAmoled) segBg.setStroke(Math.max(1, dp(1) / 2), 0x24FFFFFF);
        segWrap.setBackground(segBg);
        LinearLayout.LayoutParams segWrapLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        segWrapLp.bottomMargin = dp(12);

        histSegChargingBtn = new TextView(this);
        histSegChargingBtn.setGravity(Gravity.CENTER);
        histSegChargingBtn.setPadding(dp(8), dp(10), dp(8), dp(10));
        histSegChargingBtn.setTextSize(12.5f);
        histSegChargingBtn.setTypeface(Typeface.DEFAULT_BOLD);
        histSegChargingBtn.setOnClickListener(v -> switchHistorySubTab(0));
        segWrap.addView(histSegChargingBtn, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

        histSegAlertsBtn = new TextView(this);
        histSegAlertsBtn.setGravity(Gravity.CENTER);
        histSegAlertsBtn.setPadding(dp(8), dp(10), dp(8), dp(10));
        histSegAlertsBtn.setTextSize(12.5f);
        histSegAlertsBtn.setTypeface(Typeface.DEFAULT_BOLD);
        histSegAlertsBtn.setOnClickListener(v -> switchHistorySubTab(1));
        segWrap.addView(histSegAlertsBtn, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        col.addView(segWrap, segWrapLp);

        histChargingContainer = new LinearLayout(this);
        histChargingContainer.setOrientation(LinearLayout.VERTICAL);
        col.addView(histChargingContainer, new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));

        histAlertsContainer = new LinearLayout(this);
        histAlertsContainer.setOrientation(LinearLayout.VERTICAL);
        histAlertsContainer.setVisibility(View.GONE);
        col.addView(histAlertsContainer, new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));

        LinearLayout alertsCard = addCard(histAlertsContainer, dp(18), dp(16), dp(14));
        addCardHeader(alertsCard,
                tr("डिटेक्शन और सुरक्षा अलर्ट", "Detection & Security Alerts"),
                tr("मोशन सेंसर, एंटी-थेफ्ट, गलत पिन, ओवरहीट और स्लो चार्जर का अलग रिकॉर्ड",
                   "Dedicated log for Motion, Anti-Theft, Wrong PIN, Overheat & Slow Charger alerts"));
        alertsCountLabel = new TextView(this);
        alertsCountLabel.setTextSize(12f);
        alertsCountLabel.setTextColor(accentPrimary);
        alertsCountLabel.setTypeface(Typeface.DEFAULT_BOLD);
        alertsCountLabel.setPadding(0, 0, 0, dp(8));
        alertsCard.addView(alertsCountLabel);

        alertsListBox = new LinearLayout(this);
        alertsListBox.setOrientation(LinearLayout.VERTICAL);
        alertsCard.addView(alertsListBox);

        MaterialButton clearAlertsBtn = makePillOutlinedButton(tr("अलर्ट इतिहास साफ़ करें", "Clear Alert Log"));
        clearAlertsBtn.setOnClickListener(v -> {
            new ChargeHistoryStore(this).clearSecurityAlerts();
            renderHistory();
            Toast.makeText(this, tr("सुरक्षा अलर्ट साफ़ किए गए", "Security alerts cleared"), Toast.LENGTH_SHORT).show();
        });
        LinearLayout.LayoutParams caLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        caLp.topMargin = dp(10);
        alertsCard.addView(clearAlertsBtn, caLp);
        LinearLayout alertsAdv = addAdvancedDrawer(alertsCard);
        addSwitchRow(alertsAdv, tr("स्लो चार्जर को अलर्ट लॉग में सहेजें", "Log Slow Charger Events in Alerts"),
                tr("धीमे चार्जर की चेतावनियाँ डिटेक्शन अलर्ट में रिकॉर्ड करें", "Include slow charger warnings in security alert log"),
                Prefs.LOG_SLOW_CHARGER_ALERTS, null);

        LinearLayout kpiRow = new LinearLayout(this);
        kpiRow.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams klp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        klp.bottomMargin = dp(14);
        kpiRow.setLayoutParams(klp);

        kpiSessions = new TextView(this);
        kpiGain = new TextView(this);
        kpiAvgTime = new TextView(this);
        kpiRow.addView(makeKpi(tr("कुल सेशन", "SESSIONS"), kpiSessions, dp(4), 0));
        kpiRow.addView(makeKpi(tr("औसत गेन", "AVG GAIN"), kpiGain, dp(4), dp(4)));
        kpiRow.addView(makeKpi(tr("औसत समय", "AVG TIME"), kpiAvgTime, 0, dp(4)));
        histChargingContainer.addView(kpiRow);
        TextView histSecLabel = new TextView(this);
        histSecLabel.setText(tr("विश्लेषण और सेशन रिपोर्ट", "Analytics & Session Reports"));
        histSecLabel.setTextSize(14f);
        histSecLabel.setTypeface(Typeface.DEFAULT_BOLD);
        histSecLabel.setTextColor(textPrimary);
        histSecLabel.setGravity(Gravity.START | Gravity.CENTER_VERTICAL);
        histSecLabel.setPadding(dp(4), dp(4), dp(4), dp(8));
        LinearLayout.LayoutParams hslLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        hslLp.topMargin = dp(2);
        hslLp.bottomMargin = dp(6);
        histChargingContainer.addView(histSecLabel, hslLp);

        LinearLayout chartCard = addCard(histChargingContainer, dp(18), dp(16), dp(14));
        addCardHeader(chartCard, tr("साप्ताहिक बैटरी हेल्थ चार्ट", "Weekly Battery Health Chart"),
                tr("पिछले 7 दिनों/सेशन का बैटरी स्वास्थ्य स्कोर", "Battery health score trend across recent sessions"));
        healthChartView = new HealthChartView(this);
        healthChartView.setDarkTheme(isDark);
        LinearLayout.LayoutParams hcvLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        hcvLp.topMargin = dp(8);
        hcvLp.bottomMargin = dp(4);
        chartCard.addView(healthChartView, hcvLp);
        LinearLayout chartAdv = addAdvancedDrawer(chartCard);
        addRangePercentSliderRow(chartAdv, tr("हेल्थ स्कोर लक्ष्य", "Target Health Score"),
                Prefs.HEALTH_TARGET_SCORE, 70, 95, 5, 85);

        LinearLayout idleCard = addCard(histChargingContainer, dp(18), dp(16), dp(14));
        boolean showDevHist = prefs.getBoolean(Prefs.DEVELOPER_OPTIONS_ENABLED, false);
        addCardHeader(idleCard,
                showDevHist ? tr("आइडल डिस्चार्ज रेट (ज़ीरो-रैम)", "Idle Discharge Rate (Zero-RAM)")
                        : tr("आइडल डिस्चार्ज रेट", "Idle Discharge Rate"),
                showDevHist ? tr("बिना बैकग्राउंड सर्विस के अनप्लग → प्लग-इन अंतर से गणना",
                        "Calculated strictly from unplug → plug-in timestamps with 0 background RAM")
                        : tr("अनप्लग रहने के दौरान बैटरी खपत की औसत दर",
                        "Average battery drain rate while unplugged"));
        LinearLayout idleKpiRow = new LinearLayout(this);
        idleKpiRow.setOrientation(LinearLayout.HORIZONTAL);
        idleLatestVal = new TextView(this);
        idleAvgVal = new TextView(this);
        idleKpiRow.addView(makeKpi(tr("ताज़ा रेट", "LATEST RATE"), idleLatestVal, dp(4), 0));
        idleKpiRow.addView(makeKpi(tr("30-दिन औसत", "30D AVG RATE"), idleAvgVal, 0, dp(4)));
        idleCard.addView(idleKpiRow);
        idleVerdictPill = new TextView(this);
        idleVerdictPill.setTextSize(12.5f);
        idleVerdictPill.setTypeface(Typeface.DEFAULT_BOLD);
        idleVerdictPill.setPadding(dp(12), dp(8), dp(12), dp(8));
        GradientDrawable ivBg = new GradientDrawable();
        ivBg.setColor(0x1A10B981);
        ivBg.setCornerRadius(dp(14));
        idleVerdictPill.setBackground(ivBg);
        LinearLayout.LayoutParams ivLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        ivLp.topMargin = dp(8); ivLp.bottomMargin = dp(6);
        idleCard.addView(idleVerdictPill, ivLp);
        idleLiveText = new TextView(this);
        idleLiveText.setTextSize(12f);
        idleLiveText.setTextColor(textSub);
        idleLiveText.setPadding(dp(2), dp(2), dp(2), dp(6));
        idleCard.addView(idleLiveText);
        idleLogContainer = new LinearLayout(this);
        idleLogContainer.setOrientation(LinearLayout.VERTICAL);
        idleCard.addView(idleLogContainer);
        LinearLayout idleAdv = addAdvancedDrawer(idleCard);
        addIntStepSliderRow(idleAdv, tr("न्यूनतम आइडल गणना अवधि", "Min Idle Window Duration"),
                Prefs.IDLE_MIN_MINUTES, 15, 120, 15, 30, "m");

        LinearLayout monthlyCard = addCard(histChargingContainer, dp(18), dp(16), dp(14));
        addCardHeader(monthlyCard,
                tr("मासिक चार्जिंग विश्लेषण (पिछले 30 दिन)", "Monthly Charging Analysis (Last 30 Days)"),
                tr("आपकी मासिक चार्जिंग आदतों, तापमान और चार्जर टाइप का सारांश",
                   "Summary of your 30-day charging habits, thermal trend & charger mix"));
        LinearLayout mRow1 = new LinearLayout(this);
        mRow1.setOrientation(LinearLayout.HORIZONTAL);
        monthlySessionsVal = new TextView(this);
        monthlyRangeVal = new TextView(this);
        mRow1.addView(makeKpi(tr("मासिक सेशन", "30D SESSIONS"), monthlySessionsVal, dp(4), 0));
        mRow1.addView(makeKpi(tr("औसत रेंज", "AVG RANGE"), monthlyRangeVal, 0, dp(4)));
        LinearLayout.LayoutParams mr1Lp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        mr1Lp.bottomMargin = dp(8);
        monthlyCard.addView(mRow1, mr1Lp);
        LinearLayout mRow2 = new LinearLayout(this);
        mRow2.setOrientation(LinearLayout.HORIZONTAL);
        monthlyTempVal = new TextView(this);
        monthlyPlugVal = new TextView(this);
        mRow2.addView(makeKpi(tr("औसत पीक ताप", "AVG PEAK TEMP"), monthlyTempVal, dp(4), 0));
        mRow2.addView(makeKpi(tr("AC / USB अनुपात", "AC / USB MIX"), monthlyPlugVal, 0, dp(4)));
        monthlyCard.addView(mRow2);
        monthlyInsightText = new TextView(this);
        monthlyInsightText.setTextSize(12.5f);
        monthlyInsightText.setTextColor(textPrimary);
        monthlyInsightText.setLineSpacing(dp(3), 1f);
        monthlyInsightText.setPadding(dp(2), dp(10), dp(2), dp(2));
        monthlyCard.addView(monthlyInsightText);
        LinearLayout monthlyAdv = addAdvancedDrawer(monthlyCard);
        MaterialButton copyMonthlyBtn = makePillOutlinedButton(tr("मासिक रिपोर्ट कॉपी करें", "Copy 30-Day Report"));
        setButtonIcon(copyMonthlyBtn, R.drawable.ic_ui_copy, accentPrimary);
        copyMonthlyBtn.setOnClickListener(v -> {
            android.content.ClipboardManager cm = (android.content.ClipboardManager) getSystemService(Context.CLIPBOARD_SERVICE);
            if (cm != null && monthlyInsightText != null) {
                cm.setPrimaryClip(android.content.ClipData.newPlainText("ChargeAlarm Report", monthlyInsightText.getText()));
                Toast.makeText(this, tr("मासिक रिपोर्ट क्लिपबोर्ड पर कॉपी हुई", "Monthly report copied to clipboard"), Toast.LENGTH_SHORT).show();
            }
        });
        monthlyAdv.addView(copyMonthlyBtn);

        LinearLayout adviceCard = addCard(histChargingContainer, dp(18), dp(16), dp(14));
        addCardHeader(adviceCard, tr("स्मार्ट सुझाव पैनल", "Smart Suggestions"),
                tr("आपकी पिछली चार्जिंग आदतों का विश्लेषण", "Personalized insights from your charging history"));
        adviceText = new TextView(this);
        adviceText.setTextSize(13);
        adviceText.setTextColor(textPrimary);
        adviceText.setLineSpacing(dp(3), 1f);
        adviceCard.addView(adviceText);

        LinearLayout histCard = addCard(histChargingContainer, dp(18), dp(16), dp(12));
        addCardHeader(histCard,
                tr("पिछले चार्जिंग सेशन", "Recent Charging Sessions"),
                tr("सभी पुराने चार्जिंग सेशन का पूरा रिकॉर्ड और क्लियर विकल्प", "Full log of past charging sessions"));
        MaterialButton clearBtn = makePillOutlinedButton(tr("सेशन हिस्ट्री साफ़ करें", "Clear Session History"));
        setButtonIcon(clearBtn, R.drawable.ic_ui_delete, accentPrimary);
        clearBtn.setTextColor(ACCENT_RED);
        clearBtn.setOnClickListener(v -> {
            new ChargeHistoryStore(this).clear();
            renderHistory();
        });
        histCard.addView(clearBtn);

        historyContainer = new LinearLayout(this);
        historyContainer.setOrientation(LinearLayout.VERTICAL);
        histCard.addView(historyContainer);
        LinearLayout histAdv = addAdvancedDrawer(histCard);
        addIntStepSliderRow(histAdv, tr("अधिकतम सेशन रिकॉर्ड सीमा", "Max Stored Charging Sessions"),
                Prefs.HISTORY_MAX_SESSIONS, 20, 100, 10, 50, "");
        addSwitchRow(histAdv, tr("अधूरे (<2% गेन) सेशन अनदेखा करें", "Ignore Tiny (<2% Gain) Sessions"),
                tr("1%–2% के छोटे प्लग-इन से हिस्ट्री साफ़ रखें", "Keep history clean by skipping tiny plug-ins"),
                Prefs.IGNORE_TINY_SESSIONS, () -> {
                    boolean v = prefs.getBoolean(Prefs.IGNORE_TINY_SESSIONS, true);
                    getSharedPreferences("charge_history", Context.MODE_PRIVATE).edit().putBoolean("ignore_tiny_sessions", v).apply();
                });
        addIntStepSliderRow(histAdv, tr("न्यूनतम सेशन अवधि फ़िल्टर", "Min Session Duration Filter"),
                Prefs.MIN_SESSION_MINUTES, 1, 10, 1, 1, "m");
        renderHistory();

        return wrapTabWithStickySubPage(sv, histChargingContainer, R.id.nav_history);
    }

    // TAB 5: Settings + Dedicated Advanced TTS Voice Settings + Material You Dynamic Color
    private View buildSettingsTab() {
        ScrollView sv = new ScrollView(this);
        sv.setClipToPadding(false);
        LinearLayout col = new LinearLayout(this);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setPadding(dp(16), dp(6), dp(16), dp(56));
        sv.addView(col);

        // 0. User Profile (Photo, Name, Salutation & Charging Messages)

        LinearLayout setTopRow = new LinearLayout(this);
        setTopRow.setOrientation(LinearLayout.HORIZONTAL);
        setTopRow.setGravity(Gravity.CENTER_VERTICAL);
        setTopRow.setPadding(dp(2), dp(2), dp(2), dp(4));
        LinearLayout.LayoutParams strLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        strLp.bottomMargin = dp(10);

        setTopRow.addView(makeQuickChip(tr("← वापस", "← Back"), v -> returnFromSettingsTab()));
        TextView setTitle = new TextView(this);
        setTitle.setText(tr("प्रोफ़ाइल और सेटिंग्स", "Profile & Settings"));
        setTitle.setTextSize(17f);
        setTitle.setTypeface(Typeface.DEFAULT_BOLD);
        setTitle.setTextColor(textPrimary);
        setTitle.setPadding(dp(8), 0, dp(4), 0);
        setTopRow.addView(setTitle, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        col.addView(setTopRow, strLp);
        LinearLayout profileCard = addCard(col, dp(18), dp(16), dp(14));
        addCardHeader(profileCard,
                tr("यूज़र प्रोफ़ाइल और व्यक्तिगत सेटिंग्स", "User Profile & Personal Settings"),
                tr("अपनी फ़ोटो, नाम और चार्जिंग वॉइस संदेश कस्टमाइज़ करें",
                   "Customize your photo, name, and personal charging voice messages"));

        LinearLayout profHeaderRow = new LinearLayout(this);
        profHeaderRow.setOrientation(LinearLayout.HORIZONTAL);
        profHeaderRow.setGravity(Gravity.CENTER_VERTICAL);
        profHeaderRow.setPadding(dp(14), dp(14), dp(14), dp(14));
        GradientDrawable bannerBg = new GradientDrawable();
        bannerBg.setCornerRadius(dp(18));
        bannerBg.setColor(bgTile);
        bannerBg.setStroke(dp(1), strokeClr);
        profHeaderRow.setBackground(bannerBg);
        LinearLayout.LayoutParams phrLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        phrLp.topMargin = dp(4);
        phrLp.bottomMargin = dp(10);

        profileAvatarView = createCircularAvatarView(dp(64));
        profileAvatarView.setOnClickListener(v -> pickProfilePhoto());
        LinearLayout.LayoutParams avLp = new LinearLayout.LayoutParams(dp(64), dp(64));
        avLp.rightMargin = dp(14);
        profHeaderRow.addView(profileAvatarView, avLp);

        LinearLayout nameCol = new LinearLayout(this);
        nameCol.setOrientation(LinearLayout.VERTICAL);

        profileNameHeading = new TextView(this);
        profileNameHeading.setTextSize(20f);
        profileNameHeading.setTypeface(Typeface.DEFAULT_BOLD);
        profileNameHeading.setTextColor(textPrimary);
        profileNameHeading.setOnClickListener(v -> showUserNameDialog());
        nameCol.addView(profileNameHeading);

        profileSummaryLabel = new TextView(this);
        profileSummaryLabel.setTextSize(12.5f);
        profileSummaryLabel.setTextColor(accentPrimary);
        profileSummaryLabel.setPadding(0, dp(3), 0, 0);
        nameCol.addView(profileSummaryLabel);

        profHeaderRow.addView(nameCol, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        profileCard.addView(profHeaderRow, phrLp);

        LinearLayout photoBtns = new LinearLayout(this);
        photoBtns.setOrientation(LinearLayout.HORIZONTAL);
        MaterialButton pickPhotoBtn = makePillOutlinedButton(tr("फ़ोटो चुनें / बदलें", "Add / Change Photo"));
        setButtonIcon(pickPhotoBtn, R.drawable.ic_sec_camera, accentPrimary);
        pickPhotoBtn.setOnClickListener(v -> pickProfilePhoto());
        LinearLayout.LayoutParams ph1Lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        ph1Lp.rightMargin = dp(6);
        photoBtns.addView(pickPhotoBtn, ph1Lp);

        removePhotoBtn = makePillOutlinedButton(tr("फ़ोटो हटाएँ", "Remove Photo"));
        removePhotoBtn.setOnClickListener(v -> removeProfilePhoto());
        LinearLayout.LayoutParams ph2Lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        ph2Lp.leftMargin = dp(6);
        photoBtns.addView(removePhotoBtn, ph2Lp);
        profileCard.addView(photoBtns);

        LinearLayout profBtns = new LinearLayout(this);
        profBtns.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams pbRowLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        pbRowLp.topMargin = dp(8);
        MaterialButton editNameBtn = makePillOutlinedButton(tr("नाम दर्ज करें / बदलें", "Set / Edit Name"));
        editNameBtn.setOnClickListener(v -> showUserNameDialog());
        LinearLayout.LayoutParams pnLp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        pnLp.rightMargin = dp(6);
        profBtns.addView(editNameBtn, pnLp);

        MaterialButton salBtn = makePillOutlinedButton(tr("संबोधन चुनें", "Salutation"));
        salBtn.setOnClickListener(v -> showSalutationDialog());
        LinearLayout.LayoutParams psLp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        psLp.leftMargin = dp(6);
        profBtns.addView(salBtn, psLp);
        profileCard.addView(profBtns, pbRowLp);

        addSwitchRow(profileCard,
                tr("व्यक्तिगत नाम व कस्टम वॉइस अलर्ट", "Personal Name & Custom Voice Alerts"),
                tr("चालू होने पर चार्जिंग अलर्ट आपके नाम और कस्टम संदेश के साथ बोलेंगे",
                   "Include your name and custom greetings in charging voice alerts"),
                Prefs.PROFILE_PERSONAL_VOICE, () -> {
                    updateProfileSummaryLabel();
                    updateProfileAvatarViews();
                    refreshStats();
                });

        MaterialButton customMsgBtn = makePillOutlinedButton(tr("कस्टम प्लग-इन / अनप्लग संदेश", "Custom Plug-in / Unplug Messages"));
        customMsgBtn.setOnClickListener(v -> showCustomGreetingsDialog());
        profileCard.addView(customMsgBtn);

        addSwitchRow(profileCard,
                tr("डार्क मोड (प्रोफ़ाइल से सीधा बदलाव)", "Dark Mode (Direct Toggle)"),
                tr("यहीं से लाइट या डार्क थीम तुरंत बदलें", "Switch Light or Dark theme directly from Profile"),
                Prefs.DARK_MODE, this::recreatePreservingState);

        MaterialButton notifPrefBtn = makePillOutlinedButton(tr("नोटिफिकेशन व अलर्ट प्रेफरेंस (टोन / वाइब्रेशन)", "Notification & Alert Preferences (Tone / Vibration)"));
        notifPrefBtn.setOnClickListener(v -> showNotificationPreferencesDialog());
        profileCard.addView(notifPrefBtn);



        addSwitchRow(profileCard,
                tr("ऐप लॉक व बायोमेट्रिक सुरक्षा", "App Lock & Biometric Security"),
                tr("सेटिंग्स और अलार्म को पिन, पैटर्न या फिंगरप्रिंट से सुरक्षित रखें",
                   "Lock app settings & alarms with PIN, Pattern or Fingerprint"),
                Prefs.APP_LOCK_ENABLED, () -> {
                    boolean wantLock = prefs.getBoolean(Prefs.APP_LOCK_ENABLED, false);
                    if (wantLock) {
                        sessionAppUnlocked = true;
                        verifyDeviceSecurityAvailable();
                    }
                });

        addSegmentedOptionRow(profileCard,
                tr("ऐप लॉक री-लॉक समय", "App Lock Re-Lock Timeout"),
                tr("ऐप बंद करने के बाद दोबारा लॉक कब लगे", "When App Lock should require unlock again"),
                Prefs.APP_LOCK_TIMEOUT_MODE,
                new String[]{tr("डिवाइस लॉक", "Device Lock"), tr("तुरंत", "Immediate"), tr("1 मिनट", "1 Min"), tr("5 मिनट", "5 Min")},
                new int[]{0, 1, 2, 3}, 0, null);
        addSegmentedOptionRow(profileCard,
                tr("स्लाइडर सुरक्षा मोड (Hold-to-Unlock)", "Slider Protection (Hold-to-Unlock)"),
                tr("केवल होम टारगेट लॉक रखने से अंदर की सेटिंग्स बदलना आसान रहता है", "Home Target Only avoids repeated holds inside settings"),
                Prefs.SLIDER_LOCK_MODE,
                new String[]{tr("केवल होम टारगेट", "Home Only"), tr("सभी स्लाइडर", "All Sliders"), tr("बंद", "Off")},
                new int[]{0, 1, 2}, 0, this::recreatePreservingState);

        LinearLayout profAdv = addAdvancedDrawer(profileCard);
        addIntStepSliderRow(profAdv, tr("कस्टम री-लॉक सेकंड", "Custom Re-Lock Seconds"),
                Prefs.APP_LOCK_RELOCK_SEC, 0, 300, 30, 0, "s");

        updateProfileSummaryLabel();
        updateProfileAvatarViews();

        // 0a. Upgraded Cloud & Local Backup + Google Auto-Sync Card
        LinearLayout cloudCard = addCard(col, dp(18), dp(16), dp(14));
        addCardHeader(cloudCard,
                tr("क्लाउड बैकअप और डेटा सिंक", "Cloud Backup & Data Sync"),
                tr("Google Drive, लोकल स्टोरेज और Google ऑटो-सिंक से अपना पूरा डेटा सुरक्षित रखें",
                   "Back up & restore across devices via Google Drive, Local Storage & Google Auto-Sync"));

        cloudBackupStatusLabel = new TextView(this);
        cloudBackupStatusLabel.setTextSize(12f);
        cloudBackupStatusLabel.setLineSpacing(dp(2), 1f);
        cloudBackupStatusLabel.setTypeface(Typeface.DEFAULT_BOLD);
        cloudBackupStatusLabel.setTextColor(accentPrimary);
        cloudBackupStatusLabel.setPadding(dp(12), dp(10), dp(12), dp(10));
        GradientDrawable cbBg = new GradientDrawable();
        cbBg.setColor(primaryContainer);
        cbBg.setCornerRadius(dp(14));
        cloudBackupStatusLabel.setBackground(cbBg);
        LinearLayout.LayoutParams cbsLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        cbsLp.topMargin = dp(4);
        cbsLp.bottomMargin = dp(8);
        cloudCard.addView(cloudBackupStatusLabel, cbsLp);
        updateCloudBackupStatusLabel();

        addSwitchRow(cloudCard,
                tr("Google अकाउंट ऑटो-सिंक", "Google Account Auto-Sync"),
                tr("बदलाव होने पर सेटिंग्स अपने-आप Google क्लाउड बैकअप में सिंक हों",
                   "Automatically sync settings to Android Google Auto Backup"),
                Prefs.AUTO_CLOUD_SYNC, () -> {
                    CloudBackupManager.triggerGoogleAutoBackup(this);
                    updateCloudBackupStatusLabel();
                });

        LinearLayout backupRow = new LinearLayout(this);
        backupRow.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams bkrLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        bkrLp.topMargin = dp(8);

        LinearLayout.LayoutParams bk1Lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.MATCH_PARENT, 1f);
        bk1Lp.rightMargin = dp(5);
        backupRow.addView(makeBackupActionCard(R.drawable.ic_sec_cloud,
                tr("Google Drive\nबैकअप", "Google Drive\nBackup"),
                this::startDirectGoogleDriveBackup), bk1Lp);

        LinearLayout.LayoutParams bk2Lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.MATCH_PARENT, 1f);
        bk2Lp.leftMargin = dp(5);
        backupRow.addView(makeBackupActionCard(R.drawable.ic_ui_folder,
                tr("लोकल स्टोरेज\nबैकअप", "Local Storage\nBackup"),
                this::startLocalStorageBackupDialog), bk2Lp);
        cloudCard.addView(backupRow, bkrLp);

        LinearLayout restoreRow = new LinearLayout(this);
        restoreRow.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams rsrLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        rsrLp.topMargin = dp(10);

        LinearLayout.LayoutParams rs1Lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.MATCH_PARENT, 1f);
        rs1Lp.rightMargin = dp(5);
        restoreRow.addView(makeBackupActionCard(R.drawable.ic_sec_history,
                tr("बैकअप\nरीस्टोर करें", "Restore\nBackup"),
                this::showSmartRestoreChooserDialog), rs1Lp);

        LinearLayout.LayoutParams rs2Lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.MATCH_PARENT, 1f);
        rs2Lp.leftMargin = dp(5);
        restoreRow.addView(makeBackupActionCard(R.drawable.ic_sec_diagnostics,
                tr("बैकअप फ़ाइल\nमैनेजर", "Manage\nBackups"),
                this::showLocalBackupManagerDialog), rs2Lp);
        cloudCard.addView(restoreRow, rsrLp);

        LinearLayout cloudAdv = addAdvancedDrawer(cloudCard);
        MaterialButton schedBackupBtn = makePillOutlinedButton(tr("ऑटो-बैकअप शेड्यूल चुनें", "Backup Schedule"));
        schedBackupBtn.setOnClickListener(v -> showBackupScheduleDialog());
        cloudAdv.addView(schedBackupBtn);

        addSwitchRow(cloudAdv,
                tr("चार्जिंग हिस्ट्री बैकअप में शामिल करें", "Include Charging History in Backup"),
                tr("सेशन रिकॉर्ड और हेल्थ डेटा भी बैकअप फ़ाइल में सहेजें", "Include charging sessions & health stats"),
                Prefs.BACKUP_INCLUDE_HISTORY, null);
        addSwitchRow(cloudAdv,
                tr("कस्टम वॉइस संदेश शामिल करें", "Include Custom Voice Greetings"),
                tr("आपका नाम और प्लग-इन/अनप्लग संदेश भी बैकअप हों", "Include personalized plug-in/unplug greetings"),
                Prefs.BACKUP_INCLUDE_GREETINGS, null);

        MaterialButton syncNowBtn = makePillOutlinedButton(tr("अभी Google क्लाउड सिंक करें", "Sync Now to Google Cloud"));
        syncNowBtn.setOnClickListener(v -> {
            CloudBackupManager.triggerGoogleAutoBackup(this);
            updateCloudBackupStatusLabel();
            Toast.makeText(this,
                    tr("डेटा Google क्लाउड सिंक के लिए अपडेट हो गया",
                       "Settings queued for Google Cloud Auto-Sync"),
                    Toast.LENGTH_SHORT).show();
        });
        cloudAdv.addView(syncNowBtn);

        // 0b. Interactive Guided Tutorial Mode Card
        LinearLayout guideCard = addCard(col, dp(18), dp(16), dp(14));
        addCardHeader(guideCard,
                tr("गाइड मोड (वॉइस ट्यूटोरियल)", "Guided Tutorial Mode (Voice Guide)"),
                tr("चालू करने पर ऐप हर फीचर और नए अपडेट को बोलकर समझाएगा",
                   "Speaks clear explanations for every feature and new update"));
        addSwitchRow(guideCard,
                tr("गाइड मोड चालू करें", "Enable Voice Guide Mode"),
                tr("टैब बदलने पर बोलकर जानकारी देगा (केवल ऐप खुले रहने पर)",
                   "Announces tab & feature guides while app is open"),
                Prefs.GUIDED_MODE_ENABLED, () -> {
                    if (VoiceGuideManager.isEnabled(this)) {
                        VoiceGuideManager.speakFullTutorial(this);
                    } else {
                        VoiceGuideManager.stop();
                    }
                    refreshStats();
                });
        final MaterialButton playGuideBtn = makePillOutlinedButton(tr("पूरा ऐप ट्यूटोरियल सुनें", "Play Full App Guide"));
        final Runnable refreshGuideBtn = () -> {
            boolean playing = VoiceGuideManager.isTutorialPlaying();
            playGuideBtn.setText(playing
                    ? tr("ट्यूटोरियल रोकें (Stop)", "Stop Tutorial")
                    : tr("पूरा ऐप ट्यूटोरियल सुनें", "Play Full App Guide"));
            setButtonIcon(playGuideBtn, playing ? R.drawable.ic_ui_close : R.drawable.ic_ui_volume,
                    playing ? ACCENT_RED : accentPrimary);
        };
        VoiceGuideManager.setStateListener(refreshGuideBtn);
        refreshGuideBtn.run();
        playGuideBtn.setOnClickListener(v -> {
            VoiceGuideManager.toggleFullTutorial(this);
            refreshGuideBtn.run();
        });
        guideCard.addView(playGuideBtn);

        // 1. Material You Appearance & Language Card
        LinearLayout appearCard = addCard(col, dp(18), dp(16), dp(14));
        addCardHeader(appearCard, tr("Material You थीम और भाषा", "Material You Theme & Language"),
                tr("Dynamic Color, डार्क/लाइट मोड और भाषा चुनें", "Wallpaper colors, Dark/Light mode & language"));

        LinearLayout langRow = new LinearLayout(this);
        langRow.setOrientation(LinearLayout.HORIZONTAL);
        MaterialButton hiBtn = makePillOutlinedButton("हिंदी (Hindi)");
        hiBtn.setTextColor(isHi ? accentPrimary : textPrimary);
        hiBtn.setOnClickListener(v -> {
            prefs.edit().putString(Prefs.APP_LANG, "hi").apply();
            recreatePreservingState();
        });
        LinearLayout.LayoutParams l1 = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        l1.rightMargin = dp(6);
        langRow.addView(hiBtn, l1);

        MaterialButton enBtn = makePillOutlinedButton("English");
        enBtn.setTextColor(!isHi ? accentPrimary : textPrimary);
        enBtn.setOnClickListener(v -> {
            prefs.edit().putString(Prefs.APP_LANG, "en").apply();
            recreatePreservingState();
        });
        LinearLayout.LayoutParams l2 = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        l2.leftMargin = dp(6);
        langRow.addView(enBtn, l2);
        appearCard.addView(langRow);

        // 3-Way Theme Mode Selector (System | Light | Dark) + Live Theme Preview Card
        LinearLayout tmWrap = new LinearLayout(this);
        tmWrap.setOrientation(LinearLayout.VERTICAL);
        tmWrap.setPadding(0, dp(8), 0, dp(8));

        TextView tmTitle = new TextView(this);
        tmTitle.setText(tr("थीम मोड चुनें", "Theme Mode"));
        tmTitle.setTextSize(13f);
        tmTitle.setTypeface(Typeface.DEFAULT_BOLD);
        tmTitle.setTextColor(textPrimary);
        tmTitle.setPadding(0, 0, 0, dp(6));
        tmWrap.addView(tmTitle);

        LinearLayout tmSeg = new LinearLayout(this);
        tmSeg.setOrientation(LinearLayout.HORIZONTAL);
        tmSeg.setPadding(dp(3), dp(3), dp(3), dp(3));
        GradientDrawable tmSegBg = new GradientDrawable();
        tmSegBg.setColor(bgTile);
        tmSegBg.setCornerRadius(dp(16));
        tmSeg.setBackground(tmSegBg);

        final String[] tmLabels = new String[]{
                tr("सिस्टम", "System"),
                tr("लाइट", "Light"),
                tr("डार्क", "Dark")
        };
        int curTm = Prefs.getThemeMode(this);
        for (int idx = 0; idx < 3; idx++) {
            final int chosenTm = idx;
            boolean active = (curTm == idx);
            TextView tv = new TextView(this);
            tv.setText(tmLabels[idx]);
            tv.setTextSize(12f);
            tv.setGravity(Gravity.CENTER);
            tv.setTypeface(active ? Typeface.DEFAULT_BOLD : Typeface.DEFAULT);
            tv.setTextColor(active ? onPrimaryContainer : textSub);
            tv.setPadding(dp(6), dp(8), dp(6), dp(8));
            GradientDrawable obg = new GradientDrawable();
            obg.setCornerRadius(dp(13));
            obg.setColor(active ? primaryContainer : 0x00000000);
            tv.setBackground(obg);
            tv.setOnClickListener(v -> {
                Prefs.setThemeMode(this, chosenTm);
                recreatePreservingState();
            });
            tmSeg.addView(tv, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        }
        tmWrap.addView(tmSeg, new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));
        tmWrap.setTag(new String[]{
                "SEARCH_ITEM",
                tr("थीम मोड (सिस्टम / लाइट / डार्क)", "Theme Mode (System / Light / Dark)"),
                tr("सिस्टम डिफ़ॉल्ट, क्लीन लाइट या डार्क मोड चुनें", "Switch between System, Light, or Dark mode"),
                Prefs.THEME_MODE
        });
        appearCard.addView(tmWrap);

        // Live Theme Preview Card
        LinearLayout previewBox = new LinearLayout(this);
        previewBox.setOrientation(LinearLayout.HORIZONTAL);
        previewBox.setGravity(Gravity.CENTER_VERTICAL);
        previewBox.setPadding(dp(14), dp(12), dp(14), dp(12));
        GradientDrawable pbg = new GradientDrawable();
        pbg.setColor(bgTile);
        pbg.setCornerRadius(dp(18));
        if (isAmoled) pbg.setStroke(Math.max(1, dp(1) / 2), 0x24FFFFFF);
        previewBox.setBackground(pbg);
        LinearLayout.LayoutParams pvLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        pvLp.bottomMargin = dp(8);

        FrameLayout pvIcon = new FrameLayout(this);
        GradientDrawable pvIbg = new GradientDrawable();
        pvIbg.setShape(GradientDrawable.OVAL);
        pvIbg.setColor(primaryContainer);
        pvIcon.setBackground(pvIbg);
        ImageView pvIv = new ImageView(this);
        pvIv.setImageResource(R.drawable.ic_sec_theme);
        pvIv.setColorFilter(onPrimaryContainer);
        pvIcon.addView(pvIv, new FrameLayout.LayoutParams(dp(18), dp(18), Gravity.CENTER));
        LinearLayout.LayoutParams pviLp = new LinearLayout.LayoutParams(dp(36), dp(36));
        pviLp.rightMargin = dp(12);
        previewBox.addView(pvIcon, pviLp);

        LinearLayout pvTextCol = new LinearLayout(this);
        pvTextCol.setOrientation(LinearLayout.VERTICAL);
        TextView pvTitle = new TextView(this);
        pvTitle.setText(tr("लाइव थीम प्रीव्यू", "Live Theme Preview"));
        pvTitle.setTextSize(13f);
        pvTitle.setTypeface(Typeface.DEFAULT_BOLD);
        pvTitle.setTextColor(textPrimary);
        pvTextCol.addView(pvTitle);
        TextView pvSub = new TextView(this);
        pvSub.setText((isAmoled ? "AMOLED" : (isDark ? tr("डार्क मोड", "Dark Mode") : tr("लाइट मोड", "Light Mode")))
                + " • " + (isHi ? "हिंदी" : "English"));
        pvSub.setTextSize(11f);
        pvSub.setTextColor(textSub);
        pvTextCol.addView(pvSub);
        previewBox.addView(pvTextCol, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

        TextView pvBadge = new TextView(this);
        pvBadge.setText("98%");
        pvBadge.setTextSize(12f);
        pvBadge.setTypeface(Typeface.DEFAULT_BOLD);
        pvBadge.setTextColor(onPrimaryContainer);
        pvBadge.setPadding(dp(10), dp(5), dp(10), dp(5));
        GradientDrawable pvBbg = new GradientDrawable();
        pvBbg.setColor(primaryContainer);
        pvBbg.setCornerRadius(dp(12));
        pvBadge.setBackground(pvBbg);
        previewBox.addView(pvBadge);
        appearCard.addView(previewBox, pvLp);
        addSwitchRow(appearCard, tr("Dynamic Color (Material You)", "Dynamic Color (Material You)"),
                tr("Android 12+ पर वॉलपेपर के अनुसार ऐप के रंग बदलें", "Adapt app colors to wallpaper on Android 12+"),
                Prefs.DYNAMIC_COLOR_ENABLED, this::recreatePreservingState);

        addSwitchRow(appearCard,
                tr("प्योर ब्लैक (AMOLED) डार्क मोड", "Pure Black (AMOLED) Dark Mode"),
                tr("डार्क मोड में गहरा शुद्ध काला बैकग्राउंड (AMOLED स्क्रीन की बैटरी बचत)",
                   "True #000000 black surfaces in dark mode for AMOLED displays"),
                Prefs.AMOLED_DARK_MODE, () -> {
                    if (prefs.getBoolean(Prefs.AMOLED_DARK_MODE, false) && !Prefs.isDark(this)) {
                        Prefs.setThemeMode(this, 2);
                    }
                    recreatePreservingState();
                });

        TextView palLabel = new TextView(this);
        palLabel.setText(tr("कस्टम कलर पैलेट चुनें", "Choose Custom Color Palette"));
        palLabel.setTextSize(13f);
        palLabel.setTypeface(Typeface.DEFAULT_BOLD);
        palLabel.setTextColor(textPrimary);
        palLabel.setPadding(0, dp(10), 0, dp(6));
        appearCard.addView(palLabel);

        LinearLayout palRow = new LinearLayout(this);
        palRow.setOrientation(LinearLayout.HORIZONTAL);
        palRow.setGravity(Gravity.CENTER_VERTICAL);
        final int[] swatchColors = new int[]{
                0xFF1A73E8, 0xFF0F9D58, 0xFF7C3AED, 0xFFD97706, 0xFFE11D48, 0xFF0D9488
        };
        final String[] swatchNamesHi = new String[]{"ओशन ब्लू", "एमराल्ड ग्रीन", "रॉयल वॉयलेट", "सनसेट एम्बर", "क्रिमसन रोज़", "मिंट टील"};
        final String[] swatchNamesEn = new String[]{"Ocean Blue", "Emerald Green", "Royal Violet", "Sunset Amber", "Crimson Rose", "Mint Teal"};
        int activePal = prefs.getInt(Prefs.THEME_PALETTE, 0);
        boolean dynOn = prefs.getBoolean(Prefs.DYNAMIC_COLOR_ENABLED, true) && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S;
        for (int idx = 0; idx < swatchColors.length; idx++) {
            final int chosen = idx;
            View dot = new View(this);
            GradientDrawable gd = new GradientDrawable();
            gd.setShape(GradientDrawable.OVAL);
            gd.setColor(swatchColors[idx]);
            if (!dynOn && activePal == idx) {
                gd.setStroke(dp(3), textPrimary);
            } else {
                gd.setStroke(dp(1), strokeClr);
            }
            dot.setBackground(gd);
            dot.setContentDescription(Prefs.isHindi(this) ? swatchNamesHi[idx] : swatchNamesEn[idx]);
            dot.setOnClickListener(v -> {
                prefs.edit()
                        .putInt(Prefs.THEME_PALETTE, chosen)
                        .putBoolean(Prefs.DYNAMIC_COLOR_ENABLED, false)
                        .apply();
                Toast.makeText(this,
                        tr("थीम पैलेट: " + swatchNamesHi[chosen], "Theme Palette: " + swatchNamesEn[chosen]),
                        Toast.LENGTH_SHORT).show();
                recreatePreservingState();
            });
            LinearLayout.LayoutParams dlp = new LinearLayout.LayoutParams(dp(36), dp(36));
            dlp.rightMargin = dp(10);
            palRow.addView(dot, dlp);
        }
        appearCard.addView(palRow);

        TextView palActiveHint = new TextView(this);
        palActiveHint.setTextSize(11.5f);
        palActiveHint.setTextColor(textSub);
        palActiveHint.setPadding(0, dp(6), 0, dp(4));
        int safePal = Math.max(0, Math.min(activePal, swatchNamesEn.length - 1));
        palActiveHint.setText(dynOn
                ? tr("सक्रिय: वॉलपेपर डायनेमिक कलर (Material You)", "Active: Wallpaper Dynamic Color (Material You)")
                : tr("सक्रिय पैलेट: " + swatchNamesHi[safePal], "Active Palette: " + swatchNamesEn[safePal]));
        appearCard.addView(palActiveHint);
        LinearLayout appearAdv = addAdvancedDrawer(appearCard);
        addSwitchRow(appearAdv, tr("कॉम्पैक्ट UI लेआउट मोड", "Compact UI Layout Mode"),
                tr("छोटी स्क्रीन के लिए कार्ड्स के बीच और कम जगह रखें", "Tighter card spacing for compact screens"),
                Prefs.COMPACT_UI_MODE, this::recreatePreservingState);
        addSwitchRow(appearAdv, tr("एनीमेशन कम करें (लो-RAM बूस्ट)", "Reduce Animations (Low-RAM Boost)"),
                tr("पुराने या कम-RAM फोन पर स्मूथ स्पीड के लिए ट्रांज़िशन बंद करें", "Disable screen transitions for instant response"),
                Prefs.REDUCE_ANIMATIONS, null);

        // 2. Dedicated Advanced Voice Settings (TTS) Card
        LinearLayout ttsCard = addCard(col, dp(18), dp(16), dp(14));
        addCardHeader(ttsCard, tr("वॉयस सेटिंग्स (TTS)", "Voice Settings (TTS)"),
                tr("आवाज़ का चुनाव, स्पीड, पिच और फोर्स स्पीकर", "Voice picker, speed, pitch, test & force speaker"));

        voiceLabel = new TextView(this);
        voiceLabel.setTextSize(12.5f);
        voiceLabel.setTextColor(textSub);
        updateVoiceLabel();
        ttsCard.addView(voiceLabel);

        MaterialButton pickVoiceBtn = makePillOutlinedButton(tr("आवाज़ का चुनाव (पुरुष / महिला)", "Choose Voice (Male / Female)"));
        pickVoiceBtn.setOnClickListener(v -> showVoicePickerDialog());
        ttsCard.addView(pickVoiceBtn);

        addSliderRow(ttsCard, tr("आवाज़ की गति (Speed)", "Voice Speed"), Prefs.TTS_SPEED_PCT, 50, 200, 10, "%");
        addSliderRow(ttsCard, tr("पिच / टोन (Pitch)", "Voice Pitch"), Prefs.TTS_PITCH_PCT, 50, 200, 10, "%");

        addSwitchRow(ttsCard, tr("फोर्स स्पीकर (Force Speaker)", "Force Speaker"),
                tr("ब्लूटूथ/ईयरफोन जुड़े होने पर भी मेन स्पीकर पर बजे", "Play on main loudspeaker even if headphones connected"),
                Prefs.FORCE_SPEAKER_ENABLED, null);

        MaterialButton testVoiceBtn = new MaterialButton(this);
        testVoiceBtn.setText(tr("सुनकर जांचें (Test Voice)", "Test Voice"));
        setButtonIcon(testVoiceBtn, R.drawable.ic_ui_volume, accentPrimary);
        testVoiceBtn.setCornerRadius(dp(28));
        testVoiceBtn.setBackgroundTintList(ColorStateList.valueOf(primaryContainer));
        testVoiceBtn.setTextColor(onPrimaryContainer);
        LinearLayout.LayoutParams tvlp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        tvlp.topMargin = dp(8);
        testVoiceBtn.setOnClickListener(v -> VoiceAnnouncer.speakForce(this, VoiceAnnouncer.testVoiceSample(this)));
        ttsCard.addView(testVoiceBtn, tvlp);
        LinearLayout ttsAdv = addAdvancedDrawer(ttsCard);
        addSwitchRow(ttsAdv, tr("ऑडियो डकिंग (अन्य आवाज़ धीमी करें)", "Audio Ducking While Speaking"),
                tr("वॉइस अलर्ट बोलते समय म्यूज़िक/वीडियो की आवाज़ हल्की करें", "Lower music/video volume during voice alerts"),
                Prefs.TTS_AUDIO_DUCKING, null);
        addSwitchRow(ttsAdv, tr("वॉइस अलर्ट में तापमान भी बोलें", "Speak Battery Temperature in Alerts"),
                tr("चार्ज अलर्ट बोलते समय बैटरी का वर्तमान तापमान भी बताए", "Include current battery temperature in voice alerts"),
                Prefs.TTS_SPEAK_TEMP, null);
        addSwitchRow(ttsAdv, tr("अलार्म ऑडियो स्ट्रीम उपयोग करें", "Use Alarm Audio Stream for TTS"),
                tr("साइलेंट मोड में भी वॉइस अलर्ट स्पष्ट सुनाई दे", "Speak voice alerts via Alarm stream"),
                Prefs.TTS_USE_ALARM_STREAM, null);

        addPercentSliderRow(ttsCard, tr("आवाज़ का वॉल्यूम (टीटीएस वॉल्यूम)", "Voice Volume (TTS Volume)"), Prefs.VOICE_VOLUME, 100);
        // 3. Sound & Notification Customization Card
        LinearLayout custCard = addCard(col, dp(18), dp(16), dp(12));
        addCardHeader(custCard, tr("कस्टमाइज़ेशन", "Customization"),
                tr("डिफ़ॉल्ट अलार्म टोन, वाइब्रेशन पैटर्न और नोटिफिकेशन", "Default tone, vibration pattern & notifications"));

        ringtoneLabel = new TextView(this);
        ringtoneLabel.setTextSize(12.5f);
        ringtoneLabel.setTextColor(textSub);
        updateRingtoneLabel();
        custCard.addView(ringtoneLabel);

        MaterialButton pickTone = makePillOutlinedButton(tr("डिफ़ॉल्ट अलार्म टोन चुनें", "Pick Default Alarm Tone"));
        pickTone.setOnClickListener(v -> pickRingtone());
        custCard.addView(pickTone);

        vibPatternLabel = new TextView(this);
        vibPatternLabel.setTextSize(12.5f);
        vibPatternLabel.setTextColor(textSub);
        vibPatternLabel.setPadding(0, dp(12), 0, 0);
        updateVibLabel();
        custCard.addView(vibPatternLabel);

        MaterialButton vibBtn = makePillOutlinedButton(tr("वाइब्रेशन पैटर्न बदलें", "Change Vibration Pattern"));
        vibBtn.setOnClickListener(v -> showVibPatternDialog());
        custCard.addView(vibBtn);

        MaterialButton notifBtn = makePillOutlinedButton(tr("नोटिफिकेशन कंट्रोल खोलें", "Open Notification Controls"));
        notifBtn.setOnClickListener(v -> openNotificationSettings());
        custCard.addView(notifBtn);
        LinearLayout custAdv = addAdvancedDrawer(custCard);
        MaterialButton resetDefaultsBtn = makePillOutlinedButton(tr("सेटिंग्स डिफ़ॉल्ट पर रीसेट करें", "Reset Settings to Defaults"));
        resetDefaultsBtn.setOnClickListener(v -> new AlertDialog.Builder(this)
                .setTitle(tr("सेटिंग्स रीसेट करें?", "Reset Settings?"))
                .setMessage(tr("सभी अलार्म व UI सेटिंग्स डिफ़ॉल्ट पर आ जाएँगी। आपकी चार्जिंग हिस्ट्री सुरक्षित रहेगी।",
                        "All alarm & UI settings will reset to defaults. Charging history will stay safe."))
                .setPositiveButton(tr("रीसेट करें", "Reset"), (d, w) -> {
                    prefs.edit().clear().apply();
                    Prefs.ensureDefaults(this);
                    recreatePreservingState();
                })
                .setNegativeButton(tr("रद्द करें", "Cancel"), null)
                .show());
        custAdv.addView(resetDefaultsBtn);

                LinearLayout devCard = addCard(col, dp(18), dp(16), dp(14));
        addCardHeader(devCard,
                tr("डेवलपर ऑप्शन", "Developer Options"),
                tr("तकनीकी बैज, RAM स्टेटस और वर्जन जानकारी दिखाएं",
                   "Show technical badges, RAM status & version details"));
        addSwitchRow(devCard,
                tr("डेवलपर ऑप्शन चालू करें", "Enable Developer Options"),
                tr("डिफ़ॉल्ट रूप से छिपा रहता है ताकि इंटरफ़ेस साफ दिखे",
                   "Hidden by default for a clean user interface"),
                Prefs.DEVELOPER_OPTIONS_ENABLED, this::recreatePreservingState);

        return wrapTabWithStickySubPage(sv, col, R.id.nav_settings);
    }

    private void showVoicePickerDialog() {
        Toast.makeText(this, tr("उपलब्ध आवाज़ें लोड हो रही हैं...", "Loading available voices..."), Toast.LENGTH_SHORT).show();
        voiceQueryTts = new TextToSpeech(this, status -> {
            if (status != TextToSpeech.SUCCESS || voiceQueryTts == null) {
                Toast.makeText(this, tr("TTS इंजन उपलब्ध नहीं है", "TTS engine unavailable"), Toast.LENGTH_SHORT).show();
                return;
            }
            List<String> names = new ArrayList<>();
            List<String> labels = new ArrayList<>();
            names.add("");
            labels.add(tr("सिस्टम डिफ़ॉल्ट हिंदी आवाज़", "System Default Voice"));

            try {
                Set<Voice> voices = voiceQueryTts.getVoices();
                if (voices != null) {
                    int idx = 1;
                    for (Voice v : voices) {
                        if (v.getLocale() != null && "hi".equalsIgnoreCase(v.getLocale().getLanguage())) {
                            names.add(v.getName());
                            String tag = v.getName().toLowerCase(Locale.US);
                            String hint = tag.contains("male") && !tag.contains("female") ? " (पुरुष)"
                                    : (tag.contains("female") ? " (महिला)" : "");
                            labels.add(tr("हिंदी आवाज़ #", "Hindi Voice #") + idx + hint + " [" + v.getName() + "]");
                            idx++;
                        }
                    }
                    if (idx == 1) {
                        for (Voice v : voices) {
                            if (v.getLocale() != null && "en".equalsIgnoreCase(v.getLocale().getLanguage()) && idx <= 8) {
                                names.add(v.getName());
                                labels.add("English #" + idx + " [" + v.getName() + "]");
                                idx++;
                            }
                        }
                    }
                }
            } catch (Exception ignored) {}

            String saved = prefs.getString(Prefs.TTS_VOICE_NAME, "");
            int checked = Math.max(0, names.indexOf(saved));
            runOnUiThread(() -> new AlertDialog.Builder(this)
                    .setTitle(tr("आवाज़ का चुनाव करें", "Choose TTS Voice"))
                    .setSingleChoiceItems(labels.toArray(new String[0]), checked, (d, which) -> {
                        prefs.edit().putString(Prefs.TTS_VOICE_NAME, names.get(which)).apply();
                        updateVoiceLabel();
                        d.dismiss();
                        VoiceAnnouncer.speakForce(this, VoiceAnnouncer.testVoiceSample(this));
                    })
                    .setNegativeButton(tr("बंद करें", "Close"), null)
                    .show());
        });
    }

    private void updateVoiceLabel() {
        if (voiceLabel == null) return;
        String saved = prefs.getString(Prefs.TTS_VOICE_NAME, "");
        voiceLabel.setText(tr("चुनी हुई आवाज़: ", "Selected Voice: ")
                + (saved == null || saved.isEmpty() ? tr("सिस्टम डिफ़ॉल्ट", "System Default") : saved));
    }

    private void showSchedulerDialog() {
        String[] presets = isHi
                ? new String[]{
                    "नाइट सेफ रूटीन (22:00 – 07:00 → 80%)",
                    "सुबह ऑफिस रूटीन (06:00 – 09:00 → 90%)",
                    "दिन का संतुलित रूटीन (09:00 – 21:00 → 85%)",
                    "फुल ट्रैवल रूटीन (05:00 – 08:00 → 100%)"
                }
                : new String[]{
                    "Night Safe Routine (22:00 – 07:00 → 80%)",
                    "Morning Office Routine (06:00 – 09:00 → 90%)",
                    "Day Balanced Routine (09:00 – 21:00 → 85%)",
                    "Travel Full Routine (05:00 – 08:00 → 100%)"
                };
        new AlertDialog.Builder(this)
                .setTitle(tr("चार्जिंग शेड्यूल चुनें", "Choose Charging Schedule"))
                .setItems(presets, (d, which) -> {
                    int s = 22, e = 7, t = 80;
                    if (which == 1) { s = 6; e = 9; t = 90; }
                    else if (which == 2) { s = 9; e = 21; t = 85; }
                    else if (which == 3) { s = 5; e = 8; t = 100; }
                    prefs.edit()
                            .putBoolean(Prefs.SCHEDULER_ENABLED, true)
                            .putInt(Prefs.SCHED_START_HOUR, s)
                            .putInt(Prefs.SCHED_END_HOUR, e)
                            .putInt(Prefs.SCHED_TARGET_PERCENT, t)
                            .apply();
                    updateScheduleSummary();
                    Toast.makeText(this, tr("शेड्यूल सेव हो गया", "Schedule saved"), Toast.LENGTH_SHORT).show();
                })
                .show();
    }

    private void updateScheduleSummary() {
        if (schedSummaryText == null) return;
        boolean on = prefs.getBoolean(Prefs.SCHEDULER_ENABLED, false);
        int s = prefs.getInt(Prefs.SCHED_START_HOUR, 22);
        int e = prefs.getInt(Prefs.SCHED_END_HOUR, 7);
        int t = prefs.getInt(Prefs.SCHED_TARGET_PERCENT, 80);
        String window = String.format(Locale.US, "%02d:00 – %02d:00 → %d%%", s, e, t);
        schedSummaryText.setText(on
                ? (tr("सक्रिय शेड्यूल: ", "Active Schedule: ") + window)
                : (tr("शेड्यूल बंद है (", "Schedule Off (") + window + ")"));
    }

    private void renderCustomAlertChips() {
        customAlertsGroup.removeAllViews();
        List<Integer> levels = Prefs.getCustomAlertLevels(this);
        for (int lvl : levels) {
            Chip chip = new Chip(this);
            chip.setText(lvl + "%  ✕");
            chip.setTextSize(12.5f);
            chip.setChipBackgroundColor(ColorStateList.valueOf(bgTile));
            chip.setChipStrokeColor(ColorStateList.valueOf(accentPrimary));
            chip.setChipStrokeWidth(dp(1));
            chip.setTextColor(textPrimary);
            chip.setOnClickListener(v -> {
                List<Integer> cur = Prefs.getCustomAlertLevels(this);
                cur.remove(Integer.valueOf(lvl));
                Prefs.setCustomAlertLevels(this, cur);
                renderCustomAlertChips();
            });
            customAlertsGroup.addView(chip);
        }
    }

    private void showAddCustomAlertDialog() {
        EditText input = new EditText(this);
        input.setInputType(InputType.TYPE_CLASS_NUMBER);
        input.setHint(tr("उदाहरण: 50 या 60", "Example: 50 or 60"));
        new AlertDialog.Builder(this)
                .setTitle(tr("नया कस्टम % अलर्ट जोड़ें", "Add Custom % Alert"))
                .setMessage(tr("5 से 99 के बीच कोई भी बैटरी प्रतिशत डालें:", "Enter any battery percentage between 5 and 99:"))
                .setView(input)
                .setPositiveButton(tr("जोड़ें", "Add"), (d, w) -> {
                    try {
                        int val = Integer.parseInt(input.getText().toString().trim());
                        if (val >= 5 && val <= 99) {
                            List<Integer> cur = Prefs.getCustomAlertLevels(this);
                            if (!cur.contains(val)) {
                                cur.add(val);
                                Prefs.setCustomAlertLevels(this, cur);
                                renderCustomAlertChips();
                            }
                        } else {
                            Toast.makeText(this, tr("5 से 99 के बीच संख्या डालें", "Enter a number between 5 and 99"), Toast.LENGTH_SHORT).show();
                        }
                    } catch (Exception ignored) {}
                })
                .setNegativeButton(tr("रद्द करें", "Cancel"), null)
                .show();
    }

    private void showVibPatternDialog() {
        String[] names = isHi
                ? new String[]{"तेज़ पल्स (Strong)", "SOS पैटर्न", "हल्का (Gentle)", "रैपिड (Rapid)"}
                : new String[]{"Strong Pulse", "SOS Pattern", "Gentle", "Rapid"};
        int cur = prefs.getInt(Prefs.VIBRATION_PATTERN, 0);
        new AlertDialog.Builder(this)
                .setTitle(tr("वाइब्रेशन पैटर्न चुनें", "Select Vibration Pattern"))
                .setSingleChoiceItems(names, cur, (d, which) -> {
                    prefs.edit().putInt(Prefs.VIBRATION_PATTERN, which).apply();
                    updateVibLabel();
                    d.dismiss();
                })
                .show();
    }

    private void updateVibLabel() {
        if (vibPatternLabel == null) return;
        String[] names = isHi
                ? new String[]{"तेज़ पल्स (Strong)", "SOS पैटर्न", "हल्का (Gentle)", "रैपिड (Rapid)"}
                : new String[]{"Strong Pulse", "SOS Pattern", "Gentle", "Rapid"};
        int idx = clamp(prefs.getInt(Prefs.VIBRATION_PATTERN, 0), 0, 3);
        vibPatternLabel.setText(tr("वाइब्रेशन पैटर्न: ", "Vibration Pattern: ") + names[idx]);
    }

    private View makeKpi(String label, TextView val, int rm, int lm) {
        LinearLayout box = new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setGravity(Gravity.CENTER);
        box.setPadding(dp(8), dp(14), dp(8), dp(14));
        GradientDrawable bg = new GradientDrawable();
        bg.setColor(bgCard);
        bg.setCornerRadius(dp(22));
        bg.setStroke(dp(1), strokeClr);
        box.setBackground(bg);

        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        lp.rightMargin = rm;
        lp.leftMargin = lm;
        box.setLayoutParams(lp);

        val.setText("0");
        val.setTextSize(19);
        val.setTypeface(Typeface.DEFAULT_BOLD);
        val.setTextColor(accentPrimary);
        box.addView(val);

        TextView l = new TextView(this);
        l.setText(label);
        l.setTextSize(10.5f);
        l.setTextColor(textSub);
        box.addView(l);
        return box;
    }

    private LinearLayout addCard(LinearLayout parent, int padH, int padV, int bottomMargin) {
        padH = Math.min(padH, dp(12));
        padV = Math.min(padV, dp(8));
        bottomMargin = Math.min(bottomMargin, dp(6));
        MaterialCardView card = new MaterialCardView(this);
        card.setCardBackgroundColor(bgCard);
        if (isAmoled) {
            card.setStrokeColor(0x24FFFFFF);
            card.setStrokeWidth(Math.max(1, dp(1) / 2));
        } else {
            card.setStrokeWidth(0);
        }
        card.setRadius(dp(22));
        card.setCardElevation(0);

        LinearLayout.LayoutParams clp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        clp.bottomMargin = bottomMargin;
        card.setLayoutParams(clp);

        LinearLayout inner = new LinearLayout(this);
        inner.setOrientation(LinearLayout.VERTICAL);
        inner.setPadding(padH, padV, padH, padV);
        card.addView(inner);
        parent.addView(card);
        return inner;
    }

    private int pickSectionVectorIcon(String title) {
        String s = title != null ? title : "";
        if (s.contains("अलार्म कंट्रोल") || s.contains("Charging Alarm")) return R.drawable.ic_sec_alarm;
        if (s.contains("स्मार्ट अलार्म") || s.contains("Smart Alarm")) return R.drawable.ic_sec_smart;
        if (s.contains("लो बैटरी") || s.contains("Low Battery")) return R.drawable.ic_sec_low_batt;
        if (s.contains("कस्टम प्रतिशत") || s.contains("Custom %")) return R.drawable.ic_sec_percent;
        if (s.contains("वॉयस") || s.contains("Voice") || s.contains("TTS")) return R.drawable.ic_sec_voice;
        if (s.contains("ऑटो") || s.contains("ज़ीरो-रैम") || s.contains("Auto")) return R.drawable.ic_sec_auto;
        if (s.contains("शेड्यूलर") || s.contains("Scheduler")) return R.drawable.ic_sec_schedule;
        if (s.contains("सुरक्षा") || s.contains("डिटेक्शन") || s.contains("Security") || s.contains("Detection")) return R.drawable.ic_sec_shield;
        if (s.contains("सेल्फी") || s.contains("इंट्रूडर") || s.contains("Intruder")) return R.drawable.ic_sec_camera;
        if (s.contains("डायग्नोस्टिक्स") || s.contains("Diagnostics")) return R.drawable.ic_sec_diagnostics;
        if (s.contains("चार्ट") || s.contains("Chart")) return R.drawable.ic_sec_chart;
        if (s.contains("आइडल") || s.contains("Idle")) return R.drawable.ic_sec_idle;
        if (s.contains("मासिक") || s.contains("Monthly")) return R.drawable.ic_sec_calendar;
        if (s.contains("सुझाव") || s.contains("Suggestions")) return R.drawable.ic_sec_smart;
        if (s.contains("सेशन") || s.contains("Session")) return R.drawable.ic_sec_history;
        if (s.contains("प्रोफ़ाइल") || s.contains("Profile")) return R.drawable.ic_sec_profile;
        if (s.contains("क्लाउड") || s.contains("Cloud")) return R.drawable.ic_sec_cloud;
        if (s.contains("ट्यूटोरियल") || s.contains("गाइड") || s.contains("Guided")) return R.drawable.ic_sec_guide;
        if (s.contains("थीम") || s.contains("Material You") || s.contains("Theme")) return R.drawable.ic_sec_theme;
        return R.drawable.ic_sec_tune;
    }

    private String stripLeadingEmoji(String s) {
        if (s == null) return "";
        return s.replaceAll("^[\\p{So}\\p{Cs}\\uFE0F\\u200D\\s]+", "").trim();
    }

    private void addCardHeader(LinearLayout card, String title, String sub) {
        LinearLayout headerRow = new LinearLayout(this);
        headerRow.setTag("CARD_HEADER");
        headerRow.setOrientation(LinearLayout.HORIZONTAL);
        headerRow.setGravity(Gravity.CENTER_VERTICAL);
        headerRow.setPadding(0, dp(2), 0, dp(2));

        FrameLayout iconBadge = new FrameLayout(this);
        GradientDrawable ibg = new GradientDrawable();
        ibg.setShape(GradientDrawable.OVAL);
        ibg.setColor(primaryContainer);
        iconBadge.setBackground(ibg);
        ImageView iv = new ImageView(this);
        iv.setImageResource(pickSectionVectorIcon(title));
        iv.setColorFilter(accentPrimary);
        FrameLayout.LayoutParams ivLp = new FrameLayout.LayoutParams(dp(20), dp(20), Gravity.CENTER);
        iconBadge.addView(iv, ivLp);
        LinearLayout.LayoutParams badgeLp = new LinearLayout.LayoutParams(dp(38), dp(38));
        badgeLp.rightMargin = dp(12);
        headerRow.addView(iconBadge, badgeLp);

        LinearLayout textCol = new LinearLayout(this);
        textCol.setTag("CARD_TEXT_COL");
        textCol.setOrientation(LinearLayout.VERTICAL);

        TextView t = new TextView(this);
        String cleanTitle = stripLeadingEmoji(title);
        t.setText(cleanTitle.isEmpty() ? title : cleanTitle);
        t.setTextSize(13.5f);
        t.setTypeface(Typeface.DEFAULT_BOLD);
        t.setTextColor(textPrimary);
        textCol.addView(t);

        if (sub != null && !sub.isEmpty()) {
            TextView s = new TextView(this);
            s.setText(sub);
            s.setTextSize(10.5f);
            s.setTextColor(textSub);
            s.setPadding(0, dp(1), 0, 0);
            textCol.addView(s);
        }

        headerRow.addView(textCol, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

        TextView arrow = new TextView(this);
        arrow.setTag("CARD_ARROW");
        arrow.setText("▲");
        arrow.setTextSize(13f);
        arrow.setTypeface(Typeface.DEFAULT_BOLD);
        arrow.setTextColor(accentPrimary);
        arrow.setPadding(dp(10), dp(2), dp(2), dp(2));
        arrow.setVisibility(View.GONE);
        headerRow.addView(arrow);

        card.addView(headerRow, new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));
    }

    private View makeTileWithIcon(int iconRes, String label, TextView valTv, TextView subTv, int rightMargin, int leftMargin) {
        LinearLayout box = new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setPadding(dp(12), dp(8), dp(12), dp(8));
        GradientDrawable bg = new GradientDrawable();
        bg.setColor(bgCard);
        bg.setCornerRadius(dp(20));
        if (isAmoled) bg.setStroke(Math.max(1, dp(1) / 2), 0x24FFFFFF);
        box.setBackground(bg);

        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.MATCH_PARENT, 1f);
        lp.rightMargin = rightMargin;
        lp.leftMargin = leftMargin;
        box.setLayoutParams(lp);

        LinearLayout topRow = new LinearLayout(this);
        topRow.setOrientation(LinearLayout.HORIZONTAL);
        topRow.setGravity(Gravity.CENTER_VERTICAL);

        FrameLayout badge = new FrameLayout(this);
        GradientDrawable badgeBg = new GradientDrawable();
        badgeBg.setShape(GradientDrawable.OVAL);
        badgeBg.setColor(primaryContainer);
        badge.setBackground(badgeBg);
        ImageView iv = new ImageView(this);
        iv.setImageResource(iconRes);
        iv.setColorFilter(onPrimaryContainer);
        FrameLayout.LayoutParams ilp = new FrameLayout.LayoutParams(dp(13), dp(13), Gravity.CENTER);
        badge.addView(iv, ilp);
        LinearLayout.LayoutParams blp = new LinearLayout.LayoutParams(dp(22), dp(22));
        blp.rightMargin = dp(6);
        topRow.addView(badge, blp);

        TextView lbl = new TextView(this);
        lbl.setText(label);
        lbl.setTextSize(10f);
        lbl.setTypeface(Typeface.DEFAULT_BOLD);
        lbl.setTextColor(textSub);
        topRow.addView(lbl);
        box.addView(topRow);

        valTv.setText("--");
        valTv.setTextSize(15.5f);
        valTv.setTypeface(Typeface.DEFAULT_BOLD);
        valTv.setTextColor(textPrimary);
        valTv.setPadding(0, dp(3), 0, dp(1));
        box.addView(valTv);

        subTv.setText("");
        subTv.setTextSize(9.5f);
        subTv.setTextColor(textSub);
        box.addView(subTv);
        return box;
    }

    private View makeStatusPill(String text, boolean highlight) {
        TextView tv = new TextView(this);
        tv.setText(text);
        tv.setTextSize(10.5f);
        tv.setTypeface(Typeface.DEFAULT_BOLD);
        tv.setTextColor(highlight ? onPrimaryContainer : textSub);
        tv.setPadding(dp(10), dp(4), dp(10), dp(4));
        GradientDrawable bg = new GradientDrawable();
        bg.setColor(highlight ? primaryContainer : bgTile);
        bg.setCornerRadius(dp(14));
        tv.setBackground(bg);
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        lp.rightMargin = dp(6);
        tv.setLayoutParams(lp);
        return tv;
    }

    private View makeBackupActionCard(int iconRes, String title, Runnable onClick) {
        LinearLayout card = new LinearLayout(this);
        card.setOrientation(LinearLayout.VERTICAL);
        card.setGravity(Gravity.CENTER);
        card.setPadding(dp(10), dp(14), dp(10), dp(14));
        GradientDrawable bg = new GradientDrawable();
        bg.setColor(bgTile);
        bg.setCornerRadius(dp(18));
        if (isAmoled) bg.setStroke(Math.max(1, dp(1) / 2), 0x24FFFFFF);
        card.setBackground(bg);
        card.setClickable(true);
        card.setFocusable(true);
        card.setOnClickListener(v -> onClick.run());

        FrameLayout badge = new FrameLayout(this);
        GradientDrawable bbg = new GradientDrawable();
        bbg.setShape(GradientDrawable.OVAL);
        bbg.setColor(primaryContainer);
        badge.setBackground(bbg);
        ImageView iv = new ImageView(this);
        iv.setImageResource(iconRes);
        iv.setColorFilter(onPrimaryContainer);
        badge.addView(iv, new FrameLayout.LayoutParams(dp(18), dp(18), Gravity.CENTER));
        LinearLayout.LayoutParams blp = new LinearLayout.LayoutParams(dp(36), dp(36));
        blp.bottomMargin = dp(8);
        card.addView(badge, blp);

        TextView tv = new TextView(this);
        tv.setText(title);
        tv.setTextSize(12f);
        tv.setTypeface(Typeface.DEFAULT_BOLD);
        tv.setTextColor(textPrimary);
        tv.setGravity(Gravity.CENTER);
        tv.setMaxLines(2);
        tv.setEllipsize(android.text.TextUtils.TruncateAt.END);
        card.addView(tv);
        return card;
    }

    private void addAlertModeSelector(LinearLayout parent, String type, String searchTitle) {
        LinearLayout wrap = new LinearLayout(this);
        wrap.setOrientation(LinearLayout.VERTICAL);
        wrap.setPadding(dp(2), dp(0), dp(2), dp(8));

        LinearLayout seg = new LinearLayout(this);
        seg.setOrientation(LinearLayout.HORIZONTAL);
        seg.setPadding(dp(3), dp(3), dp(3), dp(3));
        GradientDrawable segBg = new GradientDrawable();
        segBg.setColor(bgTile);
        segBg.setCornerRadius(dp(14));
        segBg.setStroke(dp(1), strokeClr);
        seg.setBackground(segBg);

        final TextView[] opts = new TextView[3];
        final String[] labels = new String[]{
                tr("केवल अलार्म", "Alarm Only"),
                tr("केवल TTS", "TTS Only"),
                tr("दोनों", "Both")
        };
        final int[] modeValues = new int[]{
                Prefs.ALERT_MODE_ALARM_ONLY,
                Prefs.ALERT_MODE_TTS_ONLY,
                Prefs.ALERT_MODE_BOTH
        };

        final Runnable refreshSeg = () -> {
            int cur = Prefs.getAlertMode(this, type);
            for (int i = 0; i < 3; i++) {
                boolean active = (cur == modeValues[i]);
                opts[i].setTextColor(active ? onPrimaryContainer : textSub);
                opts[i].setTypeface(active ? Typeface.DEFAULT_BOLD : Typeface.DEFAULT);
                GradientDrawable obg = new GradientDrawable();
                obg.setCornerRadius(dp(11));
                obg.setColor(active ? primaryContainer : 0x00000000);
                if (active) obg.setStroke(dp(1), accentPrimary);
                opts[i].setBackground(obg);
            }
        };

        for (int i = 0; i < 3; i++) {
            final int chosenMode = modeValues[i];
            TextView tv = new TextView(this);
            tv.setText(labels[i]);
            tv.setTextSize(10.5f);
            tv.setGravity(Gravity.CENTER);
            tv.setPadding(dp(4), dp(6), dp(4), dp(6));
            tv.setOnClickListener(v -> {
                Prefs.setAlertMode(this, type, chosenMode);
                refreshSeg.run();
                Toast.makeText(this,
                        searchTitle + ": " + Prefs.alertModeLabel(this, chosenMode),
                        Toast.LENGTH_SHORT).show();
            });
            opts[i] = tv;
            seg.addView(tv, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        }
        refreshSeg.run();
        wrap.addView(seg, new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));
        wrap.setTag(new String[]{
                "SEARCH_ITEM",
                searchTitle + " — " + tr("अलर्ट मोड", "Alert Mode"),
                tr("केवल अलार्म / केवल TTS वॉइस / दोनों चुनें", "Choose Alarm Only / TTS Voice Only / Both"),
                Prefs.ALERT_MODE_PREFIX + Prefs.normalizeAlertType(type)
        });
        parent.addView(wrap);
    }

    private View makeTile(String label, TextView valTv, TextView subTv, int rightMargin, int leftMargin) {
        LinearLayout box = new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setPadding(dp(12), dp(6), dp(12), dp(6));
        GradientDrawable bg = new GradientDrawable();
        bg.setColor(bgCard);
        bg.setCornerRadius(dp(18));
        bg.setStroke(dp(1), strokeClr);
        box.setBackground(bg);

        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        lp.rightMargin = rightMargin;
        lp.leftMargin = leftMargin;
        box.setLayoutParams(lp);

        TextView lbl = new TextView(this);
        lbl.setText(label);
        lbl.setTextSize(10);
        lbl.setTypeface(Typeface.DEFAULT_BOLD);
        lbl.setTextColor(textSub);
        box.addView(lbl);

        valTv.setText("--");
        valTv.setTextSize(14.5f);
        valTv.setTypeface(Typeface.DEFAULT_BOLD);
        valTv.setTextColor(textPrimary);
        valTv.setPadding(0, dp(2), 0, dp(1));
        box.addView(valTv);

        subTv.setText("");
        subTv.setTextSize(10f);
        subTv.setTextColor(accentPrimary);
        box.addView(subTv);
        return box;
    }

    private void addSegmentedOptionRow(LinearLayout parent, String title, String sub, String prefKey,
                                       String[] labels, int[] values, int defaultVal, Runnable onChange) {
        LinearLayout wrap = new LinearLayout(this);
        wrap.setOrientation(LinearLayout.VERTICAL);
        wrap.setPadding(0, dp(8), 0, dp(8));

        TextView t = new TextView(this);
        t.setText(title);
        t.setTextSize(13.5f);
        t.setTypeface(Typeface.DEFAULT_BOLD);
        t.setTextColor(textPrimary);
        wrap.addView(t);

        if (sub != null && !sub.isEmpty()) {
            TextView s = new TextView(this);
            s.setText(sub);
            s.setTextSize(11.5f);
            s.setTextColor(textSub);
            s.setPadding(0, dp(2), 0, dp(6));
            wrap.addView(s);
        }

        LinearLayout seg = new LinearLayout(this);
        seg.setOrientation(LinearLayout.HORIZONTAL);
        seg.setPadding(dp(3), dp(3), dp(3), dp(3));
        GradientDrawable segBg = new GradientDrawable();
        segBg.setColor(bgTile);
        segBg.setCornerRadius(dp(16));
        seg.setBackground(segBg);

        final TextView[] items = new TextView[labels.length];
        final Runnable refresh = () -> {
            int cur = prefs.getInt(prefKey, defaultVal);
            for (int i = 0; i < labels.length; i++) {
                boolean active = (cur == values[i]);
                items[i].setTypeface(active ? Typeface.DEFAULT_BOLD : Typeface.DEFAULT);
                items[i].setTextColor(active ? onPrimaryContainer : textSub);
                GradientDrawable bg = new GradientDrawable();
                bg.setCornerRadius(dp(13));
                bg.setColor(active ? primaryContainer : 0x00000000);
                items[i].setBackground(bg);
            }
        };

        for (int i = 0; i < labels.length; i++) {
            final int chosen = values[i];
            TextView tv = new TextView(this);
            tv.setText(labels[i]);
            tv.setTextSize(11f);
            tv.setGravity(Gravity.CENTER);
            tv.setMaxLines(2);
            tv.setPadding(dp(4), dp(8), dp(4), dp(8));
            tv.setOnClickListener(v -> {
                prefs.edit().putInt(prefKey, chosen).apply();
                refresh.run();
                if (onChange != null) onChange.run();
            });
            items[i] = tv;
            seg.addView(tv, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.MATCH_PARENT, 1f));
        }
        refresh.run();
        wrap.addView(seg, new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));
        wrap.setTag(new String[]{"SEARCH_ITEM", title, sub != null ? sub : "", prefKey});
        parent.addView(wrap);
    }

    private void applySmartProfilePreset(int preset) {
        SharedPreferences.Editor ed = prefs.edit().putInt(Prefs.ACTIVE_PROFILE_PRESET, preset);
        if (preset == 1) { // Home / Balanced
            ed.putBoolean(Prefs.MONITOR_ENABLED, true)
                    .putBoolean(Prefs.FULL_CHARGE_ALARM, true)
                    .putInt(Prefs.AUTO_OPEN_MODE, 0)
                    .putBoolean(Prefs.AUTO_OPEN_ON_PLUG, true)
                    .putBoolean(Prefs.PUBLIC_GUARD_ACTIVE, false)
                    .putBoolean(Prefs.ANTITHEFT_ENABLED, false)
                    .putBoolean(Prefs.MOTION_ALARM_ENABLED, false)
                    .putBoolean(Prefs.AUTO_DISARM_ON_TARGET, true)
                    .putInt(Prefs.MEDIA_AUDIO_MODE, 0)
                    .putBoolean(Prefs.SILENT_RESPECT_GENERAL_ALERTS, true);
            Toast.makeText(this, tr("होम / संतुलित मोड लागू हुआ", "Home / Balanced preset applied"), Toast.LENGTH_SHORT).show();
        } else if (preset == 2) { // Public / Travel
            ed.putBoolean(Prefs.PUBLIC_GUARD_ACTIVE, true)
                    .putBoolean(Prefs.ANTITHEFT_ENABLED, true)
                    .putBoolean(Prefs.MOTION_ALARM_ENABLED, true)
                    .putBoolean(Prefs.GUARD_ONLY_WHEN_LOCKED, true)
                    .putBoolean(Prefs.INTRUDER_SELFIE_ENABLED, true)
                    .putBoolean(Prefs.SECURITY_DISARMED_SESSION, false)
                    .putInt(Prefs.AUTO_OPEN_MODE, 0);
            Toast.makeText(this, tr("पब्लिक / ट्रैवल मोड सक्रिय (पब्लिक गार्ड + सेल्फी)", "Public / Travel preset active"), Toast.LENGTH_SHORT).show();
        } else if (preset == 3) { // Night / Quiet
            ed.putBoolean(Prefs.QUIET_HOURS_ENABLED, true)
                    .putBoolean(Prefs.SMART_NIGHT_LIMIT, true)
                    .putInt(Prefs.ALARM_VOLUME, 55)
                    .putInt(Prefs.AUTO_OPEN_MODE, 2)
                    .putBoolean(Prefs.AUTO_OPEN_ON_PLUG, false)
                    .putBoolean(Prefs.PUBLIC_GUARD_ACTIVE, false)
                    .putBoolean(Prefs.SILENT_RESPECT_GENERAL_ALERTS, true)
                    .putInt(Prefs.MEDIA_AUDIO_MODE, 1);
            Toast.makeText(this, tr("नाइट / शांत मोड लागू हुआ (कम आवाज़, कोई पॉप-अप नहीं)", "Night / Quiet preset applied"), Toast.LENGTH_SHORT).show();
        } else {
            Toast.makeText(this, tr("कस्टम मोड: आपकी वर्तमान सेटिंग्स सुरक्षित हैं", "Custom Mode: your current settings are preserved"), Toast.LENGTH_SHORT).show();
        }
        ed.apply();
        recreatePreservingState();
    }

    private void addSwitchRow(LinearLayout parent, String title, String sub, String key, Runnable onToggle) {
        LinearLayout row = new LinearLayout(this);
        row.setOrientation(LinearLayout.HORIZONTAL);
        row.setGravity(Gravity.CENTER_VERTICAL);
        row.setPadding(0, dp(7), 0, dp(7));

        LinearLayout textCol = new LinearLayout(this);
        textCol.setOrientation(LinearLayout.VERTICAL);
        LinearLayout.LayoutParams tlp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        tlp.rightMargin = dp(10);
        textCol.setLayoutParams(tlp);

        TextView t = new TextView(this);
        t.setText(title);
        t.setTextSize(14.5f);
        t.setTypeface(Typeface.DEFAULT_BOLD);
        t.setTextColor(textPrimary);
        textCol.addView(t);

        TextView s = new TextView(this);
        s.setText(sub);
        s.setTextSize(11.5f);
        s.setTextColor(textSub);
        textCol.addView(s);
        row.addView(textCol);

        MaterialSwitch sw = new MaterialSwitch(this);
        sw.setChecked(prefs.getBoolean(key, false));
        sw.setOnCheckedChangeListener((b, checked) -> {
            prefs.edit().putBoolean(key, checked).apply();
            if (onToggle != null) onToggle.run();
        });
        row.addView(sw);
        row.setTag(new String[]{"SEARCH_ITEM", title, sub != null ? sub : "", key != null ? key : ""});
        parent.addView(row);
    }

    private interface IntConsumer { void accept(int v); }

    private Slider createSlider(int min, int max, int step, int current, IntConsumer onChange) {
        int safeMax = Math.max(min + 1, max);
        int safeStep = (step > 0 && (safeMax - min) % step == 0) ? step : 1;
        int clamped = clamp(current, min, safeMax);
        int snapped = min + ((clamped - min) / safeStep) * safeStep;
        Slider slider = new Slider(this);
        slider.setValueTo(safeMax);
        slider.setValueFrom(min);
        slider.setStepSize(safeStep);
        slider.setValue(snapped);
        slider.setTrackActiveTintList(ColorStateList.valueOf(accentPrimary));
        slider.setTrackInactiveTintList(ColorStateList.valueOf(strokeClr));
        slider.setThumbTintList(ColorStateList.valueOf(accentPrimary));
        slider.addOnChangeListener((s, value, fromUser) -> onChange.accept(Math.round(value)));
        return slider;
    }

    private void triggerHoldHaptic(View v, boolean strong) {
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
        int sliderMode = prefs.getInt(Prefs.SLIDER_LOCK_MODE, 0);
        boolean shouldProtect = (sliderMode == 1) || (sliderMode == 0 && persistLock);
        if (!shouldProtect) {
            lockPill.setVisibility(View.GONE);
            slider.setEnabled(true);
            slider.setAlpha(1.0f);
            if (extraControls != null) {
                for (View ec : extraControls) {
                    if (ec != null) { ec.setEnabled(true); ec.setAlpha(1.0f); }
                }
            }
            return;
        }
        lockPill.setVisibility(View.VISIBLE);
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
            lockPill.setText(locked ? tr("दबाकर रखें", "Hold 1.2s") : tr("लॉक करें", "Lock"));
            setLeadingIcon(lockPill, locked ? R.drawable.ic_ui_lock : R.drawable.ic_ui_unlock, 13, locked ? accentPrimary : onPrimaryContainer);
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
                lockPill.setText(tr("अनलॉक हो रहा...", "Unlocking..."));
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
                                    tr("स्लाइडर अनलॉक हुआ — बदलाव करके दोबारा लॉक करें",
                                       "Slider unlocked — adjust then tap Lock"),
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
                            tr("स्लाइडर लॉक किया गया", "Slider locked"),
                            Toast.LENGTH_SHORT).show();
                } else if (isLocked[0] && action == android.view.MotionEvent.ACTION_UP) {
                    renderState.run();
                    Toast.makeText(MainActivity.this,
                            tr("अनलॉक करने के लिए 1.2 सेकंड दबाकर रखें", "Press & hold 1.2s to unlock"),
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
        row.setTag(new String[]{"SEARCH_ITEM", label, tr("स्लाइडर सेटिंग", "Slider setting"), key != null ? key : ""});
        attachHoldToUnlock(lockPill, slider, null, false);
    }

    private MaterialButton makePillOutlinedButton(String text) {
        MaterialButton b = new MaterialButton(this, null, com.google.android.material.R.attr.materialButtonOutlinedStyle);
        b.setText(text);
        b.setTextSize(13);
        b.setCornerRadius(dp(28)); // Material 3 Pill-shaped button
        b.setTextColor(textPrimary);
        b.setStrokeColor(ColorStateList.valueOf(strokeClr));
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        lp.topMargin = dp(6);
        b.setLayoutParams(lp);
        return b;
    }

    private void showPinDialog() {
        EditText input = new EditText(this);
        input.setInputType(InputType.TYPE_CLASS_NUMBER | InputType.TYPE_NUMBER_VARIATION_PASSWORD);
        input.setHint("4-digit PIN");
        input.setText(prefs.getString(Prefs.ANTITHEFT_PIN, "1234"));
        new AlertDialog.Builder(this)
                .setTitle(tr("सुरक्षा PIN", "Security PIN"))
                .setMessage(tr("एंटी-थेफ्ट और मोशन अलार्म बंद करने के लिए 4+ अंकों का PIN डालें:",
                        "Set a 4+ digit PIN to unlock Anti-Theft & Motion alarms:"))
                .setView(input)
                .setPositiveButton(tr("सेव करें", "Save"), (d, w) -> {
                    String pin = input.getText().toString().trim();
                    if (pin.length() >= 4) {
                        prefs.edit().putString(Prefs.ANTITHEFT_PIN, pin).apply();
                        Toast.makeText(this, tr("PIN अपडेट हो गया", "PIN updated"), Toast.LENGTH_SHORT).show();
                    } else {
                        Toast.makeText(this, tr("कम से कम 4 अंक डालें", "Enter at least 4 digits"), Toast.LENGTH_SHORT).show();
                    }
                })
                .setNegativeButton(tr("रद्द करें", "Cancel"), null)
                .show();
    }

    private void pickRingtone() {
        Intent i = new Intent(RingtoneManager.ACTION_RINGTONE_PICKER);
        i.putExtra(RingtoneManager.EXTRA_RINGTONE_TYPE, RingtoneManager.TYPE_ALARM);
        i.putExtra(RingtoneManager.EXTRA_RINGTONE_TITLE, tr("अलार्म टोन चुनें", "Select Alarm Tone"));
        String cur = prefs.getString(Prefs.ALARM_RINGTONE_URI, "");
        if (!cur.isEmpty()) i.putExtra(RingtoneManager.EXTRA_RINGTONE_EXISTING_URI, Uri.parse(cur));
        ringtoneLauncher.launch(i);
    }

    private void updateRingtoneLabel() {
        if (ringtoneLabel == null) return;
        String cur = prefs.getString(Prefs.ALARM_RINGTONE_URI, "");
        String name = tr("सिस्टम डिफ़ॉल्ट अलार्म", "System Default Alarm");
        if (cur != null && !cur.isEmpty()) {
            try {
                Ringtone r = RingtoneManager.getRingtone(this, Uri.parse(cur));
                if (r != null) name = r.getTitle(this);
            } catch (Exception ignored) {}
        }
        ringtoneLabel.setText(tr("चुनी हुई टोन: ", "Selected Tone: ") + name);
    }

    private void renderHistory() {
        if (kpiSessions == null || kpiGain == null || kpiAvgTime == null || historyContainer == null) return;
        ChargeHistoryStore store = new ChargeHistoryStore(this);
        kpiSessions.setText(String.valueOf(store.count()));
        kpiGain.setText("+" + store.averageGain() + "%");
        kpiAvgTime.setText(store.averageMinutes() + "m");

        if (healthChartView != null) {
            healthChartView.setData(store.getHealthLabels(), store.getHealthScores());
        }
        if (adviceText != null) {
            adviceText.setText(store.generateSmartAdvice(this));
        }
        renderIdleAndMonthlyAnalytics(store);
        renderSecurityAlerts(store);
        switchHistorySubTab(activeHistorySubTab);

        historyContainer.removeAllViews();
        List<String> items = store.formatted();
        if (items.isEmpty()) {
            TextView empty = new TextView(this);
            empty.setText(tr("अभी कोई सेशन नहीं है। चार्जर कनेक्ट और डिस्कनेक्ट करने पर सेशन अपने-आप सेव होंगे।",
                    "No sessions yet. Plug and unplug charger to log sessions."));
            empty.setTextSize(12.5f);
            empty.setTextColor(textSub);
            empty.setPadding(0, dp(8), 0, dp(4));
            historyContainer.addView(empty);
            return;
        }
        for (String item : items) {
            TextView row = new TextView(this);
            row.setText(item);
            row.setTextSize(12.5f);
            row.setTextColor(textPrimary);
            row.setLineSpacing(dp(2), 1f);
            row.setPadding(dp(14), dp(12), dp(14), dp(12));
            GradientDrawable bg = new GradientDrawable();
            bg.setColor(bgTile);
            bg.setCornerRadius(dp(16));
            bg.setStroke(dp(1), strokeClr);
            row.setBackground(bg);
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
            lp.topMargin = dp(2);
            lp.bottomMargin = dp(6);
            historyContainer.addView(row, lp);
        }
    }

    private void openFullScreenIntentSettings() {
        try {
            if (Build.VERSION.SDK_INT >= 34) {
                Intent i = new Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT);
                i.setData(Uri.parse("package:" + getPackageName()));
                startActivity(i);
                return;
            }
        } catch (Exception ignored) {}
        openNotificationSettings();
    }

    private void showNotificationPreferencesDialog() {
        LinearLayout box = new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setPadding(dp(18), dp(12), dp(18), dp(8));

        MaterialButton ringBtn = makePillOutlinedButton(tr("अलार्म रिंगटोन / आवाज़ चुनें", "Choose Alarm Ringtone / Sound"));
        ringBtn.setOnClickListener(v -> pickRingtone());
        box.addView(ringBtn);

        MaterialButton vibBtn = makePillOutlinedButton(tr("वाइब्रेशन पैटर्न चुनें", "Choose Vibration Pattern"));
        vibBtn.setOnClickListener(v -> showVibPatternDialog());
        LinearLayout.LayoutParams vlp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        vlp.topMargin = dp(8);
        box.addView(vibBtn, vlp);

        MaterialButton voiceBtn = makePillOutlinedButton(tr("टीटीएस वॉइस सुनकर जाँचें", "Test TTS Voice & Tone"));
        voiceBtn.setOnClickListener(v -> VoiceGuideManager.speakNow(this,
                tr("चार्ज अलार्म नोटिफिकेशन और आवाज़ पूरी तरह सक्रिय है।",
                   "ChargeAlarm notification sound and voice alert are active.")));
        LinearLayout.LayoutParams tlp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        tlp.topMargin = dp(8);
        box.addView(voiceBtn, tlp);

        new AlertDialog.Builder(this)
                .setTitle(tr("नोटिफिकेशन और अलर्ट प्रेफरेंस", "Notification & Alert Preferences"))
                .setView(box)
                .setPositiveButton(tr("ठीक है", "Done"), null)
                .show();
    }

    private void verifyDeviceSecurityAvailable() {
        try {
            BiometricManager bm = BiometricManager.from(this);
            int res = bm.canAuthenticate(BiometricManager.Authenticators.BIOMETRIC_WEAK
                    | BiometricManager.Authenticators.DEVICE_CREDENTIAL);
            if (res != BiometricManager.BIOMETRIC_SUCCESS) {
                prefs.edit().putBoolean(Prefs.APP_LOCK_ENABLED, false).apply();
                Toast.makeText(this,
                        tr("कृपया पहले फोन की सेटिंग्स में PIN, पैटर्न या फिंगरप्रिंट लॉक सेट करें",
                           "Please set a phone PIN, Pattern or Fingerprint lock first"),
                        Toast.LENGTH_LONG).show();
                recreatePreservingState();
            } else {
                sessionAppUnlocked = true;
                prefs.edit().putBoolean(Prefs.APP_LOCK_UNLOCKED_UNTIL_SCREEN_OFF, true).apply();
                Toast.makeText(this,
                        tr("ऐप लॉक चालू — अब फोन लॉक होने के बाद ही बायोमेट्रिक/पिन माँगा जाएगा",
                           "App Lock ON — will prompt only after phone screen locks"),
                        Toast.LENGTH_LONG).show();
            }
        } catch (Exception e) {
            Toast.makeText(this, tr("ऐप लॉक चालू किया गया", "App Lock enabled"), Toast.LENGTH_SHORT).show();
        }
    }

    private void enforceAppLockIfNeeded() {
        if (!prefs.getBoolean(Prefs.APP_LOCK_ENABLED, false)) return;
        int lockMode = prefs.getInt(Prefs.APP_LOCK_TIMEOUT_MODE, 0);
        if (lockMode == 2 || lockMode == 3) {
            long lastBg = prefs.getLong(Prefs.APP_LOCK_LAST_BG_MS, 0L);
            long limitMs = (lockMode == 2) ? 60_000L : 300_000L;
            if (lastBg > 0L && (System.currentTimeMillis() - lastBg) >= limitMs) {
                sessionAppUnlocked = false;
                prefs.edit().putBoolean(Prefs.APP_LOCK_UNLOCKED_UNTIL_SCREEN_OFF, false).apply();
            }
        }
        boolean persistedUnlocked = prefs.getBoolean(Prefs.APP_LOCK_UNLOCKED_UNTIL_SCREEN_OFF, false);
        if (sessionAppUnlocked && persistedUnlocked) return;
        if (persistedUnlocked) {
            sessionAppUnlocked = true;
            return;
        }
        try {
            BiometricManager bm = BiometricManager.from(this);
            int can = bm.canAuthenticate(BiometricManager.Authenticators.BIOMETRIC_WEAK
                    | BiometricManager.Authenticators.DEVICE_CREDENTIAL);
            if (can != BiometricManager.BIOMETRIC_SUCCESS) {
                sessionAppUnlocked = true;
                return;
            }
            if (appLockOverlay == null) {
                appLockOverlay = new LinearLayout(this);
                appLockOverlay.setOrientation(LinearLayout.VERTICAL);
                appLockOverlay.setGravity(Gravity.CENTER);
                appLockOverlay.setBackgroundColor(bgMain);
                appLockOverlay.setClickable(true);
                appLockOverlay.setZ(dp(30));

                ImageView ico = new ImageView(this);
                ico.setImageResource(R.drawable.ic_ui_lock);
                ico.setColorFilter(accentPrimary);
                appLockOverlay.addView(ico, new LinearLayout.LayoutParams(dp(56), dp(56)));

                TextView msg = new TextView(this);
                msg.setText(tr("चार्ज अलार्म लॉक है\nसेटिंग्स और अलार्म की सुरक्षा के लिए अनलॉक करें",
                        "ChargeAlarm is Locked\nAuthenticate to access settings & alarms"));
                msg.setTextSize(15f);
                msg.setTypeface(Typeface.DEFAULT_BOLD);
                msg.setTextColor(textPrimary);
                msg.setGravity(Gravity.CENTER);
                msg.setPadding(dp(24), dp(12), dp(24), dp(18));
                appLockOverlay.addView(msg);

                MaterialButton unlockBtn = makePillOutlinedButton(tr("अनलॉक करें", "Unlock App"));
                setButtonIcon(unlockBtn, R.drawable.ic_ui_unlock, accentPrimary);
                unlockBtn.setOnClickListener(v -> triggerAppUnlockPrompt());
                appLockOverlay.addView(unlockBtn);

                addContentView(appLockOverlay, new android.view.ViewGroup.LayoutParams(
                        android.view.ViewGroup.LayoutParams.MATCH_PARENT,
                        android.view.ViewGroup.LayoutParams.MATCH_PARENT));
            }
            appLockOverlay.setVisibility(View.VISIBLE);
            triggerAppUnlockPrompt();
        } catch (Exception e) {
            sessionAppUnlocked = true;
        }
    }

    private void triggerAppUnlockPrompt() {
        try {
            BiometricPrompt prompt = new BiometricPrompt(this, ContextCompat.getMainExecutor(this),
                    new BiometricPrompt.AuthenticationCallback() {
                        @Override
                        public void onAuthenticationSucceeded(BiometricPrompt.AuthenticationResult result) {
                            sessionAppUnlocked = true;
                            prefs.edit().putBoolean(Prefs.APP_LOCK_UNLOCKED_UNTIL_SCREEN_OFF, true).apply();
                            if (appLockOverlay != null) appLockOverlay.setVisibility(View.GONE);
                        }
                    });
            BiometricPrompt.PromptInfo info = new BiometricPrompt.PromptInfo.Builder()
                    .setTitle(tr("चार्ज अलार्म अनलॉक करें", "Unlock ChargeAlarm"))
                    .setSubtitle(tr("फिंगरप्रिंट, पिन या पैटर्न का उपयोग करें", "Use Fingerprint, PIN or Pattern"))
                    .setAllowedAuthenticators(BiometricManager.Authenticators.BIOMETRIC_WEAK
                            | BiometricManager.Authenticators.DEVICE_CREDENTIAL)
                    .build();
            prompt.authenticate(info);
        } catch (Exception e) {
            sessionAppUnlocked = true;
            if (appLockOverlay != null) appLockOverlay.setVisibility(View.GONE);
        }
    }

    private void openSettingsTab() {
        if (!restoringStateOnCreate && activeSubPageCloseAction != null) activeSubPageCloseAction.run();
        currentTabId = R.id.nav_settings;
        savedTabId = R.id.nav_settings;
        if (tabMonitor != null) tabMonitor.setVisibility(View.GONE);
        if (tabAlarms != null) tabAlarms.setVisibility(View.GONE);
        if (tabSafety != null) tabSafety.setVisibility(View.GONE);
        if (tabHistory != null) tabHistory.setVisibility(View.GONE);
        if (tabSettings != null) {
            tabSettings.setVisibility(View.VISIBLE);
            if (tabSettings instanceof ScrollView) {
                tabSettings.scrollTo(0, 0);
            }
            int animMs = DeviceCompat.tabAnimDurationMs(this);
            if (animMs > 0) {
                tabSettings.setAlpha(0f);
                tabSettings.setTranslationY(dp(16));
                tabSettings.animate()
                        .alpha(1f)
                        .translationY(0f)
                        .setDuration(animMs)
                        .setInterpolator(new android.view.animation.DecelerateInterpolator())
                        .start();
            } else {
                tabSettings.setAlpha(1f);
                tabSettings.setTranslationY(0f);
            }
        }
        updateSettingsTopBtnStyle(true);
        VoiceGuideManager.speakTabGuide(this, R.id.nav_settings);
    }

    private void returnFromSettingsTab() {
        int target = (lastMainTabId == R.id.nav_settings) ? R.id.nav_monitor : lastMainTabId;
        if (bottomNavView != null) {
            bottomNavView.setSelectedItemId(target);
        }
    }

    private void updateSettingsTopBtnStyle(boolean active) {
        if (topProfileAvatar == null) return;
        GradientDrawable bg = new GradientDrawable();
        bg.setShape(GradientDrawable.OVAL);
        bg.setColor(primaryContainer);
        bg.setStroke(active ? dp(2) : dp(1), active ? accentPrimary : strokeClr);
        topProfileAvatar.setBackground(bg);
    }

    private Bundle makeVoiceVolumeBundle() {
        Bundle b = new Bundle();
        b.putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, Prefs.getVoiceVolumeFloat(this));
        return b;
    }

    private void addRangePercentSliderRow(LinearLayout parent, String title, String prefKey, int minPct, int maxPct, int step, int defaultPct) {
        LinearLayout row = new LinearLayout(this);
        row.setOrientation(LinearLayout.HORIZONTAL);
        row.setGravity(Gravity.CENTER_VERTICAL);
        row.setPadding(0, dp(6), 0, dp(2));
        TextView label = new TextView(this);
        label.setText(title);
        label.setTextSize(12.5f);
        label.setTypeface(Typeface.DEFAULT_BOLD);
        label.setTextColor(textPrimary);
        row.addView(label, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        int rawCur = prefs.getInt(prefKey, defaultPct);
        int snapped = Math.max(minPct, Math.min(maxPct, Math.round(rawCur / (float) step) * step));
        TextView valTv = new TextView(this);
        valTv.setText(snapped + "%");
        valTv.setTextSize(12.5f);
        valTv.setTypeface(Typeface.DEFAULT_BOLD);
        valTv.setTextColor(accentPrimary);
        row.addView(valTv);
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
        row.setTag(new String[]{"SEARCH_ITEM", title, tr("प्रतिशत सीमा स्लाइडर", "Percentage slider"), prefKey != null ? prefKey : ""});
        parent.addView(slider);
        attachHoldToUnlock(lockPill, slider, null, false);
    }

    private TextView makeQuickChip(String label, View.OnClickListener onClick) {
        TextView tv = new TextView(this);
        tv.setText(label);
        tv.setTextSize(11f);
        tv.setTypeface(Typeface.DEFAULT_BOLD);
        tv.setTextColor(onPrimaryContainer);
        tv.setPadding(dp(10), dp(6), dp(10), dp(6));
        GradientDrawable bg = new GradientDrawable();
        bg.setCornerRadius(dp(16));
        bg.setColor(primaryContainer);
        tv.setBackground(bg);
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        lp.rightMargin = dp(6);
        tv.setLayoutParams(lp);
        tv.setOnClickListener(onClick);
        return tv;
    }

    private void updateCloudBackupStatusLabel() {
        if (cloudBackupStatusLabel != null) {
            cloudBackupStatusLabel.setText(CloudBackupManager.formatStatus(this, isHi));
        }
    }

    private void startCloudBackupExport() {
        try {
            Intent intent = new Intent(Intent.ACTION_CREATE_DOCUMENT);
            intent.addCategory(Intent.CATEGORY_OPENABLE);
            intent.setType("application/json");
            intent.putExtra(Intent.EXTRA_TITLE, CloudBackupManager.suggestedFileName());
            cloudBackupCreateLauncher.launch(intent);
        } catch (Exception e) {
            Toast.makeText(this,
                    tr("क्लाउड पिकर खुल नहीं सका", "Could not open cloud document picker"),
                    Toast.LENGTH_SHORT).show();
        }
    }

    private void startCloudBackupRestore() {
        try {
            Intent intent = new Intent(Intent.ACTION_OPEN_DOCUMENT);
            intent.addCategory(Intent.CATEGORY_OPENABLE);
            intent.setType("*/*");
            intent.putExtra(Intent.EXTRA_MIME_TYPES, new String[]{"application/json", "text/plain"});
            cloudBackupRestoreLauncher.launch(intent);
        } catch (Exception e) {
            Toast.makeText(this,
                    tr("बैकअप फ़ाइल पिकर खुल नहीं सका", "Could not open backup file picker"),
                    Toast.LENGTH_SHORT).show();
        }
    }

    private LinearLayout addAdvancedDrawer(LinearLayout parentCard) {
        return addAdvancedDrawer(parentCard, false);
    }

    private LinearLayout addAdvancedDrawer(LinearLayout parentCard, boolean compact) {
        LinearLayout wrap = new LinearLayout(this);
        wrap.setOrientation(LinearLayout.VERTICAL);
        LinearLayout.LayoutParams wlp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        wlp.topMargin = compact ? dp(3) : dp(12);

        TextView toggle = new TextView(this);
        toggle.setText(tr("एडवांस सेटिंग्स  ▾", "Advanced Settings  ▾"));
        setLeadingIcon(toggle, R.drawable.ic_sec_tune, compact ? 14 : 16, accentPrimary);
        toggle.setTextSize(compact ? 10.5f : 13f);
        toggle.setTypeface(Typeface.DEFAULT_BOLD);
        toggle.setTextColor(accentPrimary);
        toggle.setGravity(Gravity.CENTER_VERTICAL);
        toggle.setPadding(dp(12), compact ? dp(4) : dp(10), dp(12), compact ? dp(4) : dp(10));
        GradientDrawable tbg = new GradientDrawable();
        tbg.setColor(bgTile);
        tbg.setCornerRadius(dp(14));
        tbg.setStroke(dp(1), strokeClr);
        toggle.setBackground(tbg);

        LinearLayout content = new LinearLayout(this);
        content.setOrientation(LinearLayout.VERTICAL);
        content.setVisibility(View.GONE);
        content.setPadding(dp(12), dp(10), dp(12), dp(10));
        GradientDrawable cbg = new GradientDrawable();
        cbg.setColor(bgTile);
        cbg.setCornerRadius(dp(16));
        content.setBackground(cbg);
        LinearLayout.LayoutParams clp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        clp.topMargin = dp(6);

        toggle.setOnClickListener(v -> {
            boolean open = content.getVisibility() != View.VISIBLE;
            content.setVisibility(open ? View.VISIBLE : View.GONE);
            toggle.setText(open
                    ? tr("एडवांस सेटिंग्स  ▴", "Advanced Settings  ▴")
                    : tr("एडवांस सेटिंग्स  ▾", "Advanced Settings  ▾"));
            if (parentCard != null) parentCard.requestLayout();
            int animMs = DeviceCompat.tabAnimDurationMs(this);
            if (open && animMs > 0) {
                content.setAlpha(0f);
                content.setTranslationY(-dp(6));
                content.animate()
                        .alpha(1f)
                        .translationY(0f)
                        .setDuration(animMs)
                        .setInterpolator(new android.view.animation.DecelerateInterpolator())
                        .start();
            } else {
                content.setAlpha(1f);
                content.setTranslationY(0f);
            }
        });

        wrap.addView(toggle, new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));
        content.setTag(toggle);
        wrap.setTag("SEARCH_ADV_WRAP");
        wrap.addView(content, clp);
        parentCard.addView(wrap, wlp);
        return content;
    }

    private void addIntStepSliderRow(LinearLayout parent, String title, String prefKey, int minVal, int maxVal, int step, int defaultVal, String suffix) {
        LinearLayout row = new LinearLayout(this);
        row.setOrientation(LinearLayout.HORIZONTAL);
        row.setGravity(Gravity.CENTER_VERTICAL);
        row.setPadding(0, dp(6), 0, dp(2));

        TextView label = new TextView(this);
        label.setText(title);
        label.setTextSize(12.5f);
        label.setTypeface(Typeface.DEFAULT_BOLD);
        label.setTextColor(textPrimary);
        row.addView(label, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

        int raw = prefs.getInt(prefKey, defaultVal);
        int snapped = Math.max(minVal, Math.min(maxVal, minVal + Math.round((raw - minVal) / (float) step) * step));
        TextView valTv = new TextView(this);
        valTv.setText(snapped + suffix);
        valTv.setTextSize(12.5f);
        valTv.setTypeface(Typeface.DEFAULT_BOLD);
        valTv.setTextColor(accentPrimary);
        row.addView(valTv);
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
        row.setTag(new String[]{"SEARCH_ITEM", title, tr("मान स्लाइडर", "Value slider"), prefKey != null ? prefKey : ""});
        parent.addView(slider);
        attachHoldToUnlock(lockPill, slider, null, false);
    }

    private void startDirectGoogleDriveBackup() {
        try {
            CloudBackupManager.BackupResult res = CloudBackupManager.createLocalBackupFile(this, "Google Drive");
            updateCloudBackupStatusLabel();
            Uri contentUri = androidx.core.content.FileProvider.getUriForFile(
                    this, getPackageName() + ".fileprovider", res.file);
            Intent driveIntent = new Intent(Intent.ACTION_SEND);
            driveIntent.setType("application/json");
            driveIntent.putExtra(Intent.EXTRA_STREAM, contentUri);
            driveIntent.putExtra(Intent.EXTRA_SUBJECT, res.file.getName());
            driveIntent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
            driveIntent.setPackage("com.google.android.apps.docs");
            if (driveIntent.resolveActivity(getPackageManager()) != null) {
                startActivity(driveIntent);
                Toast.makeText(this,
                        tr("Google Drive खुल रहा है — 'Save' पर टैप करके बैकअप अपलोड करें",
                           "Opening Google Drive — tap Save to upload your backup"),
                        Toast.LENGTH_LONG).show();
            } else {
                Toast.makeText(this,
                        tr("Google Drive ऐप नहीं मिला — क्लाउड फ़ाइल पिकर खुल रहा है",
                           "Google Drive app not found — opening Cloud File Picker"),
                        Toast.LENGTH_SHORT).show();
                startCloudBackupExport();
            }
        } catch (Exception e) {
            Toast.makeText(this,
                    tr("Google Drive बैकअप में त्रुटि: " + e.getMessage(),
                       "Google Drive backup error: " + e.getMessage()),
                    Toast.LENGTH_LONG).show();
        }
    }

    private void startLocalStorageBackupDialog() {
        String[] opts = new String[]{
                tr("त्वरित लोकल बैकअप (ऐप फ़ाइल मैनेजर में सेव करें)", "Quick Local Backup (Save in App Manager)"),
                tr("फोन के किसी भी फ़ोल्डर में सेव करें (Download / Documents)", "Save to Phone Folder (Downloads / Documents)")
        };
        new AlertDialog.Builder(this)
                .setTitle(tr("लोकल स्टोरेज बैकअप", "Local Storage Backup"))
                .setItems(opts, (d, which) -> {
                    if (which == 0) {
                        try {
                            CloudBackupManager.BackupResult res = CloudBackupManager.createLocalBackupFile(this, "Local");
                            updateCloudBackupStatusLabel();
                            Toast.makeText(this,
                                    tr("लोकल बैकअप सेव हुआ: " + res.file.getName() + " (" + res.itemCount + " आइटम)",
                                       "Local backup saved: " + res.file.getName() + " (" + res.itemCount + " items)"),
                                    Toast.LENGTH_LONG).show();
                        } catch (Exception e) {
                            Toast.makeText(this, tr("बैकअप विफल: " + e.getMessage(), "Backup failed: " + e.getMessage()), Toast.LENGTH_LONG).show();
                        }
                    } else {
                        startCloudBackupExport();
                    }
                })
                .setNegativeButton(tr("रद्द करें", "Cancel"), null)
                .show();
    }

    private void showSmartRestoreChooserDialog() {
        String[] opts = new String[]{
                tr("Google Drive से रीस्टोर करें (Drive फ़ाइल चुनें)", "Restore from Google Drive"),
                tr("लोकल स्टोरेज से रीस्टोर करें (फ़ोन फ़ोल्डर से चुनें)", "Restore from Local Storage"),
                tr("सेव किए गए लोकल बैकअप से 1-टैप रीस्टोर", "1-Tap Restore from Managed Local Backups")
        };
        new AlertDialog.Builder(this)
                .setTitle(tr("कहाँ से डेटा रीस्टोर करें?", "Choose Restore Source"))
                .setItems(opts, (d, which) -> {
                    if (which == 0) {
                        Toast.makeText(this,
                                tr("साइड मेनू (☰) से Google Drive चुनें और अपनी ChargeAlarm बैकअप फ़ाइल पर टैप करें",
                                   "Select Google Drive from the sidebar (☰) and pick your ChargeAlarm backup JSON"),
                                Toast.LENGTH_LONG).show();
                        startCloudBackupRestore();
                    } else if (which == 1) {
                        startCloudBackupRestore();
                    } else {
                        showLocalBackupManagerDialog();
                    }
                })
                .setNegativeButton(tr("रद्द करें", "Cancel"), null)
                .show();
    }

    private void showLocalBackupManagerDialog() {
        File[] files = CloudBackupManager.listLocalBackups(this);
        if (files.length == 0) {
            Toast.makeText(this,
                    tr("अभी कोई लोकल बैकअप फ़ाइल नहीं है — पहले बैकअप बनाएँ",
                       "No local backup files yet — create a backup first"),
                    Toast.LENGTH_SHORT).show();
            return;
        }
        String[] labels = new String[files.length];
        java.text.SimpleDateFormat fmt = new java.text.SimpleDateFormat("dd MMM yyyy, hh:mm a", java.util.Locale.getDefault());
        for (int i = 0; i < files.length; i++) {
            String kb = String.format(java.util.Locale.US, "%.1f KB", Math.max(0.1, files[i].length() / 1024.0));
            labels[i] = files[i].getName() + "\n" + fmt.format(new java.util.Date(files[i].lastModified())) + " - " + kb;
        }
        new AlertDialog.Builder(this)
                .setTitle(tr("लोकल बैकअप फ़ाइल मैनेजर (" + files.length + ")", "Local Backup Manager (" + files.length + ")"))
                .setItems(labels, (d, idx) -> {
                    File chosen = files[idx];
                    String[] actions = new String[]{
                            tr("इस बैकअप से रीस्टोर करें", "Restore This Backup"),
                            tr("Google Drive पर अपलोड करें", "Upload to Google Drive"),
                            tr("यह फ़ाइल डिलीट करें", "Delete This File")
                    };
                    new AlertDialog.Builder(this)
                            .setTitle(chosen.getName())
                            .setItems(actions, (d2, act) -> {
                                if (act == 0) {
                                    try {
                                        int c = CloudBackupManager.importFromFile(this, chosen);
                                        Toast.makeText(this,
                                                tr("रीस्टोर सफल (" + c + " आइटम) — ऐप अपडेट हो रहा है",
                                                   "Restored (" + c + " items) — refreshing"),
                                                Toast.LENGTH_LONG).show();
                                        recreatePreservingState();
                                    } catch (Exception e) {
                                        Toast.makeText(this, tr("रीस्टोर विफल", "Restore failed"), Toast.LENGTH_SHORT).show();
                                    }
                                } else if (act == 1) {
                                    try {
                                        Uri u = androidx.core.content.FileProvider.getUriForFile(
                                                this, getPackageName() + ".fileprovider", chosen);
                                        Intent share = new Intent(Intent.ACTION_SEND);
                                        share.setType("application/json");
                                        share.putExtra(Intent.EXTRA_STREAM, u);
                                        share.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
                                        share.setPackage("com.google.android.apps.docs");
                                        if (share.resolveActivity(getPackageManager()) != null) {
                                            startActivity(share);
                                        } else {
                                            startActivity(Intent.createChooser(share.setPackage(null), tr("क्लाउड पर भेजें", "Send to Cloud")));
                                        }
                                    } catch (Exception ignored) {}
                                } else if (act == 2) {
                                    if (chosen.delete()) {
                                        updateCloudBackupStatusLabel();
                                        Toast.makeText(this, tr("बैकअप फ़ाइल डिलीट की गई", "Backup file deleted"), Toast.LENGTH_SHORT).show();
                                    }
                                }
                            }).show();
                })
                .setNegativeButton(tr("बंद करें", "Close"), null)
                .show();
    }

    private void showBackupScheduleDialog() {
        String[] modes = new String[]{
                CloudBackupManager.scheduleLabel(0, isHi),
                CloudBackupManager.scheduleLabel(1, isHi),
                CloudBackupManager.scheduleLabel(2, isHi),
                CloudBackupManager.scheduleLabel(3, isHi)
        };
        int cur = prefs.getInt(Prefs.BACKUP_SCHEDULE_MODE, 0);
        new AlertDialog.Builder(this)
                .setTitle(tr("ऑटो-बैकअप शेड्यूल (Zero-RAM)", "Auto-Backup Schedule (Zero-RAM)"))
                .setSingleChoiceItems(modes, cur, (d, which) -> {
                    prefs.edit().putInt(Prefs.BACKUP_SCHEDULE_MODE, which).apply();
                    updateCloudBackupStatusLabel();
                    d.dismiss();
                })
                .setNegativeButton(tr("रद्द करें", "Cancel"), null)
                .show();
    }

    private void showDesignCapacityDialog() {
        EditText et = new EditText(this);
        et.setInputType(InputType.TYPE_CLASS_NUMBER);
        int cur = prefs.getInt(Prefs.CUSTOM_DESIGN_MAH, 0);
        if (cur > 0) et.setText(String.valueOf(cur));
        et.setHint(tr("जैसे: 5000 (0 = ऑटो डिटेक्ट)", "e.g. 5000 (0 = Auto Detect)"));
        new AlertDialog.Builder(this)
                .setTitle(tr("डिज़ाइन बैटरी क्षमता (mAh)", "Design Battery Capacity (mAh)"))
                .setView(et)
                .setPositiveButton(tr("सेव करें", "Save"), (d, w) -> {
                    try {
                        int val = Integer.parseInt(et.getText().toString().trim());
                        prefs.edit().putInt(Prefs.CUSTOM_DESIGN_MAH, Math.max(0, Math.min(20000, val))).apply();
                        refreshStats();
                    } catch (Exception ignored) {
                        prefs.edit().putInt(Prefs.CUSTOM_DESIGN_MAH, 0).apply();
                    }
                })
                .setNegativeButton(tr("रद्द करें", "Cancel"), null)
                .show();
    }

    private void openDynamicTestCenter() {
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
            if (mainTopBar != null) mainTopBar.setVisibility(View.VISIBLE);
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

        if (mainTopBar != null) mainTopBar.setVisibility(View.GONE);
        topRow.setBackgroundColor(bgMain);
        topRow.setPadding(dp(12), dp(8) + systemBarTopInset, dp(16), dp(10));
        trLp.setMargins(0, 0, 0, 0);

        ImageView backBtn = new ImageView(this);
        backBtn.setImageResource(R.drawable.ic_ui_back);
        backBtn.setColorFilter(textPrimary);
        backBtn.setPadding(dp(10), dp(10), dp(10), dp(10));
        backBtn.setContentDescription(tr("वापस", "Back"));
        GradientDrawable backBg = new GradientDrawable();
        backBg.setShape(GradientDrawable.OVAL);
        backBg.setColor(bgCard);
        backBtn.setBackground(backBg);
        backBtn.setOnClickListener(v -> closeTestCenter.run());
        topRow.addView(backBtn, new LinearLayout.LayoutParams(dp(40), dp(40)));

        TextView titleTv = new TextView(this);
        titleTv.setText(tr("टेस्ट सेंटर", "Test Center"));
        titleTv.setTextSize(18f);
        titleTv.setTypeface(Typeface.DEFAULT_BOLD);
        titleTv.setTextColor(textPrimary);
        titleTv.setPadding(dp(12), 0, dp(4), 0);
        topRow.addView(titleTv, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        testCenterRoot.addView(topRow, trLp);
        testCenterRoot.addView(testCenterScroll, new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, 0, 1f));

        TextView subInfo = new TextView(this);
        subInfo.setText(tr("केवल वही अलार्म और वॉइस फीचर्स दिख रहे हैं जो वर्तमान में चालू (ON) हैं। किसी भी फीचर पर टैप करके तुरंत असली रिंगटोन व वॉइस टेस्ट करें।",
                "Showing only features currently turned ON. Tap any item to preview its real ringtone & voice alert."));
        subInfo.setTextSize(12f);
        subInfo.setTextColor(textSub);
        subInfo.setPadding(dp(4), 0, dp(4), dp(12));
        testCenterOverlay.addView(subInfo);

        LinearLayout safeVolCard = addCard(testCenterOverlay, dp(14), dp(8), dp(12));
        addSwitchRow(safeVolCard,
                tr("कम आवाज़ में सुरक्षित प्रीव्यू", "Safe Low-Volume Preview"),
                tr("रात या ऑफिस में टेस्ट करते समय धीमे वॉल्यूम (35%) पर बजाएँ", "Preview alarms gently at 35% volume without full blast"),
                Prefs.TEST_SAFE_VOLUME, null);

        int pct = BatteryInfo.read(this).percent;
        int addedCount = 0;

        if (prefs.getBoolean(Prefs.MONITOR_ENABLED, true)) {
            int tgt = Prefs.effectiveTargetPercent(this);
            addTestCenterRow(testCenterOverlay,
                    tr("टारगेट चार्ज अलार्म (" + tgt + "%)", "Target Charge Alarm (" + tgt + "%)"),
                    tr("मोड: ", "Mode: ") + Prefs.alertModeLabel(this, Prefs.getAlertMode(this, "charge")),
                    () -> launchAlarmPreview("charge", tgt));
            addedCount++;
        }
        if (prefs.getBoolean(Prefs.FULL_CHARGE_ALARM, true)) {
            addTestCenterRow(testCenterOverlay,
                    tr("फुल चार्ज (100%) अलार्म", "Full Charge (100%) Alarm"),
                    tr("मोड: ", "Mode: ") + Prefs.alertModeLabel(this, Prefs.getAlertMode(this, "full")),
                    () -> launchAlarmPreview("full", 100));
            addedCount++;
        }
        if (prefs.getBoolean(Prefs.OVERCHARGE_REMINDER, true)) {
            addTestCenterRow(testCenterOverlay,
                    tr("ओवरचार्ज रिमाइंडर", "Overcharge Reminder"),
                    tr("मोड: ", "Mode: ") + Prefs.alertModeLabel(this, Prefs.getAlertMode(this, "over")),
                    () -> launchAlarmPreview("over", Math.min(100, pct + 5)));
            addedCount++;
        }
        if (prefs.getBoolean(Prefs.SMART_NIGHT_LIMIT, false)) {
            int nt = prefs.getInt(Prefs.NIGHT_LIMIT_PERCENT, 80);
            addTestCenterRow(testCenterOverlay,
                    tr("स्मार्ट नाइट लिमिट (" + nt + "%)", "Smart Night Limit (" + nt + "%)"),
                    tr("मोड: ", "Mode: ") + Prefs.alertModeLabel(this, Prefs.getAlertMode(this, "night_limit")),
                    () -> launchAlarmPreview("night_limit", nt));
            addedCount++;
        }
        if (prefs.getBoolean(Prefs.TEMP_WARNING_ENABLED, true)) {
            int tl = prefs.getInt(Prefs.TEMP_WARNING_LEVEL, 45);
            addTestCenterRow(testCenterOverlay,
                    tr("ओवरहीट सुरक्षा अलार्म (" + tl + "°C)", "Overheat Protection Alarm (" + tl + "°C)"),
                    tr("मोड: ", "Mode: ") + Prefs.alertModeLabel(this, Prefs.getAlertMode(this, "temp")),
                    () -> launchAlarmPreview("temp", tl));
            addedCount++;
        }
        if (prefs.getBoolean(Prefs.ANTITHEFT_ENABLED, false)) {
            addTestCenterRow(testCenterOverlay,
                    tr("एंटी-थेफ्ट (चार्जर हटाने का) अलार्म", "Anti-Theft Unplug Alarm"),
                    tr("मोड: ", "Mode: ") + Prefs.alertModeLabel(this, Prefs.getAlertMode(this, "theft")),
                    () -> launchAlarmPreview("theft", pct));
            addedCount++;
        }
        if (prefs.getBoolean(Prefs.MOTION_ALARM_ENABLED, false)) {
            addTestCenterRow(testCenterOverlay,
                    tr("मोशन / पॉकेट सुरक्षा अलार्म", "Motion / Pocket Security Alarm"),
                    tr("फ़ोन हिलने पर बजने वाला मोशन अलार्म", "Preview motion detection alarm & voice"),
                    () -> launchAlarmPreview("motion", pct));
            addedCount++;
        }
        if (prefs.getBoolean(Prefs.CUSTOM_ALERTS_ENABLED, true)) {
            addTestCenterRow(testCenterOverlay,
                    tr("कस्टम प्रतिशत माइलस्टोन अलर्ट", "Custom % Milestone Alert"),
                    tr("कस्टम % पूरा होने की सूचना और वॉइस", "Preview custom percentage milestone alert"),
                    () -> launchAlarmPreview("milestone", pct));
            addedCount++;
        }
        if (prefs.getBoolean(Prefs.PLUG_VOICE_ENABLED, true)) {
            addTestCenterRow(testCenterOverlay,
                    tr("चार्जर प्लग-इन वॉइस अनाउंसमेंट", "Charger Plug-In Voice Announcement"),
                    tr("आपके नाम और कस्टम संदेश के साथ लाइव वॉइस सुनें", "Hear live plug-in voice greeting"),
                    () -> VoiceAnnouncer.speakOnce(this, VoiceAnnouncer.connectedText(this, pct, Prefs.effectiveTargetPercent(this), -1)));
            addTestCenterRow(testCenterOverlay,
                    tr("चार्जर अनप्लग वॉइस अनाउंसमेंट", "Charger Unplug Voice Announcement"),
                    tr("चार्जर हटने पर बोलने वाला वॉइस संदेश सुनें", "Hear live unplug voice greeting"),
                    () -> VoiceAnnouncer.speakOnce(this, VoiceAnnouncer.disconnectedText(this)));
            addedCount += 2;
        }

        if (addedCount == 0) {
            TextView emptyTv = new TextView(this);
            emptyTv.setText(tr("अभी कोई भी अलार्म या वॉइस फीचर चालू नहीं है। पहले 'अलार्म' या 'सुरक्षा' टैब से कोई फीचर चालू करें।",
                    "No alarms or voice features are currently enabled. Turn on a feature in Alarms or Safety first."));
            emptyTv.setTextSize(13f);
            emptyTv.setTextColor(textSub);
            emptyTv.setPadding(dp(12), dp(20), dp(12), dp(20));
            testCenterOverlay.addView(emptyTv);
        }

        monitorMainScroll.setVisibility(View.GONE);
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
        }
    }

    private void addTestCenterRow(LinearLayout parent, String title, String sub, Runnable onTest) {
        LinearLayout card = addCard(parent, dp(14), dp(12), dp(10));
        LinearLayout row = new LinearLayout(this);
        row.setOrientation(LinearLayout.HORIZONTAL);
        row.setGravity(Gravity.CENTER_VERTICAL);

        LinearLayout textCol = new LinearLayout(this);
        textCol.setOrientation(LinearLayout.VERTICAL);

        TextView t = new TextView(this);
        t.setText(title);
        t.setTextSize(14f);
        t.setTypeface(Typeface.DEFAULT_BOLD);
        t.setTextColor(textPrimary);
        textCol.addView(t);

        TextView s = new TextView(this);
        s.setText(sub);
        s.setTextSize(11.5f);
        s.setTextColor(textSub);
        s.setPadding(0, dp(2), 0, 0);
        textCol.addView(s);

        row.addView(textCol, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

        TextView btn = makeQuickChip(tr("टेस्ट", "Test"), v -> onTest.run());
        setLeadingIcon(btn, R.drawable.ic_ui_play, 14, onPrimaryContainer);
        btn.setTextSize(12f);
        btn.setPadding(dp(12), dp(7), dp(12), dp(7));
        row.addView(btn);
        card.addView(row);
    }

    private void launchAlarmPreview(String type, int val) {
        Intent a = new Intent(this, AlarmActivity.class);
        a.putExtra("percent", val);
        a.putExtra("type", type);
        a.putExtra("preview_safe_vol", prefs.getBoolean(Prefs.TEST_SAFE_VOLUME, true));
        startActivity(a);
    }

    private void addPercentSliderRow(LinearLayout parent, String title, String prefKey, int defaultPct) {
        LinearLayout row = new LinearLayout(this);
        row.setOrientation(LinearLayout.HORIZONTAL);
        row.setGravity(Gravity.CENTER_VERTICAL);
        row.setPadding(0, dp(8), 0, dp(2));

        TextView label = new TextView(this);
        label.setText(title);
        label.setTextSize(13f);
        label.setTypeface(Typeface.DEFAULT_BOLD);
        label.setTextColor(textPrimary);
        row.addView(label, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

        int rawCur = prefs.getInt(prefKey, defaultPct);
        int snapped = Math.max(10, Math.min(100, Math.round(rawCur / 5f) * 5));
        TextView valTv = new TextView(this);
        valTv.setText(snapped + "%");
        valTv.setTextSize(13f);
        valTv.setTypeface(Typeface.DEFAULT_BOLD);
        valTv.setTextColor(accentPrimary);
        row.addView(valTv);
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
        row.setTag(new String[]{"SEARCH_ITEM", title, tr("प्रतिशत स्लाइडर", "Percent slider"), prefKey != null ? prefKey : ""});
        parent.addView(slider);
        attachHoldToUnlock(lockPill, slider, null, false);
    }

    private LinearLayout findCollapsibleInner(View child) {
        if (child instanceof LinearLayout) {
            LinearLayout ll = (LinearLayout) child;
            if (ll.getChildCount() >= 2 && ll.getChildAt(0) != null
                    && "CARD_HEADER".equals(ll.getChildAt(0).getTag())) {
                return ll;
            }
        }
        if (child instanceof android.view.ViewGroup) {
            android.view.ViewGroup vg = (android.view.ViewGroup) child;
            for (int k = 0; k < vg.getChildCount(); k++) {
                View sub = vg.getChildAt(k);
                if (sub instanceof LinearLayout) {
                    LinearLayout ll = (LinearLayout) sub;
                    if (ll.getChildCount() >= 2 && ll.getChildAt(0) != null
                            && "CARD_HEADER".equals(ll.getChildAt(0).getTag())) {
                        return ll;
                    }
                }
            }
        }
        return null;
    }

    private String extractCardTitle(View headerView) {
        if (headerView instanceof android.view.ViewGroup) {
            android.view.ViewGroup vg = (android.view.ViewGroup) headerView;
            for (int i = 0; i < vg.getChildCount(); i++) {
                View c = vg.getChildAt(i);
                if (c instanceof android.view.ViewGroup) {
                    String inner = extractCardTitle(c);
                    if (!inner.isEmpty()) return inner;
                } else if (c instanceof TextView && !"CARD_ARROW".equals(c.getTag())) {
                    CharSequence cs = ((TextView) c).getText();
                    if (cs != null && cs.length() > 0) return cs.toString();
                }
            }
        }
        return "";
    }

    private void scrollParentToTop(View view) {
        android.view.ViewParent p = view.getParent();
        while (p != null) {
            if (p instanceof ScrollView) {
                ((ScrollView) p).scrollTo(0, 0);
                return;
            }
            p = p.getParent();
        }
    }

    private interface BoolAction { void run(boolean animate); }

    private View wrapTabWithStickySubPage(ScrollView sv, LinearLayout container, int tabId) {
        tabScrollViews.put(tabId, sv);
        LinearLayout tabShell = new LinearLayout(this);
        tabShell.setOrientation(LinearLayout.VERTICAL);

        LinearLayout subPageBar = new LinearLayout(this);
        subPageBar.setOrientation(LinearLayout.HORIZONTAL);
        subPageBar.setGravity(Gravity.CENTER_VERTICAL);
        subPageBar.setVisibility(View.GONE);
        subPageBar.setBackgroundColor(bgMain);
        subPageBar.setPadding(dp(12), dp(8) + systemBarTopInset, dp(16), dp(10));
        subTopBars.add(subPageBar);
        LinearLayout.LayoutParams spbLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);

        ImageView backChip = new ImageView(this);
        backChip.setImageResource(R.drawable.ic_ui_back);
        backChip.setColorFilter(textPrimary);
        backChip.setPadding(dp(10), dp(10), dp(10), dp(10));
        backChip.setContentDescription(tr("वापस", "Back"));
        GradientDrawable backBg = new GradientDrawable();
        backBg.setShape(GradientDrawable.OVAL);
        backBg.setColor(bgCard);
        backChip.setBackground(backBg);
        subPageBar.addView(backChip, new LinearLayout.LayoutParams(dp(40), dp(40)));

        TextView subPageTitle = new TextView(this);
        subPageTitle.setTextSize(18f);
        subPageTitle.setTypeface(Typeface.DEFAULT_BOLD);
        subPageTitle.setTextColor(textPrimary);
        subPageTitle.setPadding(dp(12), 0, dp(4), 0);
        subPageTitle.setMaxLines(1);
        subPageTitle.setEllipsize(android.text.TextUtils.TruncateAt.END);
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
            VoiceGuideManager.stop();
            subPageBar.setVisibility(View.GONE);
            if (mainTopBar != null) mainTopBar.setVisibility(View.VISIBLE);
            if (tabId == R.id.nav_history && histSegBar != null) histSegBar.setVisibility(View.VISIBLE);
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
                subPageBar.setPadding(dp(12), dp(8) + systemBarTopInset, dp(16), dp(10));
                subPageBar.setVisibility(View.VISIBLE);
                if (mainTopBar != null) mainTopBar.setVisibility(View.GONE);
                if (tabId == R.id.nav_history && histSegBar != null) histSegBar.setVisibility(View.GONE);
                if (tabId == R.id.nav_safety && speedBanner != null) speedBanner.setVisibility(View.GONE);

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

            card.setTag(sectionKey);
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

    private File getProfileAvatarFile() {
        return new File(getFilesDir(), "profile_avatar.jpg");
    }

    private ImageView createCircularAvatarView(int sizePx) {
        ImageView iv = new ImageView(this);
        iv.setScaleType(ImageView.ScaleType.CENTER_CROP);
        GradientDrawable bg = new GradientDrawable();
        bg.setShape(GradientDrawable.OVAL);
        bg.setColor(primaryContainer);
        bg.setStroke(dp(1), accentPrimary);
        iv.setBackground(bg);
        iv.setClipToOutline(true);
        iv.setOutlineProvider(new ViewOutlineProvider() {
            @Override
            public void getOutline(View view, Outline outline) {
                outline.setOval(0, 0, view.getWidth(), view.getHeight());
            }
        });
        return iv;
    }

    private void pickProfilePhoto() {
        try {
            profilePhotoPicker.launch("image/*");
        } catch (Exception e) {
            Toast.makeText(this, tr("गैलरी खोलने में समस्या आई", "Unable to open gallery"), Toast.LENGTH_SHORT).show();
        }
    }

    private void saveProfilePhotoFromUri(Uri uri) {
        try (InputStream is = getContentResolver().openInputStream(uri)) {
            if (is == null) return;
            Bitmap raw = BitmapFactory.decodeStream(is);
            if (raw == null) return;
            int minSide = Math.min(raw.getWidth(), raw.getHeight());
            int x = (raw.getWidth() - minSide) / 2;
            int y = (raw.getHeight() - minSide) / 2;
            Bitmap sq = Bitmap.createBitmap(raw, x, y, minSide, minSide);
            int target = DeviceCompat.isLowSpecDevice(this) ? 200 : 320;
            Bitmap scaled = Bitmap.createScaledBitmap(sq, target, target, true);
            File out = getProfileAvatarFile();
            try (FileOutputStream fos = new FileOutputStream(out)) {
                scaled.compress(Bitmap.CompressFormat.JPEG, 86, fos);
            }
            if (sq != raw) sq.recycle();
            if (scaled != sq) scaled.recycle();
            raw.recycle();
            updateProfileAvatarViews();
            Toast.makeText(this, tr("प्रोफ़ाइल फ़ोटो सेव हो गई", "Profile photo saved"), Toast.LENGTH_SHORT).show();
        } catch (Exception e) {
            Toast.makeText(this, tr("फ़ोटो सेव नहीं हो सकी", "Could not save photo"), Toast.LENGTH_SHORT).show();
        }
    }

    private void removeProfilePhoto() {
        try {
            File f = getProfileAvatarFile();
            if (f.exists()) f.delete();
        } catch (Exception ignored) {}
        updateProfileAvatarViews();
        Toast.makeText(this, tr("प्रोफ़ाइल फ़ोटो हटा दी गई", "Profile photo removed"), Toast.LENGTH_SHORT).show();
    }

    private void updateProfileAvatarViews() {
        try {
            File f = getProfileAvatarFile();
            boolean hasPhoto = f.exists() && f.length() > 0;
            Bitmap bmp = hasPhoto ? BitmapFactory.decodeFile(f.getAbsolutePath()) : null;
            if (profileAvatarView != null) {
                if (bmp != null) {
                    profileAvatarView.setImageBitmap(bmp);
                    profileAvatarView.setPadding(0, 0, 0, 0);
                } else {
                    profileAvatarView.setImageResource(android.R.drawable.ic_menu_myplaces);
                    profileAvatarView.setColorFilter(onPrimaryContainer);
                    profileAvatarView.setPadding(dp(12), dp(12), dp(12), dp(12));
                }
                if (bmp != null) profileAvatarView.clearColorFilter();
            }
            if (removePhotoBtn != null) {
                removePhotoBtn.setVisibility(hasPhoto ? View.VISIBLE : View.GONE);
            }
            if (topProfileAvatar != null) {
                if (bmp != null) {
                    topProfileAvatar.clearColorFilter();
                    topProfileAvatar.setImageBitmap(bmp);
                    topProfileAvatar.setPadding(0, 0, 0, 0);
                } else {
                    topProfileAvatar.setImageResource(android.R.drawable.ic_menu_myplaces);
                    topProfileAvatar.setColorFilter(onPrimaryContainer);
                    topProfileAvatar.setPadding(dp(6), dp(6), dp(6), dp(6));
                }
            }
            if (false && monitorProfileBar != null && monitorAvatarView != null && monitorGreetingBanner != null) {
                String g = Prefs.formatUserGreeting(this);
                if (!hasPhoto && g.isEmpty()) {
                    monitorProfileBar.setVisibility(View.GONE);
                } else {
                    monitorProfileBar.setVisibility(View.VISIBLE);
                    if (bmp != null) {
                        monitorAvatarView.setVisibility(View.VISIBLE);
                        monitorAvatarView.clearColorFilter();
                        monitorAvatarView.setImageBitmap(bmp);
                        monitorAvatarView.setPadding(0, 0, 0, 0);
                    } else {
                        monitorAvatarView.setVisibility(View.GONE);
                    }
                    monitorGreetingBanner.setText(g.isEmpty()
                            ? tr("नमस्ते!", "Hello!")
                            : tr("नमस्ते, " + g, "Hello, " + g));
                }
            }
        } catch (Exception ignored) {}
    }

    private void updateProfileSummaryLabel() {
        String rawName = prefs.getString(Prefs.USER_NAME, "").trim();
        if (profileNameHeading != null) {
            profileNameHeading.setText(rawName.isEmpty()
                    ? tr("अपना नाम जोड़ें", "Add Your Name")
                    : rawName);
        }
        if (profileSummaryLabel == null) return;
        String g = Prefs.formatUserGreeting(this);
        boolean pv = prefs.getBoolean(Prefs.PROFILE_PERSONAL_VOICE, true);
        if (!pv) {
            profileSummaryLabel.setText(tr("व्यक्तिगत वॉइस अलर्ट बंद है", "Personal voice alerts are turned off"));
        } else if (g.isEmpty()) {
            profileSummaryLabel.setText(tr("नाम जोड़ने के लिए ऊपर टैप करें", "Tap above to set your name"));
        } else {
            profileSummaryLabel.setText(tr("सक्रिय संबोधन: " + g, "Active greeting: " + g));
        }
    }

    private void showUserNameDialog() {
        EditText input = new EditText(this);
        input.setHint(tr("अपना नाम दर्ज करें", "Enter your name"));
        input.setText(prefs.getString(Prefs.USER_NAME, ""));
        input.setPadding(dp(18), dp(14), dp(18), dp(14));
        new AlertDialog.Builder(this)
                .setTitle(tr("यूज़र का नाम", "Your Name"))
                .setView(input)
                .setPositiveButton(tr("सेव करें", "Save"), (d, w) -> {
                    prefs.edit().putString(Prefs.USER_NAME, input.getText().toString().trim()).apply();
                    updateProfileSummaryLabel();
                    updateProfileAvatarViews();
                    refreshStats();
                })
                .setNegativeButton(tr("रद्द करें", "Cancel"), null)
                .show();
    }

    private void showSalutationDialog() {
        String raw = prefs.getString(Prefs.USER_NAME, "").trim();
        String[] opts = raw.isEmpty()
                ? new String[]{
                        tr("नाम + जी", "Name (Direct)"),
                        tr("सर", "Sir"),
                        tr("मैडम", "Ma'am"),
                        tr("केवल नाम", "Name Only")
                }
                : new String[]{
                        raw + tr(" जी", " (Direct)"),
                        tr(raw + " सर", "Sir " + raw),
                        tr(raw + " मैडम", "Ma'am " + raw),
                        raw
                };
        int cur = prefs.getInt(Prefs.USER_SALUTATION_MODE, 0);
        new AlertDialog.Builder(this)
                .setTitle(tr("संबोधन चुनें", "Choose Salutation"))
                .setSingleChoiceItems(opts, cur, (d, which) -> {
                    prefs.edit().putInt(Prefs.USER_SALUTATION_MODE, which).apply();
                    updateProfileSummaryLabel();
                    updateProfileAvatarViews();
                    refreshStats();
                    d.dismiss();
                })
                .setNegativeButton(tr("रद्द करें", "Cancel"), null)
                .show();
    }

    private void showCustomGreetingsDialog() {
        LinearLayout box = new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setPadding(dp(20), dp(12), dp(20), dp(8));

        TextView l1 = new TextView(this);
        l1.setText(tr("चार्जर जोड़ने पर संदेश (खाली छोड़ने पर डिफ़ॉल्ट)", "Plug-in Message (blank = default)"));
        l1.setTextSize(12.5f);
        box.addView(l1);

        EditText plugEt = new EditText(this);
        plugEt.setHint(tr("जैसे: चार्जर जुड़ गया है, सुरक्षित चार्जिंग चालू", "e.g., Charger connected, safe charging started"));
        plugEt.setText(prefs.getString(Prefs.CUSTOM_PLUG_GREETING, ""));
        box.addView(plugEt);

        TextView l2 = new TextView(this);
        l2.setText(tr("चार्जर हटाने पर संदेश (खाली छोड़ने पर डिफ़ॉल्ट)", "Unplug Message (blank = default)"));
        l2.setTextSize(12.5f);
        l2.setPadding(0, dp(10), 0, 0);
        box.addView(l2);

        EditText unplugEt = new EditText(this);
        unplugEt.setHint(tr("जैसे: चार्जर हटा दिया गया है", "e.g., Charger has been disconnected"));
        unplugEt.setText(prefs.getString(Prefs.CUSTOM_UNPLUG_GREETING, ""));
        box.addView(unplugEt);

        new AlertDialog.Builder(this)
                .setTitle(tr("कस्टम चार्जिंग संदेश", "Custom Charging Messages"))
                .setView(box)
                .setPositiveButton(tr("सेव करें", "Save"), (d, w) -> {
                    prefs.edit()
                            .putString(Prefs.CUSTOM_PLUG_GREETING, plugEt.getText().toString().trim())
                            .putString(Prefs.CUSTOM_UNPLUG_GREETING, unplugEt.getText().toString().trim())
                            .apply();
                    Toast.makeText(this, tr("कस्टम संदेश सेव हो गए", "Custom messages saved"), Toast.LENGTH_SHORT).show();
                })
                .setNeutralButton(tr("डिफ़ॉल्ट रीसेट", "Reset Default"), (d, w) -> {
                    prefs.edit()
                            .putString(Prefs.CUSTOM_PLUG_GREETING, "")
                            .putString(Prefs.CUSTOM_UNPLUG_GREETING, "")
                            .apply();
                    Toast.makeText(this, tr("डिफ़ॉल्ट संदेश बहाल किए गए", "Default messages restored"), Toast.LENGTH_SHORT).show();
                })
                .setNegativeButton(tr("रद्द करें", "Cancel"), null)
                .show();
    }

    private void switchHistorySubTab(int subTab) {
        activeHistorySubTab = subTab;
        if (histChargingContainer == null || histAlertsContainer == null) return;
        histChargingContainer.setVisibility(subTab == 0 ? View.VISIBLE : View.GONE);
        histAlertsContainer.setVisibility(subTab == 1 ? View.VISIBLE : View.GONE);
        boolean isDarkModeNow = prefs.getBoolean(Prefs.DARK_MODE, false);
        int alertCnt = new ChargeHistoryStore(this).securityAlertCount();
        if (histSegChargingBtn != null) {
            histSegChargingBtn.setText(tr("चार्जिंग सेशन", "Charging Sessions"));
        setLeadingIcon(histSegChargingBtn, R.drawable.ic_ui_bolt, 15, accentPrimary);
            GradientDrawable bg0 = new GradientDrawable();
            bg0.setCornerRadius(dp(16));
            bg0.setColor(subTab == 0 ? accentPrimary : 0x00000000);
            histSegChargingBtn.setBackground(bg0);
            histSegChargingBtn.setTextColor(subTab == 0 ? (isDarkModeNow ? 0xFF000000 : 0xFFFFFFFF) : textPrimary);
        }
        if (histSegAlertsBtn != null) {
            String badge = alertCnt > 0 ? (" (" + alertCnt + ")") : "";
            histSegAlertsBtn.setText(tr("डिटेक्शन अलर्ट", "Detection Alerts") + badge);
            GradientDrawable bg1 = new GradientDrawable();
            bg1.setCornerRadius(dp(16));
            bg1.setColor(subTab == 1 ? accentPrimary : 0x00000000);
            histSegAlertsBtn.setBackground(bg1);
            histSegAlertsBtn.setTextColor(subTab == 1 ? (isDarkModeNow ? 0xFF000000 : 0xFFFFFFFF) : textPrimary);
        }
    }

    private void renderSecurityAlerts(ChargeHistoryStore store) {
        if (alertsListBox == null) return;
        alertsListBox.removeAllViews();
        java.util.List<String> rows = store.formattedSecurityAlerts(this);
        if (alertsCountLabel != null) {
            alertsCountLabel.setText(tr("कुल रिकॉर्ड किए गए अलर्ट: " + rows.size(), "Total recorded alerts: " + rows.size()));
        }
        if (rows.isEmpty()) {
            TextView empty = new TextView(this);
            empty.setText(tr("अभी तक कोई सुरक्षा या डिटेक्शन अलर्ट रिकॉर्ड नहीं हुआ है।",
                    "No security or detection alerts recorded yet."));
            empty.setTextSize(13f);
            empty.setTextColor(textSub);
            empty.setPadding(dp(4), dp(8), dp(4), dp(8));
            alertsListBox.addView(empty);
            return;
        }
        for (String r : rows) {
            TextView tv = new TextView(this);
            tv.setText(r);
            tv.setTextSize(12.5f);
            tv.setTextColor(textPrimary);
            tv.setPadding(dp(12), dp(10), dp(12), dp(10));
            GradientDrawable rowBg = new GradientDrawable();
            rowBg.setColor(bgTile);
            rowBg.setCornerRadius(dp(12));
            tv.setBackground(rowBg);
            LinearLayout.LayoutParams rlp = new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
            rlp.bottomMargin = dp(8);
            alertsListBox.addView(tv, rlp);
        }
    }

    private void updateActiveDashboard() {
        if (activeDashPillsRow == null) return;
        try {
            activeDashPillsRow.removeAllViews();
            boolean isMuted = prefs.getBoolean(Prefs.SESSION_MUTED, false);
            View mutePill = makeStatusPill(
                    isMuted ? tr("सेशन म्यूट है (टैप करें)", "Session Muted (Tap)")
                            : tr("इस सेशन को शांत करें", "Mute This Session"),
                    isMuted);
            mutePill.setOnClickListener(v -> {
                boolean nextMute = !prefs.getBoolean(Prefs.SESSION_MUTED, false);
                prefs.edit().putBoolean(Prefs.SESSION_MUTED, nextMute).apply();
                if (nextMute) {
                    VoiceAnnouncer.stopSpeaking();
                    try {
                        Intent stopI = new Intent(this, BatteryMonitorService.class);
                        stopI.setAction(BatteryMonitorService.ACTION_STOP_ALARM);
                        startService(stopI);
                    } catch (Exception ignored) {}
                }
                Toast.makeText(this,
                        nextMute ? tr("यह चार्जिंग सेशन शांत (Mute) कर दिया गया", "Alerts muted for this charging session")
                                 : tr("इस सेशन के अलर्ट फिर से चालू हो गए", "Session alerts unmuted"),
                        Toast.LENGTH_SHORT).show();
                refreshStats();
            });
            activeDashPillsRow.addView(mutePill);
            if (prefs.getBoolean(Prefs.MONITOR_ENABLED, true)) {
                activeDashPillsRow.addView(makeStatusPill(tr("टारगेट ", "Target ") + Prefs.effectiveTargetPercent(this) + "%", true));
            }
            if (prefs.getBoolean(Prefs.VOICE_ANNOUNCE_ENABLED, true)) {
                activeDashPillsRow.addView(makeStatusPill(tr("वॉइस ऑन", "Voice On"), true));
            }
            if (prefs.getBoolean(Prefs.PUBLIC_GUARD_ACTIVE, false)) {
                activeDashPillsRow.addView(makeStatusPill(tr("पब्लिक गार्ड", "Public Guard"), true));
            } else {
                if (prefs.getBoolean(Prefs.ANTITHEFT_ENABLED, false)) {
                    activeDashPillsRow.addView(makeStatusPill(tr("एंटी-थेफ्ट", "Anti-Theft"), false));
                }
                if (prefs.getBoolean(Prefs.MOTION_ALARM_ENABLED, false)) {
                    activeDashPillsRow.addView(makeStatusPill(tr("मोशन", "Motion"), false));
                }
            }
            if (prefs.getBoolean(Prefs.GUARD_ONLY_WHEN_LOCKED, true)) {
                activeDashPillsRow.addView(makeStatusPill(tr("लॉक-ओनली", "Lock-Only"), false));
            }
            if (prefs.getBoolean(Prefs.TEMP_WARNING_ENABLED, true)) {
                activeDashPillsRow.addView(makeStatusPill(tr("ओवरहीट", "Overheat"), false));
            }
            if (prefs.getBoolean(Prefs.FULL_CHARGE_ALARM, true)) {
                activeDashPillsRow.addView(makeStatusPill(tr("फुल 100%", "Full 100%"), false));
            }
            if (activeDashPillsRow.getChildCount() == 0) {
                activeDashPillsRow.addView(makeStatusPill(tr("स्टैंडबाय", "Standby"), false));
            }
        } catch (Throwable ignored) {}
    }

    private void updateMotionSensLabel() {
        if (motionSensLabel == null) return;
        int s = prefs.getInt(Prefs.MOTION_SENSITIVITY, 1);
        String txt = s == 0
                ? tr("कम (केवल फोन उठाने पर)", "Low (Only when lifted)")
                : (s == 2 ? tr("अधिक (संवेदनशील)", "High (Sensitive)")
                : tr("मध्यम (संतुलित)", "Medium (Balanced)"));
        motionSensLabel.setText(tr("मोशन सेंसिटिविटी: ", "Motion Sensitivity: ") + txt);
    }

    private void showMotionSensDialog() {
        String[] opts = new String[]{
                tr("कम (केवल फोन उठाने पर — वाइब्रेशन इग्नोर)", "Low (Only when lifted — ignores vibration)"),
                tr("मध्यम (संतुलित — अनुशंसित)", "Medium (Balanced — Recommended)"),
                tr("अधिक (हल्की हलचल पर भी)", "High (Triggers on lighter movement)")
        };
        int cur = prefs.getInt(Prefs.MOTION_SENSITIVITY, 1);
        new AlertDialog.Builder(this)
                .setTitle(tr("मोशन सेंसर सेंसिटिविटी", "Motion Sensor Sensitivity"))
                .setSingleChoiceItems(opts, cur, (d, which) -> {
                    prefs.edit().putInt(Prefs.MOTION_SENSITIVITY, which).apply();
                    updateMotionSensLabel();
                    d.dismiss();
                })
                .setNegativeButton(tr("रद्द करें", "Cancel"), null)
                .show();
    }

    private void renderIntruderLogs() {
        if (intruderLogContainer == null || intruderCountPill == null) return;
        try {
        boolean enabled = prefs.getBoolean(Prefs.INTRUDER_SELFIE_ENABLED, false);
        boolean hasPerm = IntruderSelfieManager.hasCameraPermission(this);
        List<IntruderSelfieManager.Entry> entries = IntruderSelfieManager.getEntries(this);
        String permNote = !enabled
                ? tr("स्थिति: बंद • चालू करने पर छेड़छाड़ की फोटो लोकल सेव होंगी", "Status: OFF • Enable to capture local tamper photos")
                : (hasPerm
                    ? tr("100% लोकल • गैलरी: Pictures/ChargeAlarm • कुल फोटो: " + entries.size(),
                         "100% Local • Gallery: Pictures/ChargeAlarm • Saved: " + entries.size())
                    : tr("कैमरा अनुमति आवश्यक है — टॉगल दोबारा ऑन करें", "Camera permission required — re-enable toggle"));
        intruderCountPill.setText(permNote);
        intruderCountPill.setTextColor(enabled && !hasPerm ? ACCENT_AMBER : textPrimary);
        intruderLogContainer.removeAllViews();
        if (entries.isEmpty()) {
            TextView empty = new TextView(this);
            empty.setText(tr("अभी तक कोई छेड़छाड़ फोटो दर्ज नहीं हुई है।", "No intruder photos logged yet."));
            empty.setTextSize(12.5f); empty.setTextColor(textSub);
            empty.setPadding(dp(2), dp(4), dp(2), dp(10));
            intruderLogContainer.addView(empty);
            return;
        }
        for (int i = 0; i < Math.min(entries.size(), 10); i++) {
            final IntruderSelfieManager.Entry e = entries.get(i);
            LinearLayout row = new LinearLayout(this);
            row.setOrientation(LinearLayout.HORIZONTAL);
            row.setGravity(Gravity.CENTER_VERTICAL);
            row.setPadding(dp(10), dp(8), dp(12), dp(8));
            GradientDrawable rBg = new GradientDrawable();
            rBg.setColor(bgTile); rBg.setCornerRadius(dp(16));
            row.setBackground(rBg);
            ImageView thumb = new ImageView(this);
            thumb.setScaleType(ImageView.ScaleType.CENTER_CROP);
            Bitmap bm = IntruderSelfieManager.loadScaledBitmap(e.filePath, 140);
            if (bm != null) thumb.setImageBitmap(bm);
            LinearLayout.LayoutParams tLp = new LinearLayout.LayoutParams(dp(48), dp(48));
            tLp.rightMargin = dp(12);
            row.addView(thumb, tLp);
            LinearLayout info = new LinearLayout(this);
            info.setOrientation(LinearLayout.VERTICAL);
            TextView rTv = new TextView(this);
            rTv.setText(isHi ? e.reasonHi : e.reasonEn);
            rTv.setTextSize(13f); rTv.setTypeface(Typeface.DEFAULT_BOLD); rTv.setTextColor(textPrimary);
            info.addView(rTv);
            TextView tTv = new TextView(this);
            tTv.setText(e.formattedTime());
            tTv.setTextSize(11.5f); tTv.setTextColor(textSub);
            info.addView(tTv);
            row.addView(info, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
            row.setOnClickListener(v -> showIntruderPhotoDialog(e));
            LinearLayout.LayoutParams rowLp = new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
            rowLp.bottomMargin = dp(8);
            intruderLogContainer.addView(row, rowLp);
        }
        } catch (Throwable ignored) {}
    }

    private void showIntruderPhotoDialog(IntruderSelfieManager.Entry e) {
        LinearLayout box = new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setPadding(dp(16), dp(12), dp(16), dp(8));
        ImageView full = new ImageView(this);
        full.setAdjustViewBounds(true);
        full.setScaleType(ImageView.ScaleType.FIT_CENTER);
        Bitmap bm = IntruderSelfieManager.loadScaledBitmap(e.filePath, 900);
        if (bm != null) full.setImageBitmap(bm);
        box.addView(full, new LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, dp(320)));
        TextView meta = new TextView(this);
        meta.setText((isHi ? e.reasonHi : e.reasonEn) + "\n" + e.formattedTime()
                + "\n" + tr("गैलरी में सेव्ड: Pictures/ChargeAlarm (केवल इस फोन पर लोकल)", "Saved in Gallery: Pictures/ChargeAlarm (Local only)"));
        meta.setTextSize(12.5f); meta.setPadding(0, dp(10), 0, 0);
        box.addView(meta);
        new AlertDialog.Builder(this)
                .setTitle(tr("इंट्रूडर फोटो लॉग", "Intruder Photo Log"))
                .setView(box)
                .setPositiveButton(tr("बंद करें", "Close"), null)
                .show();
    }

    private void renderIdleAndMonthlyAnalytics(ChargeHistoryStore store) {
        try {
        ChargeHistoryStore.MonthlySummary ms = store.getMonthlySummary();
        if (idleLatestVal != null) {
            idleLatestVal.setText(ms.latestIdleRate >= 0 ? String.format(Locale.US, "%.2f%%/h", ms.latestIdleRate) : "--");
            idleAvgVal.setText(ms.avgIdleRate >= 0 ? String.format(Locale.US, "%.2f%%/h", ms.avgIdleRate) : "--");
            if (ms.avgIdleRate < 0) {
                idleVerdictPill.setText(tr("स्थिति: पहला अनप्लग → प्लग-इन चक्र पूरा होते ही आइडल रेट दिखेगा",
                        "Status: Waiting for next unplug → plug-in cycle"));
                idleVerdictPill.setTextColor(textSub);
            } else if (ms.avgIdleRate <= 1.5) {
                idleVerdictPill.setText(tr("उत्कृष्ट स्टैंडबाय स्वास्थ्य (न्यूनतम: " + String.format(Locale.US, "%.2f", ms.bestIdleRate) + "%/घंटा)",
                        "Excellent Standby Health (Best: " + String.format(Locale.US, "%.2f", ms.bestIdleRate) + "%/hr)"));
                idleVerdictPill.setTextColor(ACCENT_GREEN);
            } else if (ms.avgIdleRate <= 3.5) {
                idleVerdictPill.setText(tr("सामान्य आइडल खपत (रेंज: " + String.format(Locale.US, "%.1f–%.1f", ms.bestIdleRate, ms.worstIdleRate) + "%/घंटा)",
                        "Normal Idle Drain (Range: " + String.format(Locale.US, "%.1f–%.1f", ms.bestIdleRate, ms.worstIdleRate) + "%/hr)"));
                idleVerdictPill.setTextColor(ACCENT_AMBER);
            } else {
                idleVerdictPill.setText(tr("अधिक आइडल डिस्चार्ज — बैकग्राउंड ऐप्स व नेटवर्क जांचें",
                        "High Idle Drain — Check background apps & signal"));
                idleVerdictPill.setTextColor(ACCENT_RED);
            }
            BatteryInfo cur = BatteryInfo.read(this);
            long lastUnplugMs = prefs.getLong(Prefs.LAST_UNPLUG_TIME, 0L);
            int lastUnplugPct = prefs.getInt(Prefs.LAST_UNPLUG_PCT, -1);
            if (!cur.charging && lastUnplugMs > 0L && lastUnplugPct >= 0) {
                long durMin = Math.max(1L, (System.currentTimeMillis() - lastUnplugMs) / 60000L);
                int drop = Math.max(0, lastUnplugPct - cur.percent);
                double rate = durMin >= 5 ? (drop / (durMin / 60.0)) : 0.0;
                idleLiveText.setText(tr(
                        "वर्तमान अनप्लग सेशन (" + durMin + " मिनट): " + lastUnplugPct + "% → " + cur.percent + "% (-" + drop + "% • " + String.format(Locale.US, "%.2f%%/घंटा", rate) + ")",
                        "Current unplugged session (" + durMin + "m): " + lastUnplugPct + "% → " + cur.percent + "% (-" + drop + "% • " + String.format(Locale.US, "%.2f%%/hr", rate) + ")"));
                idleLiveText.setVisibility(View.VISIBLE);
            } else {
                idleLiveText.setVisibility(View.GONE);
            }
            idleLogContainer.removeAllViews();
            List<String> idleItems = store.formattedIdleRecords(this);
            if (idleItems.isEmpty()) {
                TextView empty = new TextView(this);
                empty.setText(tr("कोई आइडल डिस्चार्ज रिकॉर्ड अभी नहीं है। चार्जर हटाने और अगली बार लगाने पर अपने आप दर्ज होगा।",
                        "No idle discharge logs yet. Recorded automatically on next unplug → plug-in."));
                empty.setTextSize(12f); empty.setTextColor(textSub);
                idleLogContainer.addView(empty);
            } else {
                for (String it : idleItems) {
                    TextView row = new TextView(this);
                    row.setText(it); row.setTextSize(12f); row.setTextColor(textPrimary);
                    row.setPadding(dp(12), dp(9), dp(12), dp(9));
                    GradientDrawable bg = new GradientDrawable();
                    bg.setColor(bgTile); bg.setCornerRadius(dp(14));
                    row.setBackground(bg);
                    LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                            LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
                    lp.bottomMargin = dp(6);
                    idleLogContainer.addView(row, lp);
                }
            }
        }
        if (monthlySessionsVal != null) {
            monthlySessionsVal.setText(ms.sessionCount + " (" + ms.avgDurationMin + "m)");
            monthlyRangeVal.setText(ms.sessionCount > 0 ? (ms.avgStartPct + "%→" + ms.avgEndPct + "%") : "--");
            monthlyTempVal.setText(ms.sessionCount > 0 ? (ms.avgPeakTempC + "°C") : "--");
            monthlyPlugVal.setText(ms.acFastCount + " / " + ms.usbCount);
            if (ms.sessionCount == 0) {
                monthlyInsightText.setText(tr(
                        "पिछले 30 दिनों का मासिक विश्लेषण तैयार होने के लिए कम से कम एक चार्जिंग सेशन पूरा करें।",
                        "Complete at least one charging session to unlock 30-day monthly habit insights."));
            } else {
                String heatNote = ms.overheatCount > 0
                        ? tr(" • " + ms.overheatCount + " बार ओवरहीट", " • " + ms.overheatCount + " overheat events")
                        : tr(" • तापमान सुरक्षित रहा", " • Thermal health stayed safe");
                monthlyInsightText.setText(tr(
                        "मासिक औसत गेन +" + ms.avgGainPct + "% प्रति सेशन रहा (" + ms.sessionCount + " सेशन, " + ms.idleCount + " आइडल चक्र)" + heatNote + "।",
                        "Monthly average gain was +" + ms.avgGainPct + "% per session (" + ms.sessionCount + " sessions, " + ms.idleCount + " idle cycles)" + heatNote + "."));
            }
        }
        } catch (Throwable ignored) {}
    }

    @Override
    public void onRequestPermissionsResult(int requestCode, String[] permissions, int[] grantResults) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults);
        if (requestCode == 102) {
            boolean granted = grantResults != null && grantResults.length > 0 && grantResults[0] == PackageManager.PERMISSION_GRANTED;
            if (!granted) {
                prefs.edit().putBoolean(Prefs.INTRUDER_SELFIE_ENABLED, false).apply();
                Toast.makeText(this, tr("इंट्रूडर सेल्फी के लिए कैमरा अनुमति आवश्यक है", "Camera permission is required for Intruder Selfie"), Toast.LENGTH_SHORT).show();
            } else {
                Toast.makeText(this, tr("इंट्रूडर सेल्फी सक्रिय हो गई है", "Intruder Selfie activated"), Toast.LENGTH_SHORT).show();
            }
            renderIntruderLogs();
        }
    }

    private void captureNavStateForRecreate() {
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
        super.recreate();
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
    protected void onResume() {
        super.onResume();
        enforceAppLockIfNeeded();
        updatePermissionButtons();
        try { syncServiceWithChargerState(); } catch (Throwable ignored) {}
        updateScheduleSummary();
        renderIntruderLogs();
        renderHistory();
        statsTicker = new Runnable() {
            @Override public void run() {
                refreshStats();
                handler.postDelayed(this, DeviceCompat.statsRefreshIntervalMs(MainActivity.this));
            }
        };
        handler.post(statsTicker);
    }

    @Override
    protected void onPause() {
        super.onPause();
        handler.removeCallbacksAndMessages(null);
        VoiceGuideManager.stop();
        if (prefs != null && prefs.getBoolean(Prefs.APP_LOCK_ENABLED, false)) {
            prefs.edit().putLong(Prefs.APP_LOCK_LAST_BG_MS, System.currentTimeMillis()).apply();
            if (prefs.getInt(Prefs.APP_LOCK_TIMEOUT_MODE, 0) == 1) {
                sessionAppUnlocked = false;
                prefs.edit().putBoolean(Prefs.APP_LOCK_UNLOCKED_UNTIL_SCREEN_OFF, false).apply();
            }
        }
    }

    private String formatMins(int m) {
        if (m >= 60) {
            int h = m / 60, r = m % 60;
            return isHi ? (h + " घं " + r + " मि") : (h + "h " + r + "m");
        }
        return isHi ? ("~" + m + " मिनट") : ("~" + m + " min");
    }

    private void refreshStats() {
        BatteryInfo b = BatteryInfo.read(this);
        int target = Prefs.effectiveTargetPercent(this);
        int etaTarget = b.estimatedMinutesToTarget(target);
        int etaFull = b.estimatedMinutesToTarget(100);

        String schedTag = Prefs.isInScheduleWindow(this) ? "" : "";
        String sub = b.charging ? (tr("टारगेट: ", "Target: ") + target + "%" + schedTag) : (prefs.getBoolean(Prefs.DEVELOPER_OPTIONS_ENABLED, false) ? tr("ज़ीरो-रैम आइडल", "Zero-RAM Idle") : tr("चार्जर नहीं लगा", "Not Charging"));
        gaugeView.update(b.percent, target, b.charging, sub);
        updateActiveDashboard();

        // Update Dual ETA Pills (Target % AND 100% Full!)
        etaTargetLbl.setText(tr("टारगेट (" + target + "%) तक", "To Target (" + target + "%)"));
        if (!b.charging) {
            etaTargetVal.setText(tr("चार्जर जोड़ें", "Plug In"));
        } else if (b.percent >= target) {
            etaTargetVal.setText(tr("✓ पूरा हो गया", "✓ Reached"));
        } else {
            etaTargetVal.setText(etaTarget > 0 ? formatMins(etaTarget) : tr("गणना जारी...", "Calculating..."));
        }

        etaFullLbl.setText(tr("फुल (100%) तक", "To Full (100%)"));
        if (!b.charging) {
            etaFullVal.setText("--");
        } else if (b.percent >= 100) {
            etaFullVal.setText(tr("✓ 100% फुल", "✓ 100% Full"));
        } else {
            etaFullVal.setText(etaFull > 0 ? formatMins(etaFull) : tr("गणना जारी...", "Calculating..."));
        }

        // Fast Charging Detector Live Banner
        if (speedBanner != null) {
            boolean inSafetySub = (currentTabId == R.id.nav_safety && activeSubPageCloseAction != null);
            if (!inSafetySub && prefs.getBoolean(Prefs.FAST_CHARGE_DETECTOR_ENABLED, true)) {
                { if (speedBanner != null) speedBanner.setVisibility(View.VISIBLE); }
                GradientDrawable sbg = new GradientDrawable();
                sbg.setCornerRadius(dp(20));
                if (!b.charging) {
                    sbg.setColor(bgTile);
                    sbg.setStroke(dp(1), strokeClr);
                    { if (speedBanner != null) speedBanner.setText(tr("फास्ट चार्जिंग डिटेक्टर तैयार — चार्जर जोड़ें", "Fast Charging Detector Ready")); }
                    { if (speedBanner != null) speedBanner.setTextColor(textSub); }
                } else if (b.wattageW >= 25.0) {
                    sbg.setColor(0x2610B981);
                    sbg.setStroke(dp(1), ACCENT_GREEN);
                    { if (speedBanner != null) speedBanner.setText(tr("सुपर फास्ट चार्जिंग", "Super Fast Charging")
                            + String.format(Locale.US, " (%.1f W)", b.wattageW)); }
                    { if (speedBanner != null) speedBanner.setTextColor(ACCENT_GREEN); }
                } else if (b.wattageW >= 12.0 || b.currentNowMa >= 2200) {
                    sbg.setColor(primaryContainer);
                    { if (speedBanner != null) speedBanner.setText(tr("फास्ट चार्जिंग चालू है", "Fast Charging")
                            + String.format(Locale.US, " (%.1f W)", b.wattageW)); }
                    { if (speedBanner != null) speedBanner.setTextColor(onPrimaryContainer); }
                } else if (b.wattageW >= 5.0 || b.currentNowMa >= 900) {
                    sbg.setColor(0x26F59E0B);
                    sbg.setStroke(dp(1), ACCENT_AMBER);
                    { if (speedBanner != null) speedBanner.setText(tr("● सामान्य चार्जिंग", "● Normal Charging")
                            + String.format(Locale.US, " (%.1f W)", b.wattageW)); }
                    { if (speedBanner != null) speedBanner.setTextColor(ACCENT_AMBER); }
                } else {
                    sbg.setColor(0x26EF4444);
                    sbg.setStroke(dp(1), ACCENT_RED);
                    { if (speedBanner != null) speedBanner.setText(tr("धीमी चार्जिंग — कृपया केबल/एडॉप्टर जाँचें", "Slow Charging — Check Cable")); }
                    { if (speedBanner != null) speedBanner.setTextColor(ACCENT_RED); }
                }
                { if (speedBanner != null) speedBanner.setBackground(sbg); }
            } else {
                { if (speedBanner != null) speedBanner.setVisibility(View.GONE); }
            }
        }

        boolean active = prefs.getBoolean(Prefs.SERVICE_RUNNING, false) && b.charging;
        GradientDrawable pillBg = new GradientDrawable();
        pillBg.setCornerRadius(dp(20));
        pillBg.setColor(active ? 0x2610B981 : bgTile);
        pillBg.setStroke(dp(1), active ? ACCENT_GREEN : strokeClr);
        if (statusPill != null) {
        statusPill.setBackground(pillBg);
        boolean devModePill = prefs.getBoolean(Prefs.DEVELOPER_OPTIONS_ENABLED, false);
        if (devModePill) {
            { if (statusPill != null) statusPill.setText(active ? "" : "0R"); }
            { if (statusPill != null) statusPill.setTextColor(active ? ACCENT_GREEN : textSub); }
        }
        } else {
            { if (statusPill != null) statusPill.setText(active ? "" : "●"); }
            { if (statusPill != null) statusPill.setTextColor(active ? ACCENT_GREEN : textSub); }
        }
        { if (statusPill != null) statusPill.setTextColor(active ? ACCENT_GREEN : textSub); }

        if (ramStatusText != null) {
            ramStatusText.setText(active
                    ? tr("● चार्जर कनेक्ट: मॉनिटरिंग चालू है", "● Charger Connected: Monitoring Active")
                    : tr("✓ अनप्लग: बैकग्राउंड सर्विस बंद (0 RAM)", "✓ Unplugged: Background Service STOPPED (0 RAM)"));
            ramStatusText.setTextColor(active ? accentPrimary : ACCENT_GREEN);
        }

        tempVal.setText(prefs.getBoolean(Prefs.TEMP_UNIT_FAHRENHEIT, false) ? String.format(Locale.US, "%.1f°F", (b.temperatureExactC * 9.0 / 5.0) + 32.0) : String.format(Locale.US, "%.1f°C", b.temperatureExactC));
        tempSub.setText(b.tempBadge());
        tempSub.setTextColor(b.temperatureExactC >= 43 ? ACCENT_RED : (b.temperatureExactC >= 37 ? ACCENT_AMBER : ACCENT_GREEN));

        powerVal.setText(b.wattageW > 0.1 ? String.format(Locale.US, "%.1f W", b.wattageW) : (b.currentNowMa + " mA"));
        powerSub.setText(b.speedLabel());

        voltVal.setText(prefs.getBoolean(Prefs.MONITOR_SHOW_MV, false) ? (b.voltageMv + " mV") : String.format(Locale.US, "%.2f V", b.voltageMv / 1000.0));
        voltSub.setText(b.plugText());

        healthVal.setText(b.healthText());
        int customMah = prefs.getInt(Prefs.CUSTOM_DESIGN_MAH, 0);
        int estCap = customMah > 0 ? customMah : b.estimatedFullCapacityMah();
        healthSub.setText(estCap > 0 ? ("~" + estCap + " mAh") : "Optimal");
        healthSub.setTextColor("Good".equals(b.healthText()) ? ACCENT_GREEN : ACCENT_AMBER);

        if (capacityText != null) {
            capacityText.setText(estCap > 0
                    ? (tr("अनुमानित क्षमता: ~", "Estimated Capacity: ~") + estCap + " mAh\n"
                    + tr("हेल्थ: ", "Health: ") + b.healthText() + " • " + String.format(Locale.US, "%.1f°C", b.temperatureExactC))
                    : (tr("हेल्थ: ", "Health: ") + b.healthText() + " • " + tr("क्षमता मापने के लिए चार्जर लगाएं।", "Plug in charger to estimate mAh.")));
        }
    }

    private void updatePermissionButtons() {
        boolean permSnoozed = System.currentTimeMillis() < prefs.getLong(Prefs.DISMISS_PERM_UNTIL, 0L);
        int autoMode = prefs.getInt(Prefs.AUTO_OPEN_MODE, 0);
        if (overlayBtn != null) {
            boolean needOverlay = (autoMode != 2) && !PowerReceiver.canAutoLaunch(this);
            overlayBtn.setVisibility((needOverlay && !permSnoozed) ? View.VISIBLE : View.GONE);
            if (PowerReceiver.canAutoLaunch(this)) {
                overlayBtn.setText(tr("✓ ऑटो-ओपन परमिशन चालू है", "✓ Auto-Open on Plug-in Ready"));
                overlayBtn.setTextColor(ACCENT_GREEN);
            } else {
                overlayBtn.setText(tr("ऑटो-ओपन परमिशन चालू करें (ज़रूरी)", "Enable Auto-Open Permission (Recommended)"));
                overlayBtn.setTextColor(ACCENT_AMBER);
            }
        }
        if (battOptBtn != null) {
            PowerManager pm = (PowerManager) getSystemService(POWER_SERVICE);
            boolean exempted = pm != null && pm.isIgnoringBatteryOptimizations(getPackageName());
            battOptBtn.setVisibility((!exempted && !permSnoozed) ? View.VISIBLE : View.GONE);
            if (exempted) {
                battOptBtn.setText(tr("✓ बैटरी ऑप्टिमाइज़ेशन बंद है", "✓ Battery Optimization Exempted"));
                battOptBtn.setTextColor(ACCENT_GREEN);
            } else {
                battOptBtn.setText(tr("बैटरी ऑप्टिमाइज़ेशन बंद करें", "Disable Battery Optimization"));
                battOptBtn.setTextColor(textPrimary);
            }
        }
    }

    private int clamp(int v, int min, int max) {
        return Math.max(min, Math.min(max, v));
    }

    private void askNotificationPermission() {
        if (Build.VERSION.SDK_INT >= 33 &&
                ActivityCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS)
                        != PackageManager.PERMISSION_GRANTED) {
            ActivityCompat.requestPermissions(this,
                    new String[]{Manifest.permission.POST_NOTIFICATIONS}, 101);
        }
    }

    private void syncServiceWithChargerState() {
        if (BatteryInfo.read(this).charging) {
            Intent i = new Intent(this, BatteryMonitorService.class);
            i.setAction(BatteryMonitorService.ACTION_START);
            ContextCompat.startForegroundService(this, i);
        } else {
            stopService(new Intent(this, BatteryMonitorService.class));
            prefs.edit().putBoolean(Prefs.SERVICE_RUNNING, false).apply();
            ChargerTriggerJobService.schedule(this);
        }
    }

    private void openOverlaySettings() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            try {
                Intent i = new Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                        Uri.parse("package:" + getPackageName()));
                startActivity(i);
            } catch (Exception ignored) {}
        }
    }

    private void openBatterySettings() {
        try {
            PowerManager pm = (PowerManager) getSystemService(Context.POWER_SERVICE);
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && pm != null && pm.isIgnoringBatteryOptimizations(getPackageName())) {
                Toast.makeText(this, tr("बैटरी ऑप्टिमाइज़ेशन पहले से बंद है", "Battery optimization is already disabled"), Toast.LENGTH_SHORT).show();
                return;
            }
        } catch (Exception ignored) {}
        try {
            Intent i = new Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS);
            i.setData(Uri.parse("package:" + getPackageName()));
            startActivity(i);
        } catch (Exception e) {
            startActivity(new Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS));
        }
    }

    private void openNotificationSettings() {
        try {
            Intent i = new Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS);
            i.putExtra(Settings.EXTRA_APP_PACKAGE, getPackageName());
            startActivity(i);
        } catch (Exception ignored) {}
    }

    // =========================================================================
    // UNIVERSAL CROSS-LANGUAGE SETTINGS SEARCH (v24.0)
    // =========================================================================
    private void buildSearchOverlay() {
        searchOverlay = new LinearLayout(this);
        searchOverlay.setOrientation(LinearLayout.VERTICAL);
        searchOverlay.setBackgroundColor(bgMain);
        searchOverlay.setVisibility(View.GONE);
        searchOverlay.setClickable(true);
        searchOverlay.setZ(dp(40));

        LinearLayout searchBar = new LinearLayout(this);
        searchBar.setOrientation(LinearLayout.HORIZONTAL);
        searchBar.setGravity(Gravity.CENTER_VERTICAL);
        searchBar.setPadding(dp(8), dp(6), dp(8), dp(6));
        GradientDrawable sbBg = new GradientDrawable();
        sbBg.setColor(bgCard);
        sbBg.setCornerRadius(dp(24));
        sbBg.setStroke(dp(1), strokeClr);
        searchBar.setBackground(sbBg);
        LinearLayout.LayoutParams sbLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        sbLp.setMargins(dp(14), dp(10), dp(14), dp(8));

        ImageView backBtn = new ImageView(this);
        backBtn.setImageResource(R.drawable.ic_ui_back);
        backBtn.setColorFilter(textPrimary);
        backBtn.setPadding(dp(8), dp(8), dp(8), dp(8));
        backBtn.setOnClickListener(v -> closeSearchOverlay());
        searchBar.addView(backBtn, new LinearLayout.LayoutParams(dp(38), dp(38)));

        searchInputBox = new EditText(this);
        searchInputBox.setHint(tr("सेटिंग्स खोजें (हिंदी, English या Hinglish)...",
                "Search settings (English, Hindi or Hinglish)..."));
        searchInputBox.setHintTextColor(textSub);
        searchInputBox.setTextColor(textPrimary);
        searchInputBox.setTextSize(14.5f);
        searchInputBox.setBackground(null);
        searchInputBox.setSingleLine(true);
        searchInputBox.setImeOptions(android.view.inputmethod.EditorInfo.IME_ACTION_SEARCH);
        searchInputBox.setPadding(dp(6), dp(6), dp(6), dp(6));
        searchBar.addView(searchInputBox, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

        ImageView clearBtn = new ImageView(this);
        clearBtn.setImageResource(R.drawable.ic_ui_close);
        clearBtn.setColorFilter(textSub);
        clearBtn.setPadding(dp(8), dp(8), dp(8), dp(8));
        clearBtn.setVisibility(View.GONE);
        clearBtn.setOnClickListener(v -> searchInputBox.setText(""));
        searchBar.addView(clearBtn, new LinearLayout.LayoutParams(dp(36), dp(36)));

        searchOverlay.addView(searchBar, sbLp);

        ScrollView sv = new ScrollView(this);
        sv.setClipToPadding(false);
        LinearLayout body = new LinearLayout(this);
        body.setOrientation(LinearLayout.VERTICAL);
        body.setPadding(dp(14), dp(4), dp(14), dp(28));

        searchQuickChipsCol = new LinearLayout(this);
        searchQuickChipsCol.setOrientation(LinearLayout.VERTICAL);
        TextView qTitle = new TextView(this);
        qTitle.setText(tr("त्वरित सुझाव (Quick Suggestions)", "Quick Suggestions"));
        qTitle.setTextSize(12f);
        qTitle.setTypeface(Typeface.DEFAULT_BOLD);
        qTitle.setTextColor(textSub);
        qTitle.setPadding(dp(4), dp(4), dp(4), dp(8));
        searchQuickChipsCol.addView(qTitle);

        String[][] quickItems = new String[][]{
                {tr("टारगेट", "Target"), "target"},
                {tr("वॉल्यूम / आवाज़", "Volume"), "volume"},
                {"DND", "dnd"},
                {tr("ऐप लॉक", "App Lock"), "app lock"},
                {tr("थीम / डार्क मोड", "Theme"), "theme"},
                {tr("कॉल साइलेंट", "Call Silent"), "call"},
                {tr("बैकअप / Drive", "Backup"), "backup"},
                {tr("ओवरहीट / तापमान", "Temperature"), "heat"},
                {tr("एंटी-थेफ्ट / सेल्फी", "Anti-Theft"), "theft"},
        };

        LinearLayout chipRow = null;
        for (int i = 0; i < quickItems.length; i++) {
            if (i % 3 == 0) {
                chipRow = new LinearLayout(this);
                chipRow.setOrientation(LinearLayout.HORIZONTAL);
                LinearLayout.LayoutParams crLp = new LinearLayout.LayoutParams(
                        LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
                crLp.bottomMargin = dp(8);
                searchQuickChipsCol.addView(chipRow, crLp);
            }
            final String qWord = quickItems[i][1];
            TextView chip = makeQuickChip(quickItems[i][0], v -> {
                searchInputBox.setText(qWord);
                searchInputBox.setSelection(qWord.length());
            });
            chip.setTextSize(12f);
            chip.setPadding(dp(12), dp(8), dp(12), dp(8));
            chipRow.addView(chip);
        }
        body.addView(searchQuickChipsCol);

        searchResultsCol = new LinearLayout(this);
        searchResultsCol.setOrientation(LinearLayout.VERTICAL);
        body.addView(searchResultsCol);

        sv.addView(body);
        searchOverlay.addView(sv, new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, 0, 1f));

        searchInputBox.addTextChangedListener(new android.text.TextWatcher() {
            @Override public void beforeTextChanged(CharSequence s, int start, int count, int after) {}
            @Override public void onTextChanged(CharSequence s, int start, int before, int count) {}
            @Override public void afterTextChanged(android.text.Editable s) {
                String q = s != null ? s.toString() : "";
                clearBtn.setVisibility(q.trim().isEmpty() ? View.GONE : View.VISIBLE);
                renderSearchResults(q);
            }
        });
    }

    private void openSearchOverlay() {
        if (searchOverlay == null) return;
        searchOverlay.setVisibility(View.VISIBLE);
        searchOverlay.setAlpha(0f);
        searchOverlay.animate().alpha(1f).setDuration(140).start();
        renderSearchResults(searchInputBox != null ? searchInputBox.getText().toString() : "");
        if (searchInputBox != null) {
            searchInputBox.requestFocus();
            searchInputBox.postDelayed(() -> {
                try {
                    android.view.inputmethod.InputMethodManager imm =
                            (android.view.inputmethod.InputMethodManager) getSystemService(Context.INPUT_METHOD_SERVICE);
                    if (imm != null) imm.showSoftInput(searchInputBox, android.view.inputmethod.InputMethodManager.SHOW_IMPLICIT);
                } catch (Throwable ignored) {}
            }, 60);
        }
    }

    private void closeSearchOverlay() {
        if (searchOverlay == null) return;
        try {
            android.view.inputmethod.InputMethodManager imm =
                    (android.view.inputmethod.InputMethodManager) getSystemService(Context.INPUT_METHOD_SERVICE);
            if (imm != null && searchInputBox != null) {
                imm.hideSoftInputFromWindow(searchInputBox.getWindowToken(), 0);
            }
        } catch (Throwable ignored) {}
        searchOverlay.setVisibility(View.GONE);
    }

    private void renderSearchResults(String rawQuery) {
        if (searchResultsCol == null || searchQuickChipsCol == null) return;
        searchResultsCol.removeAllViews();
        String q = rawQuery != null ? rawQuery.trim() : "";
        if (q.isEmpty()) {
            searchQuickChipsCol.setVisibility(View.VISIBLE);
            return;
        }
        searchQuickChipsCol.setVisibility(View.GONE);
        java.util.List<SettingsSearchEngine.SearchEntry> matches = SettingsSearchEngine.search(searchIndex, q);
        if (matches.isEmpty()) {
            TextView empty = new TextView(this);
            empty.setText(tr("कोई सेटिंग नहीं मिली — कोई अन्य शब्द या आसान कीवर्ड लिखकर देखें",
                    "No matching settings found — try another keyword"));
            empty.setTextSize(13.5f);
            empty.setTextColor(textSub);
            empty.setGravity(Gravity.CENTER);
            empty.setPadding(dp(16), dp(36), dp(16), dp(16));
            searchResultsCol.addView(empty);
            return;
        }
        for (SettingsSearchEngine.SearchEntry entry : matches) {
            LinearLayout card = addCard(searchResultsCol, dp(14), dp(12), dp(10));
            TextView pathTv = new TextView(this);
            pathTv.setText(entry.breadcrumb);
            pathTv.setTextSize(10.5f);
            pathTv.setTypeface(Typeface.DEFAULT_BOLD);
            pathTv.setTextColor(accentPrimary);
            card.addView(pathTv);

            TextView titleTv = new TextView(this);
            titleTv.setText(entry.title);
            titleTv.setTextSize(15f);
            titleTv.setTypeface(Typeface.DEFAULT_BOLD);
            titleTv.setTextColor(textPrimary);
            titleTv.setPadding(0, dp(2), 0, 0);
            card.addView(titleTv);

            if (entry.subtitle != null && !entry.subtitle.isEmpty()) {
                TextView subTv = new TextView(this);
                subTv.setText(entry.subtitle);
                subTv.setTextSize(12f);
                subTv.setTextColor(textSub);
                subTv.setPadding(0, dp(2), 0, 0);
                card.addView(subTv);
            }
            card.setClickable(true);
            card.setFocusable(true);
            card.setOnClickListener(v -> jumpToSearchEntry(entry));
        }
    }

    private void jumpToSearchEntry(SettingsSearchEngine.SearchEntry entry) {
        closeSearchOverlay();
        if (entry.tabId == R.id.nav_settings) {
            if (currentTabId != R.id.nav_settings) openSettingsTab();
        } else if (bottomNavView != null && currentTabId != entry.tabId) {
            bottomNavView.setSelectedItemId(entry.tabId);
        }
        if (entry.subSectionKey != null) {
            Runnable opener = subSectionOpeners.get(entry.subSectionKey);
            if (opener != null) opener.run();
        } else if (activeSubPageCloseAction != null) {
            activeSubPageCloseAction.run();
        }
        if (entry.advContent != null && entry.advContent.getVisibility() != View.VISIBLE) {
            entry.advContent.setVisibility(View.VISIBLE);
            if (entry.advToggle != null) {
                entry.advToggle.setText(tr("एडवांस सेटिंग्स  ▴", "Advanced Settings  ▴"));
            }
        }
        final ScrollView sv = tabScrollViews.get(entry.tabId);
        if (sv != null && entry.targetView != null) {
            sv.postDelayed(() -> {
                try {
                    android.graphics.Rect rect = new android.graphics.Rect();
                    entry.targetView.getDrawingRect(rect);
                    sv.offsetDescendantRectToMyCoords(entry.targetView, rect);
                    int targetY = Math.max(0, rect.top - dp(40));
                    sv.smoothScrollTo(0, targetY);
                    highlightTargetView(entry.targetView);
                } catch (Throwable ignored) {}
            }, 140);
        }
    }

    private void highlightTargetView(View target) {
        if (target == null) return;
        try {
            final android.graphics.drawable.Drawable origBg = target.getBackground();
            GradientDrawable glow = new GradientDrawable();
            glow.setCornerRadius(dp(14));
            glow.setColor(primaryContainer);
            glow.setStroke(dp(2), accentPrimary);
            target.setBackground(glow);
            target.postDelayed(() -> {
                try {
                    target.setBackground(origBg);
                } catch (Throwable ignored) {}
            }, 1600);
        } catch (Throwable ignored) {}
    }

    private void indexAllSettings() {
        searchIndex.clear();
        indexTabTree(tabMonitor, R.id.nav_monitor, tr("मॉनिटर", "Monitor"));
        indexTabTree(tabAlarms, R.id.nav_alarms, tr("अलार्म", "Alarms"));
        indexTabTree(tabSafety, R.id.nav_safety, tr("सुरक्षा", "Safety"));
        indexTabTree(tabHistory, R.id.nav_history, tr("हिस्ट्री", "History"));
        indexTabTree(tabSettings, R.id.nav_settings, tr("प्रोफ़ाइल और सेटिंग्स", "Profile & Settings"));
    }

    private void indexTabTree(View root, int tabId, String tabName) {
        if (root == null) return;
        walkAndIndex(root, tabId, tabName, null, null, null, null);
    }

    private void walkAndIndex(View v, int tabId, String tabName, String subSecKey, String subSecTitle,
                              LinearLayout advContent, TextView advToggle) {
        if (v == null) return;

        String curSubKey = subSecKey;
        String curSubTitle = subSecTitle;
        LinearLayout cardInner = findCollapsibleInner(v);
        if (cardInner != null) {
            View hdr = cardInner.getChildAt(0);
            String title = extractCardTitle(hdr);
            if (!title.isEmpty()) {
                curSubTitle = title;
                if (cardInner.getTag() instanceof String && ((String) cardInner.getTag()).startsWith(tabId + "::")) {
                    curSubKey = (String) cardInner.getTag();
                } else if (v.getTag() instanceof String && ((String) v.getTag()).startsWith(tabId + "::")) {
                    curSubKey = (String) v.getTag();
                }
                String extra = SettingsSearchEngine.extraKeywordsFor(null, title, "");
                searchIndex.add(new SettingsSearchEngine.SearchEntry(
                        title,
                        tr("सेक्शन खोलें", "Open section"),
                        tabName,
                        title + " " + tabName + " " + extra,
                        tabId, curSubKey, null, null, v, true
                ));
            }
        }

        LinearLayout curAdvContent = advContent;
        TextView curAdvToggle = advToggle;
        if (v instanceof LinearLayout && v.getTag() instanceof TextView) {
            curAdvContent = (LinearLayout) v;
            curAdvToggle = (TextView) v.getTag();
        }

        if (v.getTag() instanceof String[]) {
            String[] meta = (String[]) v.getTag();
            if (meta.length >= 4 && "SEARCH_ITEM".equals(meta[0])) {
                String title = meta[1];
                String sub = meta[2];
                String prefKey = meta[3];
                StringBuilder path = new StringBuilder(tabName);
                if (curSubTitle != null && !curSubTitle.isEmpty()) path.append(" > ").append(curSubTitle);
                if (curAdvContent != null) path.append(" > ").append(tr("एडवांस सेटिंग्स", "Advanced Settings"));
                String extra = SettingsSearchEngine.extraKeywordsFor(prefKey, title, sub);
                searchIndex.add(new SettingsSearchEngine.SearchEntry(
                        title, sub, path.toString(),
                        title + " " + sub + " " + path + " " + extra,
                        tabId, curSubKey, curAdvContent, curAdvToggle, v, false
                ));
            }
        } else if (v instanceof MaterialButton) {
            CharSequence txt = ((MaterialButton) v).getText();
            if (txt != null && txt.length() > 1) {
                String title = txt.toString().trim();
                StringBuilder path = new StringBuilder(tabName);
                if (curSubTitle != null && !curSubTitle.isEmpty()) path.append(" > ").append(curSubTitle);
                if (curAdvContent != null) path.append(" > ").append(tr("एडवांस सेटिंग्स", "Advanced Settings"));
                String extra = SettingsSearchEngine.extraKeywordsFor(null, title, "");
                searchIndex.add(new SettingsSearchEngine.SearchEntry(
                        title, tr("बटन / विकल्प", "Action / Option"), path.toString(),
                        title + " " + path + " " + extra,
                        tabId, curSubKey, curAdvContent, curAdvToggle, v, false
                ));
            }
        }

        if (v instanceof android.view.ViewGroup) {
            android.view.ViewGroup vg = (android.view.ViewGroup) v;
            for (int i = 0; i < vg.getChildCount(); i++) {
                walkAndIndex(vg.getChildAt(i), tabId, tabName, curSubKey, curSubTitle, curAdvContent, curAdvToggle);
            }
        }
    }

}

