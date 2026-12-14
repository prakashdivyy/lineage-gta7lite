package com.samsung.android.feature;

public class SemCarrierFeature {
    private static final SemCarrierFeature sInstance = new SemCarrierFeature();

    public static SemCarrierFeature getInstance() {
        return sInstance;
    }

    public int getCarrierId(int phoneId, boolean def) {
        return -1;
    }

    public String getString(int phoneId, String key, String def, boolean b) {
        return def;
    }

    public boolean getBoolean(int phoneId, String key, boolean def, boolean b) {
        return def;
    }

    public int getInt(int phoneId, String key, int def, boolean b) {
        return def;
    }
}
