package ir.hampardeh.hampardeh

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import ir.hampardeh.hampardeh.security.SecurityPlugin

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        SecurityPlugin(this).register(flutterEngine.dartExecutor.binaryMessenger)
    }
}
