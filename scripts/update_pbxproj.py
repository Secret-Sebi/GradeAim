#!/usr/bin/env python3
import uuid
from pathlib import Path

PBX = Path(__file__).resolve().parents[1] / "SchulNoten.xcodeproj/project.pbxproj"
text = PBX.read_text()

NEW = [
    "SchulNoten/Models/SubjectGradingRule.swift",
    "SchulNoten/Views/Components/TargetBoardView.swift",
    "SchulNoten/Views/Splash/SplashView.swift",
]

def uid():
    return uuid.uuid4().hex[:24].upper()

for path in NEW:
    name = Path(path).name
    if name in text:
        continue
    fr, bf = uid(), uid()
    text = text.replace("/* End PBXBuildFile section */", f"\t\t{bf} /* {name} in Sources */ = {{isa = PBXBuildFile; fileRef = {fr} /* {name} */; }};\n/* End PBXBuildFile section */")
    text = text.replace("/* End PBXFileReference section */", f"\t\t{fr} /* {name} */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = \"{path}\"; sourceTree = SOURCE_ROOT; }};\n/* End PBXFileReference section */")
    text = text.replace("30C29610C847438B99DABED4 /* TimetableView.swift in Sources */, );", f"30C29610C847438B99DABED4 /* TimetableView.swift in Sources */,\n\t\t\t\t{bf} /* {name} in Sources */, );")
    text = text.replace("2E13988E1DEE452AA54ED9C6 /* TimetableView.swift */,", f"2E13988E1DEE452AA54ED9C6 /* TimetableView.swift */,\n\t\t\t\t{fr} /* {name} */,")

PBX.write_text(text)
print("done")
