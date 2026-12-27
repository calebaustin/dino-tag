package com.dinotag.account

import android.util.Log
import horizon.core.android.driver.coroutines.HorizonServiceConnection
import horizon.platform.useragecategory.UserAgeCategory
import horizon.platform.useragecategory.enums.AccountAgeCategory
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch
import kotlinx.coroutines.withTimeout
import org.godotengine.godot.Godot
import org.godotengine.godot.plugin.GodotPlugin
import org.godotengine.godot.plugin.SignalInfo
import org.godotengine.godot.plugin.UsedByGodot

/** Asks Meta which age group the player is in. Answers CH (10 to 12), TN (13 to 17), AD (18 and up) or nothing. */
class MetaAccount(godot: Godot) : GodotPlugin(godot) {
    private val work = CoroutineScope(SupervisorJob() + Dispatchers.IO)

    override fun getPluginName() = "MetaAccount"

    override fun getPluginSignals() = setOf(SignalInfo("age_group", String::class.java))

    @UsedByGodot
    fun ask(appId: String) {
        val app = activity?.applicationContext
        work.launch {
            val answer = try {
                HorizonServiceConnection.connect(appId, app!!)
                withTimeout(20000) {
                    when (UserAgeCategory().get().ageCategory) {
                        AccountAgeCategory.Ch -> "CH"
                        AccountAgeCategory.Tn -> "TN"
                        AccountAgeCategory.Ad -> "AD"
                        else -> ""
                    }
                }
            } catch (e: Throwable) {      // offline, or Meta's service is missing: the game carries on
                Log.w("MetaAccount", "No age group: ${e.message}")
                ""
            }
            emitSignal("age_group", answer)
        }
    }
}
