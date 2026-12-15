"""STEP 2 - Train (fine-tune) the grammar model on learners' writing.

    python ml/train_grammar_model.py              (use a GPU: see ml/train_grammar_colab.ipynb)
    python ml/train_grammar_model.py --limit 64 --epochs 1 --out ml/models/grammar_try   (quick check)

The base model already corrects English (T5, ~220 million parameters). Fine-tuning continues
its training on our learner data. After each epoch the validation loss is measured, and only
the best version is saved, so over-training cannot make the saved model worse.
"""
import argparse
import csv
import json
import random
import time
from pathlib import Path

import torch
from transformers import AutoModelForSeq2SeqLM, AutoTokenizer, get_linear_schedule_with_warmup

ML_DIR = Path(__file__).resolve().parent
DATA_DIR = ML_DIR / "data" / "grammar"
PROMPT = "grammar: "                             # same prefix as app/ai/hf_grammar.py
MAX_TOKENS = 128


def load(name: str, limit: int | None) -> list[tuple[str, str]]:
    with open(DATA_DIR / f"{name}.csv", newline="", encoding="utf8") as file:
        rows = [(row["wrong"], row["correct"]) for row in csv.DictReader(file)]
    random.Random(42).shuffle(rows)
    return rows[:limit] if limit else rows


def batches(rows, size, tokenizer, device):
    for i in range(0, len(rows), size):
        part = rows[i:i + size]
        options = dict(padding=True, truncation=True, max_length=MAX_TOKENS, return_tensors="pt")
        inputs = tokenizer([PROMPT + wrong for wrong, _ in part], **options)
        labels = tokenizer([correct for _, correct in part], **options)["input_ids"]
        labels[labels == tokenizer.pad_token_id] = -100        # padding is not part of the answer
        yield {**inputs.to(device), "labels": labels.to(device)}


@torch.no_grad()
def average_loss(model, rows, size, tokenizer, device) -> float:
    model.eval()
    losses = [model(**batch).loss.item() for batch in batches(rows, size, tokenizer, device)]
    return sum(losses) / len(losses)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--base", default="vennify/t5-base-grammar-correction")
    parser.add_argument("--out", default=str(ML_DIR / "models" / "grammar_t5_finetuned"))
    parser.add_argument("--epochs", type=int, default=3)
    parser.add_argument("--batch-size", type=int, default=16)
    parser.add_argument("--lr", type=float, default=5e-5)
    parser.add_argument("--limit", type=int, help="use only this many sentences (for a quick check)")
    args = parser.parse_args()

    torch.manual_seed(42)
    device = "cuda" if torch.cuda.is_available() else "cpu"
    print(f"Training on: {device}" + ("" if device == "cuda" else "  (VERY slow without a GPU)"))

    tokenizer = AutoTokenizer.from_pretrained(args.base)
    model = AutoModelForSeq2SeqLM.from_pretrained(args.base).to(device)
    train, validation = load("train", args.limit), load("validation", args.limit)
    print(f"{len(train)} training sentences, {len(validation)} validation sentences")

    optimizer = torch.optim.AdamW(model.parameters(), lr=args.lr, weight_decay=0.01)
    steps = -(-len(train) // args.batch_size) * args.epochs
    schedule = get_linear_schedule_with_warmup(optimizer, steps // 20, steps)

    best = average_loss(model, validation, args.batch_size, tokenizer, device)
    history = [{"epoch": 0, "train_loss": None, "validation_loss": round(best, 4)}]
    print(f"Before training: validation loss {best:.4f}")
    out, saved, started, step = Path(args.out), False, time.time(), 0

    for epoch in range(1, args.epochs + 1):
        model.train()
        random.Random(epoch).shuffle(train)
        total = count = 0
        for batch in batches(train, args.batch_size, tokenizer, device):
            loss = model(**batch).loss
            loss.backward()
            torch.nn.utils.clip_grad_norm_(model.parameters(), 1.0)
            optimizer.step()
            schedule.step()
            optimizer.zero_grad()
            total, count, step = total + loss.item(), count + 1, step + 1
            if step % 100 == 0:
                left = (time.time() - started) / step * (steps - step) / 60
                print(f"  step {step}/{steps}  loss {total / count:.4f}  about {left:.0f} min left", flush=True)

        validation_loss = average_loss(model, validation, args.batch_size, tokenizer, device)
        history.append({"epoch": epoch, "train_loss": round(total / count, 4),
                        "validation_loss": round(validation_loss, 4)})
        print(f"Epoch {epoch}: training loss {total / count:.4f}, validation loss {validation_loss:.4f}")
        if validation_loss < best:
            best, saved = validation_loss, True
            model.save_pretrained(out)
            tokenizer.save_pretrained(out)
            print(f"  best so far -> saved to {out}")

    if not saved:
        print("Training did not beat the base model, so nothing was saved.")
        return
    (out / "training_history.json").write_text(json.dumps({
        "base_model": args.base, "train_sentences": len(train), "epochs": args.epochs,
        "batch_size": args.batch_size, "learning_rate": args.lr,
        "minutes": round((time.time() - started) / 60, 1), "history": history,
    }, indent=2))


if __name__ == "__main__":
    main()
