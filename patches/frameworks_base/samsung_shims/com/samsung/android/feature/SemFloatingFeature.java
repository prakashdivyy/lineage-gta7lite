package com.samsung.android.feature;

public class SemFloatingFeature {
    private static final SemFloatingFeature sInstance = new SemFloatingFeature();

    public static SemFloatingFeature getInstance() {
        return sInstance;
    }

    public boolean getBoolean(String key) {
        return false;
    }

    public boolean getBoolean(String key, boolean def) {
        return def;
    }

    public String getString(String key) {
        return "";
    }

    public String getString(String key, String def) {
        return def;
    }

    public int getInt(String key) {
        return 0;
    }

    public int getInt(String key, int def) {
        return def;
    }
}
