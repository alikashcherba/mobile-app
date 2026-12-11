#!/usr/bin/env python3
"""
Merge app_en.arb into locale ARB files and fill missing strings via Google Translate.
Preserves keys already translated (value differs from English).
Skips @@locale and @metadata blocks (copied from en).
ICU plural for categoryChallengeCount is set manually per language.
"""

from __future__ import annotations

import json
import re
import sys
import time
from pathlib import Path

try:
    from deep_translator import GoogleTranslator
except ImportError:
    print("pip install deep-translator", file=sys.stderr)
    raise

ROOT = Path(__file__).resolve().parents[1]
L10N = ROOT / "lib" / "l10n"
EN_PATH = L10N / "app_en.arb"

# deep-translator Google target codes
LANG_TARGETS = ("es", "hi", "ar", "fr", "pt", "bn", "ja", "de")

# Manual ICU plural — auto-translation breaks ICU syntax.
CATEGORY_CHALLENGE_COUNT: dict[str, str] = {
    "de": "{count, plural, one{1 Herausforderung} other{{count} Herausforderungen}}",
    "es": "{count, plural, one{1 desafío} other{{count} desafíos}}",
    "fr": "{count, plural, one{1 défi} other{{count} défis}}",
    "pt": "{count, plural, one{1 desafio} other{{count} desafios}}",
    "hi": "{count, plural, one{1 चुनौती} other{{count} चुनौटियाँ}}",
    "bn": "{count, plural, one{১টি চ্যালেঞ্জ} other{{count}টি চ্যালেঞ্জ}}",
    "ar": "{count, plural, one{تحدٍ واحد} other{{count} تحديات}}",
    "ja": "{count, plural, other{{count}チャレンジ}}",
}


def load_json(path: Path) -> dict:
    return json.loads(path.read_text(encoding="utf-8"))


def save_json(path: Path, data: dict) -> None:
    text = json.dumps(data, ensure_ascii=False, indent=2)
    path.write_text(text + "\n", encoding="utf-8")


_SIMPLE_PH = re.compile(r"\{([a-zA-Z_][a-zA-Z0-9_]*)\}")


def protect_placeholders(s: str) -> tuple[str, list[str]]:
    parts: list[str] = []

    def repl(m: re.Match[str]) -> str:
        parts.append(m.group(0))
        return f"⟦{len(parts) - 1}⟧"

    return _SIMPLE_PH.sub(repl, s), parts


def restore_placeholders(s: str, parts: list[str]) -> str:
    out = s
    for i, p in enumerate(parts):
        out = out.replace(f"⟦{i}⟧", p)
    return out


def translate_plain(translator: GoogleTranslator, s: str) -> str:
    if not s.strip():
        return s
    prot, parts = protect_placeholders(s)
    delay = 0.35
    for attempt in range(6):
        try:
            out = translator.translate(prot)
            return restore_placeholders(out, parts)
        except Exception as e:
            print(f"  retry {attempt + 1}: {e}", file=sys.stderr)
            time.sleep(delay)
            delay = min(delay * 1.75, 8.0)
    print(f"  giving up, keeping EN for: {s[:48]}...", file=sys.stderr)
    return s


def should_skip_auto_translate(value: str) -> bool:
    if "{count, plural" in value:
        return True
    return False


def merge_locale(target: str, en: dict[str, object], existing_path: Path) -> dict[str, object]:
    existing: dict[str, object] = {}
    if existing_path.exists():
        existing = load_json(existing_path)

    out: dict[str, object] = {}
    translator = GoogleTranslator(source="en", target=target)

    for key, val in en.items():
        if key == "@@locale":
            out[key] = target
            continue
        if key.startswith("@") and key != "@@locale":
            out[key] = val
            continue
        if not isinstance(val, str):
            out[key] = val
            continue

        # Keep existing translation if present and differs from English.
        prev = existing.get(key)
        if isinstance(prev, str) and prev != val:
            out[key] = prev
            continue

        if key == "categoryChallengeCount":
            out[key] = CATEGORY_CHALLENGE_COUNT.get(target, val)
            continue

        if should_skip_auto_translate(val):
            out[key] = val
            continue

        time.sleep(0.06)
        print(f"  {key}")
        out[key] = translate_plain(translator, val)

    return out


def main() -> None:
    targets = sys.argv[1:] if len(sys.argv) > 1 else list(LANG_TARGETS)
    for t in targets:
        if t not in LANG_TARGETS and t not in ("all",):
            print(f"Unknown locale: {t}", file=sys.stderr)
            sys.exit(1)

    en = load_json(EN_PATH)
    run_targets = list(LANG_TARGETS) if "all" in targets else targets
    for target in run_targets:
        path = L10N / f"app_{target}.arb"
        print(f"=== {target} -> {path.name}")
        merged = merge_locale(target, en, path)
        save_json(path, merged)
    print("Done. Run: flutter gen-l10n")


if __name__ == "__main__":
    main()
