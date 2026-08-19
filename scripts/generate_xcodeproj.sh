#!/bin/bash
# Generates SchulNoten.xcodeproj
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PROJECT_DIR="$ROOT/SchulNoten.xcodeproj"
mkdir -p "$PROJECT_DIR"

# Collect Swift files
mapfile -t SWIFT_FILES < <(find "$ROOT/SchulNoten" -name "*.swift" | sort)
TEST_FILES=("$ROOT/SchulNotenTests/GradeCalculatorTests.swift")

# Generate UUIDs (24 hex chars)
gen_uuid() { uuidgen | tr '[:upper:]' '[:lower:]' | tr -d '-' | cut -c1-24; }

PROJECT_UUID=$(gen_uuid)
TARGET_UUID=$(gen_uuid)
TEST_TARGET_UUID=$(gen_uuid)
MAIN_GROUP=$(gen_uuid)
PRODUCTS_GROUP=$(gen_uuid)
SOURCES_GROUP=$(gen_uuid)
TESTS_GROUP=$(gen_uuid)
APP_PRODUCT=$(gen_uuid)
TEST_PRODUCT=$(gen_uuid)
BUILD_CONFIG_LIST=$(gen_uuid)
TARGET_CONFIG_LIST=$(gen_uuid)
TEST_CONFIG_LIST=$(gen_uuid)
DEBUG_CONFIG=$(gen_uuid)
RELEASE_CONFIG=$(gen_uuid)
TARGET_DEBUG=$(gen_uuid)
TARGET_RELEASE=$(gen_uuid)
TEST_DEBUG=$(gen_uuid)
TEST_RELEASE=$(gen_uuid)
SOURCES_PHASE=$(gen_uuid)
FRAMEWORKS_PHASE=$(gen_uuid)
RESOURCES_PHASE=$(gen_uuid)
TEST_SOURCES_PHASE=$(gen_uuid)
TEST_FRAMEWORKS_PHASE=$(gen_uuid)
PROJECT_REF=$(gen_uuid)

declare -A FILE_REFS
declare -A BUILD_REFS

PBX=""

# File references and build files for app sources
SOURCE_ENTRIES=""
BUILD_ENTRIES=""
for f in "${SWIFT_FILES[@]}"; do
    rel="${f#$ROOT/}"
    ref=$(gen_uuid)
    build=$(gen_uuid)
    FILE_REFS["$f"]=$ref
    BUILD_REFS["$f"]=$build
    SOURCE_ENTRIES+="
		${ref} /* $(basename "$f") */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = \"${rel}\"; sourceTree = SOURCE_ROOT; };"
    BUILD_ENTRIES+="
		${build} /* $(basename "$f") in Sources */ = {isa = PBXBuildFile; fileRef = ${ref} /* $(basename "$f") */; };"
done

# Test files
TEST_SOURCE_ENTRIES=""
TEST_BUILD_ENTRIES=""
for f in "${TEST_FILES[@]}"; do
    rel="${f#$ROOT/}"
    ref=$(gen_uuid)
    build=$(gen_uuid)
    FILE_REFS["$f"]=$ref
    BUILD_REFS["$f"]=$build
    TEST_SOURCE_ENTRIES+="
		${ref} /* $(basename "$f") */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = \"${rel}\"; sourceTree = SOURCE_ROOT; };"
    TEST_BUILD_ENTRIES+="
		${build} /* $(basename "$f") in Sources */ = {isa = PBXBuildFile; fileRef = ${ref} /* $(basename "$f") */; };"
done

# Sources build phase file list
SOURCES_LIST=""
for f in "${SWIFT_FILES[@]}"; do
    SOURCES_LIST+="
				${BUILD_REFS[$f]} /* $(basename "$f") in Sources */,"
done

TEST_SOURCES_LIST=""
for f in "${TEST_FILES[@]}"; do
    TEST_SOURCES_LIST+="
				${BUILD_REFS[$f]} /* $(basename "$f") in Sources */,"
done

# Group children for sources
GROUP_CHILDREN=""
for f in "${SWIFT_FILES[@]}"; do
    GROUP_CHILDREN+="
				${FILE_REFS[$f]} /* $(basename "$f") */,"
done

cat > "$PROJECT_DIR/project.pbxproj" << PBXPROJ
// !\$*UTF8*\$!
{
	archiveVersion = 1;
	classes = {
	};
	objectVersion = 56;
	objects = {

/* Begin PBXBuildFile section */${BUILD_ENTRIES}${TEST_BUILD_ENTRIES}
/* End PBXBuildFile section */

/* Begin PBXFileReference section */
		${APP_PRODUCT} /* SchulNoten.app */ = {isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = SchulNoten.app; sourceTree = BUILT_PRODUCTS_DIR; };
		${TEST_PRODUCT} /* SchulNotenTests.xctest */ = {isa = PBXFileReference; explicitFileType = wrapper.cfbundle; includeInIndex = 0; path = SchulNotenTests.xctest; sourceTree = BUILT_PRODUCTS_DIR; };${SOURCE_ENTRIES}${TEST_SOURCE_ENTRIES}
/* End PBXFileReference section */

/* Begin PBXFrameworksBuildPhase section */
		${FRAMEWORKS_PHASE} /* Frameworks */ = {
			isa = PBXFrameworksBuildPhase;
			buildActionMask = 2147483647;
			files = (
			);
			runOnlyForDeploymentPostprocessing = 0;
		};
		${TEST_FRAMEWORKS_PHASE} /* Frameworks */ = {
			isa = PBXFrameworksBuildPhase;
			buildActionMask = 2147483647;
			files = (
			);
			runOnlyForDeploymentPostprocessing = 0;
		};
/* End PBXFrameworksBuildPhase section */

/* Begin PBXGroup section */
		${MAIN_GROUP} = {
			isa = PBXGroup;
			children = (
				${SOURCES_GROUP} /* SchulNoten */,
				${TESTS_GROUP} /* SchulNotenTests */,
				${PRODUCTS_GROUP} /* Products */,
			);
			sourceTree = "<group>";
		};
		${PRODUCTS_GROUP} /* Products */ = {
			isa = PBXGroup;
			children = (
				${APP_PRODUCT} /* SchulNoten.app */,
				${TEST_PRODUCT} /* SchulNotenTests.xctest */,
			);
			name = Products;
			sourceTree = "<group>";
		};
		${SOURCES_GROUP} /* SchulNoten */ = {
			isa = PBXGroup;
			children = (${GROUP_CHILDREN}
			);
			name = SchulNoten;
			sourceTree = "<group>";
		};
		${TESTS_GROUP} /* SchulNotenTests */ = {
			isa = PBXGroup;
			children = (
				${FILE_REFS[${TEST_FILES[0]}]} /* GradeCalculatorTests.swift */,
			);
			name = SchulNotenTests;
			sourceTree = "<group>";
		};
/* End PBXGroup section */

/* Begin PBXNativeTarget section */
		${TARGET_UUID} /* SchulNoten */ = {
			isa = PBXNativeTarget;
			buildConfigurationList = ${TARGET_CONFIG_LIST} /* Build configuration list for PBXNativeTarget "SchulNoten" */;
			buildPhases = (
				${SOURCES_PHASE} /* Sources */,
				${FRAMEWORKS_PHASE} /* Frameworks */,
				${RESOURCES_PHASE} /* Resources */,
			);
			buildRules = (
			);
			dependencies = (
			);
			name = SchulNoten;
			productName = SchulNoten;
			productReference = ${APP_PRODUCT} /* SchulNoten.app */;
			productType = "com.apple.product-type.application";
		};
		${TEST_TARGET_UUID} /* SchulNotenTests */ = {
			isa = PBXNativeTarget;
			buildConfigurationList = ${TEST_CONFIG_LIST} /* Build configuration list for PBXNativeTarget "SchulNotenTests" */;
			buildPhases = (
				${TEST_SOURCES_PHASE} /* Sources */,
				${TEST_FRAMEWORKS_PHASE} /* Frameworks */,
			);
			buildRules = (
			);
			dependencies = (
			);
			name = SchulNotenTests;
			productName = SchulNotenTests;
			productReference = ${TEST_PRODUCT} /* SchulNotenTests.xctest */;
			productType = "com.apple.product-type.bundle.unit-test";
		};
/* End PBXNativeTarget section */

/* Begin PBXProject section */
		${PROJECT_UUID} /* Project object */ = {
			isa = PBXProject;
			attributes = {
				BuildIndependentTargetsInParallel = 1;
				LastSwiftUpdateCheck = 1600;
				LastUpgradeCheck = 1600;
				TargetAttributes = {
					${TARGET_UUID} = {
						CreatedOnToolsVersion = 16.0;
					};
					${TEST_TARGET_UUID} = {
						CreatedOnToolsVersion = 16.0;
						TestTargetID = ${TARGET_UUID};
					};
				};
			};
			buildConfigurationList = ${BUILD_CONFIG_LIST} /* Build configuration list for PBXProject "SchulNoten" */;
			compatibilityVersion = "Xcode 14.0";
			developmentRegion = de;
			hasScannedForEncodings = 0;
			knownRegions = (
				de,
				Base,
			);
			mainGroup = ${MAIN_GROUP};
			productRefGroup = ${PRODUCTS_GROUP} /* Products */;
			projectDirPath = "";
			projectRoot = "";
			targets = (
				${TARGET_UUID} /* SchulNoten */,
				${TEST_TARGET_UUID} /* SchulNotenTests */,
			);
		};
/* End PBXProject section */

/* Begin PBXResourcesBuildPhase section */
		${RESOURCES_PHASE} /* Resources */ = {
			isa = PBXResourcesBuildPhase;
			buildActionMask = 2147483647;
			files = (
			);
			runOnlyForDeploymentPostprocessing = 0;
		};
/* End PBXResourcesBuildPhase section */

/* Begin PBXSourcesBuildPhase section */
		${SOURCES_PHASE} /* Sources */ = {
			isa = PBXSourcesBuildPhase;
			buildActionMask = 2147483647;
			files = (${SOURCES_LIST}
			);
			runOnlyForDeploymentPostprocessing = 0;
		};
		${TEST_SOURCES_PHASE} /* Sources */ = {
			isa = PBXSourcesBuildPhase;
			buildActionMask = 2147483647;
			files = (${TEST_SOURCES_LIST}
			);
			runOnlyForDeploymentPostprocessing = 0;
		};
/* End PBXSourcesBuildPhase section */

/* Begin XCBuildConfiguration section */
		${DEBUG_CONFIG} /* Debug */ = {
			isa = XCBuildConfiguration;
			buildSettings = {
				ALWAYS_SEARCH_USER_PATHS = NO;
				CLANG_ENABLE_MODULES = YES;
				CLANG_ENABLE_OBJC_ARC = YES;
				COPY_PHASE_STRIP = NO;
				DEBUG_INFORMATION_FORMAT = dwarf;
				ENABLE_STRICT_OBJC_MSGSEND = YES;
				ENABLE_TESTABILITY = YES;
				GCC_DYNAMIC_NO_PIC = NO;
				GCC_OPTIMIZATION_LEVEL = 0;
				GCC_PREPROCESSOR_DEFINITIONS = (
					"DEBUG=1",
					"\$(inherited)",
				);
				IPHONEOS_DEPLOYMENT_TARGET = 17.0;
				MTL_ENABLE_DEBUG_INFO = INCLUDE_SOURCE;
				ONLY_ACTIVE_ARCH = YES;
				SDKROOT = iphoneos;
				SWIFT_ACTIVE_COMPILATION_CONDITIONS = "DEBUG \$(inherited)";
				SWIFT_OPTIMIZATION_LEVEL = "-Onone";
				SWIFT_VERSION = 5.0;
			};
			name = Debug;
		};
		${RELEASE_CONFIG} /* Release */ = {
			isa = XCBuildConfiguration;
			buildSettings = {
				ALWAYS_SEARCH_USER_PATHS = NO;
				CLANG_ENABLE_MODULES = YES;
				CLANG_ENABLE_OBJC_ARC = YES;
				COPY_PHASE_STRIP = NO;
				DEBUG_INFORMATION_FORMAT = "dwarf-with-dsym";
				ENABLE_NS_ASSERTIONS = NO;
				ENABLE_STRICT_OBJC_MSGSEND = YES;
				IPHONEOS_DEPLOYMENT_TARGET = 17.0;
				MTL_ENABLE_DEBUG_INFO = NO;
				SDKROOT = iphoneos;
				SWIFT_COMPILATION_MODE = wholemodule;
				SWIFT_VERSION = 5.0;
				VALIDATE_PRODUCT = YES;
			};
			name = Release;
		};
		${TARGET_DEBUG} /* Debug */ = {
			isa = XCBuildConfiguration;
			buildSettings = {
				ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
				ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;
				CODE_SIGN_STYLE = Automatic;
				CURRENT_PROJECT_VERSION = 1;
				DEVELOPMENT_TEAM = "";
				ENABLE_PREVIEWS = YES;
				GENERATE_INFOPLIST_FILE = YES;
				INFOPLIST_KEY_CFBundleDisplayName = SchulNoten;
				INFOPLIST_KEY_UIApplicationSceneManifest_Generation = YES;
				INFOPLIST_KEY_UILaunchScreen_Generation = YES;
				INFOPLIST_KEY_UISupportedInterfaceOrientations = UIInterfaceOrientationPortrait;
				LD_RUNPATH_SEARCH_PATHS = (
					"\$(inherited)",
					"@executable_path/Frameworks",
				);
				MARKETING_VERSION = 1.0;
				PRODUCT_BUNDLE_IDENTIFIER = de.schulnoten.app;
				PRODUCT_NAME = "\$(TARGET_NAME)";
				SUPPORTED_PLATFORMS = "iphoneos iphonesimulator";
				SUPPORTS_MACCATALYST = NO;
				SWIFT_EMIT_LOC_STRINGS = YES;
				TARGETED_DEVICE_FAMILY = 1;
			};
			name = Debug;
		};
		${TARGET_RELEASE} /* Release */ = {
			isa = XCBuildConfiguration;
			buildSettings = {
				ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
				ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;
				CODE_SIGN_STYLE = Automatic;
				CURRENT_PROJECT_VERSION = 1;
				DEVELOPMENT_TEAM = "";
				ENABLE_PREVIEWS = YES;
				GENERATE_INFOPLIST_FILE = YES;
				INFOPLIST_KEY_CFBundleDisplayName = SchulNoten;
				INFOPLIST_KEY_UIApplicationSceneManifest_Generation = YES;
				INFOPLIST_KEY_UILaunchScreen_Generation = YES;
				INFOPLIST_KEY_UISupportedInterfaceOrientations = UIInterfaceOrientationPortrait;
				LD_RUNPATH_SEARCH_PATHS = (
					"\$(inherited)",
					"@executable_path/Frameworks",
				);
				MARKETING_VERSION = 1.0;
				PRODUCT_BUNDLE_IDENTIFIER = de.schulnoten.app;
				PRODUCT_NAME = "\$(TARGET_NAME)";
				SUPPORTED_PLATFORMS = "iphoneos iphonesimulator";
				SUPPORTS_MACCATALYST = NO;
				SWIFT_EMIT_LOC_STRINGS = YES;
				TARGETED_DEVICE_FAMILY = 1;
			};
			name = Release;
		};
		${TEST_DEBUG} /* Debug */ = {
			isa = XCBuildConfiguration;
			buildSettings = {
				BUNDLE_LOADER = "\$(TEST_HOST)";
				CODE_SIGN_STYLE = Automatic;
				CURRENT_PROJECT_VERSION = 1;
				GENERATE_INFOPLIST_FILE = YES;
				IPHONEOS_DEPLOYMENT_TARGET = 17.0;
				MARKETING_VERSION = 1.0;
				PRODUCT_BUNDLE_IDENTIFIER = de.schulnoten.app.tests;
				PRODUCT_NAME = "\$(TARGET_NAME)";
				SWIFT_EMIT_LOC_STRINGS = NO;
				SWIFT_VERSION = 5.0;
				TARGETED_DEVICE_FAMILY = 1;
				TEST_HOST = "\$(BUILT_PRODUCTS_DIR)/SchulNoten.app/\$(BUNDLE_EXECUTABLE_FOLDER_PATH)/SchulNoten";
			};
			name = Debug;
		};
		${TEST_RELEASE} /* Release */ = {
			isa = XCBuildConfiguration;
			buildSettings = {
				BUNDLE_LOADER = "\$(TEST_HOST)";
				CODE_SIGN_STYLE = Automatic;
				CURRENT_PROJECT_VERSION = 1;
				GENERATE_INFOPLIST_FILE = YES;
				IPHONEOS_DEPLOYMENT_TARGET = 17.0;
				MARKETING_VERSION = 1.0;
				PRODUCT_BUNDLE_IDENTIFIER = de.schulnoten.app.tests;
				PRODUCT_NAME = "\$(TARGET_NAME)";
				SWIFT_EMIT_LOC_STRINGS = NO;
				SWIFT_VERSION = 5.0;
				TARGETED_DEVICE_FAMILY = 1;
				TEST_HOST = "\$(BUILT_PRODUCTS_DIR)/SchulNoten.app/\$(BUNDLE_EXECUTABLE_FOLDER_PATH)/SchulNoten";
			};
			name = Release;
		};
/* End XCBuildConfiguration section */

/* Begin XCConfigurationList section */
		${BUILD_CONFIG_LIST} /* Build configuration list for PBXProject "SchulNoten" */ = {
			isa = XCConfigurationList;
			buildConfigurations = (
				${DEBUG_CONFIG} /* Debug */,
				${RELEASE_CONFIG} /* Release */,
			);
			defaultConfigurationIsVisible = 0;
			defaultConfigurationName = Release;
		};
		${TARGET_CONFIG_LIST} /* Build configuration list for PBXNativeTarget "SchulNoten" */ = {
			isa = XCConfigurationList;
			buildConfigurations = (
				${TARGET_DEBUG} /* Debug */,
				${TARGET_RELEASE} /* Release */,
			);
			defaultConfigurationIsVisible = 0;
			defaultConfigurationName = Release;
		};
		${TEST_CONFIG_LIST} /* Build configuration list for PBXNativeTarget "SchulNotenTests" */ = {
			isa = XCConfigurationList;
			buildConfigurations = (
				${TEST_DEBUG} /* Debug */,
				${TEST_RELEASE} /* Release */,
			);
			defaultConfigurationIsVisible = 0;
			defaultConfigurationName = Release;
		};
/* End XCConfigurationList section */
	};
	rootObject = ${PROJECT_UUID} /* Project object */;
}
PBXPROJ

echo "Created $PROJECT_DIR/project.pbxproj"
