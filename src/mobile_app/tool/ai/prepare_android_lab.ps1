param([string]$Flutter = 'flutter')

$ErrorActionPreference = 'Stop'
$mobile = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$root = (Resolve-Path (Join-Path $mobile '../..')).Path
$lab = Join-Path $root 'tmp/exma_ai_opencv_lab'
if (-not (Test-Path (Join-Path $lab 'android/settings.gradle.kts'))) {
    & $Flutter create --platforms=android --project-name exma_ai_opencv_lab --no-pub $lab
    if ($LASTEXITCODE -ne 0) { throw 'Could not create the Android lab.' }
}

Copy-Item (Join-Path $mobile 'lib') $lab -Recurse -Force
Copy-Item (Join-Path $mobile 'assets') $lab -Recurse -Force
Copy-Item (Join-Path $mobile 'pubspec.lock') $lab -Force
Copy-Item (Join-Path $mobile 'pubspec.yaml') $lab -Force
Copy-Item (Join-Path $PSScriptRoot 'android_entry.dart') (Join-Path $lab 'lib/main.dart') -Force

$android = Join-Path $lab 'android'
$kotlin = Join-Path $android 'app/src/main/kotlin'
New-Item -ItemType Directory -Path (Join-Path $kotlin 'vn/exma/ai') -Force | Out-Null
foreach ($source in 'ReceiptImageDecode.kt', 'ReceiptMlKitPlugin.kt', 'ReceiptPerspective.kt') {
    Copy-Item (Join-Path $PSScriptRoot "android/$source") (Join-Path $kotlin 'vn/exma/ai/') -Force
}
$activity = @'
package com.example.exma_ai_opencv_lab

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import vn.exma.ai.ReceiptMlKitPlugin

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        flutterEngine.plugins.add(ReceiptMlKitPlugin())
    }
}
'@
Set-Content -LiteralPath (Join-Path $kotlin 'com/example/exma_ai_opencv_lab/MainActivity.kt') -Encoding ascii -Value $activity

$appGradle = Join-Path $android 'app/build.gradle.kts'
$gradle = Get-Content -Raw $appGradle
if (-not $gradle.Contains('org.opencv:opencv:4.13.0')) {
    if (-not $gradle.Contains('minSdk = flutter.minSdkVersion')) {
        throw 'Android lab template changed. Set minSdk >= 23 before wiring ML Kit and OpenCV.'
    }
    $gradle = $gradle.Replace('minSdk = flutter.minSdkVersion', 'minSdk = maxOf(23, flutter.minSdkVersion)')
    $gradle += @'

dependencies {
    implementation("com.google.mlkit:text-recognition:16.0.1")
    implementation("org.opencv:opencv:4.13.0")
    implementation("androidx.exifinterface:exifinterface:1.4.1")
}
'@
    Set-Content -LiteralPath $appGradle -Encoding ascii -Value $gradle
}

Write-Output $lab
