package ir.hamnama.app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import ir.hamnama.app.security.SecurityPlugin

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        SecurityPlugin(this).register(flutterEngine.dartExecutor.binaryMessenger)
    }
}
