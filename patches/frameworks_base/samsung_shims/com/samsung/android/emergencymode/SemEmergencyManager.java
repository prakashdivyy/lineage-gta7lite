package com.samsung.android.emergencymode;

import android.content.Context;

public class SemEmergencyManager {
    private static final SemEmergencyManager sInstance = new SemEmergencyManager();

    public static SemEmergencyManager getInstance(Context context) {
        return sInstance;
    }

    public static boolean isEmergencyMode(Context context) {
        return false;
    }

    public boolean checkModeType(int mode) {
        return false;
    }
}
