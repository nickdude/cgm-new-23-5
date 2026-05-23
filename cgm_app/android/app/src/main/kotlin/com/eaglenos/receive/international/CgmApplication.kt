package com.eaglenos.receive.international

import android.app.Application
import com.eaglenos.blehealth.cgm.CgmDeviceManager

class CgmApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        CgmDeviceManager.getInstance().init(this)
    }
}
