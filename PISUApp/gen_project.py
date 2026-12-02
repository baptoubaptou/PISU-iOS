#!/usr/bin/env python3
"""Génère PISU.xcodeproj (project.pbxproj) pour le dossier PISU/."""
import os, hashlib

ROOT = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(ROOT, "PISU")
PROJ = os.path.join(ROOT, "PISU.xcodeproj")
os.makedirs(PROJ, exist_ok=True)

def uid(seed):
    return hashlib.md5(f"pisu-{seed}".encode()).hexdigest()[:24].upper()

# Sources Swift
swift_files = []
for dirpath, dirnames, filenames in os.walk(SRC):
    dirnames.sort()
    for fn in sorted(filenames):
        if fn.endswith(".swift"):
            swift_files.append(os.path.relpath(os.path.join(dirpath, fn), SRC))
swift_files.sort()

# Dossiers de ressources copiés en "folder references" (arborescence préservée dans le bundle)
resource_folders = ["Resources/Data", "Resources/PDFs", "Resources/Assets.xcassets", "Resources/PrivacyInfo.xcprivacy"]

def file_ref(rel): return uid("fileref:" + rel)
def build_phase_file(rel): return uid("bf:" + rel)

L = []
A = L.append
A("// !$*UTF8*$!")
A("{")
A("\tarchiveVersion = 1;")
A("\tclasses = {")
A("\t};")
A("\tobjectVersion = 56;")
A("\tobjects = {")
A("")

# --- PBXBuildFile ---
A("/* Begin PBXBuildFile section */")
for rel in swift_files:
    A(f"\t\t{build_phase_file(rel)} /* {os.path.basename(rel)} in Sources */ = {{isa = PBXBuildFile; fileRef = {file_ref(rel)} /* {os.path.basename(rel)} */; }};")
for rf in resource_folders:
    A(f"\t\t{build_phase_file(rf)} /* {os.path.basename(rf)} in Resources */ = {{isa = PBXBuildFile; fileRef = {file_ref(rf)} /* {os.path.basename(rf)} */; }};")
A("/* End PBXBuildFile section */")
A("")

# --- PBXFileReference ---
A("/* Begin PBXFileReference section */")
A(f"\t\t{uid('app')} /* PISU.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = PISU.app; sourceTree = BUILT_PRODUCTS_DIR; }};")
for rel in swift_files:
    A(f'\t\t{file_ref(rel)} /* {os.path.basename(rel)} */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = "{os.path.basename(rel)}"; sourceTree = "<group>"; }};')
for rf in resource_folders:
    resource_type = "folder.assetcatalog" if rf.endswith(".xcassets") else "text.xml" if rf.endswith(".xcprivacy") else "folder"
    A(f'\t\t{file_ref(rf)} /* {os.path.basename(rf)} */ = {{isa = PBXFileReference; lastKnownFileType = {resource_type}; path = "PISU/{rf}"; sourceTree = SOURCE_ROOT; }};')
A("/* End PBXFileReference section */")
A("")

# --- PBXGroup ---
A("/* Begin PBXGroup section */")

def norm(d): return d or "."

def children_of(d):
    out = []
    for rel in swift_files:
        if norm(os.path.dirname(rel)) == d:
            out.append(file_ref(rel))
    seen = set()
    for rel in swift_files:
        dd = norm(os.path.dirname(rel))
        if dd != d and (dd == d or dd.startswith(d + "/" if d != "." else "")):
            rest = dd[len(d):].lstrip("/")
            if rest and "/" not in rest:
                if dd not in seen:
                    seen.add(dd)
                    out.append(uid("group:" + dd))
    if d == "Resources":
        for rf in resource_folders:
            out.append(file_ref(rf))
    return out

all_dirs = sorted({norm(os.path.dirname(r)) for r in swift_files} | {"Resources"})
for d in all_dirs:
    gid = uid("group:" + d)
    label = "PISU" if d == "." else d
    A(f"\t\t{gid} /* {label} */ = {{")
    A("\t\t\tisa = PBXGroup;")
    A("\t\t\tchildren = (")
    for c in children_of(d):
        A(f"\t\t\t\t{c},")
    A("\t\t\t);")
    if d == ".":
        A('\t\t\tname = PISU;')
        A('\t\t\tpath = "PISU";')
    else:
        A(f'\t\t\tpath = "{d}";')
    A('\t\t\tsourceTree = "<group>";')
    A("\t\t};")

A(f"\t\t{uid('mainGroup')} = {{")
A("\t\t\tisa = PBXGroup;")
A("\t\t\tchildren = (")
A(f"\t\t\t\t{uid('group:.')},")
A(f"\t\t\t\t{uid('products')} /* Products */,")
A("\t\t\t);")
A('\t\t\tsourceTree = "<group>";')
A("\t\t};")
A(f"\t\t{uid('products')} /* Products */ = {{")
A("\t\t\tisa = PBXGroup;")
A("\t\t\tchildren = (")
A(f"\t\t\t\t{uid('app')} /* PISU.app */,")
A("\t\t\t);")
A("\t\t\tname = Products;")
A('\t\t\tsourceTree = "<group>";')
A("\t\t};")
A("/* End PBXGroup section */")
A("")

# --- Build phases ---
A("/* Begin PBXSourcesBuildPhase section */")
A(f"\t\t{uid('sources')} /* Sources */ = {{")
A("\t\t\tisa = PBXSourcesBuildPhase;")
A("\t\t\tbuildActionMask = 2147483647;")
A("\t\t\tfiles = (")
for rel in swift_files:
    A(f"\t\t\t\t{build_phase_file(rel)} /* {os.path.basename(rel)} in Sources */,")
A("\t\t\t);")
A("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
A("\t\t};")
A("/* End PBXSourcesBuildPhase section */")
A("")

A("/* Begin PBXResourcesBuildPhase section */")
A(f"\t\t{uid('resources')} /* Resources */ = {{")
A("\t\t\tisa = PBXResourcesBuildPhase;")
A("\t\t\tbuildActionMask = 2147483647;")
A("\t\t\tfiles = (")
for rf in resource_folders:
    A(f"\t\t\t\t{build_phase_file(rf)} /* {os.path.basename(rf)} in Resources */,")
A("\t\t\t);")
A("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
A("\t\t};")
A("/* End PBXResourcesBuildPhase section */")
A("")

A("/* Begin PBXFrameworksBuildPhase section */")
A(f"\t\t{uid('frameworks')} /* Frameworks */ = {{")
A("\t\t\tisa = PBXFrameworksBuildPhase;")
A("\t\t\tbuildActionMask = 2147483647;")
A("\t\t\tfiles = (")
A("\t\t\t);")
A("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
A("\t\t};")
A("/* End PBXFrameworksBuildPhase section */")
A("")

# --- Native target ---
A("/* Begin PBXNativeTarget section */")
A(f"\t\t{uid('target')} /* PISU */ = {{")
A("\t\t\tisa = PBXNativeTarget;")
A(f"\t\t\tbuildConfigurationList = {uid('configlist-target')};")
A("\t\t\tbuildPhases = (")
A(f"\t\t\t\t{uid('sources')} /* Sources */,")
A(f"\t\t\t\t{uid('frameworks')} /* Frameworks */,")
A(f"\t\t\t\t{uid('resources')} /* Resources */,")
A("\t\t\t);")
A("\t\t\tbuildRules = (")
A("\t\t\t);")
A("\t\t\tdependencies = (")
A("\t\t\t);")
A("\t\t\tname = PISU;")
A("\t\t\tproductName = PISU;")
A(f"\t\t\tproductReference = {uid('app')} /* PISU.app */;")
A('\t\t\tproductType = "com.apple.product-type.application";')
A("\t\t};")
A("/* End PBXNativeTarget section */")
A("")

# --- Project ---
A("/* Begin PBXProject section */")
A(f"\t\t{uid('project')} /* Project object */ = {{")
A("\t\t\tisa = PBXProject;")
A("\t\t\tattributes = {")
A("\t\t\t\tLastUpgradeCheck = 1500;")
A("\t\t\t\tTargetAttributes = {")
A(f"\t\t\t\t\t{uid('target')} = {{")
A("\t\t\t\t\t\tCreatedOnToolsVersion = 15.0;")
A("\t\t\t\t\t};")
A("\t\t\t\t};")
A("\t\t\t};")
A(f"\t\t\tbuildConfigurationList = {uid('configlist-project')};")
A('\t\t\tcompatibilityVersion = "Xcode 14.0";')
A("\t\t\tdevelopmentRegion = fr;")
A("\t\t\thasScannedForEncodings = 0;")
A("\t\t\tknownRegions = (")
A("\t\t\t\ten,")
A("\t\t\t\tfr,")
A("\t\t\t\tBase,")
A("\t\t\t);")
A(f"\t\t\tmainGroup = {uid('mainGroup')};")
A(f"\t\t\tproductRefGroup = {uid('products')};")
A('\t\t\tprojectDirPath = "";')
A('\t\t\tprojectRoot = "";')
A("\t\t\ttargets = (")
A(f"\t\t\t\t{uid('target')} /* PISU */,")
A("\t\t\t);")
A("\t\t};")
A("/* End PBXProject section */")
A("")

# --- Build configurations ---
def base_settings(debug):
    return [
        ("ALWAYS_SEARCH_USER_PATHS", "NO"),
        ("ASSETCATALOG_COMPILER_APPICON_NAME", "AppIcon"),
        ("INFOPLIST_KEY_ITSAppUsesNonExemptEncryption", "NO"),
        ("INFOPLIST_KEY_UISupportedInterfaceOrientations_iPad", '"UIInterfaceOrientationPortrait UIInterfaceOrientationPortraitUpsideDown UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight"'),
        ("CLANG_ENABLE_MODULES", "YES"),
        ("CLANG_ENABLE_OBJC_ARC", "YES"),
        ("COPY_PHASE_STRIP", "YES" if not debug else "NO"),
        ("DEBUG_INFORMATION_FORMAT", '"dwarf-with-dsym"' if not debug else '"dwarf"'),
        ("ENABLE_STRICT_OBJC_MSGSEND", "YES"),
        ("GCC_C_LANGUAGE_STANDARD", "gnu11"),
        ("INFOPLIST_KEY_UIApplicationSceneManifest_Generation", "YES"),
        ("INFOPLIST_KEY_UIApplicationSupportsIndirectInputEvents", "YES"),
        ("INFOPLIST_KEY_UILaunchScreen_Generation", "YES"),
        ("INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone", '"UIInterfaceOrientationPortrait UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight"'),
        ("IPHONEOS_DEPLOYMENT_TARGET", "17.0"),
        ("LD_RUNPATH_SEARCH_PATHS", '"$(inherited) @executable_path/Frameworks"'),
        ("PRODUCT_BUNDLE_IDENTIFIER", '"com.pisu.app"'),
        ("PRODUCT_NAME", "\"$(TARGET_NAME)\""),
        ("SDKROOT", "iphoneos"),
        ("SKIP_INSTALL", "NO"),
        ("SWIFT_EMIT_LOC_STRINGS", "YES"),
        ("SWIFT_OPTIMIZATION_LEVEL", '"-O"' if not debug else '"-Onone"'),
        ("SWIFT_VERSION", "5.0"),
        ("TARGETED_DEVICE_FAMILY", '"1,2"'),
        ("CODE_SIGN_STYLE", "Automatic"),
        ("CODE_SIGNING_ALLOWED", "YES"),
        ("CODE_SIGNING_REQUIRED", "YES"),
    ]

A("/* Begin XCBuildConfiguration section */")
for name, debug, cid in [("Debug", True, uid('cfg-project-debug')), ("Release", False, uid('cfg-project-release'))]:
    A(f"\t\t{cid} /* {name} */ = {{")
    A("\t\t\tisa = XCBuildConfiguration;")
    A("\t\t\tbuildSettings = {")
    for k, v in base_settings(debug):
        A(f"\t\t\t\t{k} = {v};")
    A("\t\t\t\tENABLE_TESTABILITY = " + ("YES" if debug else "NO") + ";")
    A("\t\t\t};")
    A(f"\t\t\tname = {name};")
    A("\t\t};")
for name, debug, cid in [("Debug", True, uid('cfg-target-debug')), ("Release", False, uid('cfg-target-release'))]:
    A(f"\t\t{cid} /* {name} */ = {{")
    A("\t\t\tisa = XCBuildConfiguration;")
    A("\t\t\tbuildSettings = {")
    for k, v in base_settings(debug):
        A(f"\t\t\t\t{k} = {v};")
    A("\t\t\t\tGENERATE_INFOPLIST_FILE = YES;")
    A("\t\t\t\tCURRENT_PROJECT_VERSION = 1;")
    A("\t\t\t\tMARKETING_VERSION = 1.0;")
    cond = "DEBUG " if debug else ""
    A(f'\t\t\t\tSWIFT_ACTIVE_COMPILATION_CONDITIONS = "{cond}$(inherited)";')
    A("\t\t\t};")
    A(f"\t\t\tname = {name};")
    A("\t\t};")
A("/* End XCBuildConfiguration section */")
A("")

A("/* Begin XCConfigurationList section */")
A(f"\t\t{uid('configlist-project')} = {{")
A("\t\t\tisa = XCConfigurationList;")
A("\t\t\tbuildConfigurations = (")
A(f"\t\t\t\t{uid('cfg-project-debug')} /* Debug */,")
A(f"\t\t\t\t{uid('cfg-project-release')} /* Release */,")
A("\t\t\t);")
A("\t\t\tdefaultConfigurationIsVisible = 0;")
A("\t\t\tdefaultConfigurationName = Release;")
A("\t\t};")
A(f"\t\t{uid('configlist-target')} = {{")
A("\t\t\tisa = XCConfigurationList;")
A("\t\t\tbuildConfigurations = (")
A(f"\t\t\t\t{uid('cfg-target-debug')} /* Debug */,")
A(f"\t\t\t\t{uid('cfg-target-release')} /* Release */,")
A("\t\t\t);")
A("\t\t\tdefaultConfigurationIsVisible = 0;")
A("\t\t\tdefaultConfigurationName = Release;")
A("\t\t};")
A("/* End XCConfigurationList section */")
A("")
A("\t};")
A(f"\trootObject = {uid('project')} /* Project object */;")
A("\t}")

with open(os.path.join(PROJ, "project.pbxproj"), "w") as f:
    f.write("\n".join(L) + "\n")

print(f"OK: {len(swift_files)} fichiers swift, {len(resource_folders)} dossiers de ressources")
