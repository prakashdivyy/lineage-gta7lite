package com.sec.vsim.attsoftphone;

import android.os.Binder;
import android.os.IBinder;
import android.os.IInterface;
import com.sec.vsim.attsoftphone.data.SupplementaryServiceNotify;

public interface ISupplementaryServiceListener extends IInterface {
    void onNotify(SupplementaryServiceNotify supplementaryServiceNotify);

    public static abstract class Stub extends Binder implements ISupplementaryServiceListener {
        public Stub() {
            attachInterface(this, "com.sec.vsim.attsoftphone.ISupplementaryServiceListener");
        }
        public IBinder asBinder() {
            return this;
        }
    }
}
