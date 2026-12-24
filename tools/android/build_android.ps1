param([string]$Out = "$env:TEMP\GMUMP\android", [string]$Config = "Default", [string]$Project = "", [string]$Pkg = "com.kaguva.gmump", [switch]$Debuggable, [string]$Android = "D:\Android",
    [string]$Runtime = "C:\ProgramData\GameMakerStudio2\Cache\runtimes\runtime-2024.14.4.268")
# Builds the GMUMP demo APK on this laptop, from a COPY of the project (never the repo folder).
#   powershell -ExecutionPolicy Bypass -File tools\android\build_android.ps1 [-Config Autotest]
# -Debuggable: a debuggable APK, so that adb run-as can copy the app's files (phone hand tests only).
# -Project: another project folder with this extension (the test beside GMEXT-AdMob).
# Output: <Out>\gmump-demo-debugkey-<yyyyMMdd-HHmm>-<commit>.apk, a release build signed with Android's
# debug key (install it with: adb install -r <apk>).
# Toolchain: the folder -Android with jdk17, sdk and gm_user, a
# copy of GameMaker's user folder (licence + local_settings.json with the jdk / sdk / ndk paths), so the IDE's own
# settings stay untouched. Runtime 2024.14.4.268.
# Igor's release build stops at Gradle without a keystore ("path may not be null"): the script then removes the empty
# release signing from the generated Gradle project, signs with the debug key and runs assembleRelease itself.
$ErrorActionPreference = "Continue"  # PowerShell 5 turns a native tool's stderr into errors: failures are checked below
$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$project = if ($Project) { $Project } else { "$repo\source\GMUMP_gml" }
$name = [IO.Path]::GetFileNameWithoutExtension((Get-ChildItem "$project\*.yyp" | Select-Object -First 1).Name)
$rt = $Runtime
$igor = "$rt\bin\igor\windows\x64\Igor.exe"
$env:JAVA_HOME = "$Android\jdk17"; $env:ANDROID_HOME = "$Android\sdk"; $env:ANDROID_SDK_ROOT = "$Android\sdk"
$env:GRADLE_OPTS = "-Dorg.gradle.daemon=false"   # a leftover daemon kept Igor's log open (PO_1, 2026-11-26)

$stamp = Get-Date -Format "yyyyMMdd-HHmm"
$commit = (git -C $repo rev-parse --short HEAD 2>$null)
if (-not $commit) { $commit = "nocommit" } else { $commit = $commit.Trim() }
if (git -C $repo status --porcelain 2>$null) { $commit += "-dirty" }
$src = "$Out\src_$stamp"
New-Item -ItemType Directory -Force $src | Out-Null
robocopy $project $src /E /NFL /NDL /NJH /NJS /NP /XD out | Out-Null
$pkg = $Pkg

$log = "$Out\igor_$stamp.log"
Start-Process -WindowStyle Hidden "$env:ANDROID_HOME\platform-tools\adb.exe" "start-server"; Start-Sleep 3
Push-Location $src   # Igor writes output\<Project> under the folder it starts from: keep it in the copy
# cmd writes the log: PowerShell's own *> would wait for Gradle's background process, which never closes the pipe
$bat = "$src\igor.bat"
[IO.File]::WriteAllText($bat, "@`"$igor`" -j=4 `"--project=$src\$name.yyp`" `"--user=$Android\gm_user`" `"--runtimePath=$rt`" `"--cache=$src\_cache`" `"--temp=$src\_temp`" `"--config=$Config`" `"--tf=$src\$name.apk`" -- Android Package > `"$log`" 2>&1`r`n", [Text.Encoding]::Default)
& cmd /c "`"$bat`""
Pop-Location
$proj = "$src\_cache\android\$Config"
$gradle = "$proj\$pkg\build.gradle"
if (-not (Test-Path $gradle)) { throw "Igor made no Gradle project: see $log" }
$g = [IO.File]::ReadAllText($gradle)
$g = [regex]::Replace($g, "(?s)\tsigningConfigs \{.*?\n    \}\r?\n", "", 1)
$g = $g.Replace("signingConfig signingConfigs.release", "")
$g = $g.Replace("getIsDefault().set(true)", "getIsDefault().set(true)`n`t`t`tsigningConfig signingConfigs.debug")
# -Debuggable: run-as can copy the app's files off a phone (the Hand test's log); never for a release
if ($Debuggable) { $g = $g.Replace("signingConfig signingConfigs.debug", "signingConfig signingConfigs.debug`n`t`t`tdebuggable true") }
[IO.File]::WriteAllText($gradle, $g)
Remove-Item "$proj\$pkg\build\outputs\apk\release\*.apk" -ErrorAction SilentlyContinue
& cmd /c "`"$proj\gradle\gradlew.bat`" -p `"$proj`" --no-daemon assembleRelease >> `"$log`" 2>&1"
$apk = Get-ChildItem "$proj\$pkg\build\outputs\apk\release\*.apk" -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty FullName
if (-not $apk) { throw "No APK: see $log" }
$final = "$Out\$($name.ToLower())-$($Config.ToLower())-debugkey-$stamp-$commit.apk"
Copy-Item $apk $final
"APK: $final ($([math]::Round((Get-Item $final).Length/1MB, 1)) MB)"
"Log: $log"
