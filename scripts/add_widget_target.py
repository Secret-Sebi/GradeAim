#!/usr/bin/env python3
import uuid
from pathlib import Path

PBX = Path(__file__).resolve().parents[1] / "SchulNoten.xcodeproj/project.pbxproj"
text = PBX.read_text()

if "SchulNotenWidgets.appex" in text:
    print("Widget target already present")
    raise SystemExit(0)

def uid():
    return uuid.uuid4().hex[:24].upper()

widget_product = uid()
widget_file_ref = uid()
widget_build_file = uid()
widget_embed = uid()
widget_target = uid()
widget_sources = uid()
widget_frameworks = uid()
widget_config_list = uid()
widget_debug = uid()
widget_release = uid()
widget_dep = uid()
widget_proxy = uid()
widget_group = uid()

text = text.replace(
    "/* End PBXBuildFile section */",
    f"\t\t{widget_build_file} /* SchulNotenWidgets.swift in Sources */ = {{isa = PBXBuildFile; fileRef = {widget_file_ref} /* SchulNotenWidgets.swift */; }};\n"
    f"\t\t{widget_embed} /* SchulNotenWidgets.appex in Embed Foundation Extensions */ = {{isa = PBXBuildFile; fileRef = {widget_product} /* SchulNotenWidgets.appex */; settings = {{ATTRIBUTES = (RemoveHeadersOnCopy, ); }}; }};\n"
    "/* End PBXBuildFile section */"
)

text = text.replace(
    "/* End PBXFileReference section */",
    f"\t\t{widget_file_ref} /* SchulNotenWidgets.swift */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = \"SchulNotenWidgets/SchulNotenWidgets.swift\"; sourceTree = SOURCE_ROOT; }};\n"
    f"\t\t{widget_product} /* SchulNotenWidgets.appex */ = {{isa = PBXFileReference; explicitFileType = \"wrapper.app-extension\"; includeInIndex = 0; path = SchulNotenWidgets.appex; sourceTree = BUILT_PRODUCTS_DIR; }};\n"
    "/* End PBXFileReference section */"
)

text = text.replace(
    "B3C325600AAA41CA9A793058 = { isa = PBXGroup; children = (A5CD3A172FEC4FE8B9FECC8E /* SchulNoten */, 075AE0F98DB349549F817A7C /* SchulNotenTests */, A8B9055113894292AD05F793 /* Products */,); sourceTree = \"<group>\"; };",
    f"B3C325600AAA41CA9A793058 = {{ isa = PBXGroup; children = (A5CD3A172FEC4FE8B9FECC8E /* SchulNoten */, 075AE0F98DB349549F817A7C /* SchulNotenTests */, {widget_group} /* SchulNotenWidgets */, A8B9055113894292AD05F793 /* Products */,); sourceTree = \"<group>\"; }};"
)

text = text.replace(
    "A8B9055113894292AD05F793 /* Products */ = { isa = PBXGroup; children = (C58A5053F2DD40068856189B /* SchulNoten.app */, 1ADCE94626154223979A398F /* SchulNotenTests.xctest */,); name = Products; sourceTree = \"<group>\"; };",
    f"A8B9055113894292AD05F793 /* Products */ = {{ isa = PBXGroup; children = (C58A5053F2DD40068856189B /* SchulNoten.app */, 1ADCE94626154223979A398F /* SchulNotenTests.xctest */, {widget_product} /* SchulNotenWidgets.appex */,); name = Products; sourceTree = \"<group>\"; }};"
)

text = text.replace(
    "/* End PBXGroup section */",
    f"\t\t{widget_group} /* SchulNotenWidgets */ = {{ isa = PBXGroup; children = ({widget_file_ref} /* SchulNotenWidgets.swift */,); name = SchulNotenWidgets; sourceTree = \"<group>\"; }};\n/* End PBXGroup section */"
)

text = text.replace(
    "/* End PBXFrameworksBuildPhase section */",
    f"\t\t{widget_frameworks} /* Frameworks */ = {{ isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0; }};\n"
    f"\t\tA1EMBED0000000000000001 /* Embed Foundation Extensions */ = {{ isa = PBXCopyFilesBuildPhase; buildActionMask = 2147483647; dstPath = \"\"; dstSubfolderSpec = 13; files = ({widget_embed} /* SchulNotenWidgets.appex in Embed Foundation Extensions */,); name = \"Embed Foundation Extensions\"; runOnlyForDeploymentPostprocessing = 0; }};\n"
    "/* End PBXFrameworksBuildPhase section */"
)

text = text.replace(
    "D077C780DE5844029EE5F65E /* SchulNoten */ = { isa = PBXNativeTarget; buildConfigurationList = F84D8E7F954746E0A5530015; buildPhases = (D54C9BCFB5AF4FBB8E53AB2B /* Sources */, A43E2A5E3B4A44B1BB5AD044 /* Frameworks */, 83770B0712014690A4308E65 /* Resources */,); buildRules = (); dependencies = (); name = SchulNoten;",
    "D077C780DE5844029EE5F65E /* SchulNoten */ = { isa = PBXNativeTarget; buildConfigurationList = F84D8E7F954746E0A5530015; buildPhases = (D54C9BCFB5AF4FBB8E53AB2B /* Sources */, A43E2A5E3B4A44B1BB5AD044 /* Frameworks */, 83770B0712014690A4308E65 /* Resources */, A1EMBED0000000000000001 /* Embed Foundation Extensions */,); buildRules = (); dependencies = (" + f"{widget_dep} /* PBXTargetDependency */," + "); name = SchulNoten;"
)

text = text.replace(
    "/* End PBXNativeTarget section */",
    f"\t\t{widget_target} /* SchulNotenWidgets */ = {{ isa = PBXNativeTarget; buildConfigurationList = {widget_config_list}; buildPhases = ({widget_sources} /* Sources */, {widget_frameworks} /* Frameworks */,); buildRules = (); dependencies = (); name = SchulNotenWidgets; productName = SchulNotenWidgets; productReference = {widget_product} /* SchulNotenWidgets.appex */; productType = \"com.apple.product-type.app-extension\"; }};\n/* End PBXNativeTarget section */"
)

text = text.replace(
    "/* End PBXContainerItemProxy section */",
    f"\t\t{widget_proxy} /* PBXContainerItemProxy */ = {{ isa = PBXContainerItemProxy; containerPortal = E9BB3EE87BEF4A91B5914591; proxyType = 1; remoteGlobalIDString = {widget_target}; remoteInfo = SchulNotenWidgets; }};\n/* End PBXContainerItemProxy section */"
)

text = text.replace(
    "/* End PBXTargetDependency section */",
    f"\t\t{widget_dep} /* PBXTargetDependency */ = {{ isa = PBXTargetDependency; target = {widget_target} /* SchulNotenWidgets */; targetProxy = {widget_proxy} /* PBXContainerItemProxy */; }};\n/* End PBXTargetDependency section */"
)

text = text.replace(
    "/* End PBXSourcesBuildPhase section */",
    f"\t\t{widget_sources} /* Sources */ = {{ isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = ({widget_build_file} /* SchulNotenWidgets.swift in Sources */,); runOnlyForDeploymentPostprocessing = 0; }};\n/* End PBXSourcesBuildPhase section */"
)

text = text.replace(
    "targets = (D077C780DE5844029EE5F65E, B9B44C2B39D847A0821843EC,);",
    f"targets = (D077C780DE5844029EE5F65E, B9B44C2B39D847A0821843EC, {widget_target},);"
)

text = text.replace(
    "/* End XCBuildConfiguration section */",
    f"\t\t{widget_debug} /* Debug */ = {{ isa = XCBuildConfiguration; buildSettings = {{ CODE_SIGN_STYLE = Automatic; CURRENT_PROJECT_VERSION = 1; GENERATE_INFOPLIST_FILE = YES; INFOPLIST_KEY_CFBundleDisplayName = SchulNotenWidgets; INFOPLIST_KEY_NSHumanReadableCopyright = \"\"; IPHONEOS_DEPLOYMENT_TARGET = 17.0; LD_RUNPATH_SEARCH_PATHS = (\"$(inherited)\", \"@executable_path/Frameworks\", \"@executable_path/../../Frameworks\",); MARKETING_VERSION = 1.0; PRODUCT_BUNDLE_IDENTIFIER = de.schulnoten.app.widgets; PRODUCT_NAME = \"$(TARGET_NAME)\"; SKIP_INSTALL = YES; SWIFT_EMIT_LOC_STRINGS = YES; SWIFT_VERSION = 5.0; TARGETED_DEVICE_FAMILY = 1; }}; name = Debug; }};\n"
    f"\t\t{widget_release} /* Release */ = {{ isa = XCBuildConfiguration; buildSettings = {{ CODE_SIGN_STYLE = Automatic; CURRENT_PROJECT_VERSION = 1; GENERATE_INFOPLIST_FILE = YES; INFOPLIST_KEY_CFBundleDisplayName = SchulNotenWidgets; INFOPLIST_KEY_NSHumanReadableCopyright = \"\"; IPHONEOS_DEPLOYMENT_TARGET = 17.0; LD_RUNPATH_SEARCH_PATHS = (\"$(inherited)\", \"@executable_path/Frameworks\", \"@executable_path/../../Frameworks\",); MARKETING_VERSION = 1.0; PRODUCT_BUNDLE_IDENTIFIER = de.schulnoten.app.widgets; PRODUCT_NAME = \"$(TARGET_NAME)\"; SKIP_INSTALL = YES; SWIFT_EMIT_LOC_STRINGS = YES; SWIFT_VERSION = 5.0; TARGETED_DEVICE_FAMILY = 1; }}; name = Release; }};\n"
    "/* End XCBuildConfiguration section */"
)

text = text.replace(
    "/* End XCConfigurationList section */",
    f"\t\t{widget_config_list} = {{ isa = XCConfigurationList; buildConfigurations = ({widget_debug}, {widget_release},); defaultConfigurationIsVisible = 0; defaultConfigurationName = Release; }};\n/* End XCConfigurationList section */"
)

# App group for main target
text = text.replace(
    "PRODUCT_BUNDLE_IDENTIFIER = de.schulnoten.app;",
    "PRODUCT_BUNDLE_IDENTIFIER = de.schulnoten.app;\n\t\t\t\tCODE_SIGN_ENTITLEMENTS = SchulNoten/SchulNoten.entitlements;"
)

PBX.write_text(text)
print("Widget target added")
