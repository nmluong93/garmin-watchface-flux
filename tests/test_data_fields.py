"""
Consistency checks for the data field options (CLAUDE.md Section 5):
every option offered in settings.xml must have a FIELD_* constant, a string, a text case
and an icon case in FieldFormatter, and options the Forerunner 55 can't show are not offered.
"""
import os
import re
import xml.etree.ElementTree as ET

ROOT = os.path.join(os.path.dirname(__file__), "..")
SETTINGS = os.path.join(ROOT, "resources", "settings", "settings.xml")   # shared by every face
STRINGS = os.path.join(ROOT, "resources", "strings", "strings.xml")
PROPERTIES = os.path.join(ROOT, "faces", "flux", "resources", "settings", "properties.xml")
MANAGER = os.path.join(ROOT, "source", "settings", "SettingsManager.mc")
METRICS = os.path.join(ROOT, "source", "data", "FieldFormatter.mc")

FIELD_KEYS = ["fieldTopLeft", "fieldTopRight", "fieldRight", "fieldBottom",
              "fieldGaugeLeft", "fieldGaugeRight"]
NOT_ON_FR55 = {4, 8}   # floors (no barometer), Pulse Ox (no sensor)


def _field_constants():
    src = open(MANAGER).read()
    return {int(v): n for n, v in re.findall(r"^const (FIELD_\w+)\s*=\s*(\d+);", src, re.M)}


def _options(key):
    root = ET.parse(SETTINGS).getroot()
    for setting in root.iter("setting"):
        if setting.get("propertyKey") == key:
            return [(int(e.get("value")), e.text.strip()) for e in setting.iter("listEntry")]
    raise AssertionError(f"setting {key} missing")


def _function_body(src, name):
    start = src.index(f"static function {name}(")
    end = src.index("\n    }\n", start)
    return src[start:end]


def test_all_six_slots_offer_the_same_options():
    first = _options(FIELD_KEYS[0])
    assert len(first) >= 38
    for key in FIELD_KEYS[1:]:
        assert _options(key) == first, key


def test_every_option_has_a_constant_string_text_and_icon():
    constants = _field_constants()
    strings = {s.get("id") for s in ET.parse(STRINGS).getroot().iter("string")}
    src = open(METRICS).read()
    text_body = _function_body(src, "getFieldText")
    icon_body = _function_body(src, "getFieldIcon")
    for value, label in _options(FIELD_KEYS[0]):
        assert value in constants, f"no FIELD_ constant for {value}"
        name = constants[value]
        assert label.startswith("@Strings."), label
        assert label[len("@Strings."):] in strings, f"missing string {label}"
        if name == "FIELD_NONE":
            continue
        assert f"case {name}:" in text_body, f"{name} has no text case"
        assert f"case {name}:" in icon_body, f"{name} has no icon case"


def test_field_ids_are_unique():
    src = open(MANAGER).read()
    values = re.findall(r"^const FIELD_\w+\s*=\s*(\d+);", src, re.M)
    assert len(values) == len(set(values))


def test_options_the_fr55_cannot_show_are_not_offered():
    offered = {v for v, _ in _options(FIELD_KEYS[0])}
    assert not (offered & NOT_ON_FR55)


def test_defaults_are_offered_options():
    offered = {v for v, _ in _options(FIELD_KEYS[0])}
    props = {p.get("id"): p.text.strip() for p in ET.parse(PROPERTIES).getroot().iter("property")}
    for key in FIELD_KEYS:
        assert int(props[key]) in offered, key
    # The weather fields the user cares most about are on by default.
    defaults = {int(props[k]) for k in FIELD_KEYS}
    constants = {n: v for v, n in _field_constants().items()}
    assert {constants["FIELD_RAIN_CHANCE"], constants["FIELD_HUMIDITY"],
            constants["FIELD_CITY"]} <= defaults


def test_gauge_fields_default_to_heart_rate_and_body_battery():
    """Fields 5 and 6 (Flux side gauges) keep the original look by default, in every face
    and in SettingsManager's own fallback."""
    constants = {n: v for v, n in _field_constants().items()}
    for face in ("flux", "minimal"):
        path = os.path.join(ROOT, "faces", face, "resources", "settings", "properties.xml")
        props = {p.get("id"): p.text.strip() for p in ET.parse(path).getroot().iter("property")}
        assert int(props["fieldGaugeLeft"]) == constants["FIELD_HEART_RATE"], face
        assert int(props["fieldGaugeRight"]) == constants["FIELD_BODY_BATTERY"], face
    src = open(MANAGER).read()
    assert "_dataField5     = FIELD_HEART_RATE;" in src
    assert "_dataField6     = FIELD_BODY_BATTERY;" in src
