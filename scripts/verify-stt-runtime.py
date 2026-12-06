#!/usr/bin/env python3
"""Validate the provisioned wake runtime without microphone or network access."""

import argparse
import json
import os
import sys

from importlib.metadata import version
from pathlib import Path
from tempfile import TemporaryDirectory


BASELINE = Path(__file__).resolve().parents[1] / "manifests/artifacts.json"


def seed_preferences(target, write_defaults):
    """Publish private defaults atomically if no operator configuration exists."""
    if target.exists() or target.is_symlink():
        return

    with TemporaryDirectory(prefix=".stt-defaults-", dir=target.parent) as directory:
        candidate = Path(directory) / target.name
        write_defaults(candidate)
        try:
            os.link(candidate, target)
        except FileExistsError:
            # Another writer created the preference file first.
            pass


def verify_runtime(root, seed_config):
    baseline = json.loads(BASELINE.read_text(encoding="utf-8"))["stt"]
    if ".".join(map(str, sys.version_info[:3])) != baseline["python"]:
        raise ValueError(f"Python STT esperado: {baseline['python']}")

    if version("vosk") != baseline["vosk"]:
        raise ValueError(f"Vosk esperado: {baseline['vosk']}")

    sys.path.insert(0, str(root))
    from stt.config import DEFAULT_WAKE_ALIAS, STTConfig, WAKE_ALIASES
    from stt.providers.vosk_model import VoskModelProvider
    from stt.service import ListeningService

    if not callable(ListeningService.load_wake_preferences):
        raise ValueError("Serviço de escuta sem suporte a preferências wake")

    template = root / "config/stt.example.json"
    defaults = json.loads(template.read_text(encoding="utf-8"))
    STTConfig.validate(defaults)
    if (
        defaults.get("wake_enabled") is not False
        or defaults.get("wake_alias") != DEFAULT_WAKE_ALIAS
    ):
        raise ValueError("O template deve iniciar com wake desativado e alias padrão")

    target = root / "config/stt.json"
    provider = VoskModelProvider()

    def verify_grammars(config):
        model = provider.load(root / "models/stt" / config["model"])
        for alias in WAKE_ALIASES:
            with provider.recognizer(model, config["sample_rate"], grammar=[alias, "[unk]"]):
                pass

    if (target.exists() or target.is_symlink()) and not target.is_file():
        raise ValueError("Configuração STT existente não é um arquivo válido")
    selected = STTConfig(target).load() if target.is_file() else defaults
    verify_grammars(selected)

    if seed_config:
        seed_preferences(target, lambda path: STTConfig(path).save(defaults))
        if not target.is_file():
            raise ValueError("Configuração STT existente não é um arquivo válido")
        saved = STTConfig(target).load()
        if saved["model"] != selected["model"]:
            verify_grammars(saved)

    print("STT e wake word verificados: Python, Vosk, modelo, gramáticas e preferências.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--lumi-root", type=Path, default=Path.home() / "lumi")
    parser.add_argument("--seed-config", action="store_true")
    args = parser.parse_args()
    try:
        verify_runtime(args.lumi_root.resolve(), args.seed_config)
    except (OSError, ValueError, KeyError, TypeError, ImportError, AttributeError, RuntimeError) as exc:
        print(f"STT/Wake: {exc}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
