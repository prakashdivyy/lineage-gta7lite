#!/usr/bin/env python3
"""
Applies Samsung Sem* IMS framework shims to LineageOS 21 frameworks/base.

1. Copies the 8 Samsung Sem* Java shim classes into frameworks/base/core/java/
2. Injects the 8 .sem*() wrapper methods into TelephonyManager.java and AudioManager.java
   required by stock com.sec.imsservice (SM-T225 / T225XXSBEYE4).
"""

import os
import shutil
import sys

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
SHIMS_SRC = os.path.join(SCRIPT_DIR, "samsung_shims")

TELEPHONY_SNIPPET = """
    // --- Samsung IMS (SM-T225 / gta7lite) Sem* compatibility shims ---
    /** @hide */
    public static String semGetTelephonyProperty(int phoneId, String property, String defaultVal) {
        return getTelephonyProperty(phoneId, property, defaultVal);
    }

    /** @hide */
    public ServiceState semGetServiceState(int phoneId) {
        int[] subIds = SubscriptionManager.getSubId(phoneId);
        if (subIds != null && subIds.length > 0) {
            return createForSubscriptionId(subIds[0]).getServiceState();
        }
        return getServiceState();
    }

    /** @hide */
    public int semGetDataState(int subId) {
        return createForSubscriptionId(subId).getDataState();
    }

    /** @hide */
    public int semGetDataServiceState(int subId) {
        ServiceState ss = createForSubscriptionId(subId).getServiceState();
        return ss != null ? ss.getDataRegistrationState() : ServiceState.STATE_OUT_OF_SERVICE;
    }

    /** @hide */
    public boolean semIsVoNrEnabled() {
        return false; // SM-T225 is 4G LTE only
    }

    /** @hide */
    public boolean semIsVoNrEnabled(int phoneId) {
        return false; // SM-T225 is 4G LTE only
    }

    /** @hide */
    public void semSetNrMode(int phoneId, int mode) {
        // No-op on 4G LTE device
    }

    /** @hide */
    public boolean semSetNrMode(int phoneId, int mode, boolean isNr) {
        return false; // No-op on 4G LTE device
    }

    /** @hide */
    public int semGetNrMode(int phoneId) {
        return 0; // 4G LTE only
    }

    /** @hide */
    public String getGroupIdLevel1(int subId) {
        return createForSubscriptionId(subId).getGroupIdLevel1();
    }

    /** @hide */
    public String getGroupIdLevel2(int subId) {
        return "";
    }

    /** @hide */
    public java.util.List<CellInfo> getAllCellInfoBySubId(int subId) {
        return createForSubscriptionId(subId).getAllCellInfo();
    }
    // --- End Samsung IMS shims ---
"""

AUDIO_SNIPPET = """
    // --- Samsung IMS (SM-T225 / gta7lite) Sem* compatibility shim ---
    /** @hide */
    public void semSetVolume(int streamType, int index, int flags, int device) {
        setStreamVolume(streamType, index, flags);
    }
    // --- End Samsung IMS shim ---
"""


BUILD_VERSION_SNIPPET = """
        /** @hide Samsung One UI SEM_INT compatibility shim */
        public static final int SEM_INT = 3401;
"""

SERVICESTATE_SNIPPET = """
    // --- Samsung IMS (SM-T225 / gta7lite) compatibility shims ---
    /** @hide */
    public boolean isPsOnlyReg() {
        return getDataRegState() == STATE_IN_SERVICE && getVoiceRegState() != STATE_IN_SERVICE;
    }

    /** @hide */
    public int getMobileDataRegState() {
        return getDataRegState();
    }

    /** @hide */
    public int getSnapshotStatus() {
        return 0;
    }
    // --- End Samsung IMS shims ---
"""

BARRINGINFO_SNIPPET = """
    // --- Samsung IMS (SM-T225 / gta7lite) compatibility shim ---
    /** @hide */
    public CellIdentity getCellIdentity() {
        return null;
    }
    // --- End Samsung IMS shim ---
"""

IMSCALLPROFILE_SNIPPET = """
    // --- Samsung IMS (SM-T225 / gta7lite) compatibility shim ---
    /** @hide */
    public void setCallExtraStringArray(String name, String[] value) {
        getCallExtras().putStringArray(name, value);
    }
    // --- End Samsung IMS shim ---
"""


def inject_before_last_brace(filepath, marker, snippet):
    with open(filepath, "r", encoding="utf-8") as f:
        content = f.read()
    if marker in content:
        print(f"[SKIP] Already patched: {filepath}")
        return
    idx = content.rfind("}")
    if idx == -1:
        raise RuntimeError(f"Could not find closing brace in {filepath}")
    patched = content[:idx] + snippet + "\n}\n"
    with open(filepath, "w", encoding="utf-8") as f:
        f.write(patched)
    print(f"[PATCHED] {filepath}")


def main():
    if len(sys.argv) != 2:
        print(f"Usage: {sys.argv[0]} <path-to-lineage-source-root>")
        sys.exit(1)

    lineage_root = os.path.abspath(sys.argv[1])
    fw_base = os.path.join(lineage_root, "frameworks", "base")
    java_dst = os.path.join(fw_base, "core", "java")

    if not os.path.isdir(java_dst):
        print(f"Error: {java_dst} not found. Sync lineage-21.0 first.")
        sys.exit(1)

    # 1. Copy Sem* shim Java sources only if content changed (preserve mtimes for Ninja)
    copied = 0
    for dp, _, fns in os.walk(SHIMS_SRC):
        for fn in fns:
            src_f = os.path.join(dp, fn)
            rel = os.path.relpath(src_f, SHIMS_SRC)
            dst_f = os.path.join(java_dst, rel)
            os.makedirs(os.path.dirname(dst_f), exist_ok=True)
            with open(src_f, "rb") as f:
                src_bytes = f.read()
            if os.path.exists(dst_f):
                with open(dst_f, "rb") as f:
                    if f.read() == src_bytes:
                        continue
            with open(dst_f, "wb") as f:
                f.write(src_bytes)
            copied += 1
    print(f"[COPIED] Updated {copied} Samsung Sem* shim file(s) -> {java_dst}")

    # 2. Patch TelephonyManager.java
    tm_path = os.path.join(
        fw_base, "telephony", "java", "android", "telephony", "TelephonyManager.java"
    )
    inject_before_last_brace(tm_path, "semGetTelephonyProperty(", TELEPHONY_SNIPPET)

    # 3. Patch AudioManager.java
    am_path = os.path.join(
        fw_base, "media", "java", "android", "media", "AudioManager.java"
    )
    inject_before_last_brace(am_path, "semSetVolume(", AUDIO_SNIPPET)

    # 3b. Patch Build.java (VERSION.SEM_INT)
    build_path = os.path.join(java_dst, "android", "os", "Build.java")
    if os.path.isfile(build_path):
        with open(build_path, "r", encoding="utf-8") as f:
            btxt = f.read()
        if "SEM_INT" not in btxt:
            target = "public static class VERSION {"
            if target in btxt:
                btxt = btxt.replace(target, target + BUILD_VERSION_SNIPPET, 1)
                with open(build_path, "w", encoding="utf-8") as f:
                    f.write(btxt)
                print(f"[PATCHED] {build_path}")

    # 3c. Patch ServiceState.java & BarringInfo.java
    ss_path = os.path.join(
        fw_base, "telephony", "java", "android", "telephony", "ServiceState.java"
    )
    if os.path.isfile(ss_path):
        inject_before_last_brace(ss_path, "isPsOnlyReg(", SERVICESTATE_SNIPPET)

    bi_path = os.path.join(
        fw_base, "telephony", "java", "android", "telephony", "BarringInfo.java"
    )
    if os.path.isfile(bi_path):
        inject_before_last_brace(bi_path, "getCellIdentity(", BARRINGINFO_SNIPPET)

    icp_path = os.path.join(
        fw_base, "telephony", "java", "android", "telephony", "ims", "ImsCallProfile.java"
    )
    if os.path.isfile(icp_path):
        inject_before_last_brace(icp_path, "setCallExtraStringArray(", IMSCALLPROFILE_SNIPPET)

    # 3d. Patch SettingsProvider.java so Samsung IMS "package" column queries do not throw
    sp_path = os.path.join(
        fw_base,
        "packages",
        "SettingsProvider",
        "src",
        "com",
        "android",
        "providers",
        "settings",
        "SettingsProvider.java",
    )
    if os.path.isfile(sp_path):
        with open(sp_path, "r", encoding="utf-8") as f:
            sp_txt = f.read()
        sp_changed = False
        old_proj = "if (!ArrayUtils.contains(ALL_COLUMNS, column)) {"
        new_proj = 'if (!ArrayUtils.contains(ALL_COLUMNS, column) && !"package".equals(column)) {'
        if old_proj in sp_txt:
            sp_txt = sp_txt.replace(old_proj, new_proj, 1)
            sp_changed = True
        old_case = (
            "                case Settings.NameValueTable.IS_PRESERVED_IN_RESTORE -> {\n"
            "                    values[i] = String.valueOf(setting.isValuePreservedInRestore());\n"
            "                }"
        )
        new_case = (
            old_case
            + "\n"
            + '                case "package" -> {\n'
            + "                    values[i] = setting.getPackageName();\n"
            + "                }"
        )
        if 'case "package" ->' not in sp_txt and old_case in sp_txt:
            sp_txt = sp_txt.replace(old_case, new_case, 1)
            sp_changed = True
        if sp_changed:
            with open(sp_path, "w", encoding="utf-8") as f:
                f.write(sp_txt)
            print(f"[PATCHED] {sp_path}")
        else:
            print(f"[SKIP] Already patched: {sp_path}")

    # 4. Allow Samsung shim packages on bootclasspath
    allow_list = os.path.join(
        lineage_root, "build", "soong", "scripts", "check_boot_jars", "package_allowed_list.txt"
    )
    if os.path.isfile(allow_list):
        with open(allow_list, "r", encoding="utf-8") as f:
            txt = f.read()
        additions = [r"com\.samsung\.android\..*", r"com\.sec\.vsim\..*"]
        missing = [p for p in additions if p not in txt]
        if missing:
            with open(allow_list, "a", encoding="utf-8") as f:
                if not txt.endswith("\n"):
                    f.write("\n")
                for p in missing:
                    f.write(p + "\n")
            print(f"[PATCHED] {allow_list}")

    print("Done applying Samsung IMS framework shims.")


if __name__ == "__main__":
    main()
