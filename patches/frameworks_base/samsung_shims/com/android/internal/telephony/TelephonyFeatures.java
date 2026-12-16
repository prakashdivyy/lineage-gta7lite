package com.android.internal.telephony;

/** @hide Samsung TelephonyFeatures compatibility shim for SM-T225 IMS */
public class TelephonyFeatures {
    public static final boolean SHIP_BUILD = true;

    public static String getMainOperatorName(int phoneId) {
        return "EUR";
    }

    public static boolean isChnGlobalModel(int phoneId) {
        return false;
    }

    public static boolean isCountrySpecific(int phoneId, String... countries) {
        return false;
    }

    public static String getCountryName(int phoneId) {
        return "EUR";
    }

    public static String getSalesCode() {
        return "EUX";
    }
}
