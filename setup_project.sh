#!/usr/bin/env bash
set -euo pipefail

echo "=== Applying ChargeAlarm v23.0 Compile Fix (onSaveInstanceState merge & savedInstanceState scope) ==="

python3 - << 'PYEOF'
ma_path = "app/src/main/java/com/chargealarm/app/MainActivity.java"
with open(ma_path, "r", encoding="utf-8") as f:
    ma = f.read()

old_top_save = """    @Override
    protected void onSaveInstanceState(Bundle outState) {
        super.onSaveInstanceState(outState);
        outState.putInt("active_tab_id", currentTabId);
    }

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        if (savedInstanceState != null) {
            currentTabId = savedInstanceState.getInt("active_tab_id", R.id.nav_monitor);
        }"""

new_top_save = """    @Override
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
        }"""

assert old_top_save in ma, "Top onSaveInstanceState/onCreate anchor not found"
ma = ma.replace(old_top_save, new_top_save, 1)

dup_save = """    @Override
    protected void onSaveInstanceState(Bundle outState) {
        captureNavStateForRecreate();
        outState.putInt("nav_saved_tab_id", savedTabId);
        if (savedSubSectionKey != null) {
            outState.putString("nav_saved_sub_key", savedSubSectionKey);
            outState.putInt("nav_saved_sub_scroll_y", savedSubPageScrollY);
        }
            super.onSaveInstanceState(outState);
    }

"""
assert dup_save in ma, "Duplicate onSaveInstanceState anchor not found"
ma = ma.replace(dup_save, "", 1)

bad_scope = """        if (savedInstanceState != null) {
                savedTabId = savedInstanceState.getInt("nav_saved_tab_id", savedTabId);
                if (savedInstanceState.containsKey("nav_saved_sub_key")) {
                    savedSubSectionKey = savedInstanceState.getString("nav_saved_sub_key", savedSubSectionKey);
                    savedSubPageScrollY = savedInstanceState.getInt("nav_saved_sub_scroll_y", savedSubPageScrollY);
                }
            }
            currentTabId = savedTabId;"""

assert bad_scope in ma, "Out-of-scope savedInstanceState block not found"
ma = ma.replace(bad_scope, "        currentTabId = savedTabId;", 1)

with open(ma_path, "w", encoding="utf-8") as f:
    f.write(ma)
print("OK: MainActivity.java compile fix applied cleanly")
PYEOF
