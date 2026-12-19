package com.mohamed.azkar
import android.content.Context
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
class MainActivity : FlutterActivity() {
 override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
  super.configureFlutterEngine(flutterEngine)
  val prefs = getSharedPreferences("azkar", Context.MODE_PRIVATE)
  MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "azkar/prefs").setMethodCallHandler { call, result ->
   when (call.method) {
    "get" -> result.success(prefs.getString(call.argument<String>("key"), null))
    "set" -> { prefs.edit().putString(call.argument<String>("key"), call.argument<String>("value")).apply(); result.success(true) }
    else -> result.notImplemented()
   }
  }
 }
}
