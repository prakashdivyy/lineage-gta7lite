package com.sec.vsim.attsoftphone;

import android.os.Binder;
import android.os.IBinder;
import android.os.IInterface;

public interface ISoftphoneService extends IInterface {
    public static abstract class Stub extends Binder implements ISoftphoneService {
        public Stub() {
            attachInterface(this, "com.sec.vsim.attsoftphone.ISoftphoneService");
        }
        public IBinder asBinder() {
            return this;
        }
    }
}
