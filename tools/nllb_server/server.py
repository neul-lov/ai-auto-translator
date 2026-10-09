"""Free local Korean<->English translation server for the app, using Meta's NLLB-200.

Run:  pip install -r requirements.txt && python server.py
The first run downloads the model (about 2.5 GB). The app talks to
http://127.0.0.1:8765 by default; use --host 0.0.0.0 to reach it from a phone
on the same Wi-Fi.
"""
import argparse

import torch
import uvicorn
from fastapi import FastAPI
from pydantic import BaseModel
from transformers import AutoModelForSeq2SeqLM, AutoTokenizer

MODEL = "facebook/nllb-200-distilled-600M"
CODES = {"ko": "kor_Hang", "en": "eng_Latn"}

device = "cuda" if torch.cuda.is_available() else ("mps" if torch.backends.mps.is_available() else "cpu")
tokenizer = AutoTokenizer.from_pretrained(MODEL)
model = AutoModelForSeq2SeqLM.from_pretrained(MODEL).to(device)
app = FastAPI()


class Req(BaseModel):
    text: str
    source: str
    target: str


def translate_line(line: str, src: str, tgt: str) -> str:
    tokenizer.src_lang = CODES[src]
    inputs = tokenizer(line, return_tensors="pt", truncation=True, max_length=512).to(device)
    out = model.generate(
        **inputs,
        forced_bos_token_id=tokenizer.convert_tokens_to_ids(CODES[tgt]),
        max_new_tokens=512,
    )
    return tokenizer.batch_decode(out, skip_special_tokens=True)[0]


@app.post("/translate")
def translate(req: Req):
    # NLLB works sentence by sentence, so translate line by line and keep the layout.
    lines = [translate_line(l, req.source, req.target) if l.strip() else l for l in req.text.split("\n")]
    return {"translation": "\n".join(lines)}


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("--host", default="127.0.0.1")
    p.add_argument("--port", type=int, default=8765)
    a = p.parse_args()
    uvicorn.run(app, host=a.host, port=a.port)
