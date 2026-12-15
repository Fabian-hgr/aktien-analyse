"""Extract vocabulary tables from the unit PDFs into a JSON file.
Usage: python3 -I extract_vocab.py OUT.json PDF [PDF ...]"""
import json, re, sys, pdfplumber

def clean(s):
    return re.sub(r"\s+", " ", s or "").strip()

out = []
for path in sys.argv[2:]:
    with pdfplumber.open(path) as pdf:
        for page in pdf.pages:
            for table in page.extract_tables():
                for row in table:
                    cells = [clean(c) for c in row if c is not None and clean(c)]
                    if len(cells) < 3 or not cells[0].isdigit():
                        continue
                    unit, word, definition, example = int(cells[0]), cells[1], cells[2], " ".join(cells[3:])
                    out.append({"unit": unit, "word": word, "definition": definition, "example": example})
out.sort(key=lambda e: e["unit"])
json.dump(out, open(sys.argv[1], "w"), ensure_ascii=False, indent=1)
print(len(out), "entries")
