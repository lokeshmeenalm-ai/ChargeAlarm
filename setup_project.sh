#!/usr/bin/env bash
set -euo pipefail
python3 - << 'PYEOF'
import re
ma_path = "app/src/main/java/com/chargealarm/app/MainActivity.java"
with open(ma_path, "r", encoding="utf-8") as f:
    ma = f.read()

ma, n1 = re.subn(
    r'@Override\s+protected void onSaveInstanceState\(Bundle outState\)\s*\{\s*super\.onSaveInstanceState\(outState\);\s*outState\.putInt\("active_tab_id", currentTabId\);\s*\}\s*@Override\s+protected void onCreate\(Bundle savedInstanceState\)\s*\{\s*if \(savedInstanceState != null\)\s*\{\s*currentTabId = savedInstanceState\.getInt\("active_tab_id", R\.id\.nav_monitor\);\s*\}',
    '''@Override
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
        }''',
    ma, count=1
)
assert n1 == 1, f"n1={n1}"

ma, n2 = re.subn(
    r'@Override\s+protected void onSaveInstanceState\(Bundle outState\)\s*\{\s*captureNavStateForRecreate\(\);\s*outState\.putInt\("nav_saved_tab_id", savedTabId\);\s*if \(savedSubSectionKey != null\)\s*\{\s*outState\.putString\("nav_saved_sub_key", savedSubSectionKey\);\s*outState\.putInt\("nav_saved_sub_scroll_y", savedSubPageScrollY\);\s*\}\s*super\.onSaveInstanceState\(outState\);\s*\}',
    '',
    ma, count=1
)
assert n2 == 1, f"n2={n2}"

ma, n3 = re.subn(
    r'if \(savedInstanceState != null\)\s*\{\s*savedTabId = savedInstanceState\.getInt\("nav_saved_tab_id", savedTabId\);\s*if \(savedInstanceState\.containsKey\("nav_saved_sub_key"\)\)\s*\{\s*savedSubSectionKey = savedInstanceState\.getString\("nav_saved_sub_key", savedSubSectionKey\);\s*savedSubPageScrollY = savedInstanceState\.getInt\("nav_saved_sub_scroll_y", savedSubPageScrollY\);\s*\}\s*\}',
    '',
    ma, count=1
)
assert n3 == 1, f"n3={n3}"

with open(ma_path, "w", encoding="utf-8") as f:
    f.write(ma)
print("OK: MainActivity.java fixed cleanly")
PYEOF
