"""Makes a project with GMUMP and YoYo's GMEXT-AdMob in one game, to prove that they live together:
    python tests/make_beside_admob.py <folder AdMob_gml of GMEXT-AdMob 2.0.2> <new folder> <core: ours|theirs> [both-ids]
core: whose ExtensionCore the game keeps (a project has one; GameMaker asks when you import the second package).
both-ids: leaves GMUMP's option "Write the app ID to Info.plist" on, so both extensions write it.
The self-test then also starts AdMob and loads Google's test ad (Autotest configuration). Nothing of YoYo's is kept in
this repository."""
import os, re, shutil, sys

ADMOB, OUT, CORE = sys.argv[1:4]
G = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'source', 'GMUMP_gml')
if os.path.exists(OUT): sys.exit(OUT + ' exists: give a new folder')
shutil.copytree(G, OUT, ignore=shutil.ignore_patterns('out', 'third_party'))
new = [('GMAdMob', 'extensions/GMAdMob/GMAdMob.yy'), ('GMAdMob_API', 'scripts/GMAdMob_API/GMAdMob_API.yy')]
for d in ['extensions/GMAdMob', 'scripts/GMAdMob_API']:
    shutil.copytree(os.path.join(ADMOB, d), os.path.join(OUT, d), ignore=shutil.ignore_patterns('source', 'docs'))
    yy = os.path.join(OUT, d, os.path.basename(d) + '.yy')
    s = open(yy, encoding='utf-8').read()
    s = re.sub(r'"parent"\s*:\s*\{[^}]*\}', '"parent":{"name":"ExtensionCore","path":"folders/ExtensionCore.yy",}', s)
    open(yy, 'w', encoding='utf-8', newline='\n').write(s)
if CORE == 'theirs':
    for d in ['extensions/ExtensionCore', 'scripts/ExtensionCore_api']:
        shutil.rmtree(os.path.join(OUT, d)); shutil.copytree(os.path.join(ADMOB, d), os.path.join(OUT, d))
    for yy in ['extensions/ExtensionCore/ExtensionCore.yy', 'scripts/ExtensionCore_api/ExtensionCore_api.yy']:
        p = os.path.join(OUT, yy); s = open(p, encoding='utf-8').read()
        s = re.sub(r'"parent"\s*:\s*\{[^}]*\}', '"parent":{"name":"ExtensionCore","path":"folders/ExtensionCore.yy",}', s)
        open(p, 'w', encoding='utf-8', newline='\n').write(s)
p = os.path.join(OUT, 'GMUMP.yyp'); s = open(p, encoding='utf-8').read()
s = s.replace('"resources":[\n', '"resources":[\n' + ''.join('    {"id":{"name":"%s","path":"%s",},},\n' % r for r in new))
open(p, 'w', encoding='utf-8', newline='\n').write(s)
if 'both-ids' not in sys.argv:
    p = os.path.join(OUT, 'extensions/GMUMP/GMUMP.yy'); s = open(p, encoding='utf-8').read()
    s, n = re.subn(r'("%Name": "iOSWriteAppId",\s*"defaultValue": )"True"', r'\1"False"', s); assert n == 1
    open(p, 'w', encoding='utf-8', newline='\n').write(s)
p = os.path.join(OUT, 'objects/obj_ump_demo/Step_0.gml'); s = open(p, encoding='utf-8').read()
a = '    case 10:\n'; assert s.count(a) == 1
s = s.replace(a, a + '''        // beside AdMob: both see the same consent, AdMob starts, and Google's test ad loads
        if (shot_timer == 1)
        {
            beside = { started: undefined, loaded: undefined };
            tests.check("[admob] the same consent status", admob_consent_get_status() == ump_get_consent_status(), string(admob_consent_get_status()));
            admob_set_test_device_id();
            admob_initialize(method(beside, function(_r) { started = _r; }));
        }
        if (is_undefined(beside.started) && shot_timer < 60 * 60) break;
        if (!variable_struct_exists(beside, "asked"))
        {
            beside.asked = true;
            log_line($"AdMob started: {beside.started}");
            admob_interstitial_load(method(beside, function(_r, _handle) { loaded = _r; }), (os_type == os_ios) ? "ca-app-pub-3940256099942544/4411468910" : "ca-app-pub-3940256099942544/1033173712");
        }
        if (is_undefined(beside.loaded) && shot_timer < 60 * 120) break;
        log_line($"Test ad: {beside.loaded}");
        tests.check("[admob] starts", is_struct(beside.started) && beside.started.success);
        tests.check("[admob] answers the request for a test ad", is_struct(beside.loaded));
''')
s = s.replace("shot = 10; // phones", "{ shot = 10; shot_timer = 0; } // phones")
open(p, 'w', encoding='utf-8', newline='\n').write(s)
print('ok', OUT)
