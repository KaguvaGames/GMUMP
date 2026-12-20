"""Writes extensions/GMUMP/GMUMP.yy: everything but the function list, which extgen patches in and this script keeps.
Run before the first extgen run and when the options or injections change:  python tools/make_ext_yy.py"""
import json, os, re, uuid
N = "GMUMP"
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
YY = os.path.join(ROOT, "source", N + "_gml", "extensions", N, N + ".yy")
UMP_ANDROID, UMP_IOS = "4.0.0", "3.1.0"
MOBILE = 4 | 8          # iOS, Android: nothing goes into a desktop or web build

old = {}
if os.path.exists(YY):
    old = json.loads(re.sub(r",(\s*[}\]])", r"\1", open(YY, encoding="utf-8").read()))
funcs = next((f["functions"] for f in old.get("files", []) if f["filename"] == N + ".ext"), [])


def opt(name, kind, default, display, desc=""):
    return {"$GMExtensionOption": "", "%Name": name, "defaultValue": default, "description": desc, "displayName": display,
            "exportToINI": False, "extensionId": None, "guid": str(uuid.uuid5(uuid.NAMESPACE_URL, "gmump-option-" + name)),
            "hidden": False, "listItems": [], "name": name, "optType": kind, "resourceType": "GMExtensionOption",
            "resourceVersion": "2.0"}


BOOL, STRING, LABEL = 0, 2, 5
options = [
    opt("__label_android", LABEL, "", "ANDROID"),
    opt("AndroidAppId", STRING, "ca-app-pub-3940256099942544~3347511713", "AdMob app ID (Android)",
        "Your app's ID from AdMob (ca-app-pub-...~...). The default is Google's public sample ID, for tests only. Empty: "
        "the ID another extension put in the manifest, such as GMEXT-AdMob, is used."),
    opt("__label_ios", LABEL, "", "IOS"),
    opt("iOSAppId", STRING, "ca-app-pub-3940256099942544~1458002511", "AdMob app ID (iOS)",
        "Your app's ID from AdMob. The default is Google's public sample ID, for tests only."),
    opt("iOSWriteAppId", BOOL, "True", "Write the app ID to Info.plist (iOS)",
        "Writes GADApplicationIdentifier. Turn it off when another extension writes it already, such as GMEXT-AdMob."),
    opt("iOSWriteTrackingText", BOOL, "False", "Write the tracking text to Info.plist (iOS)",
        "Writes NSUserTrackingUsageDescription. Turn it on when you publish an IDFA message in AdMob and no other "
        "extension writes that text (GMEXT-AppTrackingTransparency does)."),
    opt("iOSTrackingText", STRING, "This lets the game show ads that are more relevant to you.", "Tracking text (iOS)",
        "Shown by Apple's tracking question."),
]
O = "${YYEXTOPT_GMUMP_"
android = f"""
<YYAndroidGradleDependencies>
implementation 'com.google.android.ump:user-messaging-platform:{UMP_ANDROID}'
</YYAndroidGradleDependencies>
"""
ios = f"""
<YYIosCocoaPods>
pod 'GoogleUserMessagingPlatform', '{UMP_IOS}'
</YYIosCocoaPods>

<YYIosPlist>
<toExpand condition='{O}iOSWriteAppId}}'>
<key>GADApplicationIdentifier</key>
<string>{O}iOSAppId}}</string>
</toExpand>
<toExpand condition='{O}iOSWriteTrackingText}}'>
<key>NSUserTrackingUsageDescription</key>
<string>{O}iOSTrackingText}}</string>
</toExpand>
</YYIosPlist>
"""


def fw(name, weak=False):
    return {"$GMExtensionFrameworkEntry": "", "%Name": name, "embed": 0, "name": name, "resourceType": "GMExtensionFrameworkEntry",
            "resourceVersion": "2.0", "weakReference": weak}


d = {
    "$GMExtension": "", "%Name": N, "androidactivityinject": None, "androidclassname": N,
    "androidcodeinjection": android.replace("\n", "\r\n"), "androidinject": None, "androidmanifestinject": None,
    "androidPermissions": ["android.permission.INTERNET", "android.permission.ACCESS_NETWORK_STATE"], "androidProps": True,
    "androidsourcedir": "", "author": "Kaguva Games", "classname": N, "copyToTargets": MOBILE,
    "description": "Google's User Messaging Platform: privacy consent for any ad or analytics provider (Android, iOS)",
    "exportToGame": True, "extensionVersion": "1.0.0",
    "files": [{"$GMExtensionFile": "v1", "%Name": "", "constants": [], "copyToTargets": MOBILE, "filename": N + ".ext", "final": "",
               "functions": funcs, "init": "", "kind": 4, "name": "", "origname": "", "ProxyFiles": [],
               "resourceType": "GMExtensionFile", "resourceVersion": "2.0", "uncompress": False, "usesRunnerInterface": False}],
    "gradleinject": None, "hasConvertedCodeInjection": True, "helpfile": "", "HTML5CodeInjection": "", "html5Props": False,
    "IncludedResources": [], "installdir": "", "iosCocoaPodDependencies": "", "iosCocoaPods": "",
    "ioscodeinjection": ios.replace("\n", "\r\n"), "iosdelegatename": "", "iosplistinject": "", "iosProps": True,
    "iosSystemFrameworkEntries": [fw("UIKit.framework"), fw("WebKit.framework")],
    "iosThirdPartyFrameworkEntries": [fw(N + ".xcframework")],
    "license": "", "maccompilerflags": "", "maclinkerflags": "", "macsourcedir": "", "name": N, "options": options,
    "optionsFile": "options.json", "packageId": "", "parent": {"name": N, "path": "folders/" + N + ".yy"}, "productId": "",
    "resourceType": "GMExtension", "resourceVersion": "2.0", "sourcedir": "", "supportedTargets": -1, "tvosclassname": None,
    "tvosCocoaPodDependencies": "", "tvosCocoaPods": "", "tvoscodeinjection": "", "tvosdelegatename": None,
    "tvosmaccompilerflags": "", "tvosmaclinkerflags": "", "tvosplistinject": None, "tvosProps": False,
    "tvosSystemFrameworkEntries": [], "tvosThirdPartyFrameworkEntries": [],
}
with open(YY, "w", encoding="utf-8", newline="\n") as f:
    json.dump(d, f, indent=2)
    f.write("\n")
print("wrote", YY, len(funcs), "functions")
