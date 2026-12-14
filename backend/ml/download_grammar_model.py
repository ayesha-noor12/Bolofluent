"""Download the backup grammar model once (about 900 MB). Run from the backend folder:

    python -m ml.download_grammar_model

Afterwards it works offline. The model files are NOT committed to git (see .gitignore).
"""
from pathlib import Path

from huggingface_hub import snapshot_download

from app.ai.hf_grammar import HUB_MODEL

TARGET = Path(__file__).resolve().parent / "models" / "grammar_t5"


def main() -> None:
    print(f"Downloading {HUB_MODEL} to {TARGET} ...")
    snapshot_download(
        repo_id=HUB_MODEL,
        local_dir=TARGET,
        # only what transformers needs (skips duplicate TensorFlow/Flax weights)
        allow_patterns=["*.json", "*.safetensors", "pytorch_model.bin", "*.model", "*.txt"],
    )
    print("Done. The backup grammar checker is ready.")


if __name__ == "__main__":
    main()
