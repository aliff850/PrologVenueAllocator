"""
Bundle all modular Prolog source files in src/ into a single standalone .pl file
for final submission (msu_venue_planner.pl).

Usage:
    python scripts/bundle.py
"""

from pathlib import Path

ROOT_DIR = Path(__file__).resolve().parent.parent
SRC_DIR = ROOT_DIR / "src"
OUTPUT_FILE = ROOT_DIR / "msu_venue_planner.pl"

# Load order matching module dependencies
MODULE_ORDER = [
    "kb.pl",
    "nlp.pl",
    "decision.pl",
    "planner.pl",
    "explainer.pl",
    "server.pl",
    "main.pl",
]


def bundle() -> None:
    """TODO: Merge MODULE_ORDER files into OUTPUT_FILE, stripping local consult/1 directives."""
    print(f"Placeholder bundler ready. Target output: {OUTPUT_FILE}")
    print(f"Modules to bundle: {', '.join(MODULE_ORDER)}")


if __name__ == "__main__":
    bundle()
