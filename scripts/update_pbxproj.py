#!/usr/bin/env python3
import uuid
from pathlib import Path

PBX = Path(__file__).resolve().parents[1] / "SchulNoten.xcodeproj/project.pbxproj"
text = PBX.read_text()

NEW_MAIN = [
    "SchulNoten/Models/Absence.swift",
    "SchulNoten/Services/TimetableLogic.swift",
    "SchulNoten/Services/GoalValidationService.swift",
    "SchulNoten/Services/AttestStorage.swift",
    "SchulNoten/Services/WidgetDataStore.swift",
    "SchulNoten/Views/Components/ShakeEffect.swift",
    "SchulNoten/Views/Calendar/CompactAddEventOverlay.swift",
    "SchulNoten/Views/Calendar/AddAbsenceView.swift",
]

def uid():
    return uuid.uuid4().hex[:24].upper()

def name(path):
    return Path(path).name

entries = []
for path in NEW_MAIN:
    fr, bf = uid(), uid()
    n = name(path)
    entries.append((path, n, fr, bf))

build_lines = []
ref_lines = []
group_lines = []
source_lines = []

for path, n, fr, bf in entries:
    build_lines.append(f"\t\t{bf} /* {n} in Sources */ = {{isa = PBXBuildFile; fileRef = {fr} /* {n} */; }};")
    ref_lines.append(f"\t\t{fr} /* {n} */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = \"{path}\"; sourceTree = SOURCE_ROOT; }};")
    group_lines.append(f"\t\t\t\t{fr} /* {n} */,")
    source_lines.append(f"\t\t\t\t{bf} /* {n} in Sources */,")

text = text.replace("/* End PBXBuildFile section */", "\n".join(build_lines) + "\n/* End PBXBuildFile section */")
text = text.replace("/* End PBXFileReference section */", "\n".join(ref_lines) + "\n/* End PBXFileReference section */")
text = text.replace(
    "2E13988E1DEE452AA54ED9C6 /* TimetableView.swift */,",
    "2E13988E1DEE452AA54ED9C6 /* TimetableView.swift */,\n" + "\n".join(group_lines),
)
text = text.replace(
    "30C29610C847438B99DABED4 /* TimetableView.swift in Sources */, );",
    "30C29610C847438B99DABED4 /* TimetableView.swift in Sources */,\n" + "\n".join(source_lines) + " );",
)

PBX.write_text(text)
print("Updated", PBX)
