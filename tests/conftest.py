"""
Pytest configuration for garmin-watchface-flux test suite.
Shared fixtures and session-level setup.
"""
import os
import pytest


@pytest.fixture(scope="session")
def source_dir():
    """Absolute path to the source/ directory."""
    return os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "source"))


@pytest.fixture(scope="session")
def all_mc_sources(source_dir):
    """Dict of {filename: content} for every .mc file in the project."""
    import glob
    sources = {}
    for path in glob.glob(os.path.join(source_dir, "**", "*.mc"), recursive=True):
        name = os.path.relpath(path, source_dir)
        with open(path) as f:
            sources[name] = f.read()
    return sources
