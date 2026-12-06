"""
One codebase, several store apps (CLAUDE.md Section 2.4): every face in faces/<face>/ is its
own Connect IQ app with its own manifest, app id, name and icon, built from the shared code in
source/ plus its own face folder. These checks keep the faces independent, so redesigning one
face, or adding a new one, cannot change another.
"""
import os
import re
import xml.etree.ElementTree as ET

import pytest

from mc_paths import ROOT, face_dir, face_mc_files, faces, shared_mc_files

IQ = "{http://www.garmin.com/xml/connectiq}"


def _read(path):
    with open(path, encoding="utf-8") as fh:
        return fh.read()


def _code(path):
    """Source without // comments, so a comment naming a class is not a use."""
    return "\n".join(line.split("//", 1)[0] for line in _read(path).splitlines())


def _classes(paths):
    names = set()
    for path in paths:
        names |= set(re.findall(r"^\s*class\s+(\w+)", _read(path), re.M))
    return names


def _app(face):
    return ET.parse(os.path.join(face_dir(face), "manifest.xml")).getroot().find(
        f"{IQ}application")


def test_there_are_at_least_two_faces():
    assert {"flux", "minimal"} <= set(faces())


@pytest.mark.parametrize("face", faces())
def test_face_folder_is_a_complete_app(face):
    d = face_dir(face)
    for rel in ("monkey.jungle", "manifest.xml", "fonts.json",
                "source/FaceFactory.mc", "resources/strings/strings.xml",
                "resources/drawables/drawables.xml", "resources/drawables/launcher_icon.png"):
        assert os.path.isfile(os.path.join(d, rel)), f"faces/{face}/{rel} missing"
    jungle = _read(os.path.join(d, "monkey.jungle"))
    assert "project.manifest = manifest.xml" in jungle
    assert "base.sourcePath = ../../source;source" in jungle
    assert "base.resourcePath = ../../resources;resources" in jungle


def test_every_store_app_has_its_own_id_and_name():
    ids, names = {}, {}
    for face in faces():
        app = _app(face)
        assert app.get("type") == "watchface"
        assert app.get("entry") == "FluxApp"
        app_id = app.get("id")
        assert re.match(r"^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", app_id)
        assert app_id not in ids, f"{face} reuses the app id of {ids.get(app_id)}"
        ids[app_id] = face
        strings = _read(os.path.join(face_dir(face), "resources", "strings", "strings.xml"))
        name = re.search(r'<string id="AppName">([^<]+)</string>', strings).group(1)
        assert name not in names, f"{face} and {names.get(name)} are both called {name}"
        names[name] = face


def test_flux_keeps_its_store_app_id():
    """The Flux face is the app already in the store: its id must never change."""
    assert _app("flux").get("id") == "6172b01b-fc74-4496-8fa1-d397a1acbfc8"


def test_shared_strings_have_no_app_name():
    shared = _read(os.path.join(ROOT, "resources", "strings", "strings.xml"))
    assert 'id="AppName"' not in shared, "each face sets its own AppName"


def test_shared_code_never_names_a_face_class():
    """source/ talks to faces only through FaceDesign and FaceFactory."""
    face_classes = set()
    for face in faces():
        face_classes |= _classes(face_mc_files(face))
    face_classes.discard("FaceFactory")
    for path in shared_mc_files():
        code = _code(path)
        used = sorted(c for c in face_classes if re.search(rf"\b{c}\b", code))
        assert not used, f"{os.path.relpath(path, ROOT)} uses face classes {used}"


@pytest.mark.parametrize("face", faces())
def test_face_never_uses_another_face(face):
    """A face can only use shared code and its own classes, so faces can't affect each other."""
    others = set()
    for other in faces():
        if other != face:
            others |= _classes(face_mc_files(other))
    others -= _classes(face_mc_files(face))     # FaceFactory exists in every face
    for path in face_mc_files(face):
        code = _code(path)
        used = sorted(c for c in others if re.search(rf"\b{c}\b", code))
        assert not used, f"{os.path.relpath(path, ROOT)} uses {used} from another face"


@pytest.mark.parametrize("face", faces())
def test_face_has_one_face_design(face):
    """Every face extends the shared BaseFace (draw lifecycle written once) and only fills
    in its hooks, so a new face reuses everything and changes nothing shared."""
    files = face_mc_files(face)
    pattern = r"class\s+(\w+)\s+extends\s+(?:FaceDesign|BaseFace)\b"
    designs = [p for p in files if re.search(pattern, _read(p))]
    assert len(designs) == 1, f"faces/{face} needs exactly one face design, has {designs}"
    code = _read(designs[0])
    assert re.search(r"extends\s+BaseFace\b", code), f"{designs[0]} must extend BaseFace"
    for lifecycle in ("onLayout", "draw", "drawPartial", "release"):
        assert not re.search(rf"function\s+{lifecycle}\s*\(", code), \
            f"{designs[0]} overrides BaseFace.{lifecycle}: use the hooks instead"
    factory = _read(os.path.join(face_dir(face), "source", "FaceFactory.mc"))
    name = re.search(pattern, code).group(1)
    assert f"new {name}(" in factory


@pytest.mark.parametrize("face", faces())
def test_face_has_simulator_layout_tests(face):
    tests = [p for p in face_mc_files(face) if os.sep + "tests" + os.sep in p]
    assert tests, f"faces/{face} has no simulator layout tests (source/tests/*.mc)"
    code = "\n".join(_read(p) for p in tests)
    assert "(:test)" in code and "Overlap" in code


@pytest.mark.parametrize("face", faces())
def test_face_class_names_are_unique_within_the_face(face):
    seen = {}
    for path in face_mc_files(face) + shared_mc_files():
        for c in re.findall(r"^\s*class\s+(\w+)", _read(path), re.M):
            assert c not in seen, f"class {c} in {path} and {seen[c]}"
            seen[c] = path


@pytest.mark.parametrize("face", faces())
def test_face_defines_every_shared_setting_key(face):
    """SettingsManager (shared) reads every key; a key the app lacks crashes on the watch."""
    manager = _read(os.path.join(ROOT, "source", "settings", "SettingsManager.mc"))
    keys = set(re.findall(r'KEY_\w+\s*=\s*"(\w+)"', manager))
    props = _read(os.path.join(face_dir(face), "resources", "settings", "properties.xml"))
    defined = set(re.findall(r'<property id="(\w+)"', props))
    assert keys <= defined, f"faces/{face} properties.xml lacks {sorted(keys - defined)}"


def test_every_face_uses_the_flux_typeface():
    """All store apps share one look: the Rajdhani font of the Flux face."""
    import json
    for face in faces():
        fonts = json.loads(_read(os.path.join(face_dir(face), "fonts.json")))["fonts"]
        for font in fonts:
            assert font["ttf"].startswith("Rajdhani-"), f"{face} uses {font['ttf']}"


def test_settings_page_is_shared_by_every_face():
    """One settings.xml for all store apps: every face offers every setting (same
    functionality, different UI). A face sets only its defaults and position titles."""
    shared = os.path.join(ROOT, "resources", "settings", "settings.xml")
    assert os.path.isfile(shared)
    settings = _read(shared)
    shared_xml = _read(os.path.join(ROOT, "resources", "strings", "strings.xml"))
    shared_strings = set(re.findall(r'<string id="(\w+)"', shared_xml))
    for face in faces():
        own_page = os.path.join(face_dir(face), "resources", "settings", "settings.xml")
        assert not os.path.exists(own_page), f"faces/{face} has its own settings.xml"
        own = set(re.findall(r'<string id="(\w+)"', _read(os.path.join(
            face_dir(face), "resources", "strings", "strings.xml"))))
        assert not (own & shared_strings), f"faces/{face} redefines {sorted(own & shared_strings)}"
        for ref in set(re.findall(r"@Strings\.(\w+)", settings)):
            assert ref in own | shared_strings, f"faces/{face} lacks string {ref}"
