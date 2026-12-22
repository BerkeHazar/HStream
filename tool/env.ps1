# HStream geliştirme ortamını yalnızca bu PowerShell oturumu için ayarlar.
# Kullanım:  . .\tool\env.ps1
$root = Split-Path -Parent $PSScriptRoot
$env:FLUTTER_ROOT = Join-Path $root '.toolchain\flutter'
$env:JAVA_HOME = Join-Path $root '.toolchain\jdk'
$env:ANDROID_HOME = Join-Path $root '.toolchain\android-sdk'
$env:ANDROID_SDK_ROOT = $env:ANDROID_HOME
$env:PUB_CACHE = Join-Path $root '.toolchain\pub-cache'
$env:GRADLE_USER_HOME = Join-Path $root '.toolchain\gradle'
$env:FLUTTER_SUPPRESS_ANALYTICS = 'true'
$env:Path = "$env:FLUTTER_ROOT\bin;$env:JAVA_HOME\bin;$env:ANDROID_HOME\platform-tools;$env:ANDROID_HOME\cmdline-tools\latest\bin;$env:Path"
