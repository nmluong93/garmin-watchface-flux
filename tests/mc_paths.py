"""
Paths of the Monkey C sources: shared code in source/, one folder per store app in faces/.
Imported by the tests so every rule covers the shared code and every face.
"""
import glob
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
SOURCE_DIR = os.path.join(ROOT, "source")
FACES_DIR = os.path.join(ROOT, "faces")


def faces():
    """Face folder names (each one a store app with its own manifest and monkey.jungle)."""
    return sorted(f for f in os.listdir(FACES_DIR)
                  if os.path.isfile(os.path.join(FACES_DIR, f, "monkey.jungle")))


def face_dir(face):
    return os.path.join(FACES_DIR, face)


def face_mc_files(face):
    return sorted(glob.glob(os.path.join(FACES_DIR, face, "source", "**", "*.mc"),
                            recursive=True))


def shared_mc_files():
    return sorted(glob.glob(os.path.join(SOURCE_DIR, "**", "*.mc"), recursive=True))


def all_mc_files():
    """Shared code and every face's code."""
    files = shared_mc_files()
    for face in faces():
        files += face_mc_files(face)
    return files


def face_draw_files():
    """Every face's drawing code (not its tests): the layers/components of the old layout."""
    return [p for face in faces() for p in face_mc_files(face)
            if os.sep + "tests" + os.sep not in p]
