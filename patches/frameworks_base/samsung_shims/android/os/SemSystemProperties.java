package android.os;

import java.lang.reflect.Method;

/** @hide */
public class SemSystemProperties {
    private static Method getMethod;
    private static Method getDefMethod;
    private static Method getIntMethod;
    private static Method getLongMethod;
    private static Method getBooleanMethod;
    private static Method setMethod;

    static {
        try {
            Class<?> sp = Class.forName("android.os.SystemProperties");
            getMethod = sp.getMethod("get", String.class);
            getDefMethod = sp.getMethod("get", String.class, String.class);
            getIntMethod = sp.getMethod("getInt", String.class, int.class);
            getLongMethod = sp.getMethod("getLong", String.class, long.class);
            getBooleanMethod = sp.getMethod("getBoolean", String.class, boolean.class);
            setMethod = sp.getMethod("set", String.class, String.class);
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    public static String get(String key) {
        if ("ro.product_ship".equals(key)) return "false";
        try {
            if (getMethod != null) {
                return (String) getMethod.invoke(null, key);
            }
        } catch (Exception ignored) {}
        return "";
    }

    public static String get(String key, String def) {
        if ("ro.product_ship".equals(key)) return "false";
        try {
            if (getDefMethod != null) {
                return (String) getDefMethod.invoke(null, key, def);
            }
        } catch (Exception ignored) {}
        return def;
    }

    public static int getInt(String key, int def) {
        try {
            if (getIntMethod != null) {
                return (Integer) getIntMethod.invoke(null, key, def);
            }
        } catch (Exception ignored) {}
        return def;
    }

    public static long getLong(String key, long def) {
        try {
            if (getLongMethod != null) {
                return (Long) getLongMethod.invoke(null, key, def);
            }
        } catch (Exception ignored) {}
        return def;
    }

    public static boolean getBoolean(String key, boolean def) {
        try {
            if (getBooleanMethod != null) {
                return (Boolean) getBooleanMethod.invoke(null, key, def);
            }
        } catch (Exception ignored) {}
        return def;
    }

    public static void set(String key, String val) {
        try {
            if (setMethod != null) {
                setMethod.invoke(null, key, val);
            }
        } catch (Exception ignored) {}
    }

    public static String getCountryIso() {
        return get("ro.csc.countryiso_code", "nl");
    }

    public static String getSalesCode() {
        return get("ro.csc.sales_code", "PHN");
    }
}
